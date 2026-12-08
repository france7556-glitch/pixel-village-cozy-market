--!strict
--[[
	OverworldSpring.luau
	Pixel Village: Cozy Market [2D] — Master Phase 0 / MVP Spring Overworld Map Data

	Dimensions: 80 x 64 Tiles (5 x 4 = 20 Chunks of 16x16 tiles)
	Coordinate System: 1-based tile coordinates (tx = 1..80, ty = 1..64)
	Flat 1D Index: idx = (ty - 1) * Width + tx

	Layout Summary:
	- North (y = 1..10): Broken Bridge (NW), Whispering Woods, Sealed Mine Cave (N), Seasonal Archway (NE)
	- North Plot Row (y = 13..26): 4 Plots (1-2 West Meadow, 5-6 East Orchard), 16x14 each, facing South onto Market Avenue
	- Center Band (y = 27..42): Market Avenues + Town Square (Fountain, 8 Market Stalls, 3 Outdoor Booths) + West Park + East River/Bridge/Watermill/Fishing Deck
	- South Plot Row (y = 43..56): 4 Plots (3-4 West Meadow, 7-8 East Orchard), 16x14 each, facing North onto South Market Avenue (all cottages visually face South)
	- South (y = 57..64): Sunset Beach & Ferry Pier Hook (S) + River Mouth (SE)

	Paired Neighbor Matching (Shared Garden Gates):
	- Pair 1: Plot 1 <-> Plot 2 (West Meadow North)
	- Pair 2: Plot 3 <-> Plot 4 (West Meadow South)
	- Pair 3: Plot 5 <-> Plot 6 (East Orchard North)
	- Pair 4: Plot 7 <-> Plot 8 (East Orchard South)
	Priority Order (inner Town-Square-adjacent plots first): { 2, 5, 4, 7, 1, 6, 3, 8 }
]]

local Palette8Bit = require(script.Parent.Parent.Config.Palette8Bit)
local C = Palette8Bit.Colors

export type TileCoord = {
	x: number,
	y: number,
}

export type RectBounds = {
	minX: number,
	minY: number,
	maxX: number,
	maxY: number,
}

export type TileMetadata = {
	id: number,
	name: string,
	walkable: boolean,
	interactable: boolean,
	baseColor: Color3,
	accentColor: Color3,
}

export type PlotDef = {
	id: number,
	pairId: number,
	wing: "WestMeadow" | "EastOrchard",
	wingZoneKey: string,
	facingRoad: "South" | "North",
	priority: number,
	originX: number,
	originY: number,
	width: number,
	height: number,
	bounds: RectBounds,
	starterBounds: RectBounds, -- Tier 1 (10x10)
	houseFootprint: RectBounds, -- Reserved 6x6 footprint (never overwritten on upgrade)
	houseVisualBounds: RectBounds, -- Lv.1 cottage 4x4 (always faces South)
	spawnTile: TileCoord, -- Front-of-house spawn tile (1-based world coords)
	stallTile: TileCoord, -- Starter Roadside Stall tile
	signTile: TileCoord, -- Owner name + Roblox Avatar HeadShot sign tile
	starterCropTiles: { TileCoord }, -- 3 ready starter soil/turnip tiles
	roadEntranceTiles: { TileCoord }, -- 2-tile wide walkable opening onto Market Avenue
	sharedGateTiles: { TileCoord }, -- 2-tile wide Shared Garden Gate to pair neighbor
	backyardHookTile: TileCoord, -- Update 2 Tier 3 Private Greenhouse/Backyard gate
}

export type LanternDef = {
	x: number,
	y: number,
	radiusTiles: number,
}

export type InteractableDef = {
	id: string,
	kind: "Shop" | "Board" | "Stall" | "Fishing" | "Hook" | "Landmark",
	tileX: number,
	tileY: number,
	radiusTiles: number,
	labelKey: string,
	promptKey: string,
}

export type ZoneDef = {
	id: string,
	labelKey: string,
	bounds: RectBounds,
}

local OverworldSpring = {}

-- Map Dimensions
OverworldSpring.Width = 80
OverworldSpring.Height = 64
OverworldSpring.ChunkSize = 16
OverworldSpring.ChunksX = 5 -- 80 / 16
OverworldSpring.ChunksY = 4 -- 64 / 16
OverworldSpring.TileCount = 80 * 64 -- 5120
OverworldSpring.MaxPlayers = 8

