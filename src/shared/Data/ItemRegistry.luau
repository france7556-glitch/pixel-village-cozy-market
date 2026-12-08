--!strict
--[[
	ItemRegistry.luau
	Pixel Village: Cozy Market [2D] — Phase 1 Immutable uint16 Item, Crop & Fish Registry
	- Matches Master Plan (01 - Game Systems & Economy.md + 03 - Technical Architecture.md):
	  * 10 Crops across 3 Speed Tiers (Quick Active 20-90s, Mid-Session 2-12m, Offline Specialty 1-3h)
	  * 7 River & Coast Fish species (with Night & Rain bonus species)
	  * Mutation flags (None / Golden / Giant / Rainbow) for Active Harvest & Neighbor Watering
	  * Immutable numeric IDs for compact ProfileStore / Plot-Local Sparse Serialization
]]

export type ItemCategory = "Seed" | "Crop" | "Fish"
export type CropTier = number
export type FishRarity = "Common" | "Uncommon" | "Rare" | "Legendary"

export type MutationInfo = {
	id: number,
	nameKey: string,
	priceMult: number,
	tint: Color3,
	scaleMult: number,
}

export type CropDef = {
	cropId: number,
	seedId: number,
	key: string,
	nameKey: string,
	seedNameKey: string,
	tier: CropTier,
	growSec: number,
	regrowSec: number?, -- nil = single harvest; number = multi-harvest regrow time
	seedPrice: number,
	sellPrice: number,
	colorMain: Color3,
	colorAccent: Color3,
	colorLeaf: Color3,
}

export type FishDef = {
	itemId: number,
	key: string,
	nameKey: string,
	rarity: FishRarity,
	sellPrice: number,
	weight: number,
	difficulty: number, -- 1 (easy) .. 5 (legendary)
	nightBonus: boolean?,
	rainBonus: boolean?,
	colorMain: Color3,
	colorAccent: Color3,
}

export type ItemDef = {
	id: number,
	category: ItemCategory,
	nameKey: string,
	buyPrice: number?,
	sellPrice: number,
	cropId: number?,
	colorMain: Color3,
	colorAccent: Color3,
}

local ItemRegistry = {}

-- Mutation bit/enum IDs (stored in Plot tile meta & inventory mutation encoding)
ItemRegistry.Mutations = table.freeze({
	None = 0,
	Golden = 1,
	Giant = 2,
	Rainbow = 3,
})

ItemRegistry.MutationInfo = table.freeze({
	[0] = { id = 0, nameKey = "mutation.none", priceMult = 1.0, tint = Color3.fromRGB(255, 255, 255), scaleMult = 1.0 },
	[1] = { id = 1, nameKey = "mutation.golden", priceMult = 2.2, tint = Color3.fromHex("#FFD95A"), scaleMult = 1.08 },
	[2] = { id = 2, nameKey = "mutation.giant", priceMult = 2.5, tint = Color3.fromRGB(255, 255, 255), scaleMult = 1.38 },
	[3] = { id = 3, nameKey = "mutation.rainbow", priceMult = 4.0, tint = Color3.fromHex("#F5A6FF"), scaleMult = 1.18 },
}) :: { [number]: MutationInfo }

-- Mutation-encoded inventory key: baseItemId + mutation * 10000
-- Keeps ProfileStore Inventory table flat {[number]: number} with zero nested tables!
ItemRegistry.MUTATION_STRIDE = 10000

function ItemRegistry.encodeInventoryKey(baseItemId: number, mutationId: number?): number
	local m = mutationId or 0
	return baseItemId + m * ItemRegistry.MUTATION_STRIDE
end

function ItemRegistry.decodeInventoryKey(invKey: number): (number, number)
	local m = math.floor(invKey / ItemRegistry.MUTATION_STRIDE)
	local baseId = invKey - m * ItemRegistry.MUTATION_STRIDE
	return baseId, m
end

