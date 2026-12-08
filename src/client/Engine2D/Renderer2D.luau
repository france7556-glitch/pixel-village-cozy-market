--!strict
--[[
	Renderer2D.luau
	Core Pure ScreenGui 2D Renderer for Pixel Village: Cozy Market [2D]:
	- 20 Pre-baked Static Terrain Chunks (5x4) with per-frame Viewport Culling (~4-6 visible chunks)
	- Starter Turnip Crops (3 per plot) with gentle bobbing & Y-sorting
	- Plot Owner Signs featuring cached Roblox Avatar HeadShot Portraits (GetUserThumbnailAsync)
	- Paper-Doll 16x24 Multiplayer Entity Rendering with 70ms Snapshot Interpolation & Y-Sorting
	- Hover / Smart-Tap Tile Highlight & World Context Prompt Bubble
]]

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local EngineConfig = require(Shared.Config.EngineConfig)
local GridMath = require(Shared.Util.GridMath)
local Palette8Bit = require(Shared.Config.Palette8Bit)
local OverworldSpring = require(Shared.Maps.OverworldSpring)
local Localization = require(Shared.Data.Localization)
local ItemRegistry = require(Shared.Data.ItemRegistry)

local SpriteFactory = require(script.Parent.SpriteFactory)
local Camera2D = require(script.Parent.Camera2D)

local C = Palette8Bit.Colors

local Renderer2D = {}
Renderer2D.__index = Renderer2D

export type RosterPlayerInfo = {
	userId: number,
	displayName: string,
	netKey: number,
	plotId: number?,
	skinColor: Color3,
	hairColor: Color3,
	shirtColor: Color3,
	pantsColor: Color3,
	roofTint: Color3,
}

type SnapshotSample = {
	time: number,
	x: number,
	y: number,
	dir: number,
	animState: number,
}

type RemoteEntity = {
	netKey: number,
	userId: number,
	displayName: string,
	rig: SpriteFactory.CharacterRig,
	samples: { SnapshotSample },
	curX: number,
	curY: number,
	dir: number,
	animState: number,
}

type ChunkEntry = {
	cx: number,
	cy: number,
	minX: number,
	minY: number,
	tilesW: number,
	tilesH: number,
	gui: GuiObject,
}

export type FarmTileRecord = {
	tilled: boolean,
	cropId: number?,
	plantedAt: number?,
	wateredUntil: number?,
	neighborWatered: boolean?,
	isRegrow: boolean?,
	mutationId: number?,
}

type DynamicFarmVisual = {
	tx: number,
	ty: number,
	data: FarmTileRecord,
	soilFrame: Frame,
	cropHolder: Frame,
	cropImg: ImageLabel?,
	cropLeaf: Frame,
	cropBulb: Frame,
	cropAccent: Frame,
	sparkle: GuiObject,
	phaseOffset: number,
}

type StarterCropEntry = {
	tx: number,
	ty: number,
	gui: GuiObject,
	sparkle: GuiObject,
	phaseOffset: number,
}

type PlotSignEntry = {
	plotId: number,
	tx: number,
	ty: number,
	card: Frame,
	avatarImg: ImageLabel,
	titleLabel: TextLabel,
	ownerUserId: number?,
	ownerName: string?,
}

export type Renderer2D = typeof(setmetatable({} :: {
	screenGui: ScreenGui,
	worldLayer: Frame,
	chunks: { ChunkEntry },
	starterCrops: { StarterCropEntry },
	farmVisualsByPlot: { [number]: { DynamicFarmVisual } },
	farmDataByWorldKey: { [number]: { plotId: number, data: FarmTileRecord } },
	syncedPlots: { [number]: boolean },
	isRaining: boolean,
	plotSigns: { [number]: PlotSignEntry },
	localRig: SpriteFactory.CharacterRig,
	localNetKey: number?,
	remoteEntities: { [number]: RemoteEntity },
	rosterByNetKey: { [number]: RosterPlayerInfo },
	headshotCache: { [number]: string },
	highlightFrame: Frame,
	promptBubble: Frame,
	promptLabel: TextLabel,
	language: Localization.LanguageCode,
	activeVisibleCount: number,
}, Renderer2D))

