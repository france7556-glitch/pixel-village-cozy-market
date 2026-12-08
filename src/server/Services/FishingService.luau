--!strict
--[[
	FishingService.luau
	Server-Authoritative East River Fishing Minigame Service (Phase 1):
	- Validates proximity to Fishing Deck (71, 37) or any shallow river/ocean bank tile
	- Weighted roll across 7 Fish Species (Moonlight Koi Night/Rain boost, Golden Sturgeon Rain boost)
	- Anti-exploit session tracking (unique sessionId + minimum reel elapsed check)
]]

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local OverworldSpring = require(Shared.Maps.OverworldSpring)
local ItemRegistry = require(Shared.Data.ItemRegistry)

local DataServiceModule = require(script.Parent:WaitForChild("DataService"))
local MovementServiceModule = require(script.Parent:WaitForChild("MovementService"))
local WorldTimeServiceModule = require(script.Parent:WaitForChild("WorldTimeService"))

local T = OverworldSpring.TileIds

type FishingSession = {
	sessionId: number,
	fishDef: ItemRegistry.FishDef,
	startedAt: number,
}

local FishingService = {}
FishingService.__index = FishingService

export type FishingService = typeof(setmetatable({} :: {
	dataService: DataServiceModule.DataService,
	movementService: MovementServiceModule.MovementService,
	worldTimeService: WorldTimeServiceModule.WorldTimeService,
	worldStateRemote: RemoteEvent,
	sessions: { [Player]: FishingSession },
	nextSessionId: number,
}, FishingService))

function FishingService.new(
	dataService: DataServiceModule.DataService,
	movementService: MovementServiceModule.MovementService,
	worldTimeService: WorldTimeServiceModule.WorldTimeService,
	worldStateRemote: RemoteEvent
): FishingService
	return setmetatable({
		dataService = dataService,
		movementService = movementService,
		worldTimeService = worldTimeService,
		worldStateRemote = worldStateRemote,
		sessions = {} :: { [Player]: FishingSession },
		nextSessionId = 1,
	}, FishingService)
end

local function isPlayerNearWater(px: number, py: number): boolean
	-- Check distance to Fishing Deck landmark first
	local deck = OverworldSpring.Landmarks.FishingDeck
	local ddx = px - (deck.x - 0.5)
	local ddy = py - (deck.y - 0.5)
	if ddx * ddx + ddy * ddy <= 4.5 * 4.5 then
		return true
	end

	-- Otherwise scan a 3-tile radius for WaterShallow / WaterDeep / PierWood
	local cx = math.floor(px) + 1
	local cy = math.floor(py) + 1
	for dy = -3, 3 do
		for dx = -3, 3 do
			local tid = OverworldSpring.GetTile(cx + dx, cy + dy)
			if tid == T.WaterShallow or tid == T.WaterDeep or tid == T.PierWood then
				return true
			end
		end
	end
	return false
end

function FishingService.rollFish(self: FishingService): ItemRegistry.FishDef
	local isRain = self.worldTimeService:getIsRaining()
	local hour = self.worldTimeService:getClockHours()
	local isNight = (hour >= 19.0 or hour < 6.0)

	local totalWeight = 0
	local weights: { number } = {}
	for i, fish in ipairs(ItemRegistry.Fish) do
		local w = fish.weight
		if fish.rainBonus and isRain then
			w *= 2.4
		end
		if fish.nightBonus and isNight then
			w *= 2.2
		end
		weights[i] = w
		totalWeight += w
	end

	local pick = math.random() * totalWeight
	local acc = 0
	for i, fish in ipairs(ItemRegistry.Fish) do
		acc += weights[i]
		if pick <= acc then
			return fish
		end
	end
	return ItemRegistry.Fish[1]
end

function FishingService.startCast(self: FishingService, player: Player)
	local px, py = self.movementService:getPosition(player)
	if not px or not py then
		return
	end
	if not isPlayerNearWater(px, py) then
		self.worldStateRemote:FireClient(player, "Toast", { key = "toast.need_water" })
		return
	end

	local fish = self:rollFish()
	local sid = self.nextSessionId
	self.nextSessionId += 1

	self.sessions[player] = {
		sessionId = sid,
		fishDef = fish,
		startedAt = os.clock(),
	}

	self.worldStateRemote:FireClient(player, "FishingStart", {
		sessionId = sid,
		fishId = fish.itemId,
		nameKey = fish.nameKey,
		rarity = fish.rarity,
		difficulty = fish.difficulty,
	})
end

function FishingService.finishCast(self: FishingService, player: Player, sessionId: number, success: boolean)
	local session = self.sessions[player]
	if not session or session.sessionId ~= sessionId then
		return
	end
	self.sessions[player] = nil

	-- Anti-exploit check: minimum reel time (1.2s)
	if not success or (os.clock() - session.startedAt) < 1.2 then
		self.worldStateRemote:FireClient(player, "Toast", { key = "toast.fish_escaped" })
		return
	end

	self.dataService:withPlayerLock(player, function()
		local profile = self.dataService:getProfile(player)
		if not profile then
			return
		end
		local fish = session.fishDef
		self.dataService:addItem(player, fish.itemId, 1)
		profile.Stats.TotalFishCaught += 1
		self.dataService:syncProfileToClient(player)
		self.worldStateRemote:FireClient(player, "Toast", {
			key = "toast.fish_caught",
			params = {
				nameKey = fish.nameKey,
				price = fish.sellPrice,
			},
		})
	end)
end

function FishingService.removePlayer(self: FishingService, player: Player)
	self.sessions[player] = nil
end

return FishingService
