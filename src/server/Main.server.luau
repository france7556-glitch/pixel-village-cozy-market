--!strict
--[[
	Main.server.luau
	Server entry point for Pixel Village: Cozy Market [2D] (Phase 1 — Core Cozy Farm, Fishing, Shops & Save).
	- Enforces Pure 2D mode: Players.CharacterAutoLoads = false
	- Boots DataService, PlotService, MovementService, WorldTimeService, FarmService, ShopService, FishingService
	- Handles all server-validated ActionRequests with rate limiting & proximity checks
]]

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

-- True 2D Guardrail: Never spawn 3D Roblox character models on the overworld
Players.CharacterAutoLoads = false

local Shared = ReplicatedStorage:WaitForChild("Shared")
local EngineConfig = require(Shared.Config.EngineConfig)
local NetProtocol = require(Shared.Net.NetProtocol)
local OverworldSpring = require(Shared.Maps.OverworldSpring)

local Services = script.Parent:WaitForChild("Services")
local DataServiceModule = require(Services:WaitForChild("DataService"))
local PlotServiceModule = require(Services:WaitForChild("PlotService"))
local MovementServiceModule = require(Services:WaitForChild("MovementService"))
local WorldTimeServiceModule = require(Services:WaitForChild("WorldTimeService"))
local FarmServiceModule = require(Services:WaitForChild("FarmService"))
local ShopServiceModule = require(Services:WaitForChild("ShopService"))
local FishingServiceModule = require(Services:WaitForChild("FishingService"))

local remotes = NetProtocol.ensureServerRemotes()
local dataService = DataServiceModule.new(remotes.WorldState)
local plotService = PlotServiceModule.new(remotes.PlotSync)
local movementService = MovementServiceModule.new(remotes.MoveUnreliable, remotes.WorldState)
local worldTimeService = WorldTimeServiceModule.new(remotes.WorldState)
local farmService = FarmServiceModule.new(dataService, plotService, worldTimeService, remotes.PlotSync, remotes.WorldState)
local shopService = ShopServiceModule.new(dataService, farmService, plotService, remotes.WorldState)
local fishingService = FishingServiceModule.new(dataService, movementService, worldTimeService, remotes.WorldState)

-- Per-player rate limiters & ready flags
local lastActionClock: { [Player]: number } = {}
local lastHomeTeleportClock: { [Player]: number } = {}
local sentWelcomePlotToast: { [Player]: boolean } = {}

local function sendPlotAssignedToast(player: Player)
	if sentWelcomePlotToast[player] then
		return
	end
	local record = plotService:getRecord(player)
	if record and record.plotId then
		local plot = OverworldSpring.GetPlotById(record.plotId)
		if plot then
			sentWelcomePlotToast[player] = true
			remotes.WorldState:FireClient(player, "Toast", {
				key = "toast.plot_assigned",
				params = {
					id = plot.id,
					zoneKey = plot.wingZoneKey,
				},
			})
		end
	end
end

local function onPlayerAdded(player: Player)
	local record = plotService:registerPlayer(player)
	dataService:loadProfile(player, record.plotId)
	local spawnX, spawnY = plotService:getSpawnWorldPos(player)
	movementService:addPlayer(player, record.netKey, spawnX, spawnY)
	worldTimeService:sendToPlayer(player)
	if record.plotId then
		farmService:broadcastPlotFarm(record.plotId)
	end
end

local function onPlayerRemoving(player: Player)
	local rec = plotService:getRecord(player)
	local freedPlotId = if rec then rec.plotId else nil

	lastActionClock[player] = nil
	lastHomeTeleportClock[player] = nil
	sentWelcomePlotToast[player] = nil

	fishingService:removePlayer(player)
	dataService:unloadProfile(player)
	movementService:removePlayer(player)
	plotService:unregisterPlayer(player)

	if freedPlotId then
		farmService:broadcastPlotFarm(freedPlotId)
	end
end

local function isNearTile(player: Player, tx: number, ty: number, maxDist: number): boolean
	local px, py = movementService:getPosition(player)
	if not px or not py then
		return false
	end
	local distSq = (px - (tx - 0.5)) ^ 2 + (py - (ty - 0.5)) ^ 2
	return distSq <= maxDist * maxDist
end