function Renderer2D.new(playerGui: PlayerGui, localPlayer: Player): Renderer2D
	-- Clean existing instance if respawning/reloading in Studio
	local existing = playerGui:FindFirstChild("PixelVillage2D")
	if existing then
		existing:Destroy()
	end

	local screenGui = Instance.new("ScreenGui")
	screenGui.Name = "PixelVillage2D"
	screenGui.IgnoreGuiInset = true
	screenGui.ResetOnSpawn = false
	screenGui.ZIndexBehavior = Enum.ZIndexBehavior.Global
	screenGui.Parent = playerGui

	-- Warm backdrop behind chunks (prevents any white flash while camera initializes)
	local backdrop = Instance.new("Frame")
	backdrop.Name = "OceanBackdrop"
	backdrop.Size = UDim2.fromScale(1, 1)
	backdrop.BorderSizePixel = 0
	backdrop.BackgroundColor3 = C.WaterDeep
	backdrop.ZIndex = EngineConfig.ZLayers.Ground - 10
	backdrop.Parent = screenGui

	local worldLayer = Instance.new("Frame")
	worldLayer.Name = "WorldLayer"
	worldLayer.Size = UDim2.fromScale(1, 1)
	worldLayer.BackgroundTransparency = 1
	worldLayer.ClipsDescendants = true
	worldLayer.ZIndex = EngineConfig.ZLayers.Ground
	worldLayer.Parent = screenGui

	-- 1. Pre-bake the 20 Static Terrain Chunks (5x4)
	local chunks: { ChunkEntry } = {}
	for cy = 1, OverworldSpring.ChunksY do
		for cx = 1, OverworldSpring.ChunksX do
			local minX, minY, maxX, maxY = OverworldSpring.GetChunkBounds(cx, cy)
			local chunkGui = SpriteFactory.createTerrainChunk(cx, cy)
			chunkGui.Visible = false
			chunkGui.Parent = worldLayer
			table.insert(chunks, {
				cx = cx,
				cy = cy,
				minX = minX,
				minY = minY,
				tilesW = maxX - minX + 1,
				tilesH = maxY - minY + 1,
				gui = chunkGui,
			})
		end
	end

	-- 2. Place Starter Turnip sprites + Kairosoft golden pixel sparkles on every Plot's 3 starterCropTiles
	local starterCrops: { StarterCropEntry } = {}
	local cropIdx = 0
	for _, plot in ipairs(OverworldSpring.Plots) do
		for _, ct in ipairs(plot.starterCropTiles) do
			cropIdx += 1
			local turnip = SpriteFactory.createTurnipSprite()
			turnip.AnchorPoint = Vector2.new(0.5, 0.82)
			turnip.Visible = false
			turnip.Parent = worldLayer

			local sparkle = SpriteFactory.createSparkleSprite()
			sparkle.Visible = false
			sparkle.Parent = worldLayer

			table.insert(starterCrops, {
				tx = ct.x,
				ty = ct.y,
				gui = turnip,
				sparkle = sparkle,
				phaseOffset = cropIdx * 0.9,
			})
		end
	end

	-- 3. Create Kairosoft Sharp-Pixel Plot Owner Signs (with Roblox Avatar HeadShot Portrait!)
	local plotSigns: { [number]: PlotSignEntry } = {}
	for plotId, plot in pairs(OverworldSpring.Plots) do
		local card = Instance.new("Frame")
		card.Name = "PlotSign_" .. tostring(plotId)
		card.AnchorPoint = Vector2.new(0.5, 1)
		card.Size = UDim2.fromOffset(122, 26)
		card.BackgroundColor3 = Color3.fromHex("#F5E7CC")
		card.BorderSizePixel = 0
		card.Visible = false
		card.ZIndex = EngineConfig.ZLayers.WorldPrompts - 50
		card.Parent = worldLayer

		local stroke = Instance.new("UIStroke")
		stroke.Color = Color3.fromHex("#3A200C")
		stroke.Thickness = 2
		stroke.LineJoinMode = Enum.LineJoinMode.Miter
		stroke.Parent = card

		local topHi = Instance.new("Frame")
		topHi.Size = UDim2.new(1, 0, 0, 2)
		topHi.BackgroundColor3 = Color3.fromHex("#FFF8E8")
		topHi.BorderSizePixel = 0
		topHi.ZIndex = EngineConfig.ZLayers.WorldPrompts - 48
		topHi.Parent = card

		local avatarImg = Instance.new("ImageLabel")
		avatarImg.Name = "AvatarHead"
		avatarImg.Position = UDim2.fromOffset(3, 3)
		avatarImg.Size = UDim2.fromOffset(20, 20)
		avatarImg.BackgroundColor3 = C.UiParchmentDark
		avatarImg.BorderSizePixel = 1
		avatarImg.BorderColor3 = Color3.fromHex("#3A200C")
		avatarImg.Visible = false
		avatarImg.ZIndex = EngineConfig.ZLayers.WorldPrompts - 45
		avatarImg.Parent = card

		local titleLabel = Instance.new("TextLabel")
		titleLabel.Name = "OwnerText"
		titleLabel.Position = UDim2.fromOffset(6, 2)
		titleLabel.Size = UDim2.new(1, -12, 1, -4)
		titleLabel.BackgroundTransparency = 1
		titleLabel.Font = Enum.Font.GothamBold
		titleLabel.TextSize = 10
		titleLabel.TextColor3 = Color3.fromHex("#3A200C")
		titleLabel.TextTruncate = Enum.TextTruncate.AtEnd
		titleLabel.TextXAlignment = Enum.TextXAlignment.Center
		titleLabel.ZIndex = EngineConfig.ZLayers.WorldPrompts - 45
		titleLabel.Parent = card

		plotSigns[plotId] = {
			plotId = plotId,
			tx = plot.signTile.x,
			ty = plot.signTile.y,
			card = card,
			avatarImg = avatarImg,
			titleLabel = titleLabel,
			ownerUserId = nil,
			ownerName = nil,
		}
	end

	-- 4. Local Player Paper-Doll Rig
	local defaultApp: SpriteFactory.CharacterAppearance = {
		skinColor = Palette8Bit.CharacterSwatches.SkinTones[1],
		hairColor = Palette8Bit.CharacterSwatches.HairColors[1],
		shirtColor = Palette8Bit.CharacterSwatches.OutfitColors[1],
		pantsColor = Palette8Bit.CharacterSwatches.OutfitColors[2],
	}
	local localRig = SpriteFactory.createCharacterRig(localPlayer.DisplayName, defaultApp)
	localRig.root.Parent = worldLayer

	-- 5. Crisp Pixel Tile Highlight Frame (Hover / Smart Tap Magnetism)
	local highlightFrame = Instance.new("Frame")
	highlightFrame.Name = "TileHighlight"
	highlightFrame.BackgroundColor3 = C.UiHighlightTile
	highlightFrame.BackgroundTransparency = 0.78
	highlightFrame.BorderSizePixel = 0
	highlightFrame.Visible = false
	highlightFrame.ZIndex = EngineConfig.ZLayers.SoilAndPaths + 50
	highlightFrame.Parent = worldLayer

	local hlStroke = Instance.new("UIStroke")
	hlStroke.Color = C.UiHighlightTile
	hlStroke.Thickness = 2
	hlStroke.Parent = highlightFrame

	-- 6. Floating Kairosoft White-and-Blue Pixel Speech Bubble Prompt ("La la la!" style)
	local promptBubble = Instance.new("Frame")
	promptBubble.Name = "WorldPromptBubble"
	promptBubble.AnchorPoint = Vector2.new(0.5, 1)
	promptBubble.AutomaticSize = Enum.AutomaticSize.X
	promptBubble.Size = UDim2.fromOffset(0, 26)
	promptBubble.BackgroundColor3 = Color3.fromHex("#FFFFFF")
	promptBubble.BorderSizePixel = 0
	promptBubble.Visible = false
	promptBubble.ZIndex = EngineConfig.ZLayers.WorldPrompts
	promptBubble.Parent = worldLayer

	local pbCorner = Instance.new("UICorner")
	pbCorner.CornerRadius = UDim.new(0, 5)
	pbCorner.Parent = promptBubble
	local pbStroke = Instance.new("UIStroke")
	pbStroke.Color = Color3.fromHex("#5F84AE")
	pbStroke.Thickness = 2
	pbStroke.Parent = promptBubble
	local pbPad = Instance.new("UIPadding")
	pbPad.PaddingLeft = UDim.new(0, 10)
	pbPad.PaddingRight = UDim.new(0, 10)
	pbPad.Parent = promptBubble

	local pbTailOuter = Instance.new("Frame")
	pbTailOuter.Name = "TailOuter"
	pbTailOuter.AnchorPoint = Vector2.new(0.5, 0)
	pbTailOuter.Position = UDim2.new(0.5, 0, 1, -1)
	pbTailOuter.Size = UDim2.fromOffset(8, 5)
	pbTailOuter.BackgroundColor3 = Color3.fromHex("#5F84AE")
	pbTailOuter.BorderSizePixel = 0
	pbTailOuter.ZIndex = EngineConfig.ZLayers.WorldPrompts - 1
	pbTailOuter.Parent = promptBubble

	local pbTailInner = Instance.new("Frame")
	pbTailInner.Name = "TailInner"
	pbTailInner.AnchorPoint = Vector2.new(0.5, 0)
	pbTailInner.Position = UDim2.new(0.5, 0, 1, -2)
	pbTailInner.Size = UDim2.fromOffset(4, 4)
	pbTailInner.BackgroundColor3 = Color3.fromHex("#FFFFFF")
	pbTailInner.BorderSizePixel = 0
	pbTailInner.ZIndex = EngineConfig.ZLayers.WorldPrompts + 1
	pbTailInner.Parent = promptBubble

	local promptLabel = Instance.new("TextLabel")
	promptLabel.Name = "PromptText"
	promptLabel.AutomaticSize = Enum.AutomaticSize.X
	promptLabel.Size = UDim2.fromOffset(0, 26)
	promptLabel.BackgroundTransparency = 1
	promptLabel.Font = Enum.Font.GothamBold
	promptLabel.TextSize = 12
	promptLabel.TextColor3 = Color3.fromHex("#254F8A")
	promptLabel.ZIndex = EngineConfig.ZLayers.WorldPrompts + 2
	promptLabel.Parent = promptBubble

	local self = setmetatable({
		screenGui = screenGui,
		worldLayer = worldLayer,
		chunks = chunks,
		starterCrops = starterCrops,
		farmVisualsByPlot = {} :: { [number]: { DynamicFarmVisual } },
		farmDataByWorldKey = {} :: { [number]: { plotId: number, data: FarmTileRecord } },
		syncedPlots = {} :: { [number]: boolean },
		isRaining = false,
		plotSigns = plotSigns,
		localRig = localRig,
		localNetKey = nil,
		remoteEntities = {},
		rosterByNetKey = {},
		headshotCache = {},
		highlightFrame = highlightFrame,
		promptBubble = promptBubble,
		promptLabel = promptLabel,
		language = Localization.DefaultLanguage,
		activeVisibleCount = 0,
	}, Renderer2D)

	self:_refreshPlotSignTexts()
	return self
