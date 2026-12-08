--!strict
--[[
	SpriteFactory.luau
	Procedural 8-bit Placeholder Texture & Sprite Builder for Phase 0 Tech Spike.
	- Primary Path: Uses AssetService:CreateEditableImage + WritePixelsBuffer + Content.fromObject
	  to bake razor-sharp 256x256 (16x16 tiles) terrain chunks, 16x24 Paper-Doll characters,
	  radial lantern glow, and starter crops with ResampleMode.Pixelated.
	- Safe Fallback: Automatically falls back to pixel-styled Frame composites if EditableImage
	  is unavailable in the current runtime environment.
	- Future-Ready: Supports swapping in real rbxassetid:// atlases via AssetOverrides with zero refactor.
]]

local AssetService = game:GetService("AssetService")
local LogService = game:GetService("LogService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local EngineConfig = require(Shared.Config.EngineConfig)
local Palette8Bit = require(Shared.Config.Palette8Bit)
local OverworldSpring = require(Shared.Maps.OverworldSpring)

local C = Palette8Bit.Colors
local T = OverworldSpring.TileIds

local SpriteFactory = {}

-- Uploaded pixelcore M1 Classic Stardew Morning Sprite Atlases (ADR-004, crisp rbxassetid:// PNGs!)
SpriteFactory.AssetOverrides = {
	WorldAtlasWest = "rbxassetid://118561475550914" :: string?, -- 1024x1024 (cx=1..4, cy=1..4)
	WorldAtlasEast = "rbxassetid://139304438311743" :: string?, -- 256x1024  (cx=5,   cy=1..4)
	ChunkImages = {} :: { [string]: string }, -- per-chunk override key: "cx_cy" -> "rbxassetid://..."
	LanternGlowAsset = "rbxassetid://90456802456627" :: string?, -- 64x64 pixel-stepped warm lantern halo
	TurnipAsset = "rbxassetid://136926935699994" :: string?, -- 24x24 plump M1 Stardew turnip
}

export type CharacterAppearance = {
	skinColor: Color3,
	hairColor: Color3,
	shirtColor: Color3,
	pantsColor: Color3,
}

export type CharacterRig = {
	root: Frame,
	shadow: Frame,
	bodyParts: { [string]: Frame },
	nameLabel: TextLabel,
	setAppearance: (self: CharacterRig, app: CharacterAppearance) -> (),
	setPose: (self: CharacterRig, dir: number, animState: number, animClock: number) -> (),
	destroy: (self: CharacterRig) -> (),
}

-- Probe once whether EditableImage + Content.fromObject is enabled in this runtime
local editableImageSupported: boolean? = nil

local function checkEditableImageSupport(): boolean
	if editableImageSupported ~= nil then
		return editableImageSupported
	end
	local securityBlocked = false
	local logConn = LogService.MessageOut:Connect(function(msg: string)
		if string.find(msg, "EditableImage is not accessible", 1, true) then
			securityBlocked = true
		end
	end)
	local ok, valid = pcall(function()
		local probe = AssetService:CreateEditableImage({ Size = Vector2.new(4, 4) })
		local testBuf = buffer.create(4 * 4 * 4)
		buffer.writeu8(testBuf, 0, 12)
		buffer.writeu8(testBuf, 1, 34)
		buffer.writeu8(testBuf, 2, 56)
		buffer.writeu8(testBuf, 3, 255)
		probe:WritePixelsBuffer(Vector2.zero, Vector2.new(4, 4), testBuf)
		local readBack = probe:ReadPixelsBuffer(Vector2.zero, Vector2.new(1, 1))
		local r = buffer.readu8(readBack, 0)
		local g = buffer.readu8(readBack, 1)
		local b = buffer.readu8(readBack, 2)
		-- Mount a 1x1 ImageLabel for 2 render frames to catch Cloud Place Security blocks
		local lp = Players.LocalPlayer
		local pg = if lp then lp:FindFirstChildOfClass("PlayerGui") else nil
		if pg then
			local probeGui = Instance.new("ScreenGui")
			probeGui.Name = "_EditableProbe"
			probeGui.Parent = pg
			local img = Instance.new("ImageLabel")
			img.Size = UDim2.fromOffset(1, 1)
			img.ImageContent = Content.fromObject(probe)
			img.Parent = probeGui
			RunService.RenderStepped:Wait()
			RunService.RenderStepped:Wait()
			probeGui:Destroy()
		end
		probe:Destroy()
		return (r == 12 and g == 34 and b == 56)
	end)
	task.wait(0.05)
	logConn:Disconnect()
	editableImageSupported = (ok and valid == true and not securityBlocked)
	return editableImageSupported == true
end

function SpriteFactory.isUsingEditableImage(): boolean
	if SpriteFactory.AssetOverrides.WorldAtlasWest and SpriteFactory.AssetOverrides.WorldAtlasEast then
		return true
	end
	return checkEditableImageSupport()
end

-- Helper: Write one RGBA pixel into a flat row-major buffer
local function putPx(buf: buffer, width: number, x: number, y: number, r: number, g: number, b: number, a: number)
	if x < 0 or y < 0 or x >= width then
		return
	end
	local offset = (y * width + x) * 4
	if offset + 3 >= buffer.len(buf) then
		return
	end
	buffer.writeu8(buf, offset, r)
	buffer.writeu8(buf, offset + 1, g)
	buffer.writeu8(buf, offset + 2, b)
	buffer.writeu8(buf, offset + 3, a)
end

local function putColor(buf: buffer, width: number, x: number, y: number, color: Color3, alpha: number?)
	local r, g, b = Palette8Bit.ColorToRGB255(color)
	putPx(buf, width, x, y, r, g, b, alpha or 255)
end

local function fillPxRect(
	buf: buffer,
	bufW: number,
	x0: number,
	y0: number,
	w: number,
	h: number,
	color: Color3,
	alpha: number?
)
	local r, g, b = Palette8Bit.ColorToRGB255(color)
	local a = alpha or 255
	for py = y0, y0 + h - 1 do
		for px = x0, x0 + w - 1 do
			putPx(buf, bufW, px, py, r, g, b, a)
		end
	end
end

--[[
	Draws a stylized 16x16 pixel-art tile into a chunk RGBA buffer at pixel origin (ox, oy).
]]
local function drawProceduralTile16(buf: buffer, bufW: number, ox: number, oy: number, tileId: number, tx: number, ty: number)
	local meta = OverworldSpring.TileMeta[tileId]
	local base = if meta then meta.baseColor else C.GrassBase
	local accent = if meta then meta.accentColor else C.GrassLight
	local hash = (tx * 31 + ty * 17) % 13

	-- Base fill
	fillPxRect(buf, bufW, ox, oy, 16, 16, base)

	if tileId == T.Grass then
		-- Subtle cozy olive blades
		if hash % 3 == 0 then
			fillPxRect(buf, bufW, ox + 3, oy + 4, 2, 1, C.GrassLight)
			fillPxRect(buf, bufW, ox + 4, oy + 3, 1, 1, C.GrassLight)
			fillPxRect(buf, bufW, ox + 10, oy + 11, 2, 1, C.GrassMid)
		elseif hash % 3 == 1 then
			fillPxRect(buf, bufW, ox + 11, oy + 5, 1, 2, C.GrassLight)
			fillPxRect(buf, bufW, ox + 5, oy + 12, 2, 1, C.GrassMid)
		end
	elseif tileId == T.GrassFlower then
		local flowerCol = if hash % 3 == 0 then C.FlowerPink elseif hash % 3 == 1 then C.FlowerYellow else C.FlowerLavender
		fillPxRect(buf, bufW, ox + 4, oy + 5, 3, 3, flowerCol)
		putColor(buf, bufW, ox + 5, oy + 6, C.FlowerWhite)
		fillPxRect(buf, bufW, ox + 10, oy + 10, 2, 2, C.FlowerWhite)
		putColor(buf, bufW, ox + 11, oy + 11, C.FlowerYellow)
	elseif tileId == T.GrassTall then
		fillPxRect(buf, bufW, ox + 2, oy + 4, 2, 6, C.GrassDark)
		fillPxRect(buf, bufW, ox + 3, oy + 3, 2, 5, C.GrassLight)
		fillPxRect(buf, bufW, ox + 9, oy + 6, 2, 6, C.GrassDark)
		fillPxRect(buf, bufW, ox + 10, oy + 5, 2, 5, C.GrassLight)
	elseif tileId == T.DirtPath then
		fillPxRect(buf, bufW, ox + 2, oy + 3, 3, 2, C.DirtBase)
		fillPxRect(buf, bufW, ox + 10, oy + 10, 3, 2, C.DirtBase)
		putColor(buf, bufW, ox + 6, oy + 8, C.DirtDark)
		putColor(buf, bufW, ox + 13, oy + 4, C.DirtDark)
	elseif tileId == T.StonePlaza then
		-- Cozy paved square tiles with warm mortar lines
		fillPxRect(buf, bufW, ox, oy, 16, 1, C.StoneBase)
		fillPxRect(buf, bufW, ox, oy, 1, 16, C.StoneBase)
		fillPxRect(buf, bufW, ox, oy + 8, 16, 1, C.StoneBase)
		fillPxRect(buf, bufW, ox + 8, oy, 1, 16, C.StoneBase)
		putColor(buf, bufW, ox + 2, oy + 2, C.WallCream)
		putColor(buf, bufW, ox + 10, oy + 10, C.WallCream)
	elseif tileId == T.CobbleRoad then
		fillPxRect(buf, bufW, ox + 1, oy + 1, 6, 5, C.StoneLight)
		fillPxRect(buf, bufW, ox + 9, oy + 1, 6, 5, C.StoneLight)
		fillPxRect(buf, bufW, ox + 4, oy + 8, 7, 6, C.StoneLight)
		fillPxRect(buf, bufW, ox, oy + 7, 16, 1, C.StoneDark)
		fillPxRect(buf, bufW, ox + 8, oy + 1, 1, 6, C.StoneDark)
	elseif tileId == T.WaterShallow or tileId == T.WaterDeep then
		local foam = if tileId == T.WaterShallow then C.WaterFoam else C.WaterShallow
		local offX = (tx * 3 + ty * 5) % 8
		fillPxRect(buf, bufW, ox + 2 + offX % 6, oy + 4, 5, 1, foam)
		fillPxRect(buf, bufW, ox + 4, oy + 11, 6, 1, foam)
	elseif tileId == T.WoodBridge or tileId == T.PierWood then
		fillPxRect(buf, bufW, ox, oy, 16, 1, C.WoodDeep)
		fillPxRect(buf, bufW, ox, oy + 4, 16, 1, C.WoodDark)
		fillPxRect(buf, bufW, ox, oy + 8, 16, 1, C.WoodDark)
		fillPxRect(buf, bufW, ox, oy + 12, 16, 1, C.WoodDark)
		fillPxRect(buf, bufW, ox + 1, oy + 1, 14, 1, C.WoodHighlight)
		fillPxRect(buf, bufW, ox + 1, oy + 9, 14, 1, C.WoodHighlight)
	elseif tileId == T.Sand then
		putColor(buf, bufW, ox + 3, oy + 5, C.SandLight)
		putColor(buf, bufW, ox + 11, oy + 11, C.SandLight)
		putColor(buf, bufW, ox + 8, oy + 3, C.DirtLight)
	elseif tileId == T.TilledSoil then
		fillPxRect(buf, bufW, ox, oy, 16, 16, C.GrassBase)
		fillPxRect(buf, bufW, ox + 1, oy + 1, 14, 14, C.SoilTilled)
		fillPxRect(buf, bufW, ox + 2, oy + 3, 12, 2, C.SoilWatered)
		fillPxRect(buf, bufW, ox + 2, oy + 7, 12, 2, C.SoilWatered)
		fillPxRect(buf, bufW, ox + 2, oy + 11, 12, 2, C.SoilWatered)
	elseif tileId == T.FenceWood then
		fillPxRect(buf, bufW, ox, oy, 16, 16, C.GrassBase)
		fillPxRect(buf, bufW, ox, oy + 5, 16, 2, C.WoodBase)
		fillPxRect(buf, bufW, ox, oy + 10, 16, 2, C.WoodDark)
		fillPxRect(buf, bufW, ox + 2, oy + 2, 3, 12, C.WoodBase)
		fillPxRect(buf, bufW, ox + 11, oy + 2, 3, 12, C.WoodBase)
		fillPxRect(buf, bufW, ox + 2, oy + 2, 3, 1, C.WoodHighlight)
		fillPxRect(buf, bufW, ox + 11, oy + 2, 3, 1, C.WoodHighlight)
	elseif tileId == T.GardenGate then
		fillPxRect(buf, bufW, ox, oy, 16, 16, C.DirtLight)
		fillPxRect(buf, bufW, ox + 1, oy + 1, 3, 14, C.WoodDark)
		fillPxRect(buf, bufW, ox + 12, oy + 1, 3, 14, C.WoodDark)
		fillPxRect(buf, bufW, ox + 4, oy + 6, 8, 4, C.WoodHighlight)
	elseif tileId == T.Hedge then
		fillPxRect(buf, bufW, ox, oy, 16, 16, C.GrassBase)
		fillPxRect(buf, bufW, ox + 1, oy + 2, 14, 12, C.LeafDeep)
		fillPxRect(buf, bufW, ox + 2, oy + 3, 12, 8, C.LeafBright)
		fillPxRect(buf, bufW, ox + 4, oy + 5, 2, 2, C.FlowerPink)
		fillPxRect(buf, bufW, ox + 10, oy + 7, 2, 2, C.FlowerYellow)
	elseif tileId == T.TreePine then
		fillPxRect(buf, bufW, ox, oy, 16, 16, C.GrassDark)
		fillPxRect(buf, bufW, ox + 6, oy + 11, 4, 5, C.WoodDeep)
		fillPxRect(buf, bufW, ox + 2, oy + 8, 12, 4, C.LeafShadow)
		fillPxRect(buf, bufW, ox + 3, oy + 5, 10, 4, C.LeafDeep)
		fillPxRect(buf, bufW, ox + 5, oy + 2, 6, 4, C.LeafBright)
		fillPxRect(buf, bufW, ox + 7, oy + 1, 2, 2, C.GrassLight)
	elseif tileId == T.CliffRock then
		fillPxRect(buf, bufW, ox, oy, 16, 16, C.StoneDark)
		fillPxRect(buf, bufW, ox + 1, oy + 1, 14, 5, C.StoneBase)
		fillPxRect(buf, bufW, ox, oy + 13, 16, 3, C.OutlinePlum)
	elseif tileId == T.HouseRoof then
		fillPxRect(buf, bufW, ox, oy, 16, 16, C.RoofTerracotta)
		fillPxRect(buf, bufW, ox, oy + 4, 16, 1, C.RoofTerracottaDark)
		fillPxRect(buf, bufW, ox, oy + 9, 16, 1, C.RoofTerracottaDark)
		fillPxRect(buf, bufW, ox, oy + 14, 16, 2, C.OutlineDark)
		fillPxRect(buf, bufW, ox + 2, oy + 2, 4, 1, C.AwningAmber)
		fillPxRect(buf, bufW, ox + 10, oy + 7, 4, 1, C.AwningAmber)
	elseif tileId == T.HouseWall then
		fillPxRect(buf, bufW, ox, oy, 16, 16, C.WallCream)
		fillPxRect(buf, bufW, ox, oy + 13, 16, 3, C.WallShade)
		fillPxRect(buf, bufW, ox, oy, 2, 16, C.WoodBase)
		fillPxRect(buf, bufW, ox + 14, oy, 2, 16, C.WoodBase)
		-- Cozy pixel window
		fillPxRect(buf, bufW, ox + 5, oy + 4, 6, 6, C.WoodDark)
		fillPxRect(buf, bufW, ox + 6, oy + 5, 4, 4, C.LanternGlow)
		fillPxRect(buf, bufW, ox + 7, oy + 5, 1, 4, C.WoodDark)
		fillPxRect(buf, bufW, ox + 6, oy + 7, 4, 1, C.WoodDark)
	elseif tileId == T.HouseDoor then
		fillPxRect(buf, bufW, ox, oy, 16, 16, C.WallCream)
		fillPxRect(buf, bufW, ox + 2, oy + 2, 12, 14, C.WoodDeep)
		fillPxRect(buf, bufW, ox + 4, oy + 4, 8, 12, C.WoodDark)
		fillPxRect(buf, bufW, ox + 10, oy + 9, 2, 2, C.GoldCoin)
	elseif tileId == T.StallCounter or tileId == T.ShopBooth then
		local stripeA = if tileId == T.StallCounter then C.AwningRed else C.AwningBlue
		-- Striped pixel awning top + wood counter bottom
		fillPxRect(buf, bufW, ox, oy, 16, 9, stripeA)
		fillPxRect(buf, bufW, ox + 4, oy, 4, 9, C.AwningCream)
		fillPxRect(buf, bufW, ox + 12, oy, 4, 9, C.AwningCream)
		fillPxRect(buf, bufW, ox, oy + 9, 16, 1, C.OutlineDark)
		fillPxRect(buf, bufW, ox, oy + 10, 16, 6, C.WoodBase)
		fillPxRect(buf, bufW, ox, oy + 14, 16, 2, C.WoodDark)
	elseif tileId == T.Fountain then
		fillPxRect(buf, bufW, ox, oy, 16, 16, C.StoneLight)
		fillPxRect(buf, bufW, ox + 2, oy + 2, 12, 12, C.WaterShallow)
		fillPxRect(buf, bufW, ox + 4, oy + 4, 8, 8, C.WaterBase)
		fillPxRect(buf, bufW, ox + 6, oy + 6, 4, 4, C.WaterFoam)
	elseif tileId == T.PriceBoard or tileId == T.SignPost then
		fillPxRect(buf, bufW, ox, oy, 16, 16, if tileId == T.PriceBoard then C.StoneLight else C.GrassBase)
		fillPxRect(buf, bufW, ox + 6, oy + 10, 4, 6, C.WoodDeep)
		fillPxRect(buf, bufW, ox + 2, oy + 2, 12, 9, C.WoodDark)
		fillPxRect(buf, bufW, ox + 3, oy + 3, 10, 7, C.UiParchment)
		fillPxRect(buf, bufW, ox + 4, oy + 5, 8, 1, C.UiTextDark)
		fillPxRect(buf, bufW, ox + 4, oy + 7, 6, 1, C.UiTextMuted)
	elseif tileId == T.LanternTile then
		fillPxRect(buf, bufW, ox, oy, 16, 16, C.StoneLight)
		fillPxRect(buf, bufW, ox + 7, oy + 7, 2, 8, C.LanternPost)
		fillPxRect(buf, bufW, ox + 5, oy + 2, 6, 6, C.LanternPost)
		fillPxRect(buf, bufW, ox + 6, oy + 3, 4, 4, C.LanternGlow)
		fillPxRect(buf, bufW, ox + 7, oy + 4, 2, 2, C.LanternCore)
	elseif tileId == T.Watermill then
		fillPxRect(buf, bufW, ox, oy, 16, 16, C.WaterBase)
		fillPxRect(buf, bufW, ox + 2, oy + 2, 12, 12, C.WoodDark)
		fillPxRect(buf, bufW, ox + 4, oy + 4, 8, 8, C.WoodBase)
		fillPxRect(buf, bufW, ox + 7, oy + 1, 2, 14, C.WoodHighlight)
		fillPxRect(buf, bufW, ox + 1, oy + 7, 14, 2, C.WoodHighlight)
	elseif tileId == T.BrokenBridge then
		fillPxRect(buf, bufW, ox, oy, 16, 16, C.WaterShallow)
		fillPxRect(buf, bufW, ox + 1, oy + 2, 10, 3, C.WoodDeep)
		fillPxRect(buf, bufW, ox + 4, oy + 8, 11, 3, C.WoodDark)
		fillPxRect(buf, bufW, ox + 2, oy + 13, 6, 2, C.WoodDeep)
	elseif tileId == T.CaveSealed then
		fillPxRect(buf, bufW, ox, oy, 16, 16, C.OutlinePlum)
		fillPxRect(buf, bufW, ox + 1, oy + 4, 14, 3, C.WoodBase)
		fillPxRect(buf, bufW, ox + 1, oy + 10, 14, 3, C.WoodDark)
		fillPxRect(buf, bufW, ox + 3, oy + 2, 2, 13, C.WoodDeep)
		fillPxRect(buf, bufW, ox + 11, oy + 2, 2, 13, C.WoodDeep)
	elseif tileId == T.SeasonalArch then
		fillPxRect(buf, bufW, ox, oy, 16, 16, C.GrassBase)
		fillPxRect(buf, bufW, ox + 1, oy + 1, 14, 4, C.WoodHighlight)
		fillPxRect(buf, bufW, ox + 2, oy + 2, 3, 2, C.FlowerPink)
		fillPxRect(buf, bufW, ox + 7, oy + 1, 3, 2, C.FlowerYellow)
		fillPxRect(buf, bufW, ox + 11, oy + 2, 3, 2, C.FlowerLavender)
		fillPxRect(buf, bufW, ox + 2, oy + 5, 3, 11, C.WoodBase)
		fillPxRect(buf, bufW, ox + 11, oy + 5, 3, 11, C.WoodBase)
	else
		fillPxRect(buf, bufW, ox + 4, oy + 4, 8, 8, accent)
	end
end

--[[
	Shared EditableImage Terrain Atlases (packs all 20 chunks into just 2 EditableImages to stay well
	within Roblox's per-client EditableImage budget:
	- West Atlas (1024x1024): cx = 1..4, cy = 1..4 (16 chunks of 256x256)
	- East Atlas (256x1024):  cx = 5,    cy = 1..4 (4 chunks of 256x256))
]]
local terrainAtlasWest: EditableImage? = nil
local terrainAtlasEast: EditableImage? = nil

local function getOrCreateTerrainAtlas(cx: number, cy: number): (EditableImage?, Vector2)
	local chunkPx = EngineConfig.ChunkSize * EngineConfig.TileSize -- 256
	if cx <= 4 then
		if not terrainAtlasWest then
			terrainAtlasWest = AssetService:CreateEditableImage({ Size = Vector2.new(chunkPx * 4, chunkPx * 4) })
		end
		return terrainAtlasWest, Vector2.new((cx - 1) * chunkPx, (cy - 1) * chunkPx)
	else
		if not terrainAtlasEast then
			terrainAtlasEast = AssetService:CreateEditableImage({ Size = Vector2.new(chunkPx, chunkPx * 4) })
		end
		return terrainAtlasEast, Vector2.new(0, (cy - 1) * chunkPx)
	end
end

--[[
	Creates a single Pre-baked Static Terrain Chunk (16x16 tiles = 256x256 px).
	Returns a GuiObject (ImageLabel with ResampleMode.Pixelated if EditableImage or AssetOverride is available,
	or a fallback Frame tileset container if EditableImage is disabled).
]]
function SpriteFactory.createTerrainChunk(cx: number, cy: number): GuiObject
	local minX, minY, maxX, maxY = OverworldSpring.GetChunkBounds(cx, cy)
	local tilesW = maxX - minX + 1
	local tilesH = maxY - minY + 1
	local overrideKey = string.format("%d_%d", cx, cy)
	local overrideAsset = SpriteFactory.AssetOverrides.ChunkImages[overrideKey]

	-- Path 0: Uploaded pixelcore M1 Classic Stardew Morning 2-Atlas PNGs (ADR-004 — zero EditableImage dependency!)
	local worldAtlasId = if cx <= 4 then SpriteFactory.AssetOverrides.WorldAtlasWest else SpriteFactory.AssetOverrides.WorldAtlasEast
	if worldAtlasId and not overrideAsset then
		local chunkPx = EngineConfig.ChunkSize * EngineConfig.TileSize -- 256
		local slotX = if cx <= 4 then (cx - 1) * chunkPx else 0
		local slotY = (cy - 1) * chunkPx
		local img = Instance.new("ImageLabel")
		img.Name = "ChunkM1_" .. overrideKey
		img.BackgroundTransparency = 1
		img.BorderSizePixel = 0
		img.Image = worldAtlasId
		img.ImageRectOffset = Vector2.new(slotX, slotY)
		img.ImageRectSize = Vector2.new(tilesW * EngineConfig.TileSize, tilesH * EngineConfig.TileSize)
		img.ResampleMode = Enum.ResamplerMode.Pixelated
		img.ZIndex = EngineConfig.ZLayers.Ground
		return img
	end

	-- Path 1: Real uploaded rbxassetid:// per-chunk override
	if overrideAsset then
		local img = Instance.new("ImageLabel")
		img.Name = "Chunk_" .. overrideKey
		img.BackgroundTransparency = 1
		img.BorderSizePixel = 0
		img.Image = overrideAsset
		img.ResampleMode = Enum.ResamplerMode.Pixelated
		img.ZIndex = EngineConfig.ZLayers.Ground
		return img
	end

	-- Path 2: Shared Procedural EditableImage Atlas (only 2 EditableImages for all 20 chunks!)
	if checkEditableImageSupport() then
		local pxW = tilesW * EngineConfig.TileSize
		local pxH = tilesH * EngineConfig.TileSize
		local ok, resultImg = pcall(function()
			local atlas, slotOffset = getOrCreateTerrainAtlas(cx, cy)
			if not atlas then
				error("Terrain atlas unavailable")
			end
			local rgbaBuf = buffer.create(pxW * pxH * 4)

			for ly = 0, tilesH - 1 do
				for lx = 0, tilesW - 1 do
					local tx = minX + lx
					local ty = minY + ly
					local tileId = OverworldSpring.GetTile(tx, ty)
					drawProceduralTile16(rgbaBuf, pxW, lx * 16, ly * 16, tileId, tx, ty)
				end
			end

			atlas:WritePixelsBuffer(slotOffset, Vector2.new(pxW, pxH), rgbaBuf)

			local label = Instance.new("ImageLabel")
			label.Name = "Chunk_" .. overrideKey
			label.BackgroundTransparency = 1
			label.BorderSizePixel = 0
			label.ImageContent = Content.fromObject(atlas)
			label.ImageRectOffset = slotOffset
			label.ImageRectSize = Vector2.new(pxW, pxH)
			label.ResampleMode = Enum.ResamplerMode.Pixelated
			label.ZIndex = EngineConfig.ZLayers.Ground
			return label
		end)

		if ok and resultImg then
			return resultImg
		end
	end

	-- Path 3: Safe Frame fallback (still chunk-culled as 1 container)
	local container = Instance.new("Frame")
	container.Name = "ChunkFallback_" .. overrideKey
	container.BackgroundTransparency = 1
	container.BorderSizePixel = 0
	container.ZIndex = EngineConfig.ZLayers.Ground

	local tileScaleX = 1 / tilesW
	local tileScaleY = 1 / tilesH
	for ly = 0, tilesH - 1 do
		for lx = 0, tilesW - 1 do
			local tx = minX + lx
			local ty = minY + ly
			local tileId = OverworldSpring.GetTile(tx, ty)
			local meta = OverworldSpring.TileMeta[tileId]

			local cell = Instance.new("Frame")
			cell.Name = "T"
			cell.BorderSizePixel = 0
			cell.Position = UDim2.fromScale(lx * tileScaleX, ly * tileScaleY)
			cell.Size = UDim2.fromScale(tileScaleX + 0.002, tileScaleY + 0.002)
			cell.BackgroundColor3 = if meta then meta.baseColor else C.GrassBase
			cell.ZIndex = EngineConfig.ZLayers.Ground
			cell.Parent = container
		end
	end

	return container
end

--[[
	Creates a cozy 16x16 ready-to-harvest Starter Turnip visual (EditableImage or pixel Frame fallback).
]]
local cachedTurnipEditable: EditableImage? = nil

function SpriteFactory.createTurnipSprite(): GuiObject
	if SpriteFactory.AssetOverrides.TurnipAsset then
		local img = Instance.new("ImageLabel")
		img.Name = "StarterTurnip"
		img.BackgroundTransparency = 1
		img.Image = SpriteFactory.AssetOverrides.TurnipAsset
		img.ResampleMode = Enum.ResamplerMode.Pixelated
		return img
	end

	if checkEditableImageSupport() then
		local ok, imgLabel = pcall(function()
			if not cachedTurnipEditable then
				local editable = AssetService:CreateEditableImage({ Size = Vector2.new(16, 16) })
				local buf = buffer.create(16 * 16 * 4)
				-- Leaves (top)
				fillPxRect(buf, 16, 6, 1, 4, 4, C.LeafBright)
				fillPxRect(buf, 16, 4, 2, 2, 3, C.GrassLight)
				fillPxRect(buf, 16, 10, 2, 2, 3, C.GrassLight)
				-- Outline + Turnip bulb (purple cap + cream body)
				fillPxRect(buf, 16, 4, 5, 8, 9, C.OutlineDark)
				fillPxRect(buf, 16, 5, 6, 6, 3, C.FlowerLavender)
				fillPxRect(buf, 16, 5, 9, 6, 4, C.WallCream)
				fillPxRect(buf, 16, 6, 7, 2, 1, C.FlowerWhite)
				fillPxRect(buf, 16, 7, 13, 2, 2, C.WallShade)
				editable:WritePixelsBuffer(Vector2.zero, Vector2.new(16, 16), buf)
				cachedTurnipEditable = editable
			end

			local label = Instance.new("ImageLabel")
			label.Name = "StarterTurnip"
			label.BackgroundTransparency = 1
			label.ImageContent = Content.fromObject(cachedTurnipEditable :: EditableImage)
			label.ResampleMode = Enum.ResamplerMode.Pixelated
			return label
		end)
		if ok and imgLabel then
			return imgLabel
		end
	end

	-- Fallback pixel Frame turnip
	local frame = Instance.new("Frame")
	frame.Name = "StarterTurnip"
	frame.BackgroundTransparency = 1
	local leaf = Instance.new("Frame")
	leaf.BorderSizePixel = 0
	leaf.BackgroundColor3 = C.LeafBright
	leaf.Position = UDim2.fromScale(0.3, 0.1)
	leaf.Size = UDim2.fromScale(0.4, 0.28)
	leaf.Parent = frame
	local bulb = Instance.new("Frame")
	bulb.BorderSizePixel = 1
	bulb.BorderColor3 = C.OutlineDark
	bulb.BackgroundColor3 = C.WallCream
	bulb.Position = UDim2.fromScale(0.25, 0.35)
	bulb.Size = UDim2.fromScale(0.5, 0.52)
	bulb.Parent = frame
	return frame
end

--[[
	Creates a stepped pixel-art radial lantern glow (64x64 EditableImage or fallback radial Frame).
]]
local cachedGlowEditable: EditableImage? = nil

function SpriteFactory.createLanternGlow(): GuiObject
	if SpriteFactory.AssetOverrides.LanternGlowAsset then
		local img = Instance.new("ImageLabel")
		img.Name = "LanternGlow"
		img.AnchorPoint = Vector2.new(0.5, 0.5)
		img.BackgroundTransparency = 1
		img.Image = SpriteFactory.AssetOverrides.LanternGlowAsset
		img.ResampleMode = Enum.ResamplerMode.Pixelated
		return img
	end

	if checkEditableImageSupport() then
		local ok, glowImg = pcall(function()
			if not cachedGlowEditable then
				local size = 48
				local editable = AssetService:CreateEditableImage({ Size = Vector2.new(size, size) })
				local buf = buffer.create(size * size * 4)
				local half = size * 0.5
				local cr, cg, cb = Palette8Bit.ColorToRGB255(C.LanternCore)
				local gr, gg, gb = Palette8Bit.ColorToRGB255(C.LanternGlow)

				for y = 0, size - 1 do
					for x = 0, size - 1 do
						local dx = (x + 0.5 - half) / half
						local dy = (y + 0.5 - half) / half
						local dist = math.sqrt(dx * dx + dy * dy)
						if dist < 1.0 then
							-- Pixel-stepped concentric warm rings (authentic 16-bit RPG lantern feel)
							local stepAlpha: number
							local r, g, b = gr, gg, gb
							if dist < 0.22 then
								stepAlpha = 145
								r, g, b = cr, cg, cb
							elseif dist < 0.48 then
								stepAlpha = 95
							elseif dist < 0.74 then
								stepAlpha = 50
							else
								stepAlpha = 22
							end
							putPx(buf, size, x, y, r, g, b, stepAlpha)
						end
					end
				end

				editable:WritePixelsBuffer(Vector2.zero, Vector2.new(size, size), buf)
				cachedGlowEditable = editable
			end

			local label = Instance.new("ImageLabel")
			label.Name = "LanternGlow"
			label.AnchorPoint = Vector2.new(0.5, 0.5)
			label.BackgroundTransparency = 1
			label.ImageContent = Content.fromObject(cachedGlowEditable :: EditableImage)
			label.ResampleMode = Enum.ResamplerMode.Pixelated
			return label
		end)
		if ok and glowImg then
			return glowImg
		end
	end

	-- Fallback soft circle Frame
	local frame = Instance.new("Frame")
	frame.Name = "LanternGlow"
	frame.AnchorPoint = Vector2.new(0.5, 0.5)
	frame.BorderSizePixel = 0
	frame.BackgroundColor3 = C.LanternGlow
	frame.BackgroundTransparency = 0.72
	local corner = Instance.new("UICorner")
	corner.CornerRadius = UDim.new(1, 0)
	corner.Parent = frame
	return frame
end

--[[
	Creates an animated 16x24 Paper-Doll 8-bit Character Rig.
	Uses crisp pixel-grid coordinates (1/16 X, 1/24 Y) so every body layer is cleanly tinted
	from HumanoidDescription Auto-Color Sync and animates smoothly across 3 dirs + horizontal mirror.
]]
local function makePixelPart(parent: Instance, name: string, px: number, py: number, pw: number, ph: number, zOff: number): Frame
	local f = Instance.new("Frame")
	f.Name = name
	f.BorderSizePixel = 0
	f.Position = UDim2.fromScale(px / 16, py / 24)
	f.Size = UDim2.fromScale(pw / 16, ph / 24)
	f.ZIndex = zOff
	f.Parent = parent
	return f
end

function SpriteFactory.createCharacterRig(displayName: string, appearance: CharacterAppearance): CharacterRig
	local root = Instance.new("Frame")
	root.Name = "Char_" .. displayName
	root.AnchorPoint = Vector2.new(0.5, 0.90) -- Feet anchor for accurate Y-sorting!
	root.BackgroundTransparency = 1
	root.BorderSizePixel = 0

	-- Soft ground shadow under feet
	local shadow = Instance.new("Frame")
	shadow.Name = "Shadow"
	shadow.AnchorPoint = Vector2.new(0.5, 0.5)
	shadow.Position = UDim2.fromScale(0.5, 0.92)
	shadow.Size = UDim2.fromScale(0.76, 0.18)
	shadow.BackgroundColor3 = C.ShadowTint
	shadow.BackgroundTransparency = 0.58
	shadow.BorderSizePixel = 0
	shadow.Parent = root
	local shCorner = Instance.new("UICorner")
	shCorner.CornerRadius = UDim.new(1, 0)
	shCorner.Parent = shadow

	-- Sprite body container (handles walk bobbing cleanly)
	local body = Instance.new("Frame")
	body.Name = "Body"
	body.Size = UDim2.fromScale(1, 1)
	body.BackgroundTransparency = 1
	body.Parent = root

	local parts: { [string]: Frame } = {}

	-- Stardew M1 shaded 16x24 Paper-Doll silhouette backing (warm #2B190F outline)
	parts.headOutline = makePixelPart(body, "HeadOutline", 2, 1, 12, 11, 1)
	parts.headOutline.BackgroundColor3 = C.OutlineDark

	parts.torsoOutline = makePixelPart(body, "TorsoOutline", 2, 11, 12, 9, 1)
	parts.torsoOutline.BackgroundColor3 = C.OutlineDark

	parts.legsOutline = makePixelPart(body, "LegsOutline", 3, 18, 10, 6, 1)
	parts.legsOutline.BackgroundColor3 = C.OutlineDark

	-- Hair / Hat cap + sunlit Stardew highlight band + side curls
	parts.hairTop = makePixelPart(body, "HairTop", 3, 2, 10, 4, 3)
	parts.hairHi = makePixelPart(body, "HairHi", 4, 2, 7, 1, 4)
	parts.hairSideL = makePixelPart(body, "HairSideL", 3, 5, 1, 4, 3)
	parts.hairSideR = makePixelPart(body, "HairSideR", 12, 5, 1, 4, 3)
	parts.hairBack = makePixelPart(body, "HairBack", 3, 2, 10, 9, 4) -- shown when facing Up
	parts.hairBack.Visible = false

	-- Face / Head Skin + subtle warm blush
	parts.face = makePixelPart(body, "Face", 3, 5, 10, 6, 2)
	parts.blushL = makePixelPart(body, "BlushL", 4, 9, 2, 1, 3)
	parts.blushL.BackgroundColor3 = Color3.fromHex("#E89B8B")
	parts.blushR = makePixelPart(body, "BlushR", 10, 9, 2, 1, 3)
	parts.blushR.BackgroundColor3 = Color3.fromHex("#E89B8B")

	-- Crisp 16-bit Stardew Eyes (dark iris + tiny white sparkle)
	parts.eyeL = makePixelPart(body, "EyeL", 5, 7, 2, 2, 4)
	parts.eyeL.BackgroundColor3 = C.OutlineDark
	parts.eyeR = makePixelPart(body, "EyeR", 9, 7, 2, 2, 4)
	parts.eyeR.BackgroundColor3 = C.OutlineDark

	-- Shirt, Cozy Overalls / Apron Bib, Belt & Arms
	parts.shirt = makePixelPart(body, "Shirt", 4, 12, 8, 6, 2)
	parts.apron = makePixelPart(body, "Apron", 5, 14, 6, 4, 3)
	parts.belt = makePixelPart(body, "Belt", 4, 16, 8, 1, 4)
	parts.belt.BackgroundColor3 = C.WoodDeep
	parts.buckle = makePixelPart(body, "Buckle", 7, 16, 2, 1, 5)
	parts.buckle.BackgroundColor3 = C.GoldCoin
	parts.armL = makePixelPart(body, "ArmL", 3, 12, 1, 5, 3)
	parts.armR = makePixelPart(body, "ArmR", 12, 12, 1, 5, 3)
	parts.handL = makePixelPart(body, "HandL", 3, 16, 1, 2, 4)
	parts.handR = makePixelPart(body, "HandR", 12, 16, 1, 2, 4)

	-- Legs (stride up/down while walking) + leather farm boots
	parts.legL = makePixelPart(body, "LegL", 4, 18, 3, 4, 2)
	parts.legR = makePixelPart(body, "LegR", 9, 18, 3, 4, 2)
	parts.shoeL = makePixelPart(body, "ShoeL", 4, 21, 3, 2, 3)
	parts.shoeL.BackgroundColor3 = C.WoodDeep
	parts.shoeR = makePixelPart(body, "ShoeR", 9, 21, 3, 2, 3)
	parts.shoeR.BackgroundColor3 = C.WoodDeep

	-- Compact name tag above head
	local nameLabel = Instance.new("TextLabel")
	nameLabel.Name = "NameTag"
	nameLabel.AnchorPoint = Vector2.new(0.5, 1)
	nameLabel.Position = UDim2.new(0.5, 0, 0, -4)
	nameLabel.Size = UDim2.fromOffset(120, 16)
	nameLabel.BackgroundTransparency = 1
	nameLabel.Font = Enum.Font.GothamBold
	nameLabel.TextSize = 11
	nameLabel.TextColor3 = C.UiParchment
	nameLabel.TextStrokeColor3 = C.OutlineDark
	nameLabel.TextStrokeTransparency = 0.15
	nameLabel.Text = displayName
	nameLabel.Parent = root

	local rig: CharacterRig
	rig = {
		root = root,
		shadow = shadow,
		bodyParts = parts,
		nameLabel = nameLabel,

		setAppearance = function(self: CharacterRig, app: CharacterAppearance)
			parts.face.BackgroundColor3 = app.skinColor
			parts.handL.BackgroundColor3 = app.skinColor
			parts.handR.BackgroundColor3 = app.skinColor
			parts.hairTop.BackgroundColor3 = app.hairColor
			parts.hairHi.BackgroundColor3 = app.hairColor:Lerp(Color3.fromHex("#FFF6E0"), 0.28)
			parts.hairSideL.BackgroundColor3 = app.hairColor
			parts.hairSideR.BackgroundColor3 = app.hairColor
			parts.hairBack.BackgroundColor3 = app.hairColor
			parts.shirt.BackgroundColor3 = app.shirtColor
			parts.apron.BackgroundColor3 = app.pantsColor:Lerp(Color3.fromHex("#FFFFFF"), 0.14)
			parts.armL.BackgroundColor3 = app.shirtColor:Lerp(C.OutlineDark, 0.15)
			parts.armR.BackgroundColor3 = app.shirtColor:Lerp(C.OutlineDark, 0.15)
			parts.legL.BackgroundColor3 = app.pantsColor
			parts.legR.BackgroundColor3 = app.pantsColor
		end,

		setPose = function(self: CharacterRig, dir: number, animState: number, animClock: number)
			local isWalking = (animState == EngineConfig.AnimStates.Walk)
			local stride = if isWalking then math.sin(animClock * 13) else 0
			local bobPx = if isWalking then -math.abs(math.sin(animClock * 13)) * 1.4 else math.sin(animClock * 2.5) * 0.35
			body.Position = UDim2.fromScale(0, bobPx / 24)

			-- Leg stride animation
			local legLOff = if isWalking then (stride * 1.4) else 0
			local legROff = if isWalking then (-stride * 1.4) else 0
			parts.legL.Position = UDim2.fromScale(4 / 16, (18 + legLOff) / 24)
			parts.shoeL.Position = UDim2.fromScale(4 / 16, (21 + legLOff) / 24)
			parts.legR.Position = UDim2.fromScale(9 / 16, (18 + legROff) / 24)
			parts.shoeR.Position = UDim2.fromScale(9 / 16, (21 + legROff) / 24)

			-- 3-Direction + Horizontal Mirror Pose
			if dir == EngineConfig.Directions.Up then
				parts.hairBack.Visible = true
				parts.eyeL.Visible = false
				parts.eyeR.Visible = false
				parts.blushL.Visible = false
				parts.blushR.Visible = false
				parts.apron.Visible = false
				parts.buckle.Visible = false
			elseif dir == EngineConfig.Directions.Left then
				parts.hairBack.Visible = false
				parts.eyeL.Visible = true
				parts.eyeR.Visible = false
				parts.blushL.Visible = true
				parts.blushR.Visible = false
				parts.apron.Visible = true
				parts.buckle.Visible = true
				parts.eyeL.Position = UDim2.fromScale(4 / 16, 7 / 24)
			elseif dir == EngineConfig.Directions.Right then
				parts.hairBack.Visible = false
				parts.eyeL.Visible = false
				parts.eyeR.Visible = true
				parts.blushL.Visible = false
				parts.blushR.Visible = true
				parts.apron.Visible = true
				parts.buckle.Visible = true
				parts.eyeR.Position = UDim2.fromScale(10 / 16, 7 / 24)
			else
				-- Down (Front)
				parts.hairBack.Visible = false
				parts.eyeL.Visible = true
				parts.eyeR.Visible = true
				parts.blushL.Visible = true
				parts.blushR.Visible = true
				parts.apron.Visible = true
				parts.buckle.Visible = true
				parts.eyeL.Position = UDim2.fromScale(5 / 16, 7 / 24)
				parts.eyeR.Position = UDim2.fromScale(9 / 16, 7 / 24)
			end
		end,

		destroy = function(self: CharacterRig)
			root:Destroy()
		end,
	}

	rig:setAppearance(appearance)
	rig:setPose(EngineConfig.Directions.Down, EngineConfig.AnimStates.Idle, 0)
	return rig
end

-- Helper to apply consistent ZIndex to every child inside a CharacterRig
function SpriteFactory.setRigBaseZIndex(rig: CharacterRig, baseZ: number)
	rig.root.ZIndex = baseZ
	rig.shadow.ZIndex = EngineConfig.ZLayers.Shadows
	rig.nameLabel.ZIndex = baseZ + 6
	for name, part in pairs(rig.bodyParts) do
		if name == "headOutline" or name == "torsoOutline" or name == "legsOutline" then
			part.ZIndex = baseZ + 1
		elseif name == "hairHi" or name == "buckle" or name == "eyeL" or name == "eyeR" or name == "hairBack" then
			part.ZIndex = baseZ + 5
		elseif name == "belt" or name == "handL" or name == "handR" then
			part.ZIndex = baseZ + 4
		elseif name == "hairTop" or name == "hairSideL" or name == "hairSideR" or name == "apron" or name == "blushL" or name == "blushR" or name == "shoeL" or name == "shoeR" then
			part.ZIndex = baseZ + 3
		else
			part.ZIndex = baseZ + 2
		end
	end
end

--[[
	Pure Pixel-Grid Frame Kairosoft UI Icons (16x16 virtual pixel coordinates).
	Zero EditableImage dependency -> 100% razor-sharp 8-bit pixel icons on every local & cloud Place!
]]
export type PixelIconName =
	"flag"
	| "coin"
	| "flower"
	| "turnip"
	| "star"
	| "villager"
	| "home"
	| "camera"
	| "sun"
	| "rain"
	| "sparkle"
	| "globe"

type IconRect = { number | Color3 } -- { x, y, w, h, color }

local IC_OUT = Color3.fromHex("#3A200C")
local IC_GOLD_HI = Color3.fromHex("#FFF3A1")
local IC_GOLD = Color3.fromHex("#F5C030")
local IC_GOLD_DEEP = Color3.fromHex("#C98318")
local IC_ORANGE = Color3.fromHex("#E68A1E")
local IC_WHITE = Color3.fromHex("#FFFFFF")
local IC_SKY = Color3.fromHex("#9ED8F5")

local ICON_SHAPES: { [PixelIconName]: { IconRect } } = {
	flag = {
		{ 3, 2, 2, 12, IC_OUT },
		{ 4, 2, 1, 12, C.WoodHighlight },
		{ 5, 2, 9, 7, IC_OUT },
		{ 5, 3, 8, 5, IC_GOLD },
		{ 6, 3, 5, 2, IC_GOLD_HI },
		{ 11, 5, 2, 3, IC_GOLD_DEEP },
		{ 2, 13, 6, 2, IC_OUT },
		{ 3, 13, 4, 1, C.WoodBase },
	},
	coin = {
		{ 4, 1, 8, 14, IC_OUT },
		{ 2, 3, 12, 10, IC_OUT },
		{ 3, 2, 10, 12, IC_OUT },
		{ 4, 2, 8, 12, IC_GOLD },
		{ 3, 4, 10, 8, IC_GOLD },
		{ 5, 3, 6, 10, IC_GOLD_HI },
		{ 6, 4, 4, 8, IC_GOLD },
		{ 7, 4, 2, 8, IC_GOLD_DEEP },
		{ 5, 4, 2, 3, IC_WHITE },
	},
	flower = {
		{ 7, 9, 2, 5, C.LeafDeep },
		{ 5, 11, 2, 2, C.LeafBright },
		{ 9, 11, 2, 2, C.LeafBright },
		{ 4, 2, 8, 8, IC_OUT },
		{ 3, 4, 10, 4, IC_OUT },
		{ 5, 3, 6, 6, C.FlowerPink },
		{ 4, 4, 8, 4, C.FlowerPink },
		{ 6, 4, 4, 4, IC_GOLD_HI },
		{ 7, 5, 2, 2, IC_ORANGE },
	},
	turnip = {
		{ 6, 1, 4, 4, C.LeafBright },
		{ 4, 2, 2, 3, C.GrassLight },
		{ 10, 2, 2, 3, C.GrassLight },
		{ 4, 5, 8, 9, IC_OUT },
		{ 5, 6, 6, 3, C.FlowerLavender },
		{ 5, 9, 6, 4, C.WallCream },
		{ 6, 7, 2, 1, IC_WHITE },
	},
	star = {
		{ 6, 1, 4, 14, IC_OUT },
		{ 1, 5, 14, 4, IC_OUT },
		{ 3, 4, 10, 8, IC_OUT },
		{ 7, 2, 2, 12, IC_GOLD },
		{ 2, 6, 12, 2, IC_GOLD },
		{ 4, 5, 8, 6, IC_GOLD },
		{ 6, 4, 4, 5, IC_GOLD_HI },
		{ 6, 4, 2, 2, IC_WHITE },
	},
	villager = {
		{ 4, 2, 8, 7, IC_OUT },
		{ 5, 3, 6, 2, C.WoodDeep },
		{ 5, 5, 6, 3, Palette8Bit.CharacterSwatches.SkinTones[1] },
		{ 6, 6, 1, 1, IC_OUT },
		{ 9, 6, 1, 1, IC_OUT },
		{ 3, 9, 10, 6, IC_OUT },
		{ 4, 10, 8, 4, C.AwningBlue },
		{ 6, 10, 4, 2, IC_SKY },
	},
	home = {
		{ 6, 1, 4, 2, IC_OUT },
		{ 4, 3, 8, 2, IC_OUT },
		{ 2, 5, 12, 3, IC_OUT },
		{ 6, 2, 4, 1, C.RoofTerracotta },
		{ 4, 4, 8, 1, C.RoofTerracotta },
		{ 3, 5, 10, 2, C.RoofTerracotta },
		{ 3, 8, 10, 7, IC_OUT },
		{ 4, 8, 8, 6, C.WallCream },
		{ 6, 10, 4, 4, C.WoodDeep },
		{ 9, 12, 1, 1, IC_GOLD_HI },
	},
	camera = {
		{ 5, 2, 6, 3, IC_OUT },
		{ 6, 3, 4, 1, C.StoneLight },
		{ 2, 4, 12, 10, IC_OUT },
		{ 3, 5, 10, 8, C.StoneBase },
		{ 3, 5, 10, 2, C.StoneLight },
		{ 5, 6, 6, 6, IC_OUT },
		{ 6, 7, 4, 4, C.WaterBase },
		{ 7, 8, 1, 1, IC_WHITE },
	},
	sun = {
		{ 7, 1, 2, 2, IC_ORANGE },
		{ 7, 13, 2, 2, IC_ORANGE },
		{ 1, 7, 2, 2, IC_ORANGE },
		{ 13, 7, 2, 2, IC_ORANGE },
		{ 3, 3, 2, 2, IC_GOLD },
		{ 11, 3, 2, 2, IC_GOLD },
		{ 3, 11, 2, 2, IC_GOLD },
		{ 11, 11, 2, 2, IC_GOLD },
		{ 4, 4, 8, 8, IC_OUT },
		{ 5, 5, 6, 6, IC_GOLD },
		{ 6, 6, 4, 4, IC_GOLD_HI },
	},
	rain = {
		{ 4, 2, 7, 3, IC_OUT },
		{ 2, 4, 12, 6, IC_OUT },
		{ 5, 3, 5, 2, IC_WHITE },
		{ 3, 5, 10, 4, IC_SKY },
		{ 4, 5, 8, 2, IC_WHITE },
		{ 4, 11, 2, 3, C.WaterBase },
		{ 8, 12, 2, 3, C.WaterBase },
		{ 11, 11, 2, 3, C.WaterBase },
	},
	sparkle = {
		{ 7, 1, 2, 14, IC_ORANGE },
		{ 1, 7, 14, 2, IC_ORANGE },
		{ 5, 5, 6, 6, IC_ORANGE },
		{ 7, 3, 2, 10, IC_GOLD_HI },
		{ 3, 7, 10, 2, IC_GOLD_HI },
		{ 6, 6, 4, 4, IC_GOLD_HI },
		{ 7, 7, 2, 2, IC_WHITE },
	},
	globe = {
		{ 4, 2, 8, 12, IC_OUT },
		{ 2, 4, 12, 8, IC_OUT },
		{ 4, 3, 8, 10, C.WaterShallow },
		{ 3, 4, 10, 8, C.WaterShallow },
		{ 5, 4, 3, 4, C.LeafBright },
		{ 9, 7, 3, 4, C.LeafBright },
		{ 7, 3, 1, 10, C.WaterDeep },
		{ 3, 8, 10, 1, C.WaterDeep },
	},
}

function SpriteFactory.createPixelIcon(iconName: PixelIconName, sizePx: number?, baseZ: number?): GuiObject
	local px = sizePx or 16
	local z0 = baseZ or 1
	local container = Instance.new("Frame")
	container.Name = "Icon_" .. iconName
	container.Size = UDim2.fromOffset(px, px)
	container.BackgroundTransparency = 1
	container.BorderSizePixel = 0
	container.ZIndex = z0

	local rects = ICON_SHAPES[iconName] or ICON_SHAPES.coin
	for idx, r in ipairs(rects) do
		local x = r[1] :: number
		local y = r[2] :: number
		local w = r[3] :: number
		local h = r[4] :: number
		local col = r[5] :: Color3

		local f = Instance.new("Frame")
		f.Name = "P" .. tostring(idx)
		f.BorderSizePixel = 0
		f.BackgroundColor3 = col
		f.Position = UDim2.fromScale(x / 16, y / 16)
		f.Size = UDim2.fromScale(w / 16, h / 16)
		f.ZIndex = z0 + idx
		f.Parent = container
	end

	return container
end

function SpriteFactory.setPixelIconZIndex(icon: GuiObject, baseZ: number)
	icon.ZIndex = baseZ
	local i = 1
	for _, child in ipairs(icon:GetChildren()) do
		if child:IsA("GuiObject") then
			child.ZIndex = baseZ + i
			i += 1
		end
	end
end

function SpriteFactory.createSparkleSprite(): GuiObject
	local obj = SpriteFactory.createPixelIcon("sparkle", 16, 1)
	obj.Name = "CropSparkle"
	obj.AnchorPoint = Vector2.new(0.5, 0.5)
	return obj
end

return SpriteFactory
