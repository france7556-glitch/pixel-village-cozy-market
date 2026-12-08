--!strict
--[[
	EngineConfig.luau
	Shared constants for Pixel Village: Cozy Market [2D] (Phase 0 Tech Spike).
]]

export type Direction = number
export type AnimState = number

local EngineConfig = {
	-- Pixel & Grid Standards (locked in Master Plan D1/D4)
	TileSize = 16, -- Base tile size in virtual pixels (16x16)
	ChunkSize = 16, -- Tiles per pre-baked static terrain chunk (16x16 tiles = 256x256 px)
	WorldWidthTiles = 80, -- 5 chunks wide
	WorldHeightTiles = 64, -- 4 chunks tall

	-- Character Paper-Doll Sprite Dimensions (virtual pixels)
	SpriteWidth = 16,
	SpriteHeight = 24,

	-- Platform-Aware Virtual Camera Heights (in virtual pixels)
	PCVirtualHeight = 270, -- ~16.8 tiles tall on desktop/console
	MobileVirtualHeight = 184, -- ~11.5 tiles tall on mobile (~40-44pt per tile)
	PhotoModeVirtualHeight = 360, -- Zoomed-out view for 8-bit Photo Mode
	MinVirtualHeight = 144,
	MaxVirtualHeight = 416,

	-- Movement & Collision (in Tile units)
	MoveSpeedTilesPerSec = 5.4, -- Walk from Plot to Town Square (~22-28 tiles) in ~4-5s
	PlayerHitboxHalfW = 0.30,
	PlayerHitboxHalfH = 0.22,
	TapMagnetismRadiusTiles = 0.50, -- Forgiving touch snap radius
	TapWalkArrivalTiles = 0.20,
	HomeTeleportCooldownSec = 3.0,

	-- Networking & Replication
	NetworkTickHz = 20,
	NetworkTickInterval = 1 / 20,
	InterpolationDelaySec = 0.07, -- 70ms remote entity smoothing
	MaxSpeedToleranceMultiplier = 1.55, -- Anti-cheat allowance for network jitter
	ServerTeleportSnapThresholdTiles = 4.0,

	-- Server & Entity Budgets
	MaxPlayers = 8,
	PlotAnimatedEntityBudget = 50,
	CullingMarginTiles = 2,
	PhotoModeCullingMarginTiles = 5,

	-- Day / Night Cycle
	DayLengthSeconds = 900, -- 15 real minutes per full day (10 day / 2 evening / 3 night)
	InitialNormalizedTime = 0.32, -- Start at bright cozy morning (~07:40)

	-- Rendering ZIndex Layer Offsets (ZIndexBehavior = Sibling/Global int32)
	ZLayers = {
		Ground = 0,
		SoilAndPaths = 10000,
		Shadows = 20000,
		EntitiesBase = 30000, -- + math.floor(worldY * TileSize * 10)
		Weather = 60000,
		Lighting = 70000,
		WorldPrompts = 80000,
		Hud = 90000,
	},

	-- Direction Enum (3-dir + Mirror right/left)
	Directions = {
		Down = 0,
		Up = 1,
		Left = 2,
		Right = 3,
	},

	-- Animation State Enum
	AnimStates = {
		Idle = 0,
		Walk = 1,
		Action = 2,
	},
}

return table.freeze(EngineConfig)