end

function Renderer2D:getScreenGui(): ScreenGui
	return self.screenGui
end

function Renderer2D:setLanguage(lang: Localization.LanguageCode)
	self.language = lang
	self:_refreshPlotSignTexts()
end

function Renderer2D:_loadHeadshotAsync(userId: number, callback: (string) -> ())
	if userId <= 0 then
		return
	end
	local cached = self.headshotCache[userId]
	if cached then
		callback(cached)
		return
	end
	task.spawn(function()
		local ok, contentUrl = pcall(function()
			local url, _isReady = Players:GetUserThumbnailAsync(
				userId,
				Enum.ThumbnailType.HeadShot,
				Enum.ThumbnailSize.Size100x100
			)
			return url
		end)
		if ok and typeof(contentUrl) == "string" and #contentUrl > 0 then
			self.headshotCache[userId] = contentUrl
			callback(contentUrl)
		end
	end)
end

function Renderer2D:_refreshPlotSignTexts()
	for _, sign in pairs(self.plotSigns) do
		if sign.ownerName then
			sign.titleLabel.Text = Localization.t(self.language, "plot.owner_sign", { name = sign.ownerName })
			sign.titleLabel.Position = UDim2.fromOffset(28, 2)
			sign.titleLabel.Size = UDim2.new(1, -32, 1, -4)
			sign.titleLabel.TextXAlignment = Enum.TextXAlignment.Left
		else
			sign.titleLabel.Text = Localization.t(self.language, "plot.for_sale")
			sign.titleLabel.Position = UDim2.fromOffset(6, 2)
			sign.titleLabel.Size = UDim2.new(1, -12, 1, -4)
			sign.titleLabel.TextXAlignment = Enum.TextXAlignment.Center
		end
	end