-- Immutable Numeric Tile IDs
OverworldSpring.TileIds = table.freeze({
	Grass = 1,
	GrassFlower = 2,
	GrassTall = 3,
	DirtPath = 4,
	StonePlaza = 5,
	CobbleRoad = 6,
	WaterShallow = 7,
	WaterDeep = 8,
	WoodBridge = 9,
	Sand = 10,
	TilledSoil = 11,
	FenceWood = 12,
	Hedge = 13,
	TreePine = 14,
	CliffRock = 15,
	HouseWall = 16,
	HouseRoof = 17,
	HouseDoor = 18,
	StallCounter = 19,
	ShopBooth = 20,
	Fountain = 21,
	PriceBoard = 22,
	LanternTile = 23,
	Watermill = 24,
	BrokenBridge = 25,
	CaveSealed = 26,
	SeasonalArch = 27,
	PierWood = 28,
	GardenGate = 29,
	SignPost = 30,
})

local T = OverworldSpring.TileIds

-- Tile Metadata for Collision & Procedural 8-bit Rendering
OverworldSpring.TileMeta = table.freeze({
	[T.Grass] = { id = T.Grass, name = "Grass", walkable = true, interactable = false, baseColor = C.GrassBase, accentColor = C.GrassLight },
	[T.GrassFlower] = { id = T.GrassFlower, name = "GrassFlower", walkable = true, interactable = false, baseColor = C.GrassBase, accentColor = C.FlowerPink },
	[T.GrassTall] = { id = T.GrassTall, name = "GrassTall", walkable = true, interactable = false, baseColor = C.GrassMid, accentColor = C.GrassLight },
	[T.DirtPath] = { id = T.DirtPath, name = "DirtPath", walkable = true, interactable = false, baseColor = C.DirtLight, accentColor = C.DirtBase },
	[T.StonePlaza] = { id = T.StonePlaza, name = "StonePlaza", walkable = true, interactable = false, baseColor = C.StoneLight, accentColor = C.StoneBase },
	[T.CobbleRoad] = { id = T.CobbleRoad, name = "CobbleRoad", walkable = true, interactable = false, baseColor = C.StoneBase, accentColor = C.StoneDark },
	[T.WaterShallow] = { id = T.WaterShallow, name = "WaterShallow", walkable = false, interactable = true, baseColor = C.WaterShallow, accentColor = C.WaterFoam },
	[T.WaterDeep] = { id = T.WaterDeep, name = "WaterDeep", walkable = false, interactable = false, baseColor = C.WaterBase, accentColor = C.WaterDeep },
	[T.WoodBridge] = { id = T.WoodBridge, name = "WoodBridge", walkable = true, interactable = false, baseColor = C.WoodBase, accentColor = C.WoodDark },
	[T.Sand] = { id = T.Sand, name = "Sand", walkable = true, interactable = false, baseColor = C.SandBase, accentColor = C.SandLight },
	[T.TilledSoil] = { id = T.TilledSoil, name = "TilledSoil", walkable = true, interactable = true, baseColor = C.SoilTilled, accentColor = C.DirtDark },
	[T.FenceWood] = { id = T.FenceWood, name = "FenceWood", walkable = false, interactable = false, baseColor = C.WoodDark, accentColor = C.WoodHighlight },
	[T.Hedge] = { id = T.Hedge, name = "Hedge", walkable = false, interactable = false, baseColor = C.LeafBright, accentColor = C.LeafDeep },
	[T.TreePine] = { id = T.TreePine, name = "TreePine", walkable = false, interactable = false, baseColor = C.LeafDeep, accentColor = C.LeafShadow },
	[T.CliffRock] = { id = T.CliffRock, name = "CliffRock", walkable = false, interactable = false, baseColor = C.StoneDark, accentColor = C.OutlinePlum },
	[T.HouseWall] = { id = T.HouseWall, name = "HouseWall", walkable = false, interactable = false, baseColor = C.WallCream, accentColor = C.WoodBase },
	[T.HouseRoof] = { id = T.HouseRoof, name = "HouseRoof", walkable = false, interactable = false, baseColor = C.RoofTerracotta, accentColor = C.RoofTerracottaDark },
	[T.HouseDoor] = { id = T.HouseDoor, name = "HouseDoor", walkable = false, interactable = true, baseColor = C.WoodDeep, accentColor = C.GoldCoin },
	[T.StallCounter] = { id = T.StallCounter, name = "StallCounter", walkable = false, interactable = true, baseColor = C.AwningRed, accentColor = C.AwningCream },
	[T.ShopBooth] = { id = T.ShopBooth, name = "ShopBooth", walkable = false, interactable = true, baseColor = C.AwningBlue, accentColor = C.AwningCream },
	[T.Fountain] = { id = T.Fountain, name = "Fountain", walkable = false, interactable = true, baseColor = C.WaterShallow, accentColor = C.StoneLight },
	[T.PriceBoard] = { id = T.PriceBoard, name = "PriceBoard", walkable = false, interactable = true, baseColor = C.WoodBase, accentColor = C.UiParchment },
	[T.LanternTile] = { id = T.LanternTile, name = "LanternTile", walkable = false, interactable = false, baseColor = C.LanternPost, accentColor = C.LanternGlow },
	[T.Watermill] = { id = T.Watermill, name = "Watermill", walkable = false, interactable = false, baseColor = C.WoodDark, accentColor = C.WaterFoam },
	[T.BrokenBridge] = { id = T.BrokenBridge, name = "BrokenBridge", walkable = false, interactable = true, baseColor = C.WoodDeep, accentColor = C.WaterShallow },
	[T.CaveSealed] = { id = T.CaveSealed, name = "CaveSealed", walkable = false, interactable = true, baseColor = C.OutlinePlum, accentColor = C.WoodBase },
	[T.SeasonalArch] = { id = T.SeasonalArch, name = "SeasonalArch", walkable = false, interactable = true, baseColor = C.FlowerPink, accentColor = C.WoodHighlight },
	[T.PierWood] = { id = T.PierWood, name = "PierWood", walkable = true, interactable = false, baseColor = C.WoodBase, accentColor = C.WoodHighlight },
	[T.GardenGate] = { id = T.GardenGate, name = "GardenGate", walkable = true, interactable = true, baseColor = C.WoodHighlight, accentColor = C.GrassLight },
	[T.SignPost] = { id = T.SignPost, name = "SignPost", walkable = false, interactable = true, baseColor = C.WoodBase, accentColor = C.UiParchment },
}) :: { [number]: TileMetadata }

