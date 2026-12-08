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