end

function Renderer2D:applyPlotSync(localUserId: number, payload: { players: { RosterPlayerInfo } })
	local playersList = payload.players or {}
	local newRoster: { [number]: RosterPlayerInfo } = {}
	local plotsMap: { [number]: number } = {}
	local aliveKeys: { [number]: boolean } = {}

	for _, info in ipairs(playersList) do
		local netKey = info.netKey
		newRoster[netKey] = info
		aliveKeys[netKey] = true
		if info.plotId then
			plotsMap[info.plotId] = netKey
		end

		local app: SpriteFactory.CharacterAppearance = {
			skinColor = info.skinColor,
			hairColor = info.hairColor,
			shirtColor = info.shirtColor,
			pantsColor = info.pantsColor,
		}

		if info.userId == localUserId then
			self.localNetKey = netKey
			self.localRig:setAppearance(app)
		else
			local ent = self.remoteEntities[netKey]
			if not ent then
				local rig = SpriteFactory.createCharacterRig(info.displayName, app)
				rig.root.Visible = false
				rig.root.Parent = self.worldLayer
				self.remoteEntities[netKey] = {
					netKey = netKey,
					userId = info.userId,
					displayName = info.displayName,
					rig = rig,
					samples = {},
					curX = 38,
					curY = 32,
					dir = EngineConfig.Directions.Down,
					animState = EngineConfig.AnimStates.Idle,
				}
			else
				ent.rig:setAppearance(app)
				ent.rig.nameLabel.Text = info.displayName
			end
		end
	end
	self.rosterByNetKey = newRoster

	-- Remove stale remote entities
	for netKey, ent in pairs(self.remoteEntities) do
		if not aliveKeys[netKey] then
			ent.rig:destroy()
			self.remoteEntities[netKey] = nil
		end
	end

	-- Update Plot Owner Signs + HeadShot Portraits
	for plotId, sign in pairs(self.plotSigns) do
		local ownerNetKey = plotsMap[plotId]
		local ownerInfo = if ownerNetKey then self.rosterByNetKey[ownerNetKey] else nil
		if ownerInfo then
			sign.ownerUserId = ownerInfo.userId
			sign.ownerName = ownerInfo.displayName
			sign.avatarImg.Visible = true
			local targetUid = ownerInfo.userId
			self:_loadHeadshotAsync(targetUid, function(url: string)
				if sign.ownerUserId == targetUid then
					sign.avatarImg.Image = url
				end
			end)
		else
			sign.ownerUserId = nil
			sign.ownerName = nil
			sign.avatarImg.Visible = false
			sign.avatarImg.Image = ""
		end
	end
	self:_refreshPlotSignTexts()
end

function Renderer2D:setRaining(raining: boolean)
	self.isRaining = raining
end

function Renderer2D:getFarmTileAt(tx: number, ty: number): (number?, FarmTileRecord?)
	local entry = self.farmDataByWorldKey[ty * 256 + tx]
	if entry then
		return entry.plotId, entry.data
	end
	return nil, nil
end