-- Helper: 1-based (tx, ty) -> flat 1D index (1..5120)
function OverworldSpring.GetTileIndex(tx: number, ty: number): number
	return (ty - 1) * OverworldSpring.Width + tx
end

local function inBounds(tx: number, ty: number): boolean
	return tx >= 1 and tx <= OverworldSpring.Width and ty >= 1 and ty <= OverworldSpring.Height
end

-- Build the 8 Plot Definitions (16x14 each, 4 paired neighbor slots)
local function makePlot(
	id: number,
	pairId: number,
	wing: "WestMeadow" | "EastOrchard",
	facingRoad: "South" | "North",
	priority: number,
	originX: number,
	originY: number,
	gateOnRightEdge: boolean
): PlotDef
	local w = 16
	local h = 14
	local bounds: RectBounds = {
		minX = originX,
		minY = originY,
		maxX = originX + w - 1,
		maxY = originY + h - 1,
	}

	local starterBounds: RectBounds
	local houseFootprint: RectBounds
	local houseVisualBounds: RectBounds
	local spawnTile: TileCoord
	local stallTile: TileCoord
	local signTile: TileCoord
	local starterCropTiles: { TileCoord }
	local roadEntranceTiles: { TileCoord }
	local backyardHookTile: TileCoord

	-- All cottages visually face South (classic top-down Stardew silhouette)
	if facingRoad == "South" then
		-- North row plots: road is directly South (originY + 14)
		starterBounds = {
			minX = originX + 3,
			minY = originY + 4,
			maxX = originX + 12,
			maxY = originY + 13,
		}
		houseFootprint = {
			minX = originX + 3,
			minY = originY + 4,
			maxX = originX + 8,
			maxY = originY + 9,
		}
		houseVisualBounds = {
			minX = originX + 4,
			minY = originY + 5,
			maxX = originX + 7,
			maxY = originY + 8,
		}
		spawnTile = { x = originX + 6, y = originY + 10 }
		starterCropTiles = {
			{ x = originX + 9, y = originY + 10 },
			{ x = originX + 10, y = originY + 10 },
			{ x = originX + 11, y = originY + 10 },
		}
		stallTile = { x = originX + 10, y = originY + 12 }
		signTile = { x = originX + 5, y = originY + 13 }
		roadEntranceTiles = {
			{ x = originX + 7, y = originY + 13 },
			{ x = originX + 8, y = originY + 13 },
		}
		backyardHookTile = { x = originX + 7, y = originY }
	else
		-- South row plots: road is directly North (originY - 1), house still faces South with clear front yard
		starterBounds = {
			minX = originX + 3,
			minY = originY,
			maxX = originX + 12,
			maxY = originY + 9,
		}
		houseFootprint = {
			minX = originX + 3,
			minY = originY + 2,
			maxX = originX + 8,
			maxY = originY + 7,
		}
		houseVisualBounds = {
			minX = originX + 4,
			minY = originY + 3,
			maxX = originX + 7,
			maxY = originY + 6,
		}
		spawnTile = { x = originX + 6, y = originY + 8 }
		starterCropTiles = {
			{ x = originX + 10, y = originY + 7 },
			{ x = originX + 11, y = originY + 7 },
			{ x = originX + 12, y = originY + 7 },
		}
		stallTile = { x = originX + 10, y = originY + 2 }
		signTile = { x = originX + 6, y = originY }
		roadEntranceTiles = {
			{ x = originX + 8, y = originY },
			{ x = originX + 9, y = originY },
		}
		backyardHookTile = { x = originX + 7, y = originY + 13 }
	end

	local gateX = if gateOnRightEdge then (originX + w - 1) else originX
	local sharedGateTiles: { TileCoord } = {
		{ x = gateX, y = originY + 6 },
		{ x = gateX, y = originY + 7 },
	}

	return {
		id = id,
		pairId = pairId,
		wing = wing,
		wingZoneKey = if wing == "WestMeadow" then "zone.west_meadow" else "zone.east_orchard",
		facingRoad = facingRoad,
		priority = priority,
		originX = originX,
		originY = originY,
		width = w,
		height = h,
		bounds = bounds,
		starterBounds = starterBounds,
		houseFootprint = houseFootprint,
		houseVisualBounds = houseVisualBounds,
		spawnTile = spawnTile,
		stallTile = stallTile,
		signTile = signTile,
		starterCropTiles = starterCropTiles,
		roadEntranceTiles = roadEntranceTiles,
		sharedGateTiles = sharedGateTiles,
		backyardHookTile = backyardHookTile,
	}