local function handleSmartInteract(player: Player, tx: number, ty: number)
	-- 1. Try harvesting a mature crop on the player's own plot first!
	if farmService:harvestTile(player, tx, ty) then
		return
	end

	-- 2. Check global OverworldSpring interactables (shops, town board, fountain, fishing, hooks)
	local bestDef: OverworldSpring.InteractableDef? = nil
	local bestDistSq = 999
	for _, def in ipairs(OverworldSpring.Interactables) do
		local dx = def.tileX - tx
		local dy = def.tileY - ty
		local dSq = dx * dx + dy * dy
		if dSq <= 2.5 and dSq < bestDistSq then
			bestDistSq = dSq
			bestDef = def
		end
	end

	if bestDef then
		if bestDef.id == "shop_general" then
			dataService:syncProfileToClient(player)
			remotes.WorldState:FireClient(player, "OpenUI", { kind = "GeneralStore" })
			return
		elseif bestDef.id == "shop_carpenter" then
			dataService:syncProfileToClient(player)
			remotes.WorldState:FireClient(player, "OpenUI", { kind = "Carpenter" })
			return
		elseif bestDef.id == "town_board" then
			dataService:syncProfileToClient(player)
			remotes.WorldState:FireClient(player, "OpenUI", { kind = "TownBoard" })
			return
		elseif bestDef.kind == "Fishing" then
			fishingService:startCast(player)
			return
		elseif bestDef.kind == "Hook" then
			remotes.WorldState:FireClient(player, "Toast", {
				key = "prompt.coming_soon",
				params = { nameKey = bestDef.labelKey },
			})
			return
		end
		local stallIdStr = string.match(bestDef.id, "^market_stall_(%d+)$")
		if stallIdStr then
			-- Phase 1: Town Square Stalls also allow quick-selling until Phase 2 P2P listings arrive
			dataService:syncProfileToClient(player)
			remotes.WorldState:FireClient(player, "OpenUI", { kind = "Roadside" })
			return
		end
		remotes.WorldState:FireClient(player, "Toast", {
			key = "toast.phase0_interact",
			params = { labelKey = bestDef.labelKey },
		})
		return
	end

	-- 3. Check plot-specific interactables (roadside stall, sign, shared gate, backyard hook)
	local plot = OverworldSpring.GetPlotAtTile(tx, ty)
	if plot then
		if (tx == plot.stallTile.x or tx == plot.stallTile.x + 1) and ty == plot.stallTile.y then
			dataService:syncProfileToClient(player)
			remotes.WorldState:FireClient(player, "OpenUI", { kind = "Roadside" })
			return
		end
		if tx == plot.signTile.x and ty == plot.signTile.y then
			local owner = plotService:getPlotOwner(plot.id)
			if owner and owner.player == player then
				remotes.WorldState:FireClient(player, "Toast", { key = "plot.your_farm", params = { id = plot.id } })
			elseif owner then
				remotes.WorldState:FireClient(player, "Toast", { key = "plot.owner_sign", params = { name = owner.displayName } })
			else
				remotes.WorldState:FireClient(player, "Toast", { key = "plot.for_sale" })
			end
			return
		end
		for _, gate in ipairs(plot.sharedGateTiles) do
			if gate.x == tx and gate.y == ty then
				remotes.WorldState:FireClient(player, "Toast", { key = "plot.shared_gate" })
				return
			end
		end
		if tx == plot.backyardHookTile.x and ty == plot.backyardHookTile.y then
			remotes.WorldState:FireClient(player, "Toast", {
				key = "prompt.coming_soon",
				params = { nameKey = "hook.backyard_tier3" },
			})
			return
		end
	end

	-- 4. Shallow river / ocean water -> start fishing!
	local tileId = OverworldSpring.GetTile(tx, ty)
	if tileId == OverworldSpring.TileIds.WaterShallow or tileId == OverworldSpring.TileIds.PierWood then
		fishingService:startCast(player)
	end
end