local function buildDynamicFarmVisual(parent: Instance, tx: number, ty: number, data: FarmTileRecord): DynamicFarmVisual
	-- Furrowed tilled soil overlay (darkens when watered!)
	local soilFrame = Instance.new("Frame")
	soilFrame.Name = "FarmSoil_" .. tostring(tx) .. "_" .. tostring(ty)
	soilFrame.BorderSizePixel = 0
	soilFrame.BackgroundColor3 = C.SoilTilled
	soilFrame.Visible = false
	soilFrame.ZIndex = EngineConfig.ZLayers.Ground + 5
	soilFrame.Parent = parent

	local soilStroke = Instance.new("UIStroke")
	soilStroke.Color = C.OutlineDark
	soilStroke.Thickness = 1
	soilStroke.LineJoinMode = Enum.LineJoinMode.Miter
	soilStroke.Parent = soilFrame

	-- Subtle furrow rows inside soil
	for i = 1, 3 do
		local row = Instance.new("Frame")
		row.BorderSizePixel = 0
		row.BackgroundColor3 = C.SoilWatered
		row.BackgroundTransparency = 0.45
		row.Position = UDim2.fromScale(0.1, 0.14 + (i - 1) * 0.28)
		row.Size = UDim2.fromScale(0.8, 0.12)
		row.ZIndex = EngineConfig.ZLayers.Ground + 6
		row.Parent = soilFrame
	end

	-- Crop holder (supports uploaded Turnip PNG + crisp pixel-grid Stardew crops for all 10 species!)
	local cropHolder = Instance.new("Frame")
	cropHolder.Name = "FarmCrop_" .. tostring(tx) .. "_" .. tostring(ty)
	cropHolder.AnchorPoint = Vector2.new(0.5, 0.82)
	cropHolder.BackgroundTransparency = 1
	cropHolder.Visible = false
	cropHolder.Parent = parent

	local cropImg: ImageLabel? = nil
	if data.cropId == 201 and SpriteFactory.AssetOverrides.TurnipAsset then
		local img = Instance.new("ImageLabel")
		img.Name = "TurnipImg"
		img.Size = UDim2.fromScale(1, 1)
		img.BackgroundTransparency = 1
		img.Image = SpriteFactory.AssetOverrides.TurnipAsset
		img.ResampleMode = Enum.ResamplerMode.Pixelated
		img.Visible = false
		img.Parent = cropHolder
		cropImg = img
	end

	local cropLeaf = Instance.new("Frame")
	cropLeaf.Name = "Leaf"
	cropLeaf.BorderSizePixel = 1
	cropLeaf.BorderColor3 = C.OutlineDark
	cropLeaf.Position = UDim2.fromScale(0.28, 0.10)
	cropLeaf.Size = UDim2.fromScale(0.44, 0.30)
	cropLeaf.BackgroundColor3 = C.LeafBright
	cropLeaf.Parent = cropHolder

	local cropBulb = Instance.new("Frame")
	cropBulb.Name = "Bulb"
	cropBulb.BorderSizePixel = 1
	cropBulb.BorderColor3 = C.OutlineDark
	cropBulb.Position = UDim2.fromScale(0.20, 0.36)
	cropBulb.Size = UDim2.fromScale(0.60, 0.52)
	cropBulb.BackgroundColor3 = C.WallCream
	cropBulb.Parent = cropHolder

	local cropAccent = Instance.new("Frame")
	cropAccent.Name = "Accent"
	cropAccent.BorderSizePixel = 0
	cropAccent.Position = UDim2.fromScale(0.28, 0.42)
	cropAccent.Size = UDim2.fromScale(0.26, 0.18)
	cropAccent.BackgroundColor3 = C.FlowerWhite
	cropAccent.Parent = cropHolder

	local sparkle = SpriteFactory.createSparkleSprite()
	sparkle.Visible = false
	sparkle.Parent = parent

	return {
		tx = tx,
		ty = ty,
		data = data,
		soilFrame = soilFrame,
		cropHolder = cropHolder,
		cropImg = cropImg,
		cropLeaf = cropLeaf,
		cropBulb = cropBulb,
		cropAccent = cropAccent,
		sparkle = sparkle,
		phaseOffset = ((tx * 17 + ty * 31) % 23) * 0.4,
	}
end

function Renderer2D:applyFarmPlotSync(plotId: number, tilesMap: { [string]: FarmTileRecord })
	local plot = OverworldSpring.GetPlotById(plotId)
	if not plot then
		return
	end

	-- Clear previous visuals & lookup keys for this plot
	local oldList = self.farmVisualsByPlot[plotId]
	if oldList then
		for _, v in ipairs(oldList) do
			self.farmDataByWorldKey[v.ty * 256 + v.tx] = nil
			v.soilFrame:Destroy()
			v.cropHolder:Destroy()
			v.sparkle:Destroy()
		end
	end

	-- Hide legacy static starter crops for this plot once live FarmPlotSync owns it
	self.syncedPlots[plotId] = true
	for _, sc in ipairs(self.starterCrops) do
		local scPlot = OverworldSpring.GetPlotAtTile(sc.tx, sc.ty)
		if scPlot and scPlot.id == plotId then
			sc.gui.Visible = false
			sc.sparkle.Visible = false
		end
	end

	local newList: { DynamicFarmVisual } = {}
	for keyStr, tileData in pairs(tilesMap) do
		local keyNum = tonumber(keyStr)
		if keyNum and tileData.tilled then
			local ly = math.floor(keyNum / 16)
			local lx = keyNum - ly * 16
			local tx = plot.originX + lx
			local ty = plot.originY + ly
			local vis = buildDynamicFarmVisual(self.worldLayer, tx, ty, tileData)
			table.insert(newList, vis)
			self.farmDataByWorldKey[ty * 256 + tx] = { plotId = plotId, data = tileData }
		end
	end
	self.farmVisualsByPlot[plotId] = newList
end

function Renderer2D:pushRemoteSnapshot(entities: { { netKey: number, x: number, y: number, dir: number, animState: number } }, nowClock: number)
	for _, snap in ipairs(entities) do
		if snap.netKey ~= self.localNetKey then
			local ent = self.remoteEntities[snap.netKey]
			if ent then
				table.insert(ent.samples, {
					time = nowClock,
					x = snap.x,
					y = snap.y,
					dir = snap.dir,
					animState = snap.animState,
				})
				-- Keep last 8 samples max
				while #ent.samples > 8 do
					table.remove(ent.samples, 1)
				end
			end
		end
	end
end

function Renderer2D:setHighlightTile(tx: number?, ty: number?, camState: Camera2D.CameraState)
	if not tx or not ty then
		self.highlightFrame.Visible = false
		return
	end
	local ppt = camState.pixelsPerTile
	local topLeft = GridMath.worldToScreen(Vector2.new(tx - 1, ty - 1), camState.viewportSize, camState.pos, ppt)
	self.highlightFrame.Visible = true
	self.highlightFrame.Position = UDim2.fromOffset(math.floor(topLeft.X + 0.5), math.floor(topLeft.Y + 0.5))
	self.highlightFrame.Size = UDim2.fromOffset(math.ceil(ppt), math.ceil(ppt))