end

-- 8 Seamless Plots arranged in 4 Neighbor Pairs (West 1-4, East 5-8)
OverworldSpring.Plots = table.freeze({
	[1] = makePlot(1, 2, "WestMeadow", "South", 5, 3, 13, true),
	[2] = makePlot(2, 1, "WestMeadow", "South", 1, 19, 13, false), -- Priority #1 (Town Square NW)
	[3] = makePlot(3, 4, "WestMeadow", "North", 7, 3, 43, true),
	[4] = makePlot(4, 3, "WestMeadow", "North", 3, 19, 43, false), -- Priority #3 (Town Square SW)
	[5] = makePlot(5, 6, "EastOrchard", "South", 2, 41, 13, true), -- Priority #2 (Town Square NE)
	[6] = makePlot(6, 5, "EastOrchard", "South", 6, 57, 13, false),
	[7] = makePlot(7, 8, "EastOrchard", "North", 4, 41, 43, true), -- Priority #4 (Town Square SE)
	[8] = makePlot(8, 7, "EastOrchard", "North", 8, 57, 43, false),
}) :: { [number]: PlotDef }

-- Inner Town-Square-facing plots get assigned first for instant 60s sightline
OverworldSpring.PlotPriorityOrder = table.freeze({ 2, 5, 4, 7, 1, 6, 3, 8 })

-- Town Square Layout
OverworldSpring.TownSquare = table.freeze({
	bounds = table.freeze({ minX = 24, minY = 29, maxX = 53, maxY = 40 }),
	fountainCenter = table.freeze({ x = 38, y = 35 }),
	fountainBounds = table.freeze({ minX = 37, minY = 34, maxX = 39, maxY = 36 }),
	priceBoardTile = table.freeze({ x = 38, y = 30 }),
	booths = table.freeze({
		GeneralStore = table.freeze({ x = 25, y = 35, labelKey = "shop.general_store" }),
		Carpenter = table.freeze({ x = 52, y = 35, labelKey = "shop.carpenter" }),
		TownBoard = table.freeze({ x = 38, y = 30, labelKey = "shop.town_board" }),
	}),
	marketStalls = table.freeze({
		{ id = 1, x = 29, y = 32 },
		{ id = 2, x = 33, y = 32 },
		{ id = 3, x = 43, y = 32 },
		{ id = 4, x = 47, y = 32 },
		{ id = 5, x = 29, y = 38 },
		{ id = 6, x = 33, y = 38 },
		{ id = 7, x = 43, y = 38 },
		{ id = 8, x = 47, y = 38 },
	}),
})

-- Future Update Map Hooks (Visible Day 1)
OverworldSpring.FutureHooks = table.freeze({
	BrokenBridge = table.freeze({ x = 8, y = 6, labelKey = "hook.broken_bridge" }),
	SealedMineCave = table.freeze({ x = 38, y = 4, labelKey = "hook.sealed_mine" }),
	SeasonalArchway = table.freeze({ x = 66, y = 5, labelKey = "hook.seasonal_arch" }),
	FerryPier = table.freeze({ x = 38, y = 62, labelKey = "hook.ferry_pier" }),
})

-- Fishing & River Landmarks
OverworldSpring.Landmarks = table.freeze({
	FishingDeck = table.freeze({ x = 71, y = 37 }),
	Watermill = table.freeze({ x = 75, y = 31 }),
	RiverBridge = table.freeze({ x = 75, y = 35 }),
	DefaultTownSpawn = table.freeze({ x = 38, y = 32 }),
})