-- ── 10 Crops across 3 Speed Tiers (Seeds: 101..110, Harvested Crops: 201..210) ──
local CROPS_LIST: { CropDef } = {
	-- Tier 1: Quick Active (20-90s)
	{
		cropId = 201,
		seedId = 101,
		key = "turnip",
		nameKey = "item.turnip",
		seedNameKey = "item.turnip_seed",
		tier = 1,
		growSec = 25,
		regrowSec = nil,
		seedPrice = 10,
		sellPrice = 24,
		colorMain = Color3.fromHex("#EEDCE8"),
		colorAccent = Color3.fromHex("#C77DA8"),
		colorLeaf = Color3.fromHex("#56913D"),
	},
	{
		cropId = 202,
		seedId = 102,
		key = "radish",
		nameKey = "item.radish",
		seedNameKey = "item.radish_seed",
		tier = 1,
		growSec = 45,
		regrowSec = nil,
		seedPrice = 18,
		sellPrice = 42,
		colorMain = Color3.fromHex("#E04B5A"),
		colorAccent = Color3.fromHex("#FFF1F2"),
		colorLeaf = Color3.fromHex("#4E8E3A"),
	},
	{
		cropId = 203,
		seedId = 103,
		key = "carrot",
		nameKey = "item.carrot",
		seedNameKey = "item.carrot_seed",
		tier = 1,
		growSec = 60,
		regrowSec = nil,
		seedPrice = 25,
		sellPrice = 58,
		colorMain = Color3.fromHex("#F58A2E"),
		colorAccent = Color3.fromHex("#FFB85C"),
		colorLeaf = Color3.fromHex("#56913D"),
	},
	{
		cropId = 204,
		seedId = 104,
		key = "strawberry",
		nameKey = "item.strawberry",
		seedNameKey = "item.strawberry_seed",
		tier = 1,
		growSec = 90,
		regrowSec = 45,
		seedPrice = 45,
		sellPrice = 68,
		colorMain = Color3.fromHex("#D93848"),
		colorAccent = Color3.fromHex("#FF9EA8"),
		colorLeaf = Color3.fromHex("#468536"),
	},

	-- Tier 2: Mid-Session (2-10m)
	{
		cropId = 205,
		seedId = 105,
		key = "wheat",
		nameKey = "item.wheat",
		seedNameKey = "item.wheat_seed",
		tier = 2,
		growSec = 120,
		regrowSec = nil,
		seedPrice = 35,
		sellPrice = 86,
		colorMain = Color3.fromHex("#EBC64E"),
		colorAccent = Color3.fromHex("#FAE382"),
		colorLeaf = Color3.fromHex("#9C6D1B"),
	},
	{
		cropId = 206,
		seedId = 106,
		key = "tomato",
		nameKey = "item.tomato",
		seedNameKey = "item.tomato_seed",
		tier = 2,
		growSec = 180,
		regrowSec = 90,
		seedPrice = 60,
		sellPrice = 96,
		colorMain = Color3.fromHex("#D64032"),
		colorAccent = Color3.fromHex("#FF826E"),
		colorLeaf = Color3.fromHex("#3F7A2E"),
	},
	{
		cropId = 207,
		seedId = 107,
		key = "cabbage",
		nameKey = "item.cabbage",
		seedNameKey = "item.cabbage_seed",
		tier = 2,
		growSec = 300,
		regrowSec = nil,
		seedPrice = 80,
		sellPrice = 215,
		colorMain = Color3.fromHex("#74D164"),
		colorAccent = Color3.fromHex("#B8F2A6"),
		colorLeaf = Color3.fromHex("#3B7A34"),
	},
	{
		cropId = 208,
		seedId = 108,
		key = "pumpkin",
		nameKey = "item.pumpkin",
		seedNameKey = "item.pumpkin_seed",
		tier = 2,
		growSec = 600,
		regrowSec = nil,
		seedPrice = 140,
		sellPrice = 395,
		colorMain = Color3.fromHex("#F27622"),
		colorAccent = Color3.fromHex("#FFAA44"),
		colorLeaf = Color3.fromHex("#477529"),
	},

	-- Tier 3: Offline Specialty (1-3h)
	{
		cropId = 209,
		seedId = 109,
		key = "starfruit",
		nameKey = "item.starfruit",
		seedNameKey = "item.starfruit_seed",
		tier = 3,
		growSec = 3600,
		regrowSec = nil,
		seedPrice = 320,
		sellPrice = 980,
		colorMain = Color3.fromHex("#FFD94A"),
		colorAccent = Color3.fromHex("#FFF6B8"),
		colorLeaf = Color3.fromHex("#56913D"),
	},
	{
		cropId = 210,
		seedId = 110,
		key = "ancient_berry",
		nameKey = "item.ancient_berry",
		seedNameKey = "item.ancient_berry_seed",
		tier = 3,
		growSec = 10800,
		regrowSec = 3600,
		seedPrice = 680,
		sellPrice = 2200,
		colorMain = Color3.fromHex("#5BB8F5"),
		colorAccent = Color3.fromHex("#C8F0FF"),
		colorLeaf = Color3.fromHex("#3A7C6E"),
	},
}

