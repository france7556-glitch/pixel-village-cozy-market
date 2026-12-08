--!strict
--[[
	WorldTimeService.luau
	Server-authoritative Day/Night clock & Weather (Rain) synchronization service.
	15 real minutes per in-game day; exposes dev phase jump & rain toggle for Phase 0 testing.
]]

local RunService = game:GetService("RunService")

local Shared = game:GetService("ReplicatedStorage"):WaitForChild("Shared")
local EngineConfig = require(Shared.Config.EngineConfig)

local WorldTimeService = {}
WorldTimeService.__index = WorldTimeService

export type DayPhase = "Morning" | "Day" | "Evening" | "Night"

export type WorldTimeSnapshot = {
	normalizedTime: number,
	dayNumber: number,
	phase: DayPhase,
	isRaining: boolean,
	dayLengthSeconds: number,
	serverTime: number,
}

export type WorldTimeService = typeof(setmetatable({} :: {
	worldStateRemote: RemoteEvent,
	normalizedTime: number,
	dayNumber: number,
	isRaining: boolean,
	timeScale: number,
	broadcastAccum: number,
	heartbeatConn: RBXScriptConnection?,
}, WorldTimeService))

local BROADCAST_INTERVAL_SEC = 5.0

local PHASE_PRESETS: { number } = {
	0.30, -- Morning (~07:12)
	0.52, -- Day (~12:28)
	0.75, -- Evening (~18:00)
	0.92, -- Night (~22:05)
}

function WorldTimeService.getPhaseForTime(t: number): DayPhase
	local wrapped = t % 1
	if wrapped >= 0.22 and wrapped < 0.42 then
		return "Morning"
	elseif wrapped >= 0.42 and wrapped < 0.68 then
		return "Day"
	elseif wrapped >= 0.68 and wrapped < 0.82 then
		return "Evening"
	else
		return "Night"
	end
end

function WorldTimeService.new(worldStateRemote: RemoteEvent): WorldTimeService
	local self = setmetatable({
		worldStateRemote = worldStateRemote,
		normalizedTime = EngineConfig.InitialNormalizedTime,
		dayNumber = 1,
		isRaining = false,
		timeScale = 1.0,
		broadcastAccum = 0,
		heartbeatConn = nil,
	}, WorldTimeService)
	return self
end

function WorldTimeService:getState(): WorldTimeSnapshot
	return {
		normalizedTime = self.normalizedTime,
		dayNumber = self.dayNumber,
		phase = WorldTimeService.getPhaseForTime(self.normalizedTime),
		isRaining = self.isRaining,
		dayLengthSeconds = EngineConfig.DayLengthSeconds,
		serverTime = workspace:GetServerTimeNow(),
	}
end

function WorldTimeService:broadcastAll()
	self.worldStateRemote:FireAllClients("WorldState", self:getState())
end

function WorldTimeService:sendToPlayer(player: Player)
	self.worldStateRemote:FireClient(player, "WorldState", self:getState())
end

function WorldTimeService:getIsRaining(): boolean
	return self.isRaining
end

function WorldTimeService:getClockHours(): number
	return (self.normalizedTime % 1) * 24
end

function WorldTimeService:toggleRain(): boolean
	self.isRaining = not self.isRaining
	self:broadcastAll()
	return self.isRaining
end

function WorldTimeService:advancePhase(): number
	local cur = self.normalizedTime % 1
	local nextTime = PHASE_PRESETS[1]
	local wrappedDay = true
	for _, preset in ipairs(PHASE_PRESETS) do
		if preset > cur + 0.04 then
			nextTime = preset
			wrappedDay = false
			break
		end
	end
	if wrappedDay then
		self.dayNumber += 1
	end
	self.normalizedTime = nextTime
	self:broadcastAll()
	return self.normalizedTime
end

function WorldTimeService:setNormalizedTime(t: number)
	self.normalizedTime = t % 1
	self:broadcastAll()
end

function WorldTimeService:start()
	if self.heartbeatConn then
		return
	end
	self.heartbeatConn = RunService.Heartbeat:Connect(function(dt: number)
		local deltaDays = (dt * self.timeScale) / EngineConfig.DayLengthSeconds
		self.normalizedTime += deltaDays
		if self.normalizedTime >= 1 then
			self.normalizedTime -= 1
			self.dayNumber += 1
		end

		self.broadcastAccum += dt
		if self.broadcastAccum >= BROADCAST_INTERVAL_SEC then
			self.broadcastAccum = 0
			self:broadcastAll()
		end
	end)
end

function WorldTimeService:stop()
	if self.heartbeatConn then
		self.heartbeatConn:Disconnect()
		self.heartbeatConn = nil
	end
end

return WorldTimeService
