--!strict
--[[
	Localization.luau
	Pixel Village: Cozy Market [2D] — Bilingual TH / EN Localization Registry
	- Supports safe placeholder interpolation: Localization.t("th", "plot.owner_sign", { name = "Alice" })
	- Fallback order: requested lang -> "en" -> key
]]

export type LanguageCode = "th" | "en"
export type ParamsMap = { [string]: string | number }

local Localization = {}

Localization.DefaultLanguage = "th" :: LanguageCode
Localization.SupportedLanguages = table.freeze({ "th", "en" })

local STRINGS: { [LanguageCode]: { [string]: string } } = {
	th = {
		-- Game & Welcome
		["game.title"] = "หมู่บ้านพิกเซล & ตลาดโคซี่",
		["welcome.banner"] = "ยินดีต้อนรับสู่ Pixel Village!",
		["welcome.subtitle"] = "เดินสำรวจหมู่บ้านหรือเริ่มดูแลแปลงของคุณได้เลย",

		-- Zones
		["zone.town_square"] = "จัตุรัสกลางเมือง",
		["zone.west_meadow"] = "ทุ่งหญ้าตะวันตก",
		["zone.east_orchard"] = "สวนผลไม้ตะวันออก",
		["zone.whispering_woods"] = "ป่ากระซิบ",
		["zone.babbling_river"] = "แม่น้ำใส & บ่อตกปลา",
		["zone.sunset_beach"] = "หาดอาทิตย์อัสดง",
		["zone.overworld"] = "หมู่บ้านพิกเซล",

		-- HUD & Controls
		["hud.lang_toggle"] = "ไทย / EN",
		["hud.lang_short"] = "TH",
		["hud.home"] = "กลับบ้าน",
		["hud.photo_mode"] = "โหมดถ่ายรูป",
		["hud.photo_exit"] = "ออกจากโหมดถ่ายรูป",
		["hud.zoom"] = "ซูม",
		["hud.rain_on"] = "ฝน: เปิด",
		["hud.rain_off"] = "ฝน: ปิด",
		["hud.time_next"] = "ข้ามเวลา",
		["hud.fps"] = "FPS: {fps}",
		["hud.instances"] = "Sprites: {count}",
		["hud.controls_pc"] = "WASD เดิน • คลิก/E โต้ตอบ • ล้อเมาส์ ซูม",
		["hud.controls_mobile"] = "จอยสติ๊ก เดิน • แตะพื้น/ปุ่มขวา โต้ตอบ",

		-- Time, Weather & Season
		["time.morning"] = "เช้า",
		["time.noon"] = "กลางวัน",
		["time.evening"] = "เย็น",
		["time.night"] = "กลางคืน",
		["weather.clear"] = "แดดใส",
		["weather.rain"] = "ฝนตก",
		["season.spring"] = "ฤดูใบไม้ผลิ",

		-- Outdoor Shops & Landmarks
		["shop.general_store"] = "ร้านเมล็ดพันธุ์และอุปกรณ์",
		["shop.carpenter"] = "ซุ้มช่างไม้และของแต่งบ้าน",
		["shop.town_board"] = "กระดานราคาตลาดประจำวัน",
		["landmark.fountain"] = "น้ำพุจัตุรัสกลางเมือง",
		["landmark.market_stall"] = "แผงตลาด #{id}",
		["landmark.fishing_deck"] = "ท่าน้ำตกปลา",
		["landmark.watermill"] = "กังหันน้ำริมคลอง",

		-- Plots & Neighbor Social
		["plot.owner_sign"] = "แปลงของ {name}",
		["plot.for_sale"] = "แปลงว่าง • รอเจ้าของใหม่",
		["plot.your_farm"] = "บ้านของคุณ (แปลง #{id})",
		["plot.shared_gate"] = "ประตูเชื่อมสวนเพื่อนบ้าน",
		["plot.roadside_stall"] = "แผงขายหน้าบ้าน",
		["plot.expand_sign"] = "ขยายแปลง (ขั้นที่ 2)",

		-- Interaction Prompts
		["prompt.interact"] = "โต้ตอบ",
		["prompt.talk_shop"] = "เปิดร้าน {name}",
		["prompt.read_board"] = "ดูกระดานราคาตลาด",
		["prompt.fish"] = "ตกปลา",
		["prompt.water_crop"] = "รดน้ำผัก",
		["prompt.harvest"] = "เก็บเกี่ยว",
		["prompt.use_stall"] = "เปิดแผงตลาด",
		["prompt.open_gate"] = "ผ่านประตูสวนเพื่อนบ้าน",
		["prompt.coming_soon"] = "เร็วๆ นี้: {name}",

		-- Future Map Hooks
		["hook.broken_bridge"] = "สะพานไม้พัง — โซนที่ราบสูงหมอก (อัปเดตในอนาคต)",
		["hook.sealed_mine"] = "ปากถ้ำเหมือง — ปิดซ่อมชั่วคราว (Update 3)",
		["hook.seasonal_arch"] = "ซุ้มประตูเทศกาลฤดูกาล (LiveOps Event)",
		["hook.ferry_pier"] = "ท่าเรือข้ามเกาะ — กัปตันกำลังเตรียมเรือ (Update 2)",
		["hook.backyard_tier3"] = "ประตูเรือนกระจกหลังบ้าน (ปลดล็อก Tier 3 ใน Update 2)",

		-- Toasts / Feedback
		["toast.teleported_home"] = "วาร์ปกลับมาหน้าบ้านแล้ว!",
		["toast.language_changed"] = "เปลี่ยนภาษาเป็นภาษาไทยแล้ว",
		["toast.photo_mode_hint"] = "โหมดถ่ายรูป 8-bit • กดปุ่มมุมขวาบนเพื่อออก",
		["toast.rain_started"] = "ฝนเริ่มโปรยปรายแล้ว — บรรยากาศโคซี่!",
		["toast.rain_stopped"] = "ฝนหยุดแล้ว ท้องฟ้าแจ่มใส",
		["toast.plot_assigned"] = "คุณได้รับแปลง #{id} ใน{zone}!",
		["toast.phase0_interact"] = "{label} (พร้อมใช้งานใน Phase 1)",

		-- Phase 1: Tools & Hotbar
		["tool.hand"] = "เก็บ/ใช้",
		["tool.hoe"] = "จอบขุดดิน",
		["tool.water"] = "บัวรดน้ำ",
		["tool.seed"] = "เมล็ด",
		["tool.rod"] = "เบ็ดตกปลา",
		["tool.bag"] = "กระเป๋า",

		-- Phase 1: Crops & Seeds (10 Species)
		["item.turnip"] = "หัวไชเท้า",
		["item.turnip_seed"] = "เมล็ดไชเท้า",
		["item.radish"] = "แรดิชแดง",
		["item.radish_seed"] = "เมล็ดแรดิช",
		["item.carrot"] = "แครอท",
		["item.carrot_seed"] = "เมล็ดแครอท",
		["item.strawberry"] = "สตรอว์เบอร์รี",
		["item.strawberry_seed"] = "เมล็ดสตรอว์เบอร์รี",
		["item.wheat"] = "ข้าวสาลีทอง",
		["item.wheat_seed"] = "เมล็ดข้าวสาลี",
		["item.tomato"] = "มะเขือเทศ",
		["item.tomato_seed"] = "เมล็ดมะเขือเทศ",
		["item.cabbage"] = "กะหล่ำปลี",
		["item.cabbage_seed"] = "เมล็ดกะหล่ำปลี",
		["item.pumpkin"] = "ฟักทอง",
		["item.pumpkin_seed"] = "เมล็ดฟักทอง",
		["item.starfruit"] = "มะเฟืองดาว",
		["item.starfruit_seed"] = "เมล็ดมะเฟืองดาว",
		["item.ancient_berry"] = "เบอร์รีโบราณ",
		["item.ancient_berry_seed"] = "เมล็ดเบอร์รีโบราณ",

		-- Phase 1: Fish (7 Species)
		["item.fish_minnow"] = "ปลาซิวใส",
		["item.fish_carp"] = "ปลาคาร์พแม่น้ำ",
		["item.fish_sunfish"] = "ปลาซันฟิช",
		["item.fish_trout"] = "ปลาเทราต์ฟ้า",
		["item.fish_salmon"] = "ปลาแซลมอนเงิน",
		["item.fish_moon_koi"] = "ปลาคาร์พแสงจันทร์",
		["item.fish_golden_sturgeon"] = "สเตอร์เจียนทองคำ",

		-- Phase 1: Mutations
		["mutation.none"] = "",
		["mutation.golden"] = "ทองคำ",
		["mutation.giant"] = "ยักษ์",
		["mutation.rainbow"] = "สายรุ้ง",

		-- Phase 1: Shop, Bag, Carpenter, Town Board & Fishing UI
		["ui.close"] = "ปิด",
		["ui.buy_1"] = "ซื้อ 1",
		["ui.buy_5"] = "ซื้อ 5",
		["ui.sell_all"] = "ขายทั้งหมด (+{gold}G)",
		["ui.sell_one"] = "ขาย",
		["ui.bag_title"] = "กระเป๋าเก็บของ & เมล็ดพันธุ์",
		["ui.bag_empty"] = "ยังไม่มีของในกระเป๋า — ลองเก็บผักหรือตกปลาดูสิ!",
		["ui.hot_item"] = "สินค้ามาแรงวันนี้ +40%: {name}",
		["ui.tab_seeds"] = "ซื้อเมล็ด",
		["ui.tab_sell"] = "ขายผลผลิต",
		["ui.carpenter_title"] = "ซุ้มช่างไม้ — ขยายแปลง & อัปเกรดบ้าน",
		["ui.upgrade_plot_t2"] = "ขยายแปลงเป็น Tier 2 (16x14)",
		["ui.upgrade_house_lv2"] = "อัปเกรดบ้าน Lv.2",
		["ui.unlocked"] = "ปลดล็อกแล้ว",
		["ui.board_title"] = "กระดานออร์เดอร์หมู่บ้าน (รับ ★ Star Stamps)",
		["ui.deliver"] = "ส่งของ",
		["ui.completed"] = "สำเร็จแล้ว",
		["ui.roadside_title"] = "แผงขายหน้าบ้าน (ลูกค้า NPC รับซื้อทันที)",
		["ui.fish_title"] = "มินิเกมตกปลา! กดค้างคลิก/Space/แตะหน้าจอ ให้แถบเขียวทับปลา",
		["ui.fish_hold"] = "กดค้างเพื่อดึงเบ็ด!",
		["ui.select_seed"] = "เลือกปลูก",
		["ui.equipped"] = "กำลังเลือก",

		-- Phase 1: Action Prompts & Toasts
		["prompt.till"] = "ขุดดิน",
		["prompt.plant"] = "ปลูก{name}",
		["prompt.neighbor_water"] = "ช่วยรดน้ำเพื่อนบ้าน (+★)",
		["toast.tilled"] = "ขุดแปลงดินเรียบร้อย!",
		["toast.planted"] = "ปลูก{name}แล้ว!",
		["toast.watered"] = "รดน้ำแล้ว! โตไวขึ้น +35%",
		["toast.neighbor_watered"] = "ช่วยรดน้ำแปลงเพื่อนบ้านสำเร็จ! รับ +1 ★ ({count}/10)",
		["toast.neighbor_cap"] = "ช่วยรดน้ำเพื่อนบ้านครบโควตา 10/10 วันนี้แล้ว!",
		["toast.harvested"] = "เก็บเกี่ยว {mut}{name} สำเร็จ!",
		["toast.harvested_jackpot"] = "แจ็กพอต! เก็บได้ {mut}{name}!!",
		["toast.sold_items"] = "ขายผลผลิต {count} ชิ้น รับ +{gold} G!",
		["toast.bought_seed"] = "ซื้อ {name} x{qty} (-{gold} G)",
		["toast.not_enough_gold"] = "เงินไม่พอ! ต้องการ {gold} G",
		["toast.no_seed"] = "ไม่มีเมล็ดนี้ในกระเป๋า — แวะซื้อที่ร้านเมล็ดพันธุ์!",
		["toast.plot_locked_area"] = "พื้นที่นี้ต้องขยายแปลง Tier 2 ที่ซุ้มช่างไม้ก่อน!",
		["toast.plot_upgraded"] = "ขยายแปลงเป็น Tier 2 (16x14) สำเร็จแล้ว!",
		["toast.house_upgraded"] = "อัปเกรดบ้านเป็น Lv.{lv} สำเร็จ!",
		["toast.order_done"] = "ส่งออร์เดอร์สำเร็จ! รับ +{gold} G และ +{stamps} ★",
		["toast.fish_caught"] = "ตกได้ {name} ({price} G)!",
		["toast.fish_escaped"] = "ปลาหลุดเบ็ดไปแล้ว! ลองใหม่อีกครั้งนะ",
		["toast.need_water"] = "ต้องยืนใกล้ท่าน้ำตกปลาหรือริมแม่น้ำก่อน!",
	},

	en = {
		-- Game & Welcome
		["game.title"] = "Pixel Village: Cozy Market",
		["welcome.banner"] = "Welcome to Pixel Village!",
		["welcome.subtitle"] = "Explore the square or start tending your cozy plot.",

		-- Zones
		["zone.town_square"] = "Town Square",
		["zone.west_meadow"] = "West Meadow",
		["zone.east_orchard"] = "East Orchard",
		["zone.whispering_woods"] = "Whispering Woods",
		["zone.babbling_river"] = "Babbling River & Pond",
		["zone.sunset_beach"] = "Sunset Beach",
		["zone.overworld"] = "Pixel Village",

		-- HUD & Controls
		["hud.lang_toggle"] = "TH / EN",
		["hud.lang_short"] = "EN",
		["hud.home"] = "Home",
		["hud.photo_mode"] = "Photo Mode",
		["hud.photo_exit"] = "Exit Photo Mode",
		["hud.zoom"] = "Zoom",
		["hud.rain_on"] = "Rain: ON",
		["hud.rain_off"] = "Rain: OFF",
		["hud.time_next"] = "Skip Time",
		["hud.fps"] = "FPS: {fps}",
		["hud.instances"] = "Sprites: {count}",
		["hud.controls_pc"] = "WASD Move • Click/E Interact • Scroll Zoom",
		["hud.controls_mobile"] = "Joystick Move • Tap Tile / Right Button Interact",

		-- Time, Weather & Season
		["time.morning"] = "Morning",
		["time.noon"] = "Noon",
		["time.evening"] = "Evening",
		["time.night"] = "Night",
		["weather.clear"] = "Clear",
		["weather.rain"] = "Rain",
		["season.spring"] = "Spring",

		-- Outdoor Shops & Landmarks
		["shop.general_store"] = "General Store & Seeds",
		["shop.carpenter"] = "Carpenter & Decor Booth",
		["shop.town_board"] = "Daily Market Price Board",
		["landmark.fountain"] = "Town Square Fountain",
		["landmark.market_stall"] = "Market Stall #{id}",
		["landmark.fishing_deck"] = "Fishing Deck",
		["landmark.watermill"] = "Riverside Watermill",

		-- Plots & Neighbor Social
		["plot.owner_sign"] = "{name}'s Farm",
		["plot.for_sale"] = "Open Plot • For Sale",
		["plot.your_farm"] = "Your Home (Plot #{id})",
		["plot.shared_gate"] = "Shared Neighbor Garden Gate",
		["plot.roadside_stall"] = "Roadside Stall",
		["plot.expand_sign"] = "Expand Plot (Tier 2)",

		-- Interaction Prompts
		["prompt.interact"] = "Interact",
		["prompt.talk_shop"] = "Browse {name}",
		["prompt.read_board"] = "Check Daily Prices",
		["prompt.fish"] = "Go Fishing",
		["prompt.water_crop"] = "Water Crop",
		["prompt.harvest"] = "Harvest",
		["prompt.use_stall"] = "Open Market Stall",
		["prompt.open_gate"] = "Visit Neighbor Plot",
		["prompt.coming_soon"] = "Coming Soon: {name}",

		-- Future Map Hooks
		["hook.broken_bridge"] = "Broken Bridge — Misty Highlands (Future Update)",
		["hook.sealed_mine"] = "Sealed Mine Cave — Opening in Update 3",
		["hook.seasonal_arch"] = "Seasonal Festival Archway (LiveOps)",
		["hook.ferry_pier"] = "Ferry Pier — Captain Preparing Boat (Update 2)",
		["hook.backyard_tier3"] = "Backyard Greenhouse Gate (Tier 3 in Update 2)",

		-- Toasts / Feedback
		["toast.teleported_home"] = "Returned to your home plot!",
		["toast.language_changed"] = "Switched language to English",
		["toast.photo_mode_hint"] = "8-bit Photo Mode • Tap top-right to exit",
		["toast.rain_started"] = "Gentle rain has started — cozy vibes!",
		["toast.rain_stopped"] = "The rain cleared up.",
		["toast.plot_assigned"] = "Assigned Plot #{id} in {zone}!",
		["toast.phase0_interact"] = "{label} (Full feature arrives in Phase 1)",

		-- Phase 1: Tools & Hotbar
		["tool.hand"] = "Harvest",
		["tool.hoe"] = "Hoe",
		["tool.water"] = "Water",
		["tool.seed"] = "Seed",
		["tool.rod"] = "Fish Rod",
		["tool.bag"] = "Bag",

		-- Phase 1: Crops & Seeds (10 Species)
		["item.turnip"] = "Turnip",
		["item.turnip_seed"] = "Turnip Seeds",
		["item.radish"] = "Red Radish",
		["item.radish_seed"] = "Radish Seeds",
		["item.carrot"] = "Carrot",
		["item.carrot_seed"] = "Carrot Seeds",
		["item.strawberry"] = "Strawberry",
		["item.strawberry_seed"] = "Strawberry Seeds",
		["item.wheat"] = "Golden Wheat",
		["item.wheat_seed"] = "Wheat Seeds",
		["item.tomato"] = "Tomato",
		["item.tomato_seed"] = "Tomato Seeds",
		["item.cabbage"] = "Cabbage",
		["item.cabbage_seed"] = "Cabbage Seeds",
		["item.pumpkin"] = "Pumpkin",
		["item.pumpkin_seed"] = "Pumpkin Seeds",
		["item.starfruit"] = "Starfruit",
		["item.starfruit_seed"] = "Starfruit Seeds",
		["item.ancient_berry"] = "Ancient Berry",
		["item.ancient_berry_seed"] = "Ancient Berry Seeds",

		-- Phase 1: Fish (7 Species)
		["item.fish_minnow"] = "Silver Minnow",
		["item.fish_carp"] = "River Carp",
		["item.fish_sunfish"] = "Sunfish",
		["item.fish_trout"] = "Blue Trout",
		["item.fish_salmon"] = "Silver Salmon",
		["item.fish_moon_koi"] = "Moonlight Koi",
		["item.fish_golden_sturgeon"] = "Golden Sturgeon",

		-- Phase 1: Mutations
		["mutation.none"] = "",
		["mutation.golden"] = "Golden ",
		["mutation.giant"] = "Giant ",
		["mutation.rainbow"] = "Rainbow ",

		-- Phase 1: Shop, Bag, Carpenter, Town Board & Fishing UI
		["ui.close"] = "Close",
		["ui.buy_1"] = "Buy 1",
		["ui.buy_5"] = "Buy 5",
		["ui.sell_all"] = "Sell All (+{gold}G)",
		["ui.sell_one"] = "Sell",
		["ui.bag_title"] = "Backpack & Seed Pouch",
		["ui.bag_empty"] = "Your bag is empty — harvest a crop or go fishing!",
		["ui.hot_item"] = "Today's Hot Item +40%: {name}",
		["ui.tab_seeds"] = "Buy Seeds",
		["ui.tab_sell"] = "Sell Harvest",
		["ui.carpenter_title"] = "Carpenter Booth — Plot & House Upgrades",
		["ui.upgrade_plot_t2"] = "Expand Plot to Tier 2 (16x14)",
		["ui.upgrade_house_lv2"] = "Upgrade Cottage to Lv.2",
		["ui.unlocked"] = "Unlocked",
		["ui.board_title"] = "Daily Town Orders (Earn ★ Star Stamps)",
		["ui.deliver"] = "Deliver",
		["ui.completed"] = "Completed",
		["ui.roadside_title"] = "Roadside Stall (Instant NPC Buyout)",
		["ui.fish_title"] = "Fishing! Hold Click / Space / Tap to keep the bar on the fish",
		["ui.fish_hold"] = "HOLD TO REEL!",
		["ui.select_seed"] = "Equip",
		["ui.equipped"] = "Equipped",

		-- Phase 1: Action Prompts & Toasts
		["prompt.till"] = "Till Soil",
		["prompt.plant"] = "Plant {name}",
		["prompt.neighbor_water"] = "Water Neighbor (+★)",
		["toast.tilled"] = "Tilled fresh farm soil!",
		["toast.planted"] = "Planted {name}!",
		["toast.watered"] = "Watered! Growing +35% faster!",
		["toast.neighbor_watered"] = "Helped water neighbor's crop! +1 ★ ({count}/10)",
		["toast.neighbor_cap"] = "Daily neighbor watering limit reached (10/10)!",
		["toast.harvested"] = "Harvested {mut}{name}!",
		["toast.harvested_jackpot"] = "JACKPOT! Harvested {mut}{name}!!",
		["toast.sold_items"] = "Sold {count} item(s) for +{gold} G!",
		["toast.bought_seed"] = "Bought {name} x{qty} (-{gold} G)",
		["toast.not_enough_gold"] = "Not enough Gold! Need {gold} G",
		["toast.no_seed"] = "Out of seeds — visit the General Store!",
		["toast.plot_locked_area"] = "Expand to Plot Tier 2 at the Carpenter to farm here!",
		["toast.plot_upgraded"] = "Expanded your plot to Tier 2 (16x14)!",
		["toast.house_upgraded"] = "Upgraded cottage to Lv.{lv}!",
		["toast.order_done"] = "Order complete! +{gold} G & +{stamps} ★",
		["toast.fish_caught"] = "Caught {name} ({price} G)!",
		["toast.fish_escaped"] = "The fish got away! Try again!",
		["toast.need_water"] = "Stand near the Fishing Deck or river bank to cast!",
	},
}

-- Normalizes an arbitrary language input to a valid LanguageCode
function Localization.NormalizeLanguage(lang: string?): LanguageCode
	if lang == "en" or lang == "EN" then
		return "en"
	end
	return "th"
end

-- Toggles between "th" and "en"
function Localization.ToggleLanguage(lang: string?): LanguageCode
	if Localization.NormalizeLanguage(lang) == "th" then
		return "en"
	end
	return "th"
end

-- Translates a key for the given language and interpolates {param} tokens
function Localization.t(lang: string?, key: string, params: ParamsMap?): string
	local code = Localization.NormalizeLanguage(lang)
	local langTable = STRINGS[code]
	local template = if langTable then langTable[key] else nil

	if not template then
		template = STRINGS.en[key]
	end
	if not template then
		return key
	end

	if not params then
		return template
	end

	local result = string.gsub(template, "{([%w_]+)}", function(token: string): string
		local value = params[token]
		if value ~= nil then
			return tostring(value)
		end
		return "{" .. token .. "}"
	end)
	return result
end

-- Exposes raw dictionary read-only for inspection/testing
Localization.Strings = STRINGS

return Localization