-- Named World Zones (Checked in order; more specific zones first)
OverworldSpring.Zones = table.freeze({
	{ id = "TownSquare", labelKey = "zone.town_square", bounds = { minX = 24, minY = 27, maxX = 53, maxY = 42 } },
	{ id = "FishingPromenade", labelKey = "zone.babbling_river", bounds = { minX = 68, minY = 29, maxX = 80, maxY = 42 } },
	{ id = "BabblingRiver", labelKey = "zone.babbling_river", bounds = { minX = 73, minY = 1, maxX = 80, maxY = 58 } },
	{ id = "WhisperingWoods", labelKey = "zone.whispering_woods", bounds = { minX = 1, minY = 1, maxX = 72, maxY = 11 } },
	{ id = "SunsetBeach", labelKey = "zone.sunset_beach", bounds = { minX = 1, minY = 57, maxX = 80, maxY = 64 } },
	{ id = "WestMeadow", labelKey = "zone.west_meadow", bounds = { minX = 1, minY = 12, maxX = 37, maxY = 56 } },
	{ id = "EastOrchard", labelKey = "zone.east_orchard", bounds = { minX = 38, minY = 12, maxX = 72, maxY = 56 } },
}) :: { ZoneDef }

-- Warm Night Lantern Positions (placed cleanly off road entrances & walkways)
OverworldSpring.Lanterns = table.freeze({
	-- Town Square corners & Fountain plaza
	{ x = 26, y = 30, radiusTiles = 5.0 },
	{ x = 51, y = 30, radiusTiles = 5.0 },
	{ x = 26, y = 39, radiusTiles = 5.0 },
	{ x = 51, y = 39, radiusTiles = 5.0 },
	{ x = 35, y = 34, radiusTiles = 4.5 },
	{ x = 41, y = 34, radiusTiles = 4.5 },

	-- Market Avenues (between neighbor pairs, never blocking plot entrances)
	{ x = 18, y = 27, radiusTiles = 4.5 },
	{ x = 18, y = 42, radiusTiles = 4.5 },
	{ x = 57, y = 27, radiusTiles = 4.5 },
	{ x = 57, y = 42, radiusTiles = 4.5 },

	-- Central Spine (outer edges of 6-tile cobble road)
	{ x = 35, y = 11, radiusTiles = 4.0 },
	{ x = 40, y = 11, radiusTiles = 4.0 },
	{ x = 35, y = 57, radiusTiles = 4.0 },
	{ x = 40, y = 57, radiusTiles = 4.0 },
	{ x = 36, y = 61, radiusTiles = 4.5 },
	{ x = 40, y = 61, radiusTiles = 4.5 },

	-- East Fishing Pier & Bridge approach
	{ x = 70, y = 33, radiusTiles = 4.5 },
	{ x = 69, y = 38, radiusTiles = 4.0 },
}) :: { LanternDef }

-- Interactable World Points (for Phase 0 proximity prompts & click-to-interact)
local function buildInteractables(): { InteractableDef }
	local list: { InteractableDef } = {
		{ id = "shop_general", kind = "Shop", tileX = 25, tileY = 35, radiusTiles = 2.6, labelKey = "shop.general_store", promptKey = "prompt.talk_shop" },
		{ id = "shop_carpenter", kind = "Shop", tileX = 52, tileY = 35, radiusTiles = 2.6, labelKey = "shop.carpenter", promptKey = "prompt.talk_shop" },
		{ id = "town_board", kind = "Board", tileX = 38, tileY = 30, radiusTiles = 2.6, labelKey = "shop.town_board", promptKey = "prompt.read_board" },
		{ id = "fountain", kind = "Landmark", tileX = 38, tileY = 35, radiusTiles = 2.8, labelKey = "landmark.fountain", promptKey = "prompt.interact" },
		{ id = "fishing_deck", kind = "Fishing", tileX = 71, tileY = 37, radiusTiles = 2.6, labelKey = "landmark.fishing_deck", promptKey = "prompt.fish" },
		{ id = "hook_broken_bridge", kind = "Hook", tileX = 8, tileY = 6, radiusTiles = 2.8, labelKey = "hook.broken_bridge", promptKey = "prompt.coming_soon" },
		{ id = "hook_sealed_mine", kind = "Hook", tileX = 38, tileY = 4, radiusTiles = 2.8, labelKey = "hook.sealed_mine", promptKey = "prompt.coming_soon" },
		{ id = "hook_seasonal_arch", kind = "Hook", tileX = 66, tileY = 5, radiusTiles = 2.8, labelKey = "hook.seasonal_arch", promptKey = "prompt.coming_soon" },
		{ id = "hook_ferry_pier", kind = "Hook", tileX = 38, tileY = 62, radiusTiles = 2.8, labelKey = "hook.ferry_pier", promptKey = "prompt.coming_soon" },
	}

	for _, stall in ipairs(OverworldSpring.TownSquare.marketStalls) do
		table.insert(list, {
			id = "market_stall_" .. tostring(stall.id),
			kind = "Stall",
			tileX = stall.x,
			tileY = stall.y,
			radiusTiles = 2.2,
			labelKey = "landmark.market_stall",
			promptKey = "prompt.use_stall",
		})
	end

	return list
