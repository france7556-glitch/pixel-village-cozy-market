--!strict
--[[
	Palette8Bit.luau
	Pixel Village: Cozy Market [2D] — World & 8-bit Art Direction Config
	- Base Grid: 16x16 px Tiles | 16x24 px Paper-Doll Character Sprites
	- Cozy Warm Pastel-Earth Palette (~48 colors, soft colored outlines, no pure #000000)
	- Smooth 24h Day/Night Color Tint & Warm Lantern Glow (#FFD97D)
]]

export type DayNightPeriod = "Morning" | "Noon" | "Evening" | "Night"

export type DayNightPreset = {
	period: DayNightPeriod,
	startHour: number,
	tintColor: Color3,
	tintAlpha: number,
	lanternIntensity: number,
	labelKey: string,
}

export type DayNightSample = {
	period: DayNightPeriod,
	tintColor: Color3,
	tintAlpha: number,
	lanternIntensity: number,
	labelKey: string,
}

local Palette8Bit = {}

-- Core pixel-art geometry specifications
Palette8Bit.Specs = table.freeze({
	TileSize = 16,
	ChunkTiles = 16,
	ChunkPixelSize = 256, -- 16 * 16
	CharacterWidth = 16,
	CharacterHeight = 24,
	AtlasMaxSize = 1024,
	ExtrudedPadding = 2,
})

-- M1 Classic Stardew Morning Palette (Locked via ADR-004, pixelcore WebGL2 calibrated)
Palette8Bit.Colors = table.freeze({
	-- Warm Stardew Dark-Brown Outlines & Shadows (no pure #000000)
	OutlineDark = Color3.fromHex("#2B190F"),
	OutlinePlum = Color3.fromHex("#2E263D"),
	ShadowTint = Color3.fromHex("#241710"),

	-- Grass & Nature (M1 Classic Stardew Sunlit Meadow)
	GrassLight = Color3.fromHex("#93C862"),
	GrassBase = Color3.fromHex("#73AB4A"),
	GrassMid = Color3.fromHex("#568937"),
	GrassDark = Color3.fromHex("#3B6326"),
	LeafBright = Color3.fromHex("#77B452"),
	LeafDeep = Color3.fromHex("#3B6C2C"),
	LeafShadow = Color3.fromHex("#24461D"),

	-- Earth, Paths, Soil & Stone
	DirtLight = Color3.fromHex("#E8C68B"),
	DirtBase = Color3.fromHex("#D4A96C"),
	DirtDark = Color3.fromHex("#B1834E"),
	SoilTilled = Color3.fromHex("#7C4E2E"),
	SoilWatered = Color3.fromHex("#5B361F"),
	StoneLight = Color3.fromHex("#C3BDB0"),
	StoneBase = Color3.fromHex("#A29C8E"),
	StoneDark = Color3.fromHex("#7E786C"),
	SandLight = Color3.fromHex("#F5DEB0"),
	SandBase = Color3.fromHex("#E8C68B"),

	-- Wood, Cottage Walls & Roofs
	WoodHighlight = Color3.fromHex("#D9A878"),
	WoodBase = Color3.fromHex("#995E36"),
	WoodDark = Color3.fromHex("#6F4022"),
	WoodDeep = Color3.fromHex("#472815"),
	WallCream = Color3.fromHex("#E1BC8F"),
	WallShade = Color3.fromHex("#C69868"),
	RoofTerracotta = Color3.fromHex("#C35739"),
	RoofTerracottaDark = Color3.fromHex("#983D27"),
	RoofSlate = Color3.fromHex("#4EA3CC"),
	RoofSlateDark = Color3.fromHex("#337FA6"),
	RoofSage = Color3.fromHex("#56913D"),
	AwningRed = Color3.fromHex("#D9584E"),
	AwningCream = Color3.fromHex("#F5E8D6"),
	AwningBlue = Color3.fromHex("#4CA9A1"),
	AwningAmber = Color3.fromHex("#EBC64E"),

	-- Water & River
	WaterFoam = Color3.fromHex("#B4E6F7"),
	WaterShallow = Color3.fromHex("#79C4E4"),
	WaterBase = Color3.fromHex("#4EA3CC"),
	WaterDeep = Color3.fromHex("#337FA6"),

	-- Flowers, Crops & Cozy Accents
	FlowerPink = Color3.fromHex("#F29EB0"),
	FlowerYellow = Color3.fromHex("#F7D469"),
	FlowerLavender = Color3.fromHex("#B59CE0"),
	FlowerWhite = Color3.fromHex("#FFF8EB"),
	GoldCoin = Color3.fromHex("#F5C542"),
	GoldShine = Color3.fromHex("#FFF099"),
	BerryRed = Color3.fromHex("#D9534F"),

	-- Atmosphere, Lanterns & Weather
	LanternCore = Color3.fromHex("#FFF4C2"),
	LanternGlow = Color3.fromHex("#FFD97D"),
	LanternPost = Color3.fromHex("#4D3E3B"),
	RainDrop = Color3.fromHex("#B8DCF2"),
	RainOverlay = Color3.fromHex("#546E8A"),
	FireflyGlow = Color3.fromHex("#E8FF8A"),

	-- Retro Cozy UI (Parchment & Wood)
	UiParchment = Color3.fromHex("#F5E6C8"),
	UiParchmentDark = Color3.fromHex("#E4CFA8"),
	UiWoodBorder = Color3.fromHex("#7A4E2D"),
	UiWoodLight = Color3.fromHex("#B37949"),
	UiTextDark = Color3.fromHex("#3B2416"),
	UiTextMuted = Color3.fromHex("#6E4F3A"),
	UiAccentGreen = Color3.fromHex("#6BA353"),
	UiAccentAmber = Color3.fromHex("#E09F3E"),
	UiAccentRed = Color3.fromHex("#C95B4A"),
	UiHighlightTile = Color3.fromHex("#FFF29C"),
})

-- Warm grayscale base shades for ImageColor3-tinted Paper-Doll & customizable props
Palette8Bit.WarmGrayscale = table.freeze({
	Highlight = Color3.fromHex("#F7F3EC"),
	Mid = Color3.fromHex("#D4CCC2"),
	Shadow = Color3.fromHex("#9E9489"),
})

-- Fallback swatches when Roblox HumanoidDescription is unavailable
Palette8Bit.CharacterSwatches = table.freeze({
	SkinTones = table.freeze({
		Color3.fromHex("#F7D5B8"),
		Color3.fromHex("#E8BC96"),
		Color3.fromHex("#CF966B"),
		Color3.fromHex("#A56B46"),
		Color3.fromHex("#784930"),
	}),
	HairColors = table.freeze({
		Color3.fromHex("#4A3228"),
		Color3.fromHex("#8F563B"),
		Color3.fromHex("#D9A85B"),
		Color3.fromHex("#B84A39"),
		Color3.fromHex("#394053"),
		Color3.fromHex("#C97B9B"),
	}),
	OutfitColors = table.freeze({
		Color3.fromHex("#5B8BA8"),
		Color3.fromHex("#C95B4A"),
		Color3.fromHex("#6BA353"),
		Color3.fromHex("#E09F3E"),
		Color3.fromHex("#8B6BA8"),
		Color3.fromHex("#C88A55"),
	}),
	RoofTints = table.freeze({
		Color3.fromHex("#C95B4A"),
		Color3.fromHex("#5B8BA8"),
		Color3.fromHex("#6D9B7E"),
		Color3.fromHex("#D19449"),
	}),
})

-- Rain atmosphere overlay defaults
Palette8Bit.Weather = table.freeze({
	RainTintColor = Color3.fromHex("#546E8A"),
	RainTintAlpha = 0.16,
	RainDropColor = Color3.fromHex("#B8DCF2"),
	LanternGlowColor = Color3.fromHex("#FFD97D"),
	LanternCoreColor = Color3.fromHex("#FFF4C2"),
})

-- 4 Day/Night key periods (24h clock)
Palette8Bit.DayNightPresets = table.freeze({
	Morning = table.freeze({
		period = "Morning" :: DayNightPeriod,
		startHour = 6.0,
		tintColor = Color3.fromHex("#FFE4B5"),
		tintAlpha = 0.11,
		lanternIntensity = 0.20,
		labelKey = "time.morning",
	}),
	Noon = table.freeze({
		period = "Noon" :: DayNightPeriod,
		startHour = 11.0,
		tintColor = Color3.fromHex("#FFFFFF"),
		tintAlpha = 0.0,
		lanternIntensity = 0.0,
		labelKey = "time.noon",
	}),
	Evening = table.freeze({
		period = "Evening" :: DayNightPeriod,
		startHour = 17.5,
		tintColor = Color3.fromHex("#FFB07C"),
		tintAlpha = 0.26,
		lanternIntensity = 0.70,
		labelKey = "time.evening",
	}),
	Night = table.freeze({
		period = "Night" :: DayNightPeriod,
		startHour = 20.5,
		tintColor = Color3.fromHex("#2B3566"),
		tintAlpha = 0.46,
		lanternIntensity = 1.0,
		labelKey = "time.night",
	}),
})

-- Ordered keyframes around the 24-hour clock for smooth color interpolation
type ClockKeyframe = {
	hour: number,
	period: DayNightPeriod,
	tintColor: Color3,
	tintAlpha: number,
	lanternIntensity: number,
	labelKey: string,
}

local CLOCK_KEYFRAMES: { ClockKeyframe } = {
	{ hour = 0.0, period = "Night", tintColor = Color3.fromHex("#2B3566"), tintAlpha = 0.48, lanternIntensity = 1.0, labelKey = "time.night" },
	{ hour = 5.0, period = "Night", tintColor = Color3.fromHex("#364173"), tintAlpha = 0.40, lanternIntensity = 0.85, labelKey = "time.night" },
	{ hour = 7.0, period = "Morning", tintColor = Color3.fromHex("#FFE4B5"), tintAlpha = 0.12, lanternIntensity = 0.15, labelKey = "time.morning" },
	{ hour = 10.5, period = "Noon", tintColor = Color3.fromHex("#FFFFFF"), tintAlpha = 0.0, lanternIntensity = 0.0, labelKey = "time.noon" },
	{ hour = 15.5, period = "Noon", tintColor = Color3.fromHex("#FFF6E0"), tintAlpha = 0.04, lanternIntensity = 0.0, labelKey = "time.noon" },
	{ hour = 18.0, period = "Evening", tintColor = Color3.fromHex("#FFB07C"), tintAlpha = 0.26, lanternIntensity = 0.70, labelKey = "time.evening" },
	{ hour = 20.5, period = "Night", tintColor = Color3.fromHex("#2B3566"), tintAlpha = 0.46, lanternIntensity = 1.0, labelKey = "time.night" },
	{ hour = 24.0, period = "Night", tintColor = Color3.fromHex("#2B3566"), tintAlpha = 0.48, lanternIntensity = 1.0, labelKey = "time.night" },
}

local function lerpNumber(a: number, b: number, alpha: number): number
	return a + (b - a) * alpha
end

-- Samples smooth Day/Night tint and lantern intensity from a 24h clock value (0.0 .. 24.0)
function Palette8Bit.SampleDayNight(clockHours: number): DayNightSample
	local h = clockHours % 24
	if h < 0 then
		h += 24
	end

	local prevFrame = CLOCK_KEYFRAMES[1]
	local nextFrame = CLOCK_KEYFRAMES[#CLOCK_KEYFRAMES]

	for i = 1, #CLOCK_KEYFRAMES - 1 do
		local a = CLOCK_KEYFRAMES[i]
		local b = CLOCK_KEYFRAMES[i + 1]
		if h >= a.hour and h <= b.hour then
			prevFrame = a
			nextFrame = b
			break
		end
	end

	local span = math.max(nextFrame.hour - prevFrame.hour, 0.0001)
	local alpha = math.clamp((h - prevFrame.hour) / span, 0, 1)

	local activePeriod: DayNightPeriod
	local activeLabelKey: string
	if h >= 5.5 and h < 10.5 then
		activePeriod = "Morning"
		activeLabelKey = "time.morning"
	elseif h >= 10.5 and h < 16.5 then
		activePeriod = "Noon"
		activeLabelKey = "time.noon"
	elseif h >= 16.5 and h < 19.75 then
		activePeriod = "Evening"
		activeLabelKey = "time.evening"
	else
		activePeriod = "Night"
		activeLabelKey = "time.night"
	end

	return {
		period = activePeriod,
		tintColor = prevFrame.tintColor:Lerp(nextFrame.tintColor, alpha),
		tintAlpha = lerpNumber(prevFrame.tintAlpha, nextFrame.tintAlpha, alpha),
		lanternIntensity = lerpNumber(prevFrame.lanternIntensity, nextFrame.lanternIntensity, alpha),
		labelKey = activeLabelKey,
	}
end

-- Convenience wrapper accepting normalized day progress in [0.0 .. 1.0)
function Palette8Bit.SampleNormalizedTime(normalizedTime: number): DayNightSample
	return Palette8Bit.SampleDayNight((normalizedTime % 1) * 24)
end

-- Helper to convert Color3 to 0..255 integer channels (useful for EditableImage buffers)
function Palette8Bit.ColorToRGB255(color: Color3): (number, number, number)
	return math.clamp(math.floor(color.R * 255 + 0.5), 0, 255),
		math.clamp(math.floor(color.G * 255 + 0.5), 0, 255),
		math.clamp(math.floor(color.B * 255 + 0.5), 0, 255)
end

return Palette8Bit
