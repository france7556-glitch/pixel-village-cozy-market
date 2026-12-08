--!strict
--[[
	Main.server.luau
	Server entry point for Pixel Village: Cozy Market [2D] (Phase 0 Tech Spike).
	- Enforces Pure 2D mode: Players.CharacterAutoLoads = false
	- Boots PlotService, MovementService, WorldTimeService
	- Handles server-validated ActionRequests (HomeTeleport, ToggleRain, AdvanceTime, InteractTile)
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
local PlotServiceModule = require(Services:WaitForChild("PlotService"))
local MovementServiceModule = require(Services:WaitForChild("MovementService"))
local WorldTimeServiceModule = require(Services:WaitForChild("WorldTimeService"))

local remotes = NetProtocol.ensureServerRemotes()
local plotService = PlotServiceModule.new(remotes.PlotSync)
local movementService = MovementServiceModule.new(remotes.MoveUnreliable, remotes.WorldState)
local worldTimeService = WorldTimeServiceModule.new(remotes.WorldState)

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
	local spawnX, spawnY = plotService:getSpawnWorldPos(player)
	movementService:addPlayer(player, record.netKey, spawnX, spawnY)
	worldTimeService:sendToPlayer(player)
end

local function onPlayerRemoving(player: Player)
	lastActionClock[player] = nil
	lastHomeTeleportClock[player] = nil
	sentWelcomePlotToast[player] = nil
	movementService:removePlayer(player)
	plotService:unregisterPlayer(player)
end

local function resolveInteractableFeedback(player: Player, tx: number, ty: number): (string?, { [string]: any }?)
	-- 1. Check global OverworldSpring interactables (shops, fountain, market stalls, fishing, hooks)
	local bestDef: OverworldSpring.InteractableDef? = nil
	local bestDistSq = 999
	for _, def in ipairs(OverworldSpring.Interactables) do
		local dx = def.tileX - tx
		local dy = def.tileY - ty
		local dSq = dx * dx + dy * dy
		if dSq <= 2.25 and dSq < bestDistSq then
			bestDistSq = dSq
			bestDef = def
		end
	end

	if bestDef then
		if bestDef.kind == "Hook" then
			return "prompt.coming_soon", { nameKey = bestDef.labelKey }
		end
		local stallIdStr = string.match(bestDef.id, "^market_stall_(%d+)$")
		if stallIdStr then
			return "toast.phase0_interact", { labelKey = bestDef.labelKey, id = tonumber(stallIdStr) or 1 }
		end
		return "toast.phase0_interact", { labelKey = bestDef.labelKey }
	end

	-- 2. Check plot-specific interactables (starter crops, roadside stall, sign, shared gate, backyard hook)
	local plot = OverworldSpring.GetPlotAtTile(tx, ty)
	if plot then
		for _, cropTile in ipairs(plot.starterCropTiles) do
			if cropTile.x == tx and cropTile.y == ty then
				return "toast.phase0_interact", { labelKey = "prompt.harvest" }
			end
		end
		if (tx == plot.stallTile.x or tx == plot.stallTile.x + 1) and ty == plot.stallTile.y then
			return "toast.phase0_interact", { labelKey = "plot.roadside_stall" }
		end
		if tx == plot.signTile.x and ty == plot.signTile.y then
			local owner = plotService:getPlotOwner(plot.id)
			if owner and owner.player == player then
				return "toast.phase0_interact", { labelKey = "plot.your_farm", id = plot.id }
			elseif owner then
				return "toast.phase0_interact", { labelKey = "plot.owner_sign", ownerName = owner.displayName }
			else
				return "toast.phase0_interact", { labelKey = "plot.for_sale" }
			end
		end
		for _, gate in ipairs(plot.sharedGateTiles) do
			if gate.x == tx and gate.y == ty then
				return "toast.phase0_interact", { labelKey = "plot.shared_gate" }
			end
		end
		if tx == plot.backyardHookTile.x and ty == plot.backyardHookTile.y then
			return "prompt.coming_soon", { nameKey = "hook.backyard_tier3" }
		end
	end

	-- 3. Fallback generic interactable tile (e.g. shallow river water, house door)
	if OverworldSpring.IsInteractable(tx, ty) then
		local tileId = OverworldSpring.GetTile(tx, ty)
		if tileId == OverworldSpring.TileIds.WaterShallow then
			return "toast.phase0_interact", { labelKey = "prompt.fish" }
		end
		return "toast.phase0_interact", { labelKey = "prompt.interact" }
	end

	return nil, nil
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
		sendPlotAssignedToast(player)
		return
	end

	-- Basic anti-spam rate limit (150ms)
	local now = os.clock()
	local prev = lastActionClock[player] or 0
	if now - prev < 0.15 then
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
		remotes.WorldState:FireClient(player, "Toast", {
			key = "toast.teleported_home",
		})
	elseif actionName == "ToggleRain" then
		local isRaining = worldTimeService:toggleRain()
		remotes.WorldState:FireAllClients("Toast", {
			key = if isRaining then "toast.rain_started" else "toast.rain_stopped",
		})
	elseif actionName == "AdvanceTime" then
		worldTimeService:advancePhase()
	elseif actionName == "InteractTile" then
		if typeof(payload) ~= "table" then
			return
		end
		local tx = payload.tx
		local ty = payload.ty
		if typeof(tx) ~= "number" or typeof(ty) ~= "number" then
			return
		end
		tx = math.floor(tx)
		ty = math.floor(ty)
		if tx < 1 or tx > OverworldSpring.Width or ty < 1 or ty > OverworldSpring.Height then
			return
		end

		-- Authoritative proximity check on Server
		local px, py = movementService:getPosition(player)
		if not px or not py then
			return
		end
		local distSq = (px - (tx - 0.5)) ^ 2 + (py - (ty - 0.5)) ^ 2
		if distSq > 4.2 * 4.2 then
			return
		end

		local toastKey, toastParams = resolveInteractableFeedback(player, tx, ty)
		if toastKey then
			remotes.WorldState:FireClient(player, "Toast", {
				key = toastKey,
				params = toastParams,
			})
		end
	end
end)

Players.PlayerAdded:Connect(onPlayerAdded)
Players.PlayerRemoving:Connect(onPlayerRemoving)

-- Boot services
worldTimeService:start()
movementService:start()

-- Handle players who joined before script finished initializing
for _, existingPlayer in ipairs(Players:GetPlayers()) do
	task.spawn(onPlayerAdded, existingPlayer)
end
