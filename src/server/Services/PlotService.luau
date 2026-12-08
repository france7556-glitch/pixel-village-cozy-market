--!strict
--[[
	PlotService.luau
	Manages 8 seamless Plot assignments with Friend-Proximity Neighbor Matching
	(4 twin pairs sharing Shared Garden Gates + inner Town-Square priority order)
	and Auto-Color Avatar Sync via Players:GetHumanoidDescriptionFromUserIdAsync.
]]

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Palette8Bit = require(Shared.Config.Palette8Bit)
local OverworldSpring = require(Shared.Maps.OverworldSpring)

local PlotService = {}
PlotService.__index = PlotService

export type PaperDollAppearance = {
	skinColor: Color3,
	hairColor: Color3,
	shirtColor: Color3,
	pantsColor: Color3,
	roofTint: Color3,
}

export type PlayerRecord = {
	player: Player,
	userId: number,
	displayName: string,
	netKey: number,
	plotId: number?,
	appearance: PaperDollAppearance,
}

export type SerializedPlayerInfo = {
	userId: number,
	displayName: string,
	netKey: number,
	plotId: number?,
	skinColor: Color3,
	hairColor: Color3,
	shirtColor: Color3,
	pantsColor: Color3,
	roofTint: Color3,
}

export type PlotSyncPayload = {
	players: { SerializedPlayerInfo }, -- Dense array (safe for Roblox RemoteEvent serialization)
}

export type PlotService = typeof(setmetatable({} :: {
	plotSyncRemote: RemoteEvent,
	recordsByPlayer: { [Player]: PlayerRecord },
	recordsByNetKey: { [number]: PlayerRecord },
	plotOwners: { [number]: PlayerRecord }, -- plotId (1..8) -> record
	nextNetKey: number,
}, PlotService))