end

OverworldSpring.Interactables = table.freeze(buildInteractables())

-- Deterministic procedural generation of the 80x64 TileGrid & CollisionGrid
local function generateGrids(): ({ number }, { boolean })
	local width = OverworldSpring.Width
	local height = OverworldSpring.Height
	local tileGrid = table.create(width * height, T.Grass)
	local collisionGrid = table.create(width * height, false)

	local function setTile(tx: number, ty: number, tileId: number)
		if not inBounds(tx, ty) then
			return
		end
		tileGrid[(ty - 1) * width + tx] = tileId
	end

	local function fillRect(x1: number, y1: number, x2: number, y2: number, tileId: number)
		for y = y1, y2 do
			for x = x1, x2 do
				setTile(x, y, tileId)
			end
		end
	end

	-- 1. Base meadow grass with subtle deterministic wildflowers & tall grass
	for y = 1, height do
		for x = 1, width do
			local hash = (x * 73 + y * 151 + x * y * 13) % 97
			if hash < 5 then
				setTile(x, y, T.GrassFlower)
			elseif hash < 14 then
				setTile(x, y, T.GrassTall)
			else
				setTile(x, y, T.Grass)
			end
		end
	end

	-- 2. Outer map solid border (trees on N/W, water on E/S)
	fillRect(1, 1, width, 2, T.TreePine)
	fillRect(1, 1, 2, height - 6, T.TreePine)

	-- 3. North Zone: Whispering Woods, Broken Bridge (NW), Sealed Mine Cave (N), Seasonal Archway (NE)
	-- Pine clusters in Whispering Woods (leaving walkable foraging trails)
	for y = 3, 9 do
		for x = 14, 72 do
			local inSpine = (x >= 35 and x <= 40)
			local inArchClear = (x >= 62 and x <= 70 and y >= 4)
			local inMineClear = (x >= 34 and x <= 42 and y >= 4)
			if not inSpine and not inArchClear and not inMineClear then
				local h = (x * 37 + y * 61) % 19
				if h < 5 and y <= 8 then
					setTile(x, y, T.TreePine)
				end
			end
		end
	end

	-- NW Broken Bridge Hook (stream crossing NW corner)
	fillRect(3, 3, 7, 10, T.WaterShallow)
	fillRect(3, 3, 5, 9, T.WaterDeep)
	setTile(6, 6, T.BrokenBridge)
	setTile(7, 6, T.BrokenBridge)
	setTile(8, 6, T.SignPost)
	fillRect(9, 6, 14, 7, T.DirtPath)
	fillRect(12, 7, 13, 12, T.DirtPath)

	-- North Sealed Mine Cave (Cliff + Planks)
	fillRect(34, 2, 42, 4, T.CliffRock)
	setTile(37, 4, T.CaveSealed)
	setTile(38, 4, T.CaveSealed)
	setTile(39, 4, T.CaveSealed)
	fillRect(36, 5, 39, 12, T.DirtPath)

	-- NE Seasonal Archway Hook
	fillRect(63, 3, 69, 4, T.Hedge)
	setTile(65, 4, T.SeasonalArch)
	setTile(66, 4, T.SeasonalArch)
	setTile(67, 4, T.SeasonalArch)
	fillRect(65, 5, 67, 12, T.DirtPath)

	-- North connector trail (y = 11..12)
	fillRect(8, 11, 68, 12, T.DirtPath)

	-- 4. East Babbling River, Fishing Pond, Watermill & Bridge
	for y = 1, 60 do
		local riverCenter = 76
		if y >= 28 and y <= 41 then
			riverCenter = 75 -- slight cozy bend near Town Square & Fishing Deck
		elseif y >= 54 then
			riverCenter = 73 -- curves gently into South Ocean
		end
		fillRect(riverCenter - 2, y, riverCenter + 3, y, T.WaterShallow)
		fillRect(riverCenter - 1, y, riverCenter + 2, y, T.WaterDeep)
	end
	fillRect(79, 1, 80, 64, T.WaterDeep)

	-- Riverside Watermill (North-East of bridge)
	fillRect(74, 30, 76, 32, T.Watermill)

	-- Walkable Wooden Bridge across river (y = 34..35)
	fillRect(72, 34, 78, 35, T.WoodBridge)

	-- Fishing Deck jutting onto river pond (walkable pier tiles)
	fillRect(70, 36, 72, 38, T.PierWood)
	setTile(73, 36, T.WaterShallow)
	setTile(73, 37, T.WaterShallow)
	setTile(73, 38, T.WaterShallow)

	-- 5. South Zone: Sunset Sandy Beach, Ocean & Ferry Pier Hook
	fillRect(1, 58, 72, 60, T.Sand)
	fillRect(1, 61, 80, 62, T.WaterShallow)
	fillRect(1, 63, 80, 64, T.WaterDeep)
	-- Ferry Pier extending South from Central Spine
	fillRect(36, 57, 40, 62, T.PierWood)
	setTile(38, 62, T.SignPost) -- Captain's Coming Soon barrier sign

	-- 6. Central Spine & Market Avenues (connecting everything seamlessly)
	fillRect(35, 11, 40, 58, T.CobbleRoad) -- Central N-S Spine
	fillRect(3, 27, 72, 28, T.DirtPath) -- North Market Avenue (front of Plots 1,2,5,6)
	fillRect(3, 41, 72, 42, T.DirtPath) -- South Market Avenue (front of Plots 3,4,7,8)
	fillRect(54, 34, 71, 35, T.DirtPath) -- East Riverside Promenade to Bridge & Fishing Deck
	fillRect(6, 34, 23, 35, T.DirtPath) -- West Meadow Park Path

	-- 7. Town Square Plaza (x = 24..53, y = 29..40)
	fillRect(24, 29, 53, 40, T.StonePlaza)
	-- Decorative stone border around plaza edges
	for x = 24, 53 do
		setTile(x, 29, T.CobbleRoad)
		setTile(x, 40, T.CobbleRoad)
	end
	-- Keep N-S spine entrances wide open through plaza border
	fillRect(35, 29, 40, 29, T.StonePlaza)
	fillRect(35, 40, 40, 40, T.StonePlaza)

	-- Center Fountain (3x3)
	fillRect(37, 34, 39, 36, T.Fountain)

	-- Daily Price Board (North of Fountain, 3x1)
	fillRect(37, 30, 39, 30, T.PriceBoard)

	-- 3 Outdoor Counter Shop Booths (MVP Open-Air Pavilions)
	-- General Store (West side of Square)
	fillRect(24, 33, 25, 36, T.ShopBooth)
	-- Carpenter & Decor (East side of Square)
	fillRect(52, 33, 53, 36, T.ShopBooth)

	-- 8 Player Market Stalls around Fountain (2x1 each)
	for _, stall in ipairs(OverworldSpring.TownSquare.marketStalls) do
		setTile(stall.x, stall.y, T.StallCounter)
		setTile(stall.x + 1, stall.y, T.StallCounter)
	end

	-- 8. Stamp the 8 Player Plot Slots (16x14 each)
	for _, plot in ipairs(OverworldSpring.Plots) do
		local b = plot.bounds
		-- Clean lawn inside plot
		fillRect(b.minX, b.minY, b.maxX, b.maxY, T.Grass)

		-- Outer wooden perimeter fence of the 16x14 slot
		for x = b.minX, b.maxX do
			setTile(x, b.minY, T.FenceWood)
			setTile(x, b.maxY, T.FenceWood)
		end
		for y = b.minY, b.maxY do
			setTile(b.minX, y, T.FenceWood)
			setTile(b.maxX, y, T.FenceWood)
		end

		-- Soft hedges marking the Tier 2 expandable wing margins inside the 16x14 slot
		local sb = plot.starterBounds
		for y = b.minY + 1, b.maxY - 1 do
			for x = b.minX + 1, b.maxX - 1 do
				if x < sb.minX or x > sb.maxX or y < sb.minY or y > sb.maxY then
					if (x + y) % 3 == 0 then
						setTile(x, y, T.GrassFlower)
					else
						setTile(x, y, T.GrassTall)
					end
				end
			end
		end

		-- Walkable 2-tile Road Entrance onto Market Avenue
		for _, ent in ipairs(plot.roadEntranceTiles) do
			setTile(ent.x, ent.y, T.DirtPath)
		end

		-- Walkable 2-tile Shared Garden Gate connecting neighbor pair
		for _, gate in ipairs(plot.sharedGateTiles) do
			setTile(gate.x, gate.y, T.GardenGate)
		end

		-- Rear Backyard / Greenhouse Gate Hook (Tier 3 Update 2)
		setTile(plot.backyardHookTile.x, plot.backyardHookTile.y, T.SignPost)

		-- Interior cozy dirt path from Road Entrance to Cottage Front Yard & Spawn
		if plot.facingRoad == "South" then
			fillRect(plot.spawnTile.x, plot.spawnTile.y, plot.spawnTile.x + 2, b.maxY, T.DirtPath)
		else
			fillRect(plot.originX + 8, b.minY, plot.originX + 9, plot.spawnTile.y, T.DirtPath)
			fillRect(plot.spawnTile.x, plot.spawnTile.y, plot.originX + 9, plot.spawnTile.y, T.DirtPath)
		end

		-- Lv.1 Cottage (4x4 visual, always faces South: top 2 rows roof, bottom 2 rows cream wall + center door)
		local hv = plot.houseVisualBounds
		fillRect(hv.minX, hv.minY, hv.maxX, hv.minY + 1, T.HouseRoof)
		fillRect(hv.minX, hv.minY + 2, hv.maxX, hv.maxY, T.HouseWall)
		setTile(hv.minX + 1, hv.maxY, T.HouseDoor)
		setTile(hv.minX + 2, hv.maxY, T.HouseDoor)

		-- 3 Starter Tilled Soil Tiles right beside Spawn (for 60s Onboarding)
		for _, cropTile in ipairs(plot.starterCropTiles) do
			setTile(cropTile.x, cropTile.y, T.TilledSoil)
		end

		-- Starter Roadside Stall (2x1) & Owner SignPost
		setTile(plot.stallTile.x, plot.stallTile.y, T.StallCounter)
		setTile(plot.stallTile.x + 1, plot.stallTile.y, T.StallCounter)
		setTile(plot.signTile.x, plot.signTile.y, T.SignPost)
	end

	-- 9. Place Lantern Posts (avoiding overwriting road openings)
	for _, lantern in ipairs(OverworldSpring.Lanterns) do
		setTile(lantern.x, lantern.y, T.LanternTile)
	end

	-- 10. Bake CollisionGrid directly from TileMeta walkability
	for i = 1, width * height do
		local meta = OverworldSpring.TileMeta[tileGrid[i]]
		collisionGrid[i] = if meta then (not meta.walkable) else true
	end

	return tileGrid, collisionGrid
