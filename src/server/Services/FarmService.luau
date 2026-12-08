--!strict
--[[
	FarmService.luau
	Server-Authoritative Phase 1 Farming Service:
	- Plot-Local Sparse Grid (Tier 1: 10x10 starterBounds -> Tier 2: 16x14 full plot)
	- Zero-Tick Growth (timestamp-based via workspace:GetServerTimeNow(), watered +35% speed, Rain auto-water!)
	- Active Harvest Mutation Rolls (Golden 2.2x, Giant 2.5x, Rainbow 4.0x)
	- Multi-Harvest Crops (Strawberry, Tomato, Ancient Berry)
	- Neighbor Watering Co-op (Daily Cap 10/day, +1 Star Stamp ★, boosts friend's crop speed & mutation chance!)
]]

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local OverworldSpring = require(Shared.Maps.OverworldSpring)
local ItemRegistry = require(Shared.Data.ItemRegistry)

local DataServiceModule = require(script.Parent:WaitForChild("DataService"))
local PlotServiceModule = require(script.Parent:WaitForChild("PlotService"))
local WorldTimeServiceModule = require(script.Parent:WaitForChild("WorldTimeService"))

local T = OverworldSpring.TileIds

local WATER_DURATION_SEC = 180 -- 3 minutes of watered soil (+35% growth speed + mutation boost)
local NEIGHBOR_WATER_DAILY_CAP = 10

local FarmService = {}
FarmService.__index = FarmService

export type FarmService = typeof(setmetatable({} :: {
	dataService: DataServiceModule.DataService,
	plotService: PlotServiceModule.PlotService,
	worldTimeService: WorldTimeServiceModule.WorldTimeService,
	plotSyncRemote: RemoteEvent,
	worldStateRemote: RemoteEvent,
}, FarmService))

function FarmService.new(
	dataService: DataServiceModule.DataService,
	plotService: PlotServiceModule.PlotService,
	worldTimeService: WorldTimeServiceModule.WorldTimeService,
	plotSyncRemote: RemoteEvent,
	worldStateRemote: RemoteEvent
): FarmService
	return setmetatable({
		dataService = dataService,
		plotService = plotService,
		worldTimeService = worldTimeService,
		plotSyncRemote = plotSyncRemote,
		worldStateRemote = worldStateRemote,
	}, FarmService)
end

-- Checks if world tile (tx, ty) is a valid farmable tile inside plot for the given Tier
local function isTileFarmableInPlot(plot: OverworldSpring.PlotDef, tier: number, tx: number, ty: number): (boolean, string?)
	local b = plot.bounds
	-- Never allow tilling perimeter fence, house footprint, entrance, stall, sign, or dirt path
	if tx <= b.minX or tx >= b.maxX or ty <= b.minY or ty >= b.maxY then
		return false, "boundary"
	end
	local hf = plot.houseFootprint
	if tx >= hf.minX and tx <= hf.maxX and ty >= hf.minY and ty <= hf.maxY then
		return false, "house"
	end
	local tileId = OverworldSpring.GetTile(tx, ty)
	if tileId ~= T.Grass and tileId ~= T.GrassFlower and tileId ~= T.GrassTall and tileId ~= T.TilledSoil then
		return false, "blocked"
	end

	-- Tier 1 unlocks starterBounds (10x10); Tier 2 unlocks the full 16x14 interior!
	if tier < 2 then
		local sb = plot.starterBounds
		if tx < sb.minX or tx > sb.maxX or ty < sb.minY or ty > sb.maxY then
			return false, "locked_tier2"
		end
	end

	return true, nil
end

local function makeLocalKey(plot: OverworldSpring.PlotDef, tx: number, ty: number): string
	local lx = tx - plot.originX
	local ly = ty - plot.originY
	return tostring(ly * 16 + lx)
end

-- Broadcasts a single plot's live farm tiles to all clients (delta-friendly, tiny payload!)
function FarmService.broadcastPlotFarm(self: FarmService, plotId: number)
	local owner = self.plotService:getPlotOwner(plotId)
	local tilesPayload: { [string]: DataServiceModule.PlotTileState } = {}
	local tier = 1
	if owner then
		local profile = self.dataService:getProfile(owner.player)
		if profile then
			tilesPayload = profile.Plot.Tiles
			tier = profile.Plot.Tier
		end
	end
	self.plotSyncRemote:FireAllClients("FarmPlotSync", {
		plotId = plotId,
		tier = tier,
		tiles = tilesPayload,
	})
end

-- Sends all occupied plots' farm states to a newly joined client
function FarmService.sendAllFarmsToPlayer(self: FarmService, player: Player)
	for plotId = 1, OverworldSpring.MaxPlayers do
		local owner = self.plotService:getPlotOwner(plotId)
		if owner then
			local profile = self.dataService:getProfile(owner.player)
			if profile then
				self.plotSyncRemote:FireClient(player, "FarmPlotSync", {
					plotId = plotId,
					tier = profile.Plot.Tier,
					tiles = profile.Plot.Tiles,
				})
			end
		end
	end
end

local function rollHarvestMutation(wasWatered: boolean, neighborWatered: boolean): number
	local roll = math.random()
	local rainbowChance = 0.015 + (if neighborWatered then 0.015 else 0)
	local giantChance = 0.05 + (if wasWatered then 0.04 else 0) + (if neighborWatered then 0.06 else 0)
	local goldenChance = 0.08 + (if wasWatered then 0.06 else 0) + (if neighborWatered then 0.06 else 0)

	if roll < rainbowChance then
		return ItemRegistry.Mutations.Rainbow
	elseif roll < rainbowChance + giantChance then
		return ItemRegistry.Mutations.Giant
	elseif roll < rainbowChance + giantChance + goldenChance then
		return ItemRegistry.Mutations.Golden
	end
	return ItemRegistry.Mutations.None
end

-- Action: Till grass into farm soil on the player's own plot
function FarmService.tillTile(self: FarmService, player: Player, tx: number, ty: number)
	self.dataService:withPlayerLock(player, function()
		local plot = OverworldSpring.GetPlotAtTile(tx, ty)
		if not plot then
			return
		end
		local owner = self.plotService:getPlotOwner(plot.id)
		if not owner or owner.player ~= player then
			return
		end
		local profile = self.dataService:getProfile(player)
		if not profile then
			return
		end

		local ok, reason = isTileFarmableInPlot(plot, profile.Plot.Tier, tx, ty)
		if not ok then
			if reason == "locked_tier2" then
				self.worldStateRemote:FireClient(player, "Toast", { key = "toast.plot_locked_area" })
			end
			return
		end

		local key = makeLocalKey(plot, tx, ty)
		local existing = profile.Plot.Tiles[key]
		if existing and existing.tilled then
			return
		end

		profile.Plot.Tiles[key] = {
			tilled = true,
			cropId = nil,
			plantedAt = nil,
			wateredUntil = 0,
			neighborWatered = false,
			isRegrow = false,
			mutationId = 0,
		}
		self.dataService:markDirty(player)
		self:broadcastPlotFarm(plot.id)
		self.worldStateRemote:FireClient(player, "Toast", { key = "toast.tilled" })
	end)
end

-- Action: Plant a seed (seedId 101..110) on tilled soil (auto-tills valid grass for cozy UX!)
function FarmService.plantSeed(self: FarmService, player: Player, tx: number, ty: number, seedId: number)
	self.dataService:withPlayerLock(player, function()
		local cropDef = ItemRegistry.CropsBySeedId[seedId]
		if not cropDef then
			return
		end
		local plot = OverworldSpring.GetPlotAtTile(tx, ty)
		if not plot then
			return
		end
		local owner = self.plotService:getPlotOwner(plot.id)
		if not owner or owner.player ~= player then
			return
		end
		local profile = self.dataService:getProfile(player)
		if not profile then
			return
		end

		local ok, reason = isTileFarmableInPlot(plot, profile.Plot.Tier, tx, ty)
		if not ok then
			if reason == "locked_tier2" then
				self.worldStateRemote:FireClient(player, "Toast", { key = "toast.plot_locked_area" })
			end
			return
		end

		local key = makeLocalKey(plot, tx, ty)
		local tile = profile.Plot.Tiles[key]
		if tile and tile.cropId then
			return -- already occupied
		end

		if self.dataService:getItemCount(player, seedId) < 1 then
			self.worldStateRemote:FireClient(player, "Toast", { key = "toast.no_seed" })
			return
		end

		if not self.dataService:removeItem(player, seedId, 1) then
			return
		end

		local now = workspace:GetServerTimeNow()
		local wateredUntil = if tile and tile.wateredUntil and tile.wateredUntil > now then tile.wateredUntil else 0
		if self.worldTimeService:getIsRaining() then
			wateredUntil = math.max(wateredUntil, now + WATER_DURATION_SEC)
		end

		profile.Plot.Tiles[key] = {
			tilled = true,
			cropId = cropDef.cropId,
			plantedAt = now,
			wateredUntil = wateredUntil,
			neighborWatered = false,
			isRegrow = false,
			mutationId = 0,
		}
		self.dataService:markDirty(player)
		self:broadcastPlotFarm(plot.id)
		self.dataService:syncProfileToClient(player)
		self.worldStateRemote:FireClient(player, "Toast", {
			key = "toast.planted",
			params = { nameKey = cropDef.nameKey },
		})
	end)
end

-- Action: Water own crop OR Neighbor Watering (Daily Cap 10/day -> +1 Star Stamp ★!)
function FarmService.waterTile(self: FarmService, player: Player, tx: number, ty: number)
	self.dataService:withPlayerLock(player, function()
		local plot = OverworldSpring.GetPlotAtTile(tx, ty)
		if not plot then
			return
		end
		local owner = self.plotService:getPlotOwner(plot.id)
		if not owner then
			return
		end
		local ownerProfile = self.dataService:getProfile(owner.player)
		local actorProfile = self.dataService:getProfile(player)
		if not ownerProfile or not actorProfile then
			return
		end

		local key = makeLocalKey(plot, tx, ty)
		local tile = ownerProfile.Plot.Tiles[key]
		if not tile or not tile.tilled then
			return
		end

		local now = workspace:GetServerTimeNow()
		local isNeighbor = (owner.player ~= player)

		if isNeighbor then
			if not tile.cropId then
				return
			end
			if actorProfile.Daily.NeighborWaterCount >= NEIGHBOR_WATER_DAILY_CAP then
				self.worldStateRemote:FireClient(player, "Toast", { key = "toast.neighbor_cap" })
				return
			end
			if tile.neighborWatered then
				return
			end
			tile.wateredUntil = now + WATER_DURATION_SEC
			tile.neighborWatered = true
			actorProfile.Daily.NeighborWaterCount += 1
			self.dataService:addStarStamps(player, 1)
			self.dataService:markDirty(owner.player)
			self.dataService:markDirty(player)
			self:broadcastPlotFarm(plot.id)
			self.dataService:syncProfileToClient(player)
			self.worldStateRemote:FireClient(player, "Toast", {
				key = "toast.neighbor_watered",
				params = { count = actorProfile.Daily.NeighborWaterCount },
			})
		else
			tile.wateredUntil = now + WATER_DURATION_SEC
			self.dataService:markDirty(player)
			self:broadcastPlotFarm(plot.id)
			self.worldStateRemote:FireClient(player, "Toast", { key = "toast.watered" })
		end
	end)
end

-- Action: Harvest mature crop (validates Zero-Tick growth on server, rolls Mutation, handles regrow!)
function FarmService.harvestTile(self: FarmService, player: Player, tx: number, ty: number): boolean
	local harvested = false
	self.dataService:withPlayerLock(player, function()
		local plot = OverworldSpring.GetPlotAtTile(tx, ty)
		if not plot then
			return
		end
		local owner = self.plotService:getPlotOwner(plot.id)
		if not owner or owner.player ~= player then
			return
		end
		local profile = self.dataService:getProfile(player)
		if not profile then
			return
		end

		local key = makeLocalKey(plot, tx, ty)
		local tile = profile.Plot.Tiles[key]
		if not tile or not tile.cropId then
			return
		end

		local cropDef = ItemRegistry.CropsByCropId[tile.cropId]
		if not cropDef then
			return
		end

		local now = workspace:GetServerTimeNow()
		local progress = ItemRegistry.computeGrowthProgress(
			tile.cropId,
			tile.plantedAt or now,
			tile.wateredUntil or 0,
			now,
			self.worldTimeService:getIsRaining(),
			tile.isRegrow
		)
		if progress < 1 then
			return -- Not ripe yet
		end

		local wasWatered = ((tile.wateredUntil or 0) > (tile.plantedAt or 0)) or self.worldTimeService:getIsRaining()
		local mutId = rollHarvestMutation(wasWatered, tile.neighborWatered == true)
		local invKey = ItemRegistry.encodeInventoryKey(cropDef.cropId, mutId)
		self.dataService:addItem(player, invKey, 1)
		profile.Stats.TotalHarvested += 1

		if cropDef.regrowSec then
			-- Multi-harvest crop stays planted and begins regrowing!
			tile.plantedAt = now
			tile.isRegrow = true
			tile.neighborWatered = false
		else
			-- Single-harvest crop leaves tilled soil ready for the next seed!
			tile.cropId = nil
			tile.plantedAt = nil
			tile.neighborWatered = false
			tile.isRegrow = false
			tile.mutationId = 0
		end

		self.dataService:markDirty(player)
		self:broadcastPlotFarm(plot.id)
		self.dataService:syncProfileToClient(player)

		local mutInfo = ItemRegistry.MutationInfo[mutId] or ItemRegistry.MutationInfo[0]
		local toastKey = if mutId > 0 then "toast.harvested_jackpot" else "toast.harvested"
		self.worldStateRemote:FireClient(player, "Toast", {
			key = toastKey,
			params = {
				mutKey = mutInfo.nameKey,
				nameKey = cropDef.nameKey,
			},
		})
		harvested = true
	end)
	return harvested
end

return FarmService
