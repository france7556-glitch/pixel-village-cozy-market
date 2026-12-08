--!strict
--[[
	NetProtocol.luau
	Binary Luau `buffer` codecs for ultra-compact 2D movement replication (~8-10 bytes/entity)
	and centralized RemoteEvent/UnreliableRemoteEvent creation & lookup.
]]

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local NetProtocol = {}

export type ClientMovePacket = {
	x: number,
	y: number,
	dir: number,
	animState: number,
	seq: number,
}

export type SnapshotEntity = {
	netKey: number,
	x: number,
	y: number,
	dir: number,
	animState: number,
}

export type RemoteSet = {
	Folder: Folder,
	MoveUnreliable: UnreliableRemoteEvent,
	PlotSync: RemoteEvent,
	ActionRequest: RemoteEvent,
	WorldState: RemoteEvent,
}

local FIXED_SCALE = 256 -- 1/256 tile precision (~1/16 virtual pixel), range 0..255.99 tiles
local CLIENT_MOVE_BYTES = 8
local SNAPSHOT_HEADER_BYTES = 2
local SNAPSHOT_ENTITY_BYTES = 8

local function encodeCoord(v: number): number
	return math.clamp(math.floor(v * FIXED_SCALE + 0.5), 0, 65535)
end

local function decodeCoord(fixed: number): number
	return fixed / FIXED_SCALE
end

--[[
	Packs a Client -> Server 2D movement update into an 8-byte buffer:
	  [0..1] u16 xFixed
	  [2..3] u16 yFixed
	  [4]    u8  dir (0..3)
	  [5]    u8  animState (0..2)
	  [6..7] u16 seq (wrapping)
]]
function NetProtocol.packClientMove(x: number, y: number, dir: number, animState: number, seq: number): buffer
	local buf = buffer.create(CLIENT_MOVE_BYTES)
	buffer.writeu16(buf, 0, encodeCoord(x))
	buffer.writeu16(buf, 2, encodeCoord(y))
	buffer.writeu8(buf, 4, bit32.band(dir, 0x03))
	buffer.writeu8(buf, 5, bit32.band(animState, 0x0F))
	buffer.writeu16(buf, 6, bit32.band(seq, 0xFFFF))
	return buf
end

function NetProtocol.unpackClientMove(buf: buffer): ClientMovePacket?
	if typeof(buf) ~= "buffer" or buffer.len(buf) < CLIENT_MOVE_BYTES then
		return nil
	end
	return {
		x = decodeCoord(buffer.readu16(buf, 0)),
		y = decodeCoord(buffer.readu16(buf, 2)),
		dir = bit32.band(buffer.readu8(buf, 4), 0x03),
		animState = bit32.band(buffer.readu8(buf, 5), 0x0F),
		seq = buffer.readu16(buf, 6),
	}
end

--[[
	Packs a Server -> Client batch snapshot for N entities into (2 + N*8) bytes:
	  Header:
	    [0] u8 count (0..255)
	    [1] u8 reserved/flags
	  Per entity (8 bytes):
	    [+0] u8  netKey (1..255 session key mapped to UserId in PlotSync)
	    [+1] u8  packedFlags (low 4 bits = dir, high 4 bits = animState)
	    [+2] u16 xFixed
	    [+4] u16 yFixed
	    [+6] u16 reserved/serverTickLow
]]
function NetProtocol.packSnapshot(entities: { SnapshotEntity }, tickSeq: number?): buffer
	local count = math.min(#entities, 255)
	local buf = buffer.create(SNAPSHOT_HEADER_BYTES + count * SNAPSHOT_ENTITY_BYTES)
	buffer.writeu8(buf, 0, count)
	buffer.writeu8(buf, 1, bit32.band(tickSeq or 0, 0xFF))

	local offset = SNAPSHOT_HEADER_BYTES
	local tick16 = bit32.band(tickSeq or 0, 0xFFFF)
	for i = 1, count do
		local ent = entities[i]
		local flags = bit32.bor(
			bit32.band(ent.dir, 0x0F),
			bit32.lshift(bit32.band(ent.animState, 0x0F), 4)
		)
		buffer.writeu8(buf, offset, bit32.band(ent.netKey, 0xFF))
		buffer.writeu8(buf, offset + 1, flags)
		buffer.writeu16(buf, offset + 2, encodeCoord(ent.x))
		buffer.writeu16(buf, offset + 4, encodeCoord(ent.y))
		buffer.writeu16(buf, offset + 6, tick16)
		offset += SNAPSHOT_ENTITY_BYTES
	end

	return buf
end

function NetProtocol.unpackSnapshot(buf: buffer): { SnapshotEntity }
	local results: { SnapshotEntity } = {}
	if typeof(buf) ~= "buffer" or buffer.len(buf) < SNAPSHOT_HEADER_BYTES then
		return results
	end

	local count = buffer.readu8(buf, 0)
	local maxFit = math.floor((buffer.len(buf) - SNAPSHOT_HEADER_BYTES) / SNAPSHOT_ENTITY_BYTES)
	local safeCount = math.min(count, maxFit)

	local offset = SNAPSHOT_HEADER_BYTES
	for i = 1, safeCount do
		local netKey = buffer.readu8(buf, offset)
		local flags = buffer.readu8(buf, offset + 1)
		local x = decodeCoord(buffer.readu16(buf, offset + 2))
		local y = decodeCoord(buffer.readu16(buf, offset + 4))
		results[i] = {
			netKey = netKey,
			x = x,
			y = y,
			dir = bit32.band(flags, 0x0F),
			animState = bit32.rshift(flags, 4),
		}
		offset += SNAPSHOT_ENTITY_BYTES
	end

	return results
end

local REMOTES_FOLDER_NAME = "Remotes"

local function ensureChild(parent: Instance, name: string, className: string): Instance
	local existing = parent:FindFirstChild(name)
	if existing and existing.ClassName == className then
		return existing
	end
	if existing then
		existing:Destroy()
	end
	local inst = Instance.new(className)
	inst.Name = name
	inst.Parent = parent
	return inst
end

function NetProtocol.ensureServerRemotes(): RemoteSet
	local folder = ensureChild(ReplicatedStorage, REMOTES_FOLDER_NAME, "Folder") :: Folder
	local moveUnreliable = ensureChild(folder, "MoveUnreliable", "UnreliableRemoteEvent") :: UnreliableRemoteEvent
	local plotSync = ensureChild(folder, "PlotSync", "RemoteEvent") :: RemoteEvent
	local actionRequest = ensureChild(folder, "ActionRequest", "RemoteEvent") :: RemoteEvent
	local worldState = ensureChild(folder, "WorldState", "RemoteEvent") :: RemoteEvent

	return {
		Folder = folder,
		MoveUnreliable = moveUnreliable,
		PlotSync = plotSync,
		ActionRequest = actionRequest,
		WorldState = worldState,
	}
end

function NetProtocol.waitForClientRemotes(): RemoteSet
	local folder = ReplicatedStorage:WaitForChild(REMOTES_FOLDER_NAME) :: Folder
	local moveUnreliable = folder:WaitForChild("MoveUnreliable") :: UnreliableRemoteEvent
	local plotSync = folder:WaitForChild("PlotSync") :: RemoteEvent
	local actionRequest = folder:WaitForChild("ActionRequest") :: RemoteEvent
	local worldState = folder:WaitForChild("WorldState") :: RemoteEvent

	return {
		Folder = folder,
		MoveUnreliable = moveUnreliable,
		PlotSync = plotSync,
		ActionRequest = actionRequest,
		WorldState = worldState,
	}
end

return NetProtocol