end

local tileGrid, collisionGrid = generateGrids()

-- Flat 1D Arrays (1..5120): index = (ty - 1) * 80 + tx
OverworldSpring.TileGrid = tileGrid
OverworldSpring.CollisionGrid = collisionGrid -- true = solid/blocked, false = walkable

-- Returns the TileId at 1-based (tx, ty); out-of-bounds returns TreePine (solid)
function OverworldSpring.GetTile(tx: number, ty: number): number
	if not inBounds(tx, ty) then
		return T.TreePine
	end
	return tileGrid[(ty - 1) * OverworldSpring.Width + tx]
end

-- Returns true if tile (tx, ty) is walkable
function OverworldSpring.IsWalkable(tx: number, ty: number): boolean
	if not inBounds(tx, ty) then
		return false
	end
	return not collisionGrid[(ty - 1) * OverworldSpring.Width + tx]
end

-- Returns true if tile (tx, ty) blocks movement
function OverworldSpring.IsBlocked(tx: number, ty: number): boolean
	return not OverworldSpring.IsWalkable(tx, ty)
end

-- Returns true if tile (tx, ty) is interactable (matches GridMath.InteractableCheckFn)
function OverworldSpring.IsInteractable(tx: number, ty: number): boolean
	if not inBounds(tx, ty) then
		return false
	end
	local meta = OverworldSpring.TileMeta[tileGrid[(ty - 1) * OverworldSpring.Width + tx]]
	return if meta then meta.interactable else false