end

function Renderer2D:setWorldPrompt(text: string?, worldX: number?, worldY: number?, camState: Camera2D.CameraState, hidden: boolean)
	if hidden or not text or not worldX or not worldY then
		self.promptBubble.Visible = false
		return
	end
	local screenPos = GridMath.worldToScreen(Vector2.new(worldX, worldY - 0.85), camState.viewportSize, camState.pos, camState.pixelsPerTile)
	self.promptBubble.Visible = true
	self.promptLabel.Text = text
	self.promptBubble.Position = UDim2.fromOffset(math.floor(screenPos.X + 0.5), math.floor(screenPos.Y + 0.5))
end

function Renderer2D:render(
	camState: Camera2D.CameraState,
	localX: number,
	localY: number,
	localDir: number,
	localAnimState: number,
	clockNow: number,
	photoMode: boolean
)
	local ppt = camState.pixelsPerTile
	local viewW = camState.viewportSize.X
	local viewH = camState.viewportSize.Y
	local camPos = camState.pos
	local minTx = camState.visibleMinTx
	local maxTx = camState.visibleMaxTx
	local minTy = camState.visibleMinTy
	local maxTy = camState.visibleMaxTy

	local visibleCount = 0

	-- 1. Render Viewport-Culled Pre-Baked Terrain Chunks (4-6 visible at any time!)
	for _, chunk in ipairs(self.chunks) do
		local chunkMaxX = chunk.minX + chunk.tilesW - 1
		local chunkMaxY = chunk.minY + chunk.tilesH - 1
		local inView = (chunkMaxX >= minTx and chunk.minX <= maxTx and chunkMaxY >= minTy and chunk.minY <= maxTy)

		if inView then
			local x0 = math.floor(viewW * 0.5 + ((chunk.minX - 1) - camPos.X) * ppt + 0.5)
			local y0 = math.floor(viewH * 0.5 + ((chunk.minY - 1) - camPos.Y) * ppt + 0.5)
			local x1 = math.floor(viewW * 0.5 + (chunkMaxX - camPos.X) * ppt + 0.5)
			local y1 = math.floor(viewH * 0.5 + (chunkMaxY - camPos.Y) * ppt + 0.5)

			chunk.gui.Visible = true
			chunk.gui.Position = UDim2.fromOffset(x0, y0)
			chunk.gui.Size = UDim2.fromOffset(math.max(1, x1 - x0), math.max(1, y1 - y0))
			visibleCount += 1
		else
			if chunk.gui.Visible then
				chunk.gui.Visible = false
			end
		end
	end

	-- 2. Render Culled Static Starter Turnips ONLY for unsynced plots (fallback before FarmPlotSync)
	local cropSizePx = math.max(8, math.floor(ppt * 0.92 + 0.5))
	for _, crop in ipairs(self.starterCrops) do
		local cropPlot = OverworldSpring.GetPlotAtTile(crop.tx, crop.ty)
		if cropPlot and self.syncedPlots[cropPlot.id] then
			if crop.gui.Visible then
				crop.gui.Visible = false
			end
			if crop.sparkle.Visible then
				crop.sparkle.Visible = false
			end
			continue
		end
		if crop.tx >= minTx and crop.tx <= maxTx and crop.ty >= minTy and crop.ty <= maxTy then
			local wx = crop.tx - 0.5
			local wy = crop.ty - 0.35
			local bobPx = math.sin(clockNow * 3.0 + crop.phaseOffset) * (camState.pixelScale * 0.7)
			local sx = viewW * 0.5 + (wx - camPos.X) * ppt
			local sy = viewH * 0.5 + (wy - camPos.Y) * ppt + bobPx
			crop.gui.Visible = true
			crop.gui.Position = UDim2.fromOffset(math.floor(sx + 0.5), math.floor(sy + 0.5))
			crop.gui.Size = UDim2.fromOffset(cropSizePx, cropSizePx)
			local cropZ = GridMath.computeYOrderZIndex(wy)
			crop.gui.ZIndex = cropZ
			if crop.gui:IsA("Frame") then
				for _, child in ipairs(crop.gui:GetChildren()) do
					if child:IsA("GuiObject") then
						child.ZIndex = cropZ + 1
					end
				end
			end

			-- Twinkling 4-point golden Kairosoft sparkle hovering top-right of ready crop
			local twinkle = math.sin(clockNow * 4.2 + crop.phaseOffset * 1.7)
			if twinkle > -0.15 then
				local spScale = 0.42 + 0.24 * math.clamp((twinkle + 0.15) / 1.15, 0, 1)
				local spPx = math.max(8, math.floor(ppt * spScale + 0.5))
				crop.sparkle.Visible = true
				crop.sparkle.Position = UDim2.fromOffset(
					math.floor(sx + ppt * 0.28 + 0.5),
					math.floor(sy - ppt * 0.46 - math.abs(twinkle) * 3 + 0.5)
				)
				crop.sparkle.Size = UDim2.fromOffset(spPx, spPx)
				SpriteFactory.setPixelIconZIndex(crop.sparkle, cropZ + 8)
				visibleCount += 1
			elseif crop.sparkle.Visible then
				crop.sparkle.Visible = false
			end

			visibleCount += 1
		else
			if crop.gui.Visible then
				crop.gui.Visible = false
			end
			if crop.sparkle.Visible then
				crop.sparkle.Visible = false
			end
		end
	end

	-- 2B. Render Live Server-Synced Dynamic Plot-Local Farm Tiles (Zero-Tick Growth + Watered Soil + 10 Crops!)
	local serverNow = workspace:GetServerTimeNow()
	local soilPad = math.max(1, math.floor(ppt * 0.06))
	local soilPx = math.max(4, math.ceil(ppt) - soilPad * 2)
	for _, plotList in pairs(self.farmVisualsByPlot) do
		for _, v in ipairs(plotList) do
			if v.tx >= minTx and v.tx <= maxTx and v.ty >= minTy and v.ty <= maxTy then
				local sx0 = math.floor(viewW * 0.5 + ((v.tx - 1) - camPos.X) * ppt + 0.5)
				local sy0 = math.floor(viewH * 0.5 + ((v.ty - 1) - camPos.Y) * ppt + 0.5)
				local isWatered = self.isRaining or ((v.data.wateredUntil or 0) > serverNow)

				v.soilFrame.Visible = true
				v.soilFrame.Position = UDim2.fromOffset(sx0 + soilPad, sy0 + soilPad)
				v.soilFrame.Size = UDim2.fromOffset(soilPx, soilPx)
				v.soilFrame.BackgroundColor3 = if isWatered then C.SoilWatered else C.SoilTilled
				visibleCount += 1

				if v.data.cropId then
					local cropDef = ItemRegistry.CropsByCropId[v.data.cropId]
					local _progress, stage = ItemRegistry.computeGrowthProgress(
						v.data.cropId,
						v.data.plantedAt or serverNow,
						v.data.wateredUntil or 0,
						serverNow,
						self.isRaining,
						v.data.isRegrow
					)
					local wx = v.tx - 0.5
					local wy = v.ty - 0.34
					local bobPx = if stage >= 3
						then math.sin(clockNow * 3.2 + v.phaseOffset) * (camState.pixelScale * 0.7)
						else 0
					local cx = viewW * 0.5 + (wx - camPos.X) * ppt
					local cy = viewH * 0.5 + (wy - camPos.Y) * ppt + bobPx
					local cropZ = GridMath.computeYOrderZIndex(wy)

					local stageScale = if stage == 0 then 0.42 elseif stage == 1 then 0.58 elseif stage == 2 then 0.78 else 0.94
					local sz = math.max(8, math.floor(ppt * stageScale + 0.5))

					v.cropHolder.Visible = true
					v.cropHolder.Position = UDim2.fromOffset(math.floor(cx + 0.5), math.floor(cy + 0.5))
					v.cropHolder.Size = UDim2.fromOffset(sz, sz)
					v.cropHolder.ZIndex = cropZ

					if v.cropImg and stage >= 3 then
						v.cropImg.Visible = true
						v.cropImg.ZIndex = cropZ + 1
						v.cropLeaf.Visible = false
						v.cropBulb.Visible = false
						v.cropAccent.Visible = false
					else
						if v.cropImg then
							v.cropImg.Visible = false
						end
						if stage == 0 then
							-- Tiny planted seeds
							v.cropLeaf.Visible = false
							v.cropAccent.Visible = false
							v.cropBulb.Visible = true
							v.cropBulb.Position = UDim2.fromScale(0.30, 0.55)
							v.cropBulb.Size = UDim2.fromScale(0.40, 0.30)
							v.cropBulb.BackgroundColor3 = Color3.fromHex("#E6C282")
							v.cropBulb.ZIndex = cropZ + 1
						elseif stage == 1 then
							-- Cute green sprout
							v.cropLeaf.Visible = true
							v.cropBulb.Visible = false
							v.cropAccent.Visible = false
							v.cropLeaf.Position = UDim2.fromScale(0.28, 0.35)
							v.cropLeaf.Size = UDim2.fromScale(0.44, 0.42)
							v.cropLeaf.BackgroundColor3 = if cropDef then cropDef.colorLeaf else C.LeafBright
							v.cropLeaf.ZIndex = cropZ + 1
						else
							-- Growing (stage 2) or Mature Crop (stage 3)!
							v.cropLeaf.Visible = true
							v.cropBulb.Visible = true
							v.cropAccent.Visible = (stage >= 3)
							v.cropLeaf.Position = UDim2.fromScale(0.28, 0.10)
							v.cropLeaf.Size = UDim2.fromScale(0.44, 0.32)
							v.cropLeaf.BackgroundColor3 = if cropDef then cropDef.colorLeaf else C.LeafBright
							v.cropLeaf.ZIndex = cropZ + 2
							v.cropBulb.Position = UDim2.fromScale(0.20, 0.36)
							v.cropBulb.Size = UDim2.fromScale(0.60, 0.52)
							v.cropBulb.BackgroundColor3 = if cropDef then cropDef.colorMain else C.WallCream
							v.cropBulb.ZIndex = cropZ + 1
							v.cropAccent.BackgroundColor3 = if cropDef then cropDef.colorAccent else C.FlowerWhite
							v.cropAccent.ZIndex = cropZ + 2
						end
					end

					-- Twinkling golden harvest sparkle ✦ when mature!
					if stage >= 3 then
						local twinkle = math.sin(clockNow * 4.2 + v.phaseOffset * 1.7)
						if twinkle > -0.15 then
							local spScale = 0.42 + 0.24 * math.clamp((twinkle + 0.15) / 1.15, 0, 1)
							local spPx = math.max(8, math.floor(ppt * spScale + 0.5))
							v.sparkle.Visible = true
							v.sparkle.Position = UDim2.fromOffset(
								math.floor(cx + ppt * 0.28 + 0.5),
								math.floor(cy - ppt * 0.46 - math.abs(twinkle) * 3 + 0.5)
							)
							v.sparkle.Size = UDim2.fromOffset(spPx, spPx)
							SpriteFactory.setPixelIconZIndex(v.sparkle, cropZ + 8)
							visibleCount += 1
						elseif v.sparkle.Visible then
							v.sparkle.Visible = false
						end
					elseif v.sparkle.Visible then
						v.sparkle.Visible = false
					end

					visibleCount += 1
				else
					v.cropHolder.Visible = false
					v.sparkle.Visible = false
				end
			else
				if v.soilFrame.Visible then
					v.soilFrame.Visible = false
				end
				if v.cropHolder.Visible then
					v.cropHolder.Visible = false
				end
				if v.sparkle.Visible then
					v.sparkle.Visible = false
				end
			end
		end
	end

	-- 3. Render Culled Plot Owner Signs (hidden in Photo Mode for clean screenshots)
	for _, sign in pairs(self.plotSigns) do
		local inView = (not photoMode)
			and sign.tx >= minTx
			and sign.tx <= maxTx
			and sign.ty >= minTy
			and sign.ty <= maxTy
		if inView then
			local sx = viewW * 0.5 + (sign.tx - 0.5 - camPos.X) * ppt
			local sy = viewH * 0.5 + (sign.ty - 1.05 - camPos.Y) * ppt
			sign.card.Visible = true
			sign.card.Position = UDim2.fromOffset(math.floor(sx + 0.5), math.floor(sy + 0.5))
			visibleCount += 1
		elseif sign.card.Visible then
			sign.card.Visible = false
		end
	end

	-- 4. Render Local Player Paper-Doll (16x24 sprite = 1.0 x 1.5 tiles)
	local charW = math.max(12, math.floor(ppt * (EngineConfig.SpriteWidth / EngineConfig.TileSize) + 0.5))
	local charH = math.max(18, math.floor(ppt * (EngineConfig.SpriteHeight / EngineConfig.TileSize) + 0.5))

	local localScreenX = viewW * 0.5 + (localX - camPos.X) * ppt
	local localScreenY = viewH * 0.5 + (localY - camPos.Y) * ppt
	self.localRig.root.Visible = true
	self.localRig.root.Position = UDim2.fromOffset(math.floor(localScreenX + 0.5), math.floor(localScreenY + 0.5))
	self.localRig.root.Size = UDim2.fromOffset(charW, charH)
	self.localRig.nameLabel.Visible = not photoMode
	self.localRig:setPose(localDir, localAnimState, clockNow)
	SpriteFactory.setRigBaseZIndex(self.localRig, GridMath.computeYOrderZIndex(localY))
	visibleCount += 1

	-- 5. Render Remote Multiplayer Players (70ms Interpolation Buffer + Culling + Y-Sort)
	local renderTime = clockNow - EngineConfig.InterpolationDelaySec
	for _, ent in pairs(self.remoteEntities) do
		local samples = ent.samples
		local n = #samples
		if n >= 1 then
			if n == 1 or renderTime <= samples[1].time then
				local s = samples[1]
				ent.curX, ent.curY, ent.dir, ent.animState = s.x, s.y, s.dir, s.animState
			elseif renderTime >= samples[n].time then
				local s = samples[n]
				ent.curX, ent.curY, ent.dir, ent.animState = s.x, s.y, s.dir, s.animState
			else
				for i = 1, n - 1 do
					local a = samples[i]
					local b = samples[i + 1]
					if renderTime >= a.time and renderTime <= b.time then
						local span = math.max(b.time - a.time, 0.0001)
						local alpha = math.clamp((renderTime - a.time) / span, 0, 1)
						ent.curX = a.x + (b.x - a.x) * alpha
						ent.curY = a.y + (b.y - a.y) * alpha
						ent.dir = b.dir
						ent.animState = b.animState
						break
					end
				end
			end

			local inView = ent.curX >= (minTx - 1)
				and ent.curX <= maxTx
				and ent.curY >= (minTy - 1)
				and ent.curY <= maxTy

			if inView then
				local sx = viewW * 0.5 + (ent.curX - camPos.X) * ppt
				local sy = viewH * 0.5 + (ent.curY - camPos.Y) * ppt
				ent.rig.root.Visible = true
				ent.rig.root.Position = UDim2.fromOffset(math.floor(sx + 0.5), math.floor(sy + 0.5))
				ent.rig.root.Size = UDim2.fromOffset(charW, charH)
				ent.rig.nameLabel.Visible = not photoMode
				ent.rig:setPose(ent.dir, ent.animState, clockNow)
				SpriteFactory.setRigBaseZIndex(ent.rig, GridMath.computeYOrderZIndex(ent.curY))
				visibleCount += 1
			elseif ent.rig.root.Visible then
				ent.rig.root.Visible = false
			end
		end
	end

	self.activeVisibleCount = visibleCount
end

function Renderer2D:getActiveVisibleCount(): number
	return self.activeVisibleCount
end

function Renderer2D:destroy()
	self.screenGui:Destroy()
end

return Renderer2D
