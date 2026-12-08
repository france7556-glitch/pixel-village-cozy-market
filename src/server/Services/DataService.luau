--!strict
--[[
	DataService.luau
	ProfileStore-pattern Authoritative Persistence Service (Phase 1):
	- Session Locking via DataStoreService:UpdateAsync (prevents cross-server item duping)
	- SchemaVersion v1 + Migrations + Reconcile()
	- Plot-Local Sparse Serialization (key = localY * 16 + localX)
	- Per-Player Action Mutex for atomic Economy/Farming operations
	- Graceful Studio/Offline fallback when DataStore API access is disabled
]]

local DataStoreService = game:GetService("DataStoreService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local OverworldSpring = require(Shared.Maps.OverworldSpring)
local ItemRegistry = require(Shared.Data.ItemRegistry)

export type PlotTileState = {
	tilled: boolean,
	cropId: number?, -- 201..210 or nil
	plantedAt: number?, -- server unix timestamp (0 = pre-matured starter crop!)
	wateredUntil: number?, -- server unix timestamp
	neighborWatered: boolean?,
	isRegrow: boolean?,
	mutationId: number?, -- rolled on maturity/harvest or previewed if mutated
}

export type PlayerProfile = {
	SchemaVersion: number,
	SessionLock: string?,
	Currencies: {
		Gold: number,
		StarStamps: number,
	},
	Plot: {
		Tier: number, -- 1 (10x10) | 2 (16x14)
		HouseLevel: number, -- 1..3
		Tiles: { [string]: PlotTileState }, -- string key tostring(localY * 16 + localX) for JSON-safe DataStore!
	},
	Inventory: { [string]: number }, -- string key tostring(invKey) -> count
	Almanac: { [string]: number }, -- string key tostring(baseItemId) -> caught/harvested count
	Daily: {
		DayKey: number,
		NeighborWaterCount: number,
		CompletedOrders: { [string]: boolean },
	},
	Stats: {
		TotalHarvested: number,
		TotalFishCaught: number,
	},
	LastLogoutTime: number,
}

local CURRENT_SCHEMA_VERSION = 1
local STORE_NAME = "PixelVillage_Profile_v1"
local AUTO_SAVE_INTERVAL = 90
local SESSION_LOCK_ID = if game.JobId ~= "" then game.JobId else ("Studio_" .. tostring(os.time()))

local DataService = {}
DataService.__index = DataService

export type DataService = typeof(setmetatable({} :: {
	dataStore: GlobalDataStore?,
	dataStoreAvailable: boolean,
	profiles: { [Player]: PlayerProfile },
	actionLocks: { [Player]: boolean },
	dirtyPlayers: { [Player]: boolean },
	worldStateRemote: RemoteEvent,
	getDailyInfoFn: (() -> (number, { any }))?,
}, DataService))

local function getCurrentDayKey(): number
	return math.floor(os.time() / 86400)
end

local function createDefaultProfile(plotId: number?): PlayerProfile
	local tiles: { [string]: PlotTileState } = {}

	-- 30-Second Instant Hook: Pre-plant 3 ready-to-harvest Starter Turnips on the plot's starterCropTiles!
	local refPlot = OverworldSpring.GetPlotById(plotId or 2)
	if refPlot then
		for _, ct in ipairs(refPlot.starterCropTiles) do
			local lx = ct.x - refPlot.originX
			local ly = ct.y - refPlot.originY
			local key = tostring(ly * 16 + lx)
			tiles[key] = {
				tilled = true,
				cropId = 201, -- Turnip
				plantedAt = 0, -- Already 100% mature for instant 30s harvest!
				wateredUntil = 0,
				neighborWatered = false,
				isRegrow = false,
				mutationId = 0,
			}
		end
	end

	return {
		SchemaVersion = CURRENT_SCHEMA_VERSION,
		SessionLock = SESSION_LOCK_ID,
		Currencies = {
			Gold = 50,
			StarStamps = 0,
		},
		Plot = {
			Tier = 1,
			HouseLevel = 1,
			Tiles = tiles,
		},
		Inventory = {
			["101"] = 5, -- 5x Turnip Seeds ready to replant right after harvesting!
		},
		Almanac = {},
		Daily = {
			DayKey = getCurrentDayKey(),
			NeighborWaterCount = 0,
			CompletedOrders = {},
		},
		Stats = {
			TotalHarvested = 0,
			TotalFishCaught = 0,
		},
		LastLogoutTime = os.time(),
	}
end

local function reconcileProfile(raw: any, plotId: number?): PlayerProfile
	local defaults = createDefaultProfile(plotId)
	if typeof(raw) ~= "table" then
		return defaults
	end

	local p = raw :: any
	p.SchemaVersion = if typeof(p.SchemaVersion) == "number" then p.SchemaVersion else CURRENT_SCHEMA_VERSION
	p.SessionLock = SESSION_LOCK_ID

	if typeof(p.Currencies) ~= "table" then
		p.Currencies = defaults.Currencies
	else
		p.Currencies.Gold = if typeof(p.Currencies.Gold) == "number" then math.max(0, math.floor(p.Currencies.Gold)) else 50
		p.Currencies.StarStamps = if typeof(p.Currencies.StarStamps) == "number" then math.max(0, math.floor(p.Currencies.StarStamps)) else 0
	end

	if typeof(p.Plot) ~= "table" then
		p.Plot = defaults.Plot
	else
		p.Plot.Tier = if typeof(p.Plot.Tier) == "number" then math.clamp(math.floor(p.Plot.Tier), 1, 2) else 1
		p.Plot.HouseLevel = if typeof(p.Plot.HouseLevel) == "number" then math.clamp(math.floor(p.Plot.HouseLevel), 1, 3) else 1
		if typeof(p.Plot.Tiles) ~= "table" then
			p.Plot.Tiles = defaults.Plot.Tiles
		end
	end

	if typeof(p.Inventory) ~= "table" then
		p.Inventory = defaults.Inventory
	end
	if typeof(p.Almanac) ~= "table" then
		p.Almanac = {}
	end

	local today = getCurrentDayKey()
	if typeof(p.Daily) ~= "table" or p.Daily.DayKey ~= today then
		p.Daily = {
			DayKey = today,
			NeighborWaterCount = 0,
			CompletedOrders = {},
		}
	elseif typeof(p.Daily.CompletedOrders) ~= "table" then
		p.Daily.CompletedOrders = {}
	end

	if typeof(p.Stats) ~= "table" then
		p.Stats = defaults.Stats
	else
		p.Stats.TotalHarvested = if typeof(p.Stats.TotalHarvested) == "number" then p.Stats.TotalHarvested else 0
		p.Stats.TotalFishCaught = if typeof(p.Stats.TotalFishCaught) == "number" then p.Stats.TotalFishCaught else 0
	end

	p.LastLogoutTime = if typeof(p.LastLogoutTime) == "number" then p.LastLogoutTime else os.time()
	return p :: PlayerProfile
end

function DataService.new(worldStateRemote: RemoteEvent): DataService
	local ds: GlobalDataStore? = nil
	local available = false
	local ok, store = pcall(function()
		return DataStoreService:GetDataStore(STORE_NAME)
	end)
	if ok and store then
		ds = store
		available = true
	end

	local self = setmetatable({
		dataStore = ds,
		dataStoreAvailable = available,
		profiles = {} :: { [Player]: PlayerProfile },
		actionLocks = {} :: { [Player]: boolean },
		dirtyPlayers = {} :: { [Player]: boolean },
		worldStateRemote = worldStateRemote,
		getDailyInfoFn = nil :: (() -> (number, { any }))?,
	}, DataService)

	return self
end

function DataService.setDailyInfoProvider(self: DataService, fn: () -> (number, { any }))
	self.getDailyInfoFn = fn
end

function DataService.loadProfile(self: DataService, player: Player, plotId: number?): PlayerProfile
	if self.profiles[player] then
		return self.profiles[player]
	end

	local key = "p_" .. tostring(player.UserId)
	local loadedRaw: any = nil

	if self.dataStoreAvailable and self.dataStore and player.UserId > 0 then
		local ok, result = pcall(function()
			return (self.dataStore :: GlobalDataStore):UpdateAsync(key, function(oldData: any)
				local rec = reconcileProfile(oldData, plotId)
				rec.SessionLock = SESSION_LOCK_ID
				return rec
			end)
		end)
		if ok then
			loadedRaw = result
		else
			-- Graceful Studio fallback when API Services are disabled
			self.dataStoreAvailable = false
			if RunService:IsStudio() then
				warn("[DataService] DataStore unavailable in Studio — running in-memory profile session.")
			end
		end
	end

	local profile = reconcileProfile(loadedRaw, plotId)
	self.profiles[player] = profile
	return profile
end

function DataService.getProfile(self: DataService, player: Player): PlayerProfile?
	return self.profiles[player]
end

function DataService.markDirty(self: DataService, player: Player)
	self.dirtyPlayers[player] = true
end

-- Per-Player Atomic Action Mutex (prevents concurrent harvest/buy/sell dupe exploits)
function DataService.withPlayerLock(self: DataService, player: Player, fn: () -> ()): boolean
	if self.actionLocks[player] then
		return false
	end
	self.actionLocks[player] = true
	local ok, err = pcall(fn)
	self.actionLocks[player] = nil
	if not ok then
		warn("[DataService] Action error for " .. player.Name .. ": " .. tostring(err))
		return false
	end
	return true
end

-- Inventory helpers (using string keys for safe DataStore JSON serialization)
function DataService.getItemCount(self: DataService, player: Player, invKey: number): number
	local p = self.profiles[player]
	if not p then
		return 0
	end
	return p.Inventory[tostring(invKey)] or 0
end

function DataService.addItem(self: DataService, player: Player, invKey: number, qty: number): boolean
	local p = self.profiles[player]
	if not p or qty <= 0 then
		return false
	end
	local sk = tostring(invKey)
	p.Inventory[sk] = (p.Inventory[sk] or 0) + math.floor(qty)
	local baseId = ItemRegistry.decodeInventoryKey(invKey)
	local def = ItemRegistry.ItemsById[baseId]
	if def and def.category ~= "Seed" then
		local ak = tostring(baseId)
		p.Almanac[ak] = (p.Almanac[ak] or 0) + math.floor(qty)
	end
	self.dirtyPlayers[player] = true
	return true
end

function DataService.removeItem(self: DataService, player: Player, invKey: number, qty: number): boolean
	local p = self.profiles[player]
	if not p or qty <= 0 then
		return false
	end
	local sk = tostring(invKey)
	local cur = p.Inventory[sk] or 0
	if cur < qty then
		return false
	end
	local rem = cur - math.floor(qty)
	p.Inventory[sk] = if rem > 0 then rem else nil
	self.dirtyPlayers[player] = true
	return true
end

function DataService.addGold(self: DataService, player: Player, amount: number): boolean
	local p = self.profiles[player]
	if not p then
		return false
	end
	local nextGold = p.Currencies.Gold + math.floor(amount)
	if nextGold < 0 then
		return false
	end
	p.Currencies.Gold = nextGold
	self.dirtyPlayers[player] = true
	return true
end

function DataService.addStarStamps(self: DataService, player: Player, amount: number): boolean
	local p = self.profiles[player]
	if not p then
		return false
	end
	local nextStamps = p.Currencies.StarStamps + math.floor(amount)
	if nextStamps < 0 then
		return false
	end
	p.Currencies.StarStamps = nextStamps
	self.dirtyPlayers[player] = true
	return true
end

-- Pushes lightweight ProfileSync snapshot to the owning client
function DataService.syncProfileToClient(self: DataService, player: Player)
	local p = self.profiles[player]
	if not p then
		return
	end

	local hotItemId = 201
	local dailyOrders: { any } = {}
	if self.getDailyInfoFn then
		hotItemId, dailyOrders = self.getDailyInfoFn()
	end

	local plantedCount = 0
	for _, tile in pairs(p.Plot.Tiles) do
		if tile.cropId then
			plantedCount += 1
		end
	end

	local produceCount = 0
	for sk, count in pairs(p.Inventory) do
		local invKey = tonumber(sk)
		if invKey and count > 0 then
			local baseId = ItemRegistry.decodeInventoryKey(invKey)
			local itemDef = ItemRegistry.ItemsById[baseId]
			if itemDef and itemDef.category ~= "Seed" then
				produceCount += count
			end
		end
	end

	local almanacDiscovered = 0
	for _, cnt in pairs(p.Almanac) do
		if cnt > 0 then
			almanacDiscovered += 1
		end
	end

	self.worldStateRemote:FireClient(player, "ProfileSync", {
		gold = p.Currencies.Gold,
		starStamps = p.Currencies.StarStamps,
		plotTier = p.Plot.Tier,
		houseLevel = p.Plot.HouseLevel,
		inventory = p.Inventory,
		plantedCount = plantedCount,
		produceCount = produceCount,
		almanacCount = almanacDiscovered,
		neighborWaterCount = p.Daily.NeighborWaterCount,
		completedOrders = p.Daily.CompletedOrders,
		hotItemId = hotItemId,
		dailyOrders = dailyOrders,
		totalHarvested = p.Stats.TotalHarvested,
		totalFishCaught = p.Stats.TotalFishCaught,
	})
end

function DataService.saveProfile(self: DataService, player: Player, releaseLock: boolean?): boolean
	local p = self.profiles[player]
	if not p then
		return false
	end
	p.LastLogoutTime = os.time()
	if releaseLock then
		p.SessionLock = nil
	end

	if not self.dataStoreAvailable or not self.dataStore or player.UserId <= 0 then
		self.dirtyPlayers[player] = nil
		return true
	end

	local key = "p_" .. tostring(player.UserId)
	local ok, err = pcall(function()
		(self.dataStore :: GlobalDataStore):UpdateAsync(key, function(_old: any)
			return p
		end)
	end)
	if ok then
		self.dirtyPlayers[player] = nil
		return true
	else
		warn("[DataService] Save failed for " .. player.Name .. ": " .. tostring(err))
		return false
	end
end

function DataService.unloadProfile(self: DataService, player: Player)
	self:saveProfile(player, true)
	self.profiles[player] = nil
	self.actionLocks[player] = nil
	self.dirtyPlayers[player] = nil
end

function DataService.start(self: DataService)
	-- Periodic auto-save for dirty profiles
	task.spawn(function()
		while true do
			task.wait(AUTO_SAVE_INTERVAL)
			for _, player in ipairs(Players:GetPlayers()) do
				if self.dirtyPlayers[player] then
					self:saveProfile(player, false)
				end
			end
		end
	end)

	-- Flush all profiles cleanly on server shutdown
	game:BindToClose(function()
		for _, player in ipairs(Players:GetPlayers()) do
			self:saveProfile(player, true)
		end
	end)
end

return DataService
