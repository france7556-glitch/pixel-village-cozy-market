--!strict
--[[
	ShopService.luau
	Server-Authoritative Outdoor Counter Booths & Roadside Stall Economy (Phase 1):
	- General Store (West Booth): Buy any of 10 Seeds (1x or 5x) + Sell Harvest/Fish (+40% Daily Hot Item!)
	- Roadside Stall (Player Plot): Instant NPC Buyout for the 30-second onboarding hook
	- Carpenter Booth (East Booth): Expand Plot Tier 1 -> Tier 2 (10x10 -> 16x14, 500G) & House Lv.2 (1200G)
	- Town Board (North of Fountain): 3 Daily Orders rewarding Gold + Star Stamps (★)
]]

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local ItemRegistry = require(Shared.Data.ItemRegistry)

local DataServiceModule = require(script.Parent:WaitForChild("DataService"))
local FarmServiceModule = require(script.Parent:WaitForChild("FarmService"))
local PlotServiceModule = require(script.Parent:WaitForChild("PlotService"))

export type DailyOrderDef = {
	index: number,
	itemId: number,
	qty: number,
	rewardGold: number,
	rewardStamps: number,
}

local ShopService = {}
ShopService.__index = ShopService

export type ShopService = typeof(setmetatable({} :: {
	dataService: DataServiceModule.DataService,
	farmService: FarmServiceModule.FarmService,
	plotService: PlotServiceModule.PlotService,
	worldStateRemote: RemoteEvent,
}, ShopService))

function ShopService.new(
	dataService: DataServiceModule.DataService,
	farmService: FarmServiceModule.FarmService,
	plotService: PlotServiceModule.PlotService,
	worldStateRemote: RemoteEvent
): ShopService
	local self = setmetatable({
		dataService = dataService,
		farmService = farmService,
		plotService = plotService,
		worldStateRemote = worldStateRemote,
	}, ShopService)

	-- Register daily hot item + orders provider with DataService for ProfileSync
	dataService:setDailyInfoProvider(function()
		return self:getDailyHotItemId(), self:getDailyOrders()
	end)

	return self
end

function ShopService.getDailyHotItemId(_self: ShopService): number
	local dayKey = math.floor(os.time() / 86400)
	local pool = { 201, 202, 203, 204, 205, 206, 207, 208, 302, 303, 304, 305 }
	local idx = (dayKey * 7 + 3) % #pool + 1
	return pool[idx]
end