remotes.ActionRequest.OnServerEvent:Connect(function(player: Player, actionName: any, payload: any)
	if typeof(actionName) ~= "string" then
		return
	end

	-- Deterministic client hydration handshake (avoids join-time RemoteEvent race)
	if actionName == "ClientReady" then
		if not plotService:getRecord(player) then
			onPlayerAdded(player)
		end
		plotService:sendToPlayer(player)
		movementService:sendPositionToPlayer(player)
		worldTimeService:sendToPlayer(player)
		farmService:sendAllFarmsToPlayer(player)
		dataService:syncProfileToClient(player)
		sendPlotAssignedToast(player)
		return
	end

	-- Basic anti-spam rate limit (120ms)
	local now = os.clock()
	local prev = lastActionClock[player] or 0
	if now - prev < 0.12 then
		return
	end
	lastActionClock[player] = now

	if actionName == "HomeTeleport" then
		local prevTp = lastHomeTeleportClock[player] or 0
		if now - prevTp < EngineConfig.HomeTeleportCooldownSec then
			return
		end
		lastHomeTeleportClock[player] = now
		local spawnX, spawnY = plotService:getSpawnWorldPos(player)
		movementService:teleportPlayer(player, spawnX, spawnY)
		remotes.WorldState:FireClient(player, "Toast", { key = "toast.teleported_home" })
	elseif actionName == "ToggleRain" then
		local isRaining = worldTimeService:toggleRain()
		remotes.WorldState:FireAllClients("Toast", {
			key = if isRaining then "toast.rain_started" else "toast.rain_stopped",
		})
	elseif actionName == "AdvanceTime" then
		worldTimeService:advancePhase()
	elseif actionName == "InteractTile" then
		if typeof(payload) ~= "table" or typeof(payload.tx) ~= "number" or typeof(payload.ty) ~= "number" then
			return
		end
		local tx = math.floor(payload.tx)
		local ty = math.floor(payload.ty)
		if tx < 1 or tx > OverworldSpring.Width or ty < 1 or ty > OverworldSpring.Height then
			return
		end
		if not isNearTile(player, tx, ty, 4.5) then
			return
		end
		handleSmartInteract(player, tx, ty)
	elseif actionName == "TillTile" then
		if typeof(payload) ~= "table" or typeof(payload.tx) ~= "number" or typeof(payload.ty) ~= "number" then
			return
		end
		local tx, ty = math.floor(payload.tx), math.floor(payload.ty)
		if isNearTile(player, tx, ty, 4.5) then
			farmService:tillTile(player, tx, ty)
		end
	elseif actionName == "PlantSeed" then
		if typeof(payload) ~= "table" or typeof(payload.tx) ~= "number" or typeof(payload.ty) ~= "number" or typeof(payload.seedId) ~= "number" then
			return
		end
		local tx, ty = math.floor(payload.tx), math.floor(payload.ty)
		if isNearTile(player, tx, ty, 4.5) then
			farmService:plantSeed(player, tx, ty, math.floor(payload.seedId))
		end
	elseif actionName == "WaterTile" then
		if typeof(payload) ~= "table" or typeof(payload.tx) ~= "number" or typeof(payload.ty) ~= "number" then
			return
		end
		local tx, ty = math.floor(payload.tx), math.floor(payload.ty)
		if isNearTile(player, tx, ty, 4.5) then
			farmService:waterTile(player, tx, ty)
		end
	elseif actionName == "HarvestTile" then
		if typeof(payload) ~= "table" or typeof(payload.tx) ~= "number" or typeof(payload.ty) ~= "number" then
			return
		end
		local tx, ty = math.floor(payload.tx), math.floor(payload.ty)
		if isNearTile(player, tx, ty, 4.5) then
			farmService:harvestTile(player, tx, ty)
		end
	elseif actionName == "BuySeed" then
		if typeof(payload) ~= "table" or typeof(payload.seedId) ~= "number" then
			return
		end
		local qty = if typeof(payload.qty) == "number" then math.floor(payload.qty) else 1
		shopService:buySeed(player, math.floor(payload.seedId), qty)
	elseif actionName == "SellItem" then
		if typeof(payload) ~= "table" or typeof(payload.invKey) ~= "number" then
			return
		end
		local qty = if typeof(payload.qty) == "number" then math.floor(payload.qty) else nil
		shopService:sellItem(player, math.floor(payload.invKey), qty)
	elseif actionName == "SellAllProduce" then
		shopService:sellAllProduce(player)
	elseif actionName == "DeliverOrder" then
		if typeof(payload) ~= "table" or typeof(payload.orderIdx) ~= "number" then
			return
		end
		shopService:deliverOrder(player, math.floor(payload.orderIdx))
	elseif actionName == "PurchaseUpgrade" then
		if typeof(payload) ~= "table" or typeof(payload.kind) ~= "string" then
			return
		end
		shopService:purchaseUpgrade(player, payload.kind)
	elseif actionName == "StartFishing" then
		fishingService:startCast(player)
	elseif actionName == "FinishFishing" then
		if typeof(payload) ~= "table" or typeof(payload.sessionId) ~= "number" or typeof(payload.success) ~= "boolean" then
			return
		end
		fishingService:finishCast(player, math.floor(payload.sessionId), payload.success)
	end
end)

Players.PlayerAdded:Connect(onPlayerAdded)
Players.PlayerRemoving:Connect(onPlayerRemoving)

-- Boot services
dataService:start()
worldTimeService:start()
movementService:start()

-- Handle players who joined before script finished initializing
for _, existingPlayer in ipairs(Players:GetPlayers()) do
	task.spawn(onPlayerAdded, existingPlayer)
end
