--!strict
--[[
	MovementService.luau
	Server-authoritative 2D movement validation (Speed Cap + Tile Collision against OverworldSpring)
	and 20Hz binary `buffer` snapshot replication via UnreliableRemoteEvent.
]]

local RunService = game:GetService("RunService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local EngineConfig = require(Shared.Config.EngineConfig)
local GridMath = require(Shared.Util.GridMath)
local NetProtocol = require(Shared.Net.NetProtocol)
local OverworldSpring = require(Shared.Maps.OverworldSpring)

local MovementService = {}
MovementService.__index = MovementService

export type PlayerMoveState = {
	player: Player,
	netKey: number,
	x: number,
	y: number,
	dir: number,
	animState: number,
	lastSeq: number,
	hasSeq: boolean,
	lastPacketTime: number,
}

export type MovementService = typeof(setmetatable({} :: {
	moveRemote: UnreliableRemoteEvent,
	worldStateRemote: RemoteEvent,
	statesByPlayer: { [Player]: PlayerMoveState },
	broadcastAccum: number,
	tickSeq: number,
	connections: { RBXScriptConnection },
}, MovementService))

local function isNewerSeq(seq: number, prev: number): boolean
	-- 16-bit wrapping sequence comparison
	local diff = bit32.band(seq - prev, 0xFFFF)
	return diff > 0 and diff < 0x8000
end

function MovementService.new(moveRemote: UnreliableRemoteEvent, worldStateRemote: RemoteEvent): MovementService
	local self = setmetatable({
		moveRemote = moveRemote,
		worldStateRemote = worldStateRemote,
		statesByPlayer = {},
		broadcastAccum = 0,
		tickSeq = 0,
		connections = {},
	}, MovementService)
	return self
end

function MovementService:addPlayer(player: Player, netKey: number, spawnX: number, spawnY: number)
	local state: PlayerMoveState = {
		player = player,
		netKey = netKey,
		x = spawnX,
		y = spawnY,
		dir = EngineConfig.Directions.Down,
		animState = EngineConfig.AnimStates.Idle,
		lastSeq = 0,
		hasSeq = false,
		lastPacketTime = os.clock(),
	}
	self.statesByPlayer[player] = state
	self.worldStateRemote:FireClient(player, "ForcePosition", {
		x = spawnX,
		y = spawnY,
		dir = state.dir,
	})
end

function MovementService:removePlayer(player: Player)
	self.statesByPlayer[player] = nil
end

function MovementService:getPosition(player: Player): (number?, number?)
	local st = self.statesByPlayer[player]
	if not st then
		return nil, nil
	end
	return st.x, st.y
end

function MovementService:sendPositionToPlayer(player: Player)
	local st = self.statesByPlayer[player]
	if not st then
		return
	end
	self.worldStateRemote:FireClient(player, "ForcePosition", {
		x = st.x,
		y = st.y,
		dir = st.dir,
	})
end

function MovementService:teleportPlayer(player: Player, targetX: number, targetY: number)
	local st = self.statesByPlayer[player]
	if not st then
		return
	end
	local safeX = math.clamp(targetX, EngineConfig.PlayerHitboxHalfW, OverworldSpring.Width - EngineConfig.PlayerHitboxHalfW)
	local safeY = math.clamp(targetY, EngineConfig.PlayerHitboxHalfH, OverworldSpring.Height - EngineConfig.PlayerHitboxHalfH)
	st.x = safeX
	st.y = safeY
	st.dir = EngineConfig.Directions.Down
	st.animState = EngineConfig.AnimStates.Idle
	st.lastPacketTime = os.clock()

	self.worldStateRemote:FireClient(player, "ForcePosition", {
		x = safeX,
		y = safeY,
		dir = st.dir,
	})
end

function MovementService:_handleClientPacket(player: Player, rawBuf: any)
	local st = self.statesByPlayer[player]
	if not st then
		return
	end
	local pkt = NetProtocol.unpackClientMove(rawBuf)
	if not pkt then
		return
	end

	-- Drop stale out-of-order unreliable packets
	if st.hasSeq and not isNewerSeq(pkt.seq, st.lastSeq) then
		return
	end
	st.hasSeq = true
	st.lastSeq = pkt.seq

	local now = os.clock()
	local dt = math.clamp(now - st.lastPacketTime, 0.015, 0.35)
	st.lastPacketTime = now

	-- Speed cap validation (prevents teleport/speed hacks while allowing jitter bursts)
	local dx = pkt.x - st.x
	local dy = pkt.y - st.y
	local dist = math.sqrt(dx * dx + dy * dy)
	local maxDist = EngineConfig.MoveSpeedTilesPerSec * dt * EngineConfig.MaxSpeedToleranceMultiplier + 0.35

	local proposedX = pkt.x
	local proposedY = pkt.y
	if dist > maxDist and dist > 0.0001 then
		local ratio = maxDist / dist
		proposedX = st.x + dx * ratio
		proposedY = st.y + dy * ratio
	end

	-- Authoritative 2D AABB vs Tile Collision against OverworldSpring
	local validX, validY = GridMath.resolveTileCollision(
		st.x,
		st.y,
		proposedX,
		proposedY,
		EngineConfig.PlayerHitboxHalfW,
		EngineConfig.PlayerHitboxHalfH,
		OverworldSpring.IsBlocked,
		OverworldSpring.Width,
		OverworldSpring.Height
	)

	st.x = validX
	st.y = validY
	st.dir = math.clamp(pkt.dir, 0, 3)
	st.animState = math.clamp(pkt.animState, 0, 2)

	-- If client diverged dramatically (exploit or stuck desync), send authoritative correction
	local errDx = pkt.x - validX
	local errDy = pkt.y - validY
	if (errDx * errDx + errDy * errDy) > (EngineConfig.ServerTeleportSnapThresholdTiles * EngineConfig.ServerTeleportSnapThresholdTiles) then
		self.worldStateRemote:FireClient(player, "ForcePosition", {
			x = validX,
			y = validY,
			dir = st.dir,
		})
	end
end

function MovementService:_broadcastSnapshot()
	local entities: { NetProtocol.SnapshotEntity } = {}
	for _, st in pairs(self.statesByPlayer) do
		table.insert(entities, {
			netKey = st.netKey,
			x = st.x,
			y = st.y,
			dir = st.dir,
			animState = st.animState,
		})
	end

	if #entities == 0 then
		return
	end

	self.tickSeq = (self.tickSeq + 1) % 65536
	local buf = NetProtocol.packSnapshot(entities, self.tickSeq)
	self.moveRemote:FireAllClients(buf)
end

function MovementService:start()
	table.insert(self.connections, self.moveRemote.OnServerEvent:Connect(function(player: Player, rawBuf: any)
		self:_handleClientPacket(player, rawBuf)
	end))

	table.insert(self.connections, RunService.Heartbeat:Connect(function(dt: number)
		self.broadcastAccum += dt
		if self.broadcastAccum >= EngineConfig.NetworkTickInterval then
			self.broadcastAccum -= EngineConfig.NetworkTickInterval
			if self.broadcastAccum > EngineConfig.NetworkTickInterval then
				self.broadcastAccum = 0
			end
			self:_broadcastSnapshot()
		end
	end))
end

function MovementService:stop()
	for _, conn in ipairs(self.connections) do
		conn:Disconnect()
	end
	table.clear(self.connections)
end

return MovementService