-- ── 7 River & Coast Fish Species (301..307) ──────────────────────────────────
local FISH_LIST: { FishDef } = {
	{
		itemId = 301,
		key = "minnow",
		nameKey = "item.fish_minnow",
		rarity = "Common",
		sellPrice = 20,
		weight = 34,
		difficulty = 1,
		colorMain = Color3.fromHex("#9EC4D6"),
		colorAccent = Color3.fromHex("#E6F4FA"),
	},
	{
		itemId = 302,
		key = "carp",
		nameKey = "item.fish_carp",
		rarity = "Common",
		sellPrice = 38,
		weight = 26,
		difficulty = 2,
		colorMain = Color3.fromHex("#D98A4E"),
		colorAccent = Color3.fromHex("#F5CA98"),
	},
	{
		itemId = 303,
		key = "sunfish",
		nameKey = "item.fish_sunfish",
		rarity = "Uncommon",
		sellPrice = 68,
		weight = 16,
		difficulty = 2,
		colorMain = Color3.fromHex("#F5C442"),
		colorAccent = Color3.fromHex("#FFF099"),
	},
	{
		itemId = 304,
		key = "trout",
		nameKey = "item.fish_trout",
		rarity = "Uncommon",
		sellPrice = 98,
		weight = 12,
		difficulty = 3,
		colorMain = Color3.fromHex("#5694B8"),
		colorAccent = Color3.fromHex("#F2A2B4"),
	},
	{
		itemId = 305,
		key = "salmon",
		nameKey = "item.fish_salmon",
		rarity = "Rare",
		sellPrice = 168,
		weight = 7,
		difficulty = 3,
		colorMain = Color3.fromHex("#DE6A5B"),
		colorAccent = Color3.fromHex("#C7D8E0"),
	},
	{
		itemId = 306,
		key = "moon_koi",
		nameKey = "item.fish_moon_koi",
		rarity = "Rare",
		sellPrice = 265,
		weight = 4,
		difficulty = 4,
		nightBonus = true,
		rainBonus = true,
		colorMain = Color3.fromHex("#7D8AE6"),
		colorAccent = Color3.fromHex("#FFF4C2"),
	},
	{
		itemId = 307,
		key = "golden_sturgeon",
		nameKey = "item.fish_golden_sturgeon",
		rarity = "Legendary",
		sellPrice = 560,
		weight = 2,
		difficulty = 5,
		rainBonus = true,
		colorMain = Color3.fromHex("#FFD24C"),
		colorAccent = Color3.fromHex("#FFF8D6"),
	},
}

-- Build fast lookup dictionaries
local cropsByCropId: { [number]: CropDef } = {}
local cropsBySeedId: { [number]: CropDef } = {}
local fishById: { [number]: FishDef } = {}
local itemsById: { [number]: ItemDef } = {}