end

-- Returns PlotDef by plotId (1..8)
function OverworldSpring.GetPlotById(plotId: number): PlotDef?
	return OverworldSpring.Plots[plotId]
end

-- Returns the PlotDef containing tile (tx, ty), or nil if outside player plots
function OverworldSpring.GetPlotAtTile(tx: number, ty: number): PlotDef?
	for _, plot in ipairs(OverworldSpring.Plots) do
		local b = plot.bounds
		if tx >= b.minX and tx <= b.maxX and ty >= b.minY and ty <= b.maxY then
			return plot
		end
	end
	return nil
end

-- Returns the Localization key for the zone containing tile (tx, ty)
function OverworldSpring.GetZoneAtTile(tx: number, ty: number): string
	for _, zone in ipairs(OverworldSpring.Zones) do
		local b = zone.bounds
		if tx >= b.minX and tx <= b.maxX and ty >= b.minY and ty <= b.maxY then
			return zone.labelKey
		end
	end
	return "zone.overworld"
end

-- Returns inclusive tile bounds (minX, minY, maxX, maxY) for 1-based chunk coords (cx = 1..5, cy = 1..4)
function OverworldSpring.GetChunkBounds(cx: number, cy: number): (number, number, number, number)
	local cs = OverworldSpring.ChunkSize
	local minX = (cx - 1) * cs + 1
	local minY = (cy - 1) * cs + 1
	local maxX = math.min(cx * cs, OverworldSpring.Width)
	local maxY = math.min(cy * cs, OverworldSpring.Height)
	return minX, minY, maxX, maxY
end

return OverworldSpring