local function pickSwatch(list: { Color3 }, seed: number): Color3
	local idx = (math.abs(seed) % #list) + 1
	return list[idx]
end

local function buildFallbackAppearance(userId: number, plotId: number?): PaperDollAppearance
	local swatches = Palette8Bit.CharacterSwatches
	local s = math.abs(userId)
	local roofIdx = ((plotId or 1) - 1) % #swatches.RoofTints + 1
	return {
		skinColor = pickSwatch(swatches.SkinTones, s),
		hairColor = pickSwatch(swatches.HairColors, math.floor(s / 7) + 3),
		shirtColor = pickSwatch(swatches.OutfitColors, math.floor(s / 13) + 5),
		pantsColor = pickSwatch(swatches.OutfitColors, math.floor(s / 29) + 11),
		roofTint = swatches.RoofTints[roofIdx],
	}
end

local function isNearBlackOrWhite(c: Color3): boolean
	local lum = 0.299 * c.R + 0.587 * c.G + 0.114 * c.B
	return lum < 0.08 or lum > 0.95
end

local function safeAreFriends(p1: Player, p2: Player): boolean
	if p1 == p2 or p1.UserId <= 0 or p2.UserId <= 0 then
		return false
	end
	local ok, result = pcall(function()
		return p1:IsFriendsWith(p2.UserId)
	end)
	return ok and result == true
end

function PlotService.new(plotSyncRemote: RemoteEvent): PlotService
	local self = setmetatable({
		plotSyncRemote = plotSyncRemote,
		recordsByPlayer = {},
		recordsByNetKey = {},
		plotOwners = {},
		nextNetKey = 1,
	}, PlotService)
	return self
end

function PlotService:_allocateNetKey(): number
	for _ = 1, 254 do
		local candidate = self.nextNetKey
		self.nextNetKey = (self.nextNetKey % 254) + 1
		if self.recordsByNetKey[candidate] == nil then
			return candidate
		end
	end
	return 255
end

function PlotService:_choosePlotForPlayer(player: Player): number?
	-- 1. Twin-pair Friend-Proximity Matching (share a Shared Garden Gate!)
	local friendWings: { [string]: boolean } = {}
	for otherPlayer, otherRecord in pairs(self.recordsByPlayer) do
		local otherPlotId = otherRecord.plotId
		if otherPlotId and safeAreFriends(player, otherPlayer) then
			local otherPlot = OverworldSpring.GetPlotById(otherPlotId)
			if otherPlot then
				friendWings[otherPlot.wing] = true
				local twinId = otherPlot.pairId
				if self.plotOwners[twinId] == nil then
					return twinId
				end
			end
		end
	end

	-- 2. Same wing as a friend (WestMeadow / EastOrchard), preferring priority order
	for _, plotId in ipairs(OverworldSpring.PlotPriorityOrder) do
		if self.plotOwners[plotId] == nil then
			local plot = OverworldSpring.GetPlotById(plotId)
			if plot and friendWings[plot.wing] then
				return plotId
			end
		end
	end

	-- 3. Default priority order (inner Town-Square-adjacent plots first: 2, 5, 4, 7, 1, 6, 3, 8)
	for _, plotId in ipairs(OverworldSpring.PlotPriorityOrder) do
		if self.plotOwners[plotId] == nil then
			return plotId
		end
	end

	return nil
end

function PlotService:buildSyncPayload(): PlotSyncPayload
	local playersList: { SerializedPlayerInfo } = {}

	for _, rec in pairs(self.recordsByNetKey) do
		table.insert(playersList, {
			userId = rec.userId,
			displayName = rec.displayName,
			netKey = rec.netKey,
			plotId = rec.plotId,
			skinColor = rec.appearance.skinColor,
			hairColor = rec.appearance.hairColor,
			shirtColor = rec.appearance.shirtColor,
			pantsColor = rec.appearance.pantsColor,
			roofTint = rec.appearance.roofTint,
		})
	end

	return {
		players = playersList,
	}
end

function PlotService:broadcastSync()
	self.plotSyncRemote:FireAllClients("PlotSync", self:buildSyncPayload())
end

function PlotService:sendToPlayer(player: Player)
	self.plotSyncRemote:FireClient(player, "PlotSync", self:buildSyncPayload())
end

function PlotService:_fetchAvatarAutoColors(record: PlayerRecord)
	if record.userId <= 0 then
		return
	end

	task.spawn(function()
		local ok, desc = pcall(function()
			return Players:GetHumanoidDescriptionFromUserIdAsync(record.userId)
		end)
		if not ok or not desc then
			return
		end
		-- Ensure player is still connected
		if self.recordsByPlayer[record.player] ~= record then
			return
		end

		local changed = false
		if typeof(desc.HeadColor) == "Color3" then
			record.appearance.skinColor = desc.HeadColor
			changed = true
		end
		if typeof(desc.TorsoColor) == "Color3" and not isNearBlackOrWhite(desc.TorsoColor) then
			record.appearance.shirtColor = desc.TorsoColor
			changed = true
		end
		if typeof(desc.LeftLegColor) == "Color3" and not isNearBlackOrWhite(desc.LeftLegColor) then
			record.appearance.pantsColor = desc.LeftLegColor
			changed = true
		end

		if changed then
			self:broadcastSync()
		end
	end)
end

function PlotService:registerPlayer(player: Player): PlayerRecord
	local existing = self.recordsByPlayer[player]
	if existing then
		return existing
	end

	local netKey = self:_allocateNetKey()
	local plotId = self:_choosePlotForPlayer(player)
	local appearance = buildFallbackAppearance(player.UserId, plotId)

	local record: PlayerRecord = {
		player = player,
		userId = player.UserId,
		displayName = player.DisplayName,
		netKey = netKey,
		plotId = plotId,
		appearance = appearance,
	}

	self.recordsByPlayer[player] = record
	self.recordsByNetKey[netKey] = record
	if plotId then
		self.plotOwners[plotId] = record
	end

	self:broadcastSync()
	self:_fetchAvatarAutoColors(record)
	return record
end

function PlotService:unregisterPlayer(player: Player)
	local record = self.recordsByPlayer[player]
	if not record then
		return
	end
	self.recordsByPlayer[player] = nil
	self.recordsByNetKey[record.netKey] = nil
	if record.plotId and self.plotOwners[record.plotId] == record then
		self.plotOwners[record.plotId] = nil
	end
	self:broadcastSync()
end

function PlotService:getRecord(player: Player): PlayerRecord?
	return self.recordsByPlayer[player]
end

function PlotService:getPlotOwner(plotId: number): PlayerRecord?
	return self.plotOwners[plotId]
end

function PlotService:getSpawnWorldPos(player: Player): (number, number)
	local record = self.recordsByPlayer[player]
	if record and record.plotId then
		local plot = OverworldSpring.GetPlotById(record.plotId)
		if plot then
			return plot.spawnTile.x - 0.5, plot.spawnTile.y - 0.5
		end
	end
	local fallback = OverworldSpring.Landmarks.DefaultTownSpawn
	return fallback.x - 0.5, fallback.y - 0.5
end

return PlotService