for _, c in ipairs(CROPS_LIST) do
	cropsByCropId[c.cropId] = c
	cropsBySeedId[c.seedId] = c
	itemsById[c.seedId] = {
		id = c.seedId,
		category = "Seed",
		nameKey = c.seedNameKey,
		buyPrice = c.seedPrice,
		sellPrice = math.max(1, math.floor(c.seedPrice * 0.5)),
		cropId = c.cropId,
		colorMain = c.colorMain,
		colorAccent = c.colorLeaf,
	}
	itemsById[c.cropId] = {
		id = c.cropId,
		category = "Crop",
		nameKey = c.nameKey,
		buyPrice = nil,
		sellPrice = c.sellPrice,
		cropId = c.cropId,
		colorMain = c.colorMain,
		colorAccent = c.colorAccent,
	}
end

for _, f in ipairs(FISH_LIST) do
	fishById[f.itemId] = f
	itemsById[f.itemId] = {
		id = f.itemId,
		category = "Fish",
		nameKey = f.nameKey,
		buyPrice = nil,
		sellPrice = f.sellPrice,
		cropId = nil,
		colorMain = f.colorMain,
		colorAccent = f.colorAccent,
	}
end

ItemRegistry.Crops = table.freeze(CROPS_LIST)
ItemRegistry.Fish = table.freeze(FISH_LIST)
ItemRegistry.CropsByCropId = table.freeze(cropsByCropId)
ItemRegistry.CropsBySeedId = table.freeze(cropsBySeedId)
ItemRegistry.FishById = table.freeze(fishById)
ItemRegistry.ItemsById = table.freeze(itemsById)

-- Plot & House Upgrade Prices (MVP Tier 1 -> Tier 2)
ItemRegistry.Upgrades = table.freeze({
	PlotTier2Price = 500, -- Expands 10x10 -> 16x14
	HouseLv2Price = 1200,
	HouseLv3Price = 3200,
})

-- Zero-Tick Growth Progress Helper (shared by Server & Client for 100% agreement!)
-- Watered or Rain gives +35% effective speed (1.35x).
function ItemRegistry.computeGrowthProgress(
	cropId: number,
	plantedAt: number,
	wateredUntil: number,
	nowSec: number,
	isRaining: boolean,
	isRegrow: boolean?
): (number, number)
	local def = cropsByCropId[cropId]
	if not def then
		return 1, 3
	end
	local duration = if isRegrow and def.regrowSec then def.regrowSec else def.growSec
	if duration <= 0 then
		return 1, 3
	end
	local elapsed = math.max(0, nowSec - plantedAt)
	local wateredOverlap = math.max(0, math.min(nowSec, wateredUntil) - plantedAt)
	local speedBonusSec = if isRaining then elapsed * 0.35 else wateredOverlap * 0.35
	local effectiveElapsed = elapsed + speedBonusSec
	local progress = math.clamp(effectiveElapsed / duration, 0, 1)

	local stage: number
	if progress >= 1 then
		stage = 3 -- Ready to harvest!
	elseif progress >= 0.62 then
		stage = 2 -- Budding / Growing
	elseif progress >= 0.25 then
		stage = 1 -- Sprout
	else
		stage = 0 -- Seeds
	end
	return progress, stage
end

-- Computes final sell value including Mutation multiplier and optional Daily Hot Item (+40%)
function ItemRegistry.getSellPrice(invKey: number, hotItemBaseId: number?): number
	local baseId, mutId = ItemRegistry.decodeInventoryKey(invKey)
	local itemDef = itemsById[baseId]
	if not itemDef then
		return 0
	end
	local mut = ItemRegistry.MutationInfo[mutId] or ItemRegistry.MutationInfo[0]
	local price = itemDef.sellPrice * mut.priceMult
	if hotItemBaseId and baseId == hotItemBaseId then
		price *= 1.4
	end
	return math.max(1, math.floor(price + 0.5))
end

return ItemRegistry