function ShopService.getDailyOrders(_self: ShopService): { DailyOrderDef }
	local dayKey = math.floor(os.time() / 86400)
	local tier1Crops = { 201, 202, 203, 204 }
	local tier2Crops = { 205, 206, 207, 208 }
	local fishPool = { 301, 302, 303, 304, 305 }

	local c1 = tier1Crops[(dayKey % #tier1Crops) + 1]
	local c2 = tier2Crops[((dayKey + 2) % #tier2Crops) + 1]
	local f1 = fishPool[((dayKey + 1) % #fishPool) + 1]

	local d1 = ItemRegistry.ItemsById[c1]
	local d2 = ItemRegistry.ItemsById[c2]
	local df = ItemRegistry.ItemsById[f1]

	return {
		{
			index = 1,
			itemId = c1,
			qty = 3,
			rewardGold = math.floor((if d1 then d1.sellPrice else 24) * 3 * 1.45),
			rewardStamps = 2,
		},
		{
			index = 2,
			itemId = c2,
			qty = 2,
			rewardGold = math.floor((if d2 then d2.sellPrice else 85) * 2 * 1.45),
			rewardStamps = 3,
		},
		{
			index = 3,
			itemId = f1,
			qty = 2,
			rewardGold = math.floor((if df then df.sellPrice else 38) * 2 * 1.5),
			rewardStamps = 3,
		},
	}
end

-- Buy seeds (1 or 5) at General Store
function ShopService.buySeed(self: ShopService, player: Player, seedId: number, qty: number)
	local safeQty = if qty == 5 then 5 else 1
	self.dataService:withPlayerLock(player, function()
		local cropDef = ItemRegistry.CropsBySeedId[seedId]
		if not cropDef then
			return
		end
		local profile = self.dataService:getProfile(player)
		if not profile then
			return
		end
		local cost = cropDef.seedPrice * safeQty
		if profile.Currencies.Gold < cost then
			self.worldStateRemote:FireClient(player, "Toast", {
				key = "toast.not_enough_gold",
				params = { gold = cost },
			})
			return
		end

		self.dataService:addGold(player, -cost)
		self.dataService:addItem(player, seedId, safeQty)
		self.dataService:syncProfileToClient(player)
		self.worldStateRemote:FireClient(player, "Toast", {
			key = "toast.bought_seed",
			params = {
				nameKey = cropDef.seedNameKey,
				qty = safeQty,
				gold = cost,
			},
		})
	end)
end

-- Sell a specific item stack (or 1 unit) from Inventory
function ShopService.sellItem(self: ShopService, player: Player, invKey: number, qty: number?)
	self.dataService:withPlayerLock(player, function()
		local baseId = ItemRegistry.decodeInventoryKey(invKey)
		local itemDef = ItemRegistry.ItemsById[baseId]
		if not itemDef or itemDef.category == "Seed" then
			return
		end
		local owned = self.dataService:getItemCount(player, invKey)
		if owned <= 0 then
			return
		end
		local sellQty = if qty and qty > 0 then math.min(owned, math.floor(qty)) else owned
		local unitPrice = ItemRegistry.getSellPrice(invKey, self:getDailyHotItemId())
		local totalGold = unitPrice * sellQty

		if self.dataService:removeItem(player, invKey, sellQty) then
			self.dataService:addGold(player, totalGold)
			self.dataService:syncProfileToClient(player)
			self.worldStateRemote:FireClient(player, "Toast", {
				key = "toast.sold_items",
				params = { count = sellQty, gold = totalGold },
			})
		end
	end)
end

-- Sell ALL harvested crops & caught fish in Inventory (Roadside Stall or General Store)
function ShopService.sellAllProduce(self: ShopService, player: Player)
	self.dataService:withPlayerLock(player, function()
		local profile = self.dataService:getProfile(player)
		if not profile then
			return
		end
		local hotId = self:getDailyHotItemId()
		local toSell: { { invKey: number, qty: number, gold: number } } = {}
		local totalQty = 0
		local totalGold = 0

		for sk, count in pairs(profile.Inventory) do
			local invKey = tonumber(sk)
			if invKey and count > 0 then
				local baseId = ItemRegistry.decodeInventoryKey(invKey)
				local itemDef = ItemRegistry.ItemsById[baseId]
				if itemDef and itemDef.category ~= "Seed" then
					local unitPrice = ItemRegistry.getSellPrice(invKey, hotId)
					table.insert(toSell, { invKey = invKey, qty = count, gold = unitPrice * count })
					totalQty += count
					totalGold += unitPrice * count
				end
			end
		end

		if totalQty <= 0 then
			self.worldStateRemote:FireClient(player, "Toast", { key = "ui.bag_empty" })
			return
		end

		for _, entry in ipairs(toSell) do
			self.dataService:removeItem(player, entry.invKey, entry.qty)
		end
		self.dataService:addGold(player, totalGold)
		self.dataService:syncProfileToClient(player)
		self.worldStateRemote:FireClient(player, "Toast", {
			key = "toast.sold_items",
			params = { count = totalQty, gold = totalGold },
		})
	end)
end

-- Complete one of the 3 Daily Town Board Orders (accepts base or mutated crops/fish!)
function ShopService.deliverOrder(self: ShopService, player: Player, orderIdx: number)
	self.dataService:withPlayerLock(player, function()
		local orders = self:getDailyOrders()
		local order = orders[orderIdx]
		if not order then
			return
		end
		local profile = self.dataService:getProfile(player)
		if not profile then
			return
		end
		local okKey = tostring(orderIdx)
		if profile.Daily.CompletedOrders[okKey] then
			return
		end

		-- Gather matching items (prefer normal mutation first, then mutated if needed)
		local needed = order.qty
		local takePlan: { { invKey: number, qty: number } } = {}
		for mut = 0, 3 do
			if needed <= 0 then
				break
			end
			local invKey = ItemRegistry.encodeInventoryKey(order.itemId, mut)
			local have = self.dataService:getItemCount(player, invKey)
			if have > 0 then
				local take = math.min(have, needed)
				table.insert(takePlan, { invKey = invKey, qty = take })
				needed -= take
			end
		end

		if needed > 0 then
			return -- Not enough items yet
		end

		for _, step in ipairs(takePlan) do
			self.dataService:removeItem(player, step.invKey, step.qty)
		end
		profile.Daily.CompletedOrders[okKey] = true
		self.dataService:addGold(player, order.rewardGold)
		self.dataService:addStarStamps(player, order.rewardStamps)
		self.dataService:syncProfileToClient(player)
		self.worldStateRemote:FireClient(player, "Toast", {
			key = "toast.order_done",
			params = { gold = order.rewardGold, stamps = order.rewardStamps },
		})
	end)
end

-- Carpenter Upgrade: Expand Plot Tier 1 -> Tier 2 (10x10 -> 16x14) or House Level 1 -> 2
function ShopService.purchaseUpgrade(self: ShopService, player: Player, upgradeKind: string)
	self.dataService:withPlayerLock(player, function()
		local profile = self.dataService:getProfile(player)
		if not profile then
			return
		end

		if upgradeKind == "PlotTier2" then
			if profile.Plot.Tier >= 2 then
				return
			end
			local cost = ItemRegistry.Upgrades.PlotTier2Price
			if profile.Currencies.Gold < cost then
				self.worldStateRemote:FireClient(player, "Toast", { key = "toast.not_enough_gold", params = { gold = cost } })
				return
			end
			self.dataService:addGold(player, -cost)
			profile.Plot.Tier = 2
			local rec = self.plotService:getRecord(player)
			if rec and rec.plotId then
				self.farmService:broadcastPlotFarm(rec.plotId)
			end
			self.dataService:syncProfileToClient(player)
			self.worldStateRemote:FireClient(player, "Toast", { key = "toast.plot_upgraded" })
		elseif upgradeKind == "HouseLv2" then
			if profile.Plot.HouseLevel >= 2 then
				return
			end
			local cost = ItemRegistry.Upgrades.HouseLv2Price
			if profile.Currencies.Gold < cost then
				self.worldStateRemote:FireClient(player, "Toast", { key = "toast.not_enough_gold", params = { gold = cost } })
				return
			end
			self.dataService:addGold(player, -cost)
			profile.Plot.HouseLevel = 2
			self.dataService:syncProfileToClient(player)
			self.worldStateRemote:FireClient(player, "Toast", { key = "toast.house_upgraded", params = { lv = 2 } })
		end
	end)
end

return ShopService
