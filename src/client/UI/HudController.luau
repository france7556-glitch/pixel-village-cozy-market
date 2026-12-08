--!strict
--[[
	HudController.luau — Pass 2 Polished Kairosoft Pocket-Harvest Pixel HUD
	Fixes from Visual QA Pass 1:
	1. IgnoreGuiInset = true -> 44px Kairosoft Top Banner docks 100% FLUSH at Y = 0 (zero peek-through gap).
	2. Dedicated inner Content container in ResourceSubBar so BevelTop/BevelBot never leak into UIListLayout.
	3. Explicit SortOrder = LayoutOrder on ResourceSubBar, ActionDock, and BottomLeftBar.
	4. Pure Pixel-Grid 16x16 Icons (zero EditableImage dependency) + chunky UIStroke outlines on numbers!
	5. Clean vertical 1px cell dividers in the ResourceSubBar & tactile double-bevel Kairosoft buttons.
]]

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local EngineConfig = require(Shared.Config.EngineConfig)
local Palette8Bit = require(Shared.Config.Palette8Bit)
local Localization = require(Shared.Data.Localization)

local ClientFolder = script.Parent.Parent
local SpriteFactory = require(ClientFolder.Engine2D.SpriteFactory)

local C = Palette8Bit.Colors

local HudController = {}
HudController.__index = HudController

export type HudCallbacks = {
	onHomeClicked: (() -> ())?,
	onToggleLanguage: (() -> ())?,
	onTogglePhotoMode: (() -> ())?,
	onToggleRain: (() -> ())?,
	onAdvanceTime: (() -> ())?,
}

export type HudResources = {
	gold: number,
	readyCrops: number,
	harvested: number,
	starStamps: number,
	onlinePlayers: number,
	maxPlayers: number,
}

export type HudController = typeof(setmetatable({} :: {
	hudGui: ScreenGui,
	hudRoot: Frame,
	photoExitBtn: TextButton,
	avatarImg: ImageLabel,
	dayNumLabel: TextLabel,
	dayUnitLabel: TextLabel,
	clockNumLabel: TextLabel,
	periodPips: { Frame },
	zoneLabel: TextLabel,
	goldLabel: TextLabel,
	resCropsLabel: TextLabel,
	resHarvestLabel: TextLabel,
	resStampsLabel: TextLabel,
	resPlayersLabel: TextLabel,
	homeBtn: TextButton,
	homeText: TextLabel,
	langBtn: TextButton,
	langText: TextLabel,
	photoBtn: TextButton,
	photoText: TextLabel,
	timeSkipBtn: TextButton,
	timeText: TextLabel,
	rainBtn: TextButton,
	rainText: TextLabel,
	actionDock: Frame,
	perfLabel: TextLabel,
	hintPill: Frame,
	controlsHintLabel: TextLabel,
	toastFrame: Frame,
	toastLabel: TextLabel,
	toastExpireClock: number,
	language: Localization.LanguageCode,
	zoneKey: string,
	dayNumber: number,
	normalizedTime: number,
	lastClockText: string,
	periodLabelKey: string,
	isRaining: boolean,
	photoMode: boolean,
	inputMode: string,
	callbacks: HudCallbacks,
	connections: { RBXScriptConnection },
}, HudController))

-- Authentic Kairosoft Pocket Harvest Palette
local K = {
	Border = Color3.fromHex("#3A200C"),
	WoodMain = Color3.fromHex("#8F5720"),
	WoodDark = Color3.fromHex("#6E3E13"),
	WoodHighlight = Color3.fromHex("#CF934C"),
	BadgeOrange = Color3.fromHex("#DE8224"),
	BadgeOrangeHi = Color3.fromHex("#F8BE63"),
	CreamMain = Color3.fromHex("#E8D4AF"),
	CreamLight = Color3.fromHex("#F6E9CE"),
	CreamStripe = Color3.fromHex("#DAC298"),
	CreamHi = Color3.fromHex("#FFF9EA"),
	SubBarBg = Color3.fromHex("#F5E7CC"),
	SubDivider = Color3.fromHex("#C8B18B"),
	IconBoxBorder = Color3.fromHex("#7D5F3D"),
	IconBoxBg = Color3.fromHex("#FFFDF6"),
	GoldYellow = Color3.fromHex("#FFE04D"),
	PipOff = Color3.fromHex("#4D2B0E"),
	BtnGreen = Color3.fromHex("#6AA143"),
	BtnGreenHi = Color3.fromHex("#9ED46C"),
	BtnAmber = Color3.fromHex("#E08D28"),
	BtnAmberHi = Color3.fromHex("#F9C168"),
	BtnBlue = Color3.fromHex("#5791B5"),
	BtnBlueHi = Color3.fromHex("#92C6E2"),
	SpeechOutline = Color3.fromHex("#5F84AE"),
	SpeechText = Color3.fromHex("#254F8A"),
	White = Color3.fromHex("#FFFFFF"),
}

local function formatCommaInt(n: number): string
	local str = tostring(math.floor(n + 0.5))
	local k = 1
	while k > 0 do
		str, k = string.gsub(str, "^(-?%d+)(%d%d%d)", "%1,%2")
	end
	return str
end

local function formatClock24(normalizedTime: number): string
	local totalMinutes = math.floor((normalizedTime % 1) * 24 * 60)
	local hours = math.floor(totalMinutes / 60) % 24
	local mins = totalMinutes % 60
	return string.format("%02d:%02d", hours, mins)
end

local function addPixelBevel(frame: GuiObject, borderCol: Color3, hiCol: Color3, shadowCol: Color3, z: number)
	frame.BorderSizePixel = 0

	local stroke = Instance.new("UIStroke")
	stroke.Color = borderCol
	stroke.Thickness = 2
	stroke.ApplyStrokeMode = Enum.ApplyStrokeMode.Border
	stroke.LineJoinMode = Enum.LineJoinMode.Miter
	stroke.Parent = frame

	local topHi = Instance.new("Frame")
	topHi.Name = "BevelTop"
	topHi.Position = UDim2.fromOffset(0, 0)
	topHi.Size = UDim2.new(1, 0, 0, 2)
	topHi.BorderSizePixel = 0
	topHi.BackgroundColor3 = hiCol
	topHi.ZIndex = z + 1
	topHi.Parent = frame

	local botSh = Instance.new("Frame")
	botSh.Name = "BevelBot"
	botSh.AnchorPoint = Vector2.new(0, 1)
	botSh.Position = UDim2.fromScale(0, 1)
	botSh.Size = UDim2.new(1, 0, 0, 2)
	botSh.BorderSizePixel = 0
	botSh.BackgroundColor3 = shadowCol
	botSh.ZIndex = z + 1
	botSh.Parent = frame
end

local function makeChunkyLabel(
	parent: Instance,
	name: string,
	text: string,
	textColor: Color3,
	textSize: number,
	z: number,
	font: Enum.Font?,
	strokeThickness: number?
): TextLabel
	local lbl = Instance.new("TextLabel")
	lbl.Name = name
	lbl.BackgroundTransparency = 1
	lbl.Font = font or Enum.Font.GothamBlack
	lbl.TextSize = textSize
	lbl.TextColor3 = textColor
	lbl.Text = text
	lbl.ZIndex = z
	lbl.Parent = parent

	local ts = Instance.new("UIStroke")
	ts.Color = K.Border
	ts.Thickness = strokeThickness or 2
	ts.LineJoinMode = Enum.LineJoinMode.Round
	ts.Parent = lbl

	return lbl
end

local function createKairoButton(
	parent: Instance,
	name: string,
	layoutOrder: number,
	iconName: SpriteFactory.PixelIconName,
	text: string,
	bgColor: Color3,
	hiColor: Color3,
	shadowColor: Color3,
	widthPx: number,
	z: number
): (TextButton, TextLabel)
	local btn = Instance.new("TextButton")
	btn.Name = name
	btn.LayoutOrder = layoutOrder
	btn.Size = UDim2.fromOffset(widthPx, 36)
	btn.BackgroundColor3 = bgColor
	btn.AutoButtonColor = true
	btn.Text = ""
	btn.ZIndex = z
	btn.Parent = parent
	addPixelBevel(btn, K.Border, hiColor, shadowColor, z)

	local icon = SpriteFactory.createPixelIcon(iconName, 20, z + 3)
	icon.Position = UDim2.fromOffset(7, 8)
	icon.Parent = btn

	local lbl = makeChunkyLabel(btn, "Label", text, K.White, 13, z + 20, Enum.Font.GothamBold, 1.8)
	lbl.Position = UDim2.fromOffset(30, 2)
	lbl.Size = UDim2.new(1, -34, 1, -4)
	lbl.TextXAlignment = Enum.TextXAlignment.Left
	lbl.TextTruncate = Enum.TextTruncate.AtEnd

	return btn, lbl
end

local function createResourceCell(
	parent: Instance,
	name: string,
	layoutOrder: number,
	iconName: SpriteFactory.PixelIconName,
	initialVal: string,
	widthPx: number,
	withRightDivider: boolean,
	z: number
): TextLabel
	local cell = Instance.new("Frame")
	cell.Name = name
	cell.LayoutOrder = layoutOrder
	cell.Size = UDim2.fromOffset(widthPx, 26)
	cell.BackgroundTransparency = 1
	cell.ZIndex = z
	cell.Parent = parent

	-- Crisp Kairosoft square icon slot
	local iconSlot = Instance.new("Frame")
	iconSlot.Name = "IconSlot"
	iconSlot.Position = UDim2.fromOffset(4, 2)
	iconSlot.Size = UDim2.fromOffset(22, 22)
	iconSlot.BackgroundColor3 = K.IconBoxBg
	iconSlot.BorderSizePixel = 0
	iconSlot.ZIndex = z + 1
	iconSlot.Parent = cell

	local slotStroke = Instance.new("UIStroke")
	slotStroke.Color = K.IconBoxBorder
	slotStroke.Thickness = 1.5
	slotStroke.LineJoinMode = Enum.LineJoinMode.Miter
	slotStroke.Parent = iconSlot

	local icon = SpriteFactory.createPixelIcon(iconName, 16, z + 2)
	icon.Position = UDim2.fromOffset(3, 3)
	icon.Parent = iconSlot

	local valLabel = makeChunkyLabel(cell, "Value", initialVal, K.White, 15, z + 20, Enum.Font.GothamBlack, 1.8)
	valLabel.Position = UDim2.fromOffset(30, 0)
	valLabel.Size = UDim2.new(1, -38, 1, 0)
	valLabel.TextXAlignment = Enum.TextXAlignment.Right

	if withRightDivider then
		local div = Instance.new("Frame")
		div.Name = "Divider"
		div.AnchorPoint = Vector2.new(1, 0.5)
		div.Position = UDim2.new(1, 0, 0.5, 0)
		div.Size = UDim2.fromOffset(1, 18)
		div.BackgroundColor3 = K.SubDivider
		div.BorderSizePixel = 0
		div.ZIndex = z + 2
		div.Parent = cell
	end

	return valLabel
end

function HudController.new(playerGui: PlayerGui, localPlayer: Player, initialLang: Localization.LanguageCode): HudController
	local existing = playerGui:FindFirstChild("PixelVillageHUD")
	if existing then
		existing:Destroy()
	end

	-- IgnoreGuiInset = true -> Flush edge-to-edge Kairosoft Top Banner at Y = 0 with zero peek-through gap!
	local hudGui = Instance.new("ScreenGui")
	hudGui.Name = "PixelVillageHUD"
	hudGui.IgnoreGuiInset = true
	hudGui.ResetOnSpawn = false
	hudGui.DisplayOrder = 10
	hudGui.ZIndexBehavior = Enum.ZIndexBehavior.Global
	hudGui.Parent = playerGui

	local hudRoot = Instance.new("Frame")
	hudRoot.Name = "HudRoot"
	hudRoot.Size = UDim2.fromScale(1, 1)
	hudRoot.BackgroundTransparency = 1
	hudRoot.ZIndex = 10
	hudRoot.Parent = hudGui

	-- =========================================================================
	-- 1. FULL-WIDTH KAIROSOFT TOP WOOD & PARCHMENT BANNER (Flush Y=0, Height 44px)
	-- =========================================================================
	local BANNER_H = 44
	local topBanner = Instance.new("Frame")
	topBanner.Name = "KairoTopBanner"
	topBanner.Position = UDim2.fromOffset(0, 0)
	topBanner.Size = UDim2.new(1, 0, 0, BANNER_H)
	topBanner.BackgroundColor3 = K.CreamMain
	topBanner.BorderSizePixel = 0
	topBanner.ZIndex = 20
	topBanner.Parent = hudRoot

	local creamMidStripe = Instance.new("Frame")
	creamMidStripe.Size = UDim2.new(1, 0, 0, 16)
	creamMidStripe.Position = UDim2.fromOffset(0, 25)
	creamMidStripe.BackgroundColor3 = K.CreamStripe
	creamMidStripe.BorderSizePixel = 0
	creamMidStripe.ZIndex = 21
	creamMidStripe.Parent = topBanner

	local topBevelRight = Instance.new("Frame")
	topBevelRight.Size = UDim2.new(1, 0, 0, 2)
	topBevelRight.BackgroundColor3 = K.CreamHi
	topBevelRight.BorderSizePixel = 0
	topBevelRight.ZIndex = 22
	topBevelRight.Parent = topBanner

	local bottomBorderLine = Instance.new("Frame")
	bottomBorderLine.Name = "BottomPixelBorder"
	bottomBorderLine.AnchorPoint = Vector2.new(0, 1)
	bottomBorderLine.Position = UDim2.fromScale(0, 1)
	bottomBorderLine.Size = UDim2.new(1, 0, 0, 3)
	bottomBorderLine.BackgroundColor3 = K.Border
	bottomBorderLine.BorderSizePixel = 0
	bottomBorderLine.ZIndex = 45
	bottomBorderLine.Parent = topBanner

	-- Left Rich Wood Strip (Flag Badge + Avatar + Outlined Day/Clock + 4 Period Pips + Zone)
	local WOOD_W = 394
	local woodStrip = Instance.new("Frame")
	woodStrip.Name = "WoodHeaderStrip"
	woodStrip.Position = UDim2.fromOffset(0, 0)
	woodStrip.Size = UDim2.fromOffset(WOOD_W, BANNER_H - 3)
	woodStrip.BackgroundColor3 = K.WoodMain
	woodStrip.BorderSizePixel = 0
	woodStrip.ZIndex = 25
	woodStrip.Parent = topBanner

	local woodDarkStripe = Instance.new("Frame")
	woodDarkStripe.Position = UDim2.fromOffset(0, 24)
	woodDarkStripe.Size = UDim2.new(1, 0, 0, 17)
	woodDarkStripe.BackgroundColor3 = K.WoodDark
	woodDarkStripe.BorderSizePixel = 0
	woodDarkStripe.ZIndex = 26
	woodDarkStripe.Parent = woodStrip

	local woodTopHi = Instance.new("Frame")
	woodTopHi.Size = UDim2.new(1, 0, 0, 2)
	woodTopHi.BackgroundColor3 = K.WoodHighlight
	woodTopHi.BorderSizePixel = 0
	woodTopHi.ZIndex = 27
	woodTopHi.Parent = woodStrip

	-- Authentic Pixel Stair-Step Diagonal Double-Slash Divider (//)
	local STEPS = 10
	local innerH = BANNER_H - 3
	for i = 0, STEPS - 1 do
		local yPx = math.floor((i * innerH) / STEPS)
		local hPx = math.floor(((i + 1) * innerH) / STEPS) - yPx
		local stepOffset = (STEPS - 1 - i) * 3

		local woodStep = Instance.new("Frame")
		woodStep.BorderSizePixel = 0
		woodStep.BackgroundColor3 = if yPx >= 24 then K.WoodDark else K.WoodMain
		woodStep.Position = UDim2.fromOffset(WOOD_W, yPx)
		woodStep.Size = UDim2.fromOffset(stepOffset, hPx)
		woodStep.ZIndex = 27
		woodStep.Parent = topBanner

		local slashEdge = Instance.new("Frame")
		slashEdge.BorderSizePixel = 0
		slashEdge.BackgroundColor3 = K.WoodHighlight
		slashEdge.Position = UDim2.fromOffset(WOOD_W + stepOffset, yPx)
		slashEdge.Size = UDim2.fromOffset(3, hPx)
		slashEdge.ZIndex = 28
		slashEdge.Parent = topBanner

		local slash2 = Instance.new("Frame")
		slash2.BorderSizePixel = 0
		slash2.BackgroundColor3 = K.WoodMain
		slash2.Position = UDim2.fromOffset(WOOD_W + stepOffset + 9, yPx)
		slash2.Size = UDim2.fromOffset(6, hPx)
		slash2.ZIndex = 28
		slash2.Parent = topBanner
	end

	-- Far-Left Orange Square Pixel Badge (with Crisp 24x24 Golden Pixel Flag!)
	local flagBadge = Instance.new("Frame")
	flagBadge.Name = "FlagBadge"
	flagBadge.Position = UDim2.fromOffset(4, 4)
	flagBadge.Size = UDim2.fromOffset(33, 33)
	flagBadge.BackgroundColor3 = K.BadgeOrange
	flagBadge.ZIndex = 30
	flagBadge.Parent = woodStrip
	addPixelBevel(flagBadge, K.Border, K.BadgeOrangeHi, K.WoodDark, 30)

	local flagIcon = SpriteFactory.createPixelIcon("flag", 24, 33)
	flagIcon.Position = UDim2.fromOffset(5, 5)
	flagIcon.Parent = flagBadge

	-- Square Pixel-Framed Roblox Avatar HeadShot
	local avatarBox = Instance.new("Frame")
	avatarBox.Name = "AvatarBox"
	avatarBox.Position = UDim2.fromOffset(44, 5)
	avatarBox.Size = UDim2.fromOffset(31, 31)
	avatarBox.BackgroundColor3 = K.CreamLight
	avatarBox.ZIndex = 30
	avatarBox.Parent = woodStrip
	addPixelBevel(avatarBox, K.Border, K.CreamHi, K.WoodDark, 30)

	local avatarImg = Instance.new("ImageLabel")
	avatarImg.Name = "HeadShot"
	avatarImg.Position = UDim2.fromOffset(2, 2)
	avatarImg.Size = UDim2.fromOffset(27, 27)
	avatarImg.BackgroundTransparency = 1
	avatarImg.ZIndex = 33
	avatarImg.Parent = avatarBox

	-- Kairosoft Bold Chunky Outlined Day Counter ("1" White + "ว"/"D" Golden Yellow)
	local dayNumLabel = makeChunkyLabel(woodStrip, "DayNum", "1", K.White, 23, 33, Enum.Font.GothamBlack, 2.2)
	dayNumLabel.Position = UDim2.fromOffset(82, 6)
	dayNumLabel.Size = UDim2.fromOffset(30, 28)
	dayNumLabel.TextXAlignment = Enum.TextXAlignment.Right

	local dayUnitLabel = makeChunkyLabel(woodStrip, "DayUnit", "ว", K.GoldYellow, 18, 33, Enum.Font.GothamBlack, 2.0)
	dayUnitLabel.Position = UDim2.fromOffset(114, 10)
	dayUnitLabel.Size = UDim2.fromOffset(20, 22)
	dayUnitLabel.TextXAlignment = Enum.TextXAlignment.Left

	-- Outlined 24h Clock Readout ("07:56")
	local clockNumLabel = makeChunkyLabel(woodStrip, "ClockNum", "07:40", K.White, 21, 33, Enum.Font.GothamBlack, 2.2)
	clockNumLabel.Position = UDim2.fromOffset(138, 7)
	clockNumLabel.Size = UDim2.fromOffset(74, 27)
	clockNumLabel.TextXAlignment = Enum.TextXAlignment.Center

	-- 4 Vertical Golden Pixel Period Pips (Morning / Noon / Evening / Night)
	local pipStack = Instance.new("Frame")
	pipStack.Name = "PeriodPips"
	pipStack.Position = UDim2.fromOffset(216, 7)
	pipStack.Size = UDim2.fromOffset(9, 28)
	pipStack.BackgroundTransparency = 1
	pipStack.ZIndex = 32
	pipStack.Parent = woodStrip

	local periodPips: { Frame } = {}
	for i = 1, 4 do
		local pip = Instance.new("Frame")
		pip.Name = "Pip_" .. tostring(i)
		pip.Position = UDim2.fromOffset(1, (i - 1) * 7)
		pip.Size = UDim2.fromOffset(6, 5)
		pip.BackgroundColor3 = K.PipOff
		pip.BorderSizePixel = 1
		pip.BorderColor3 = K.Border
		pip.ZIndex = 34
		pip.Parent = pipStack
		periodPips[i] = pip
	end

	-- Current Zone Name tucked cleanly on right of Wood Strip
	local zoneLabel = makeChunkyLabel(woodStrip, "ZoneLabel", "หมู่บ้านพิกเซล", K.CreamHi, 14, 33, Enum.Font.GothamBold, 1.8)
	zoneLabel.Position = UDim2.fromOffset(232, 9)
	zoneLabel.Size = UDim2.fromOffset(156, 24)
	zoneLabel.TextXAlignment = Enum.TextXAlignment.Left
	zoneLabel.TextTruncate = Enum.TextTruncate.AtEnd

	-- Right Side of Top Banner: Snug [Pixel Gold Coin] + Chunky White Outlined Gold Amount (Kairosoft style!)
	local goldHolder = Instance.new("Frame")
	goldHolder.Name = "GoldHolder"
	goldHolder.AnchorPoint = Vector2.new(1, 0)
	goldHolder.Position = UDim2.new(1, -12, 0, 5)
	goldHolder.AutomaticSize = Enum.AutomaticSize.X
	goldHolder.Size = UDim2.fromOffset(0, 32)
	goldHolder.BackgroundTransparency = 1
	goldHolder.ZIndex = 32
	goldHolder.Parent = topBanner

	local goldLayout = Instance.new("UIListLayout")
	goldLayout.SortOrder = Enum.SortOrder.LayoutOrder
	goldLayout.FillDirection = Enum.FillDirection.Horizontal
	goldLayout.HorizontalAlignment = Enum.HorizontalAlignment.Right
	goldLayout.VerticalAlignment = Enum.VerticalAlignment.Center
	goldLayout.Padding = UDim.new(0, 8)
	goldLayout.Parent = goldHolder

	local coinIcon = SpriteFactory.createPixelIcon("coin", 26, 33)
	coinIcon.LayoutOrder = 1
	coinIcon.Parent = goldHolder

	local goldLabel = makeChunkyLabel(goldHolder, "GoldValue", "500", K.White, 25, 50, Enum.Font.GothamBlack, 2.4)
	goldLabel.LayoutOrder = 2
	goldLabel.AutomaticSize = Enum.AutomaticSize.X
	goldLabel.Size = UDim2.fromOffset(0, 30)
	goldLabel.TextXAlignment = Enum.TextXAlignment.Right

	-- =========================================================================
	-- 2. DOCKED TOP-RIGHT KAIROSOFT RESOURCE SUB-BAR (Flush under Top Banner!)
	-- =========================================================================
	local subBar = Instance.new("Frame")
	subBar.Name = "ResourceSubBar"
	subBar.AnchorPoint = Vector2.new(1, 0)
	subBar.Position = UDim2.new(1, -2, 0, BANNER_H - 1)
	subBar.Size = UDim2.fromOffset(352, 32)
	subBar.BackgroundColor3 = K.SubBarBg
	subBar.ZIndex = 35
	subBar.Parent = hudRoot
	addPixelBevel(subBar, K.Border, K.CreamHi, K.CreamStripe, 35)

	-- Dedicated inner Content container so BevelTop/BevelBot NEVER interfere with UIListLayout!
	local subContent = Instance.new("Frame")
	subContent.Name = "Content"
	subContent.Size = UDim2.fromScale(1, 1)
	subContent.BackgroundTransparency = 1
	subContent.ZIndex = 37
	subContent.Parent = subBar

	local subLayout = Instance.new("UIListLayout")
	subLayout.SortOrder = Enum.SortOrder.LayoutOrder
	subLayout.FillDirection = Enum.FillDirection.Horizontal
	subLayout.VerticalAlignment = Enum.VerticalAlignment.Center
	subLayout.HorizontalAlignment = Enum.HorizontalAlignment.Right
	subLayout.Padding = UDim.new(0, 2)
	subLayout.Parent = subContent

	local subPad = Instance.new("UIPadding")
	subPad.PaddingLeft = UDim.new(0, 4)
	subPad.PaddingRight = UDim.new(0, 4)
	subPad.Parent = subContent

	local resCropsLabel = createResourceCell(subContent, "ResCrops", 1, "flower", "3", 82, true, 38)
	local resHarvestLabel = createResourceCell(subContent, "ResHarvest", 2, "turnip", "0", 82, true, 38)
	local resStampsLabel = createResourceCell(subContent, "ResStamps", 3, "star", "0", 82, true, 38)
	local resPlayersLabel = createResourceCell(subContent, "ResPlayers", 4, "villager", "1/8", 90, false, 38)

	-- =========================================================================
	-- 3. BOTTOM-RIGHT COMPACT KAIROSOFT PIXEL ACTION DOCK
	-- =========================================================================
	local actionDock = Instance.new("Frame")
	actionDock.Name = "ActionDock"
	actionDock.AnchorPoint = Vector2.new(1, 1)
	actionDock.Position = UDim2.new(1, -10, 1, -10)
	actionDock.AutomaticSize = Enum.AutomaticSize.X
	actionDock.Size = UDim2.fromOffset(0, 38)
	actionDock.BackgroundTransparency = 1
	actionDock.ZIndex = 30
	actionDock.Parent = hudRoot

	local dockLayout = Instance.new("UIListLayout")
	dockLayout.SortOrder = Enum.SortOrder.LayoutOrder
	dockLayout.FillDirection = Enum.FillDirection.Horizontal
	dockLayout.HorizontalAlignment = Enum.HorizontalAlignment.Right
	dockLayout.VerticalAlignment = Enum.VerticalAlignment.Center
	dockLayout.Padding = UDim.new(0, 6)
	dockLayout.Parent = actionDock

	local homeBtn, homeText = createKairoButton(actionDock, "HomeBtn", 1, "home", "กลับบ้าน", K.BtnGreen, K.BtnGreenHi, K.WoodDark, 98, 32)
	local langBtn, langText = createKairoButton(actionDock, "LangBtn", 2, "globe", "ไทย / EN", K.WoodMain, K.WoodHighlight, K.WoodDark, 96, 32)
	local photoBtn, photoText = createKairoButton(actionDock, "PhotoBtn", 3, "camera", "ถ่ายรูป", K.BtnAmber, K.BtnAmberHi, K.WoodDark, 96, 32)
	local timeSkipBtn, timeText = createKairoButton(actionDock, "TimeSkipBtn", 4, "sun", "เวลา", K.WoodMain, K.WoodHighlight, K.WoodDark, 84, 32)
	local rainBtn, rainText = createKairoButton(actionDock, "RainBtn", 5, "rain", "ฝน: ปิด", K.WoodMain, K.WoodHighlight, K.WoodDark, 98, 32)

	-- Photo Mode Exit Pill (sharp Kairosoft wooden pill in top-right when HUD hidden)
	local photoExitBtn, _photoExitLbl = createKairoButton(hudGui, "PhotoExitBtn", 1, "camera", "ออกจากโหมดถ่ายรูป", K.BadgeOrange, K.BadgeOrangeHi, K.WoodDark, 174, 95)
	photoExitBtn.AnchorPoint = Vector2.new(1, 0)
	photoExitBtn.Position = UDim2.new(1, -10, 0, 10)
	photoExitBtn.Visible = false

	-- =========================================================================
	-- 4. BOTTOM-LEFT SLIM RETRO TELEMETRY & PC CONTROLS HINT
	-- =========================================================================
	local bottomLeft = Instance.new("Frame")
	bottomLeft.Name = "BottomLeftBar"
	bottomLeft.AnchorPoint = Vector2.new(0, 1)
	bottomLeft.Position = UDim2.new(0, 10, 1, -10)
	bottomLeft.AutomaticSize = Enum.AutomaticSize.X
	bottomLeft.Size = UDim2.fromOffset(0, 26)
	bottomLeft.BackgroundTransparency = 1
	bottomLeft.ZIndex = 30
	bottomLeft.Parent = hudRoot

	local blLayout = Instance.new("UIListLayout")
	blLayout.SortOrder = Enum.SortOrder.LayoutOrder
	blLayout.FillDirection = Enum.FillDirection.Horizontal
	blLayout.VerticalAlignment = Enum.VerticalAlignment.Center
	blLayout.Padding = UDim.new(0, 6)
	blLayout.Parent = bottomLeft

	local perfBadge = Instance.new("Frame")
	perfBadge.Name = "PerfBadge"
	perfBadge.LayoutOrder = 1
	perfBadge.Size = UDim2.fromOffset(224, 26)
	perfBadge.BackgroundColor3 = K.WoodDark
	perfBadge.ZIndex = 32
	perfBadge.Parent = bottomLeft
	addPixelBevel(perfBadge, K.Border, K.WoodMain, K.Border, 32)

	local perfLabel = Instance.new("TextLabel")
	perfLabel.Name = "PerfText"
	perfLabel.Size = UDim2.new(1, -12, 1, 0)
	perfLabel.Position = UDim2.fromOffset(6, 0)
	perfLabel.BackgroundTransparency = 1
	perfLabel.Font = Enum.Font.Code
	perfLabel.TextSize = 11
	perfLabel.TextColor3 = K.GoldYellow
	perfLabel.TextXAlignment = Enum.TextXAlignment.Left
	perfLabel.Text = "FPS: 60 | Sprites: 0 | 2D-Img"
	perfLabel.ZIndex = 35
	perfLabel.Parent = perfBadge

	local hintPill = Instance.new("Frame")
	hintPill.Name = "ControlsHint"
	hintPill.LayoutOrder = 2
	hintPill.AutomaticSize = Enum.AutomaticSize.X
	hintPill.Size = UDim2.fromOffset(0, 26)
	hintPill.BackgroundColor3 = K.CreamLight
	hintPill.ZIndex = 32
	hintPill.Parent = bottomLeft
	addPixelBevel(hintPill, K.Border, K.CreamHi, K.CreamStripe, 32)

	local hintContent = Instance.new("Frame")
	hintContent.Name = "Content"
	hintContent.AutomaticSize = Enum.AutomaticSize.X
	hintContent.Size = UDim2.fromOffset(0, 26)
	hintContent.BackgroundTransparency = 1
	hintContent.ZIndex = 34
	hintContent.Parent = hintPill

	local hintPad = Instance.new("UIPadding")
	hintPad.PaddingLeft = UDim.new(0, 10)
	hintPad.PaddingRight = UDim.new(0, 10)
	hintPad.Parent = hintContent

	local controlsHintLabel = Instance.new("TextLabel")
	controlsHintLabel.Name = "HintText"
	controlsHintLabel.AutomaticSize = Enum.AutomaticSize.X
	controlsHintLabel.Size = UDim2.fromOffset(0, 26)
	controlsHintLabel.BackgroundTransparency = 1
	controlsHintLabel.Font = Enum.Font.GothamBold
	controlsHintLabel.TextSize = 11
	controlsHintLabel.TextColor3 = C.UiTextDark
	controlsHintLabel.ZIndex = 35
	controlsHintLabel.Parent = hintContent

	-- =========================================================================
	-- 5. KAIROSOFT WHITE-AND-BLUE SPEECH BUBBLE TOAST BANNER
	-- =========================================================================
	local toastFrame = Instance.new("Frame")
	toastFrame.Name = "ToastBanner"
	toastFrame.AnchorPoint = Vector2.new(0.5, 0)
	toastFrame.Position = UDim2.new(0.5, 0, 0, BANNER_H + 14)
	toastFrame.AutomaticSize = Enum.AutomaticSize.X
	toastFrame.Size = UDim2.fromOffset(0, 32)
	toastFrame.BackgroundColor3 = K.White
	toastFrame.Visible = false
	toastFrame.ZIndex = 80
	toastFrame.Parent = hudGui

	local toastCorner = Instance.new("UICorner")
	toastCorner.CornerRadius = UDim.new(0, 5)
	toastCorner.Parent = toastFrame

	local toastStroke = Instance.new("UIStroke")
	toastStroke.Color = K.SpeechOutline
	toastStroke.Thickness = 2.5
	toastStroke.Parent = toastFrame

	local toastPad = Instance.new("UIPadding")
	toastPad.PaddingLeft = UDim.new(0, 14)
	toastPad.PaddingRight = UDim.new(0, 14)
	toastPad.Parent = toastFrame

	local toastLabel = Instance.new("TextLabel")
	toastLabel.Name = "ToastText"
	toastLabel.AutomaticSize = Enum.AutomaticSize.X
	toastLabel.Size = UDim2.fromOffset(0, 32)
	toastLabel.BackgroundTransparency = 1
	toastLabel.Font = Enum.Font.GothamBold
	toastLabel.TextSize = 13
	toastLabel.TextColor3 = K.SpeechText
	toastLabel.ZIndex = 82
	toastLabel.Parent = toastFrame

	local self = setmetatable({
		hudGui = hudGui,
		hudRoot = hudRoot,
		photoExitBtn = photoExitBtn,
		avatarImg = avatarImg,
		dayNumLabel = dayNumLabel,
		dayUnitLabel = dayUnitLabel,
		clockNumLabel = clockNumLabel,
		periodPips = periodPips,
		zoneLabel = zoneLabel,
		goldLabel = goldLabel,
		resCropsLabel = resCropsLabel,
		resHarvestLabel = resHarvestLabel,
		resStampsLabel = resStampsLabel,
		resPlayersLabel = resPlayersLabel,
		homeBtn = homeBtn,
		homeText = homeText,
		langBtn = langBtn,
		langText = langText,
		photoBtn = photoBtn,
		photoText = photoText,
		timeSkipBtn = timeSkipBtn,
		timeText = timeText,
		rainBtn = rainBtn,
		rainText = rainText,
		actionDock = actionDock,
		perfLabel = perfLabel,
		hintPill = hintPill,
		controlsHintLabel = controlsHintLabel,
		toastFrame = toastFrame,
		toastLabel = toastLabel,
		toastExpireClock = 0,
		language = initialLang,
		zoneKey = "zone.overworld",
		dayNumber = 1,
		normalizedTime = EngineConfig.InitialNormalizedTime,
		lastClockText = "",
		periodLabelKey = "time.morning",
		isRaining = false,
		photoMode = false,
		inputMode = "PC",
		callbacks = {},
		connections = {},
	}, HudController)

	-- Fetch local player Roblox Avatar HeadShot asynchronously
	if localPlayer.UserId > 0 then
		task.spawn(function()
			local ok, url = pcall(function()
				local content, _ready = Players:GetUserThumbnailAsync(
					localPlayer.UserId,
					Enum.ThumbnailType.HeadShot,
					Enum.ThumbnailSize.Size100x100
				)
				return content
			end)
			if ok and typeof(url) == "string" then
				self.avatarImg.Image = url
			end
		end)
	end

	self:_bindButtons()
	self:_refreshTexts()
	self:_updatePeriodPips()
	return self
end

function HudController:_bindButtons()
	table.insert(self.connections, self.homeBtn.MouseButton1Click:Connect(function()
		if self.callbacks.onHomeClicked then
			self.callbacks.onHomeClicked()
		end
	end))
	table.insert(self.connections, self.langBtn.MouseButton1Click:Connect(function()
		if self.callbacks.onToggleLanguage then
			self.callbacks.onToggleLanguage()
		end
	end))
	table.insert(self.connections, self.photoBtn.MouseButton1Click:Connect(function()
		if self.callbacks.onTogglePhotoMode then
			self.callbacks.onTogglePhotoMode()
		end
	end))
	table.insert(self.connections, self.photoExitBtn.MouseButton1Click:Connect(function()
		if self.callbacks.onTogglePhotoMode then
			self.callbacks.onTogglePhotoMode()
		end
	end))
	table.insert(self.connections, self.rainBtn.MouseButton1Click:Connect(function()
		if self.callbacks.onToggleRain then
			self.callbacks.onToggleRain()
		end
	end))
	table.insert(self.connections, self.timeSkipBtn.MouseButton1Click:Connect(function()
		if self.callbacks.onAdvanceTime then
			self.callbacks.onAdvanceTime()
		end
	end))
end

function HudController:setCallbacks(callbacks: HudCallbacks)
	self.callbacks = callbacks
end

function HudController:_updatePeriodPips()
	local activeCount = 1
	if self.periodLabelKey == "time.noon" then
		activeCount = 2
	elseif self.periodLabelKey == "time.evening" then
		activeCount = 3
	elseif self.periodLabelKey == "time.night" then
		activeCount = 4
	end
	for i, pip in ipairs(self.periodPips) do
		pip.BackgroundColor3 = if i <= activeCount then K.GoldYellow else K.PipOff
	end
end

function HudController:_refreshTexts()
	local lang = self.language
	self.homeText.Text = Localization.t(lang, "hud.home")
	self.langText.Text = Localization.t(lang, "hud.lang_toggle")
	self.photoText.Text = if lang == "th" then "ถ่ายรูป" else "Photo"
	local exitLbl = self.photoExitBtn:FindFirstChild("Label")
	if exitLbl and exitLbl:IsA("TextLabel") then
		exitLbl.Text = Localization.t(lang, "hud.photo_exit")
	end
	self.timeText.Text = if lang == "th" then "เวลา" else "Time"
	self.rainText.Text = Localization.t(lang, if self.isRaining then "hud.rain_on" else "hud.rain_off")
	self.rainBtn.BackgroundColor3 = if self.isRaining then K.BtnBlue else K.WoodMain

	self.dayNumLabel.Text = tostring(self.dayNumber)
	self.dayUnitLabel.Text = if lang == "th" then "ว" else "D"
	self.clockNumLabel.Text = formatClock24(self.normalizedTime)
	self.zoneLabel.Text = Localization.t(lang, self.zoneKey)

	local hintKey = if self.inputMode == "Mobile" then "hud.controls_mobile" else "hud.controls_pc"
	self.controlsHintLabel.Text = Localization.t(lang, hintKey)
	self.hintPill.Visible = (self.inputMode ~= "Mobile")

	if self.inputMode == "Mobile" then
		self.actionDock.Position = UDim2.new(1, -112, 1, -12)
	else
		self.actionDock.Position = UDim2.new(1, -10, 1, -10)
	end
end

function HudController:setLanguage(lang: Localization.LanguageCode)
	self.language = lang
	self:_refreshTexts()
end

function HudController:setZone(zoneKey: string)
	if self.zoneKey ~= zoneKey then
		self.zoneKey = zoneKey
		self.zoneLabel.Text = Localization.t(self.language, zoneKey)
	end
end

function HudController:setResources(res: HudResources)
	self.goldLabel.Text = formatCommaInt(res.gold)
	self.resCropsLabel.Text = formatCommaInt(res.readyCrops)
	self.resHarvestLabel.Text = formatCommaInt(res.harvested)
	self.resStampsLabel.Text = formatCommaInt(res.starStamps)
	self.resPlayersLabel.Text = string.format("%d/%d", res.onlinePlayers, res.maxPlayers)
end

function HudController:setInputMode(mode: string)
	if self.inputMode ~= mode then
		self.inputMode = mode
		self:_refreshTexts()
	end
end

function HudController:setWorldClock(dayNumber: number, normalizedTime: number, periodLabelKey: string, isRaining: boolean)
	local rainChanged = (self.isRaining ~= isRaining)
	local periodChanged = (self.periodLabelKey ~= periodLabelKey)
	local dayChanged = (self.dayNumber ~= dayNumber)
	local timeStr = formatClock24(normalizedTime)
	local dirty = rainChanged or periodChanged or dayChanged or (self.lastClockText ~= timeStr)

	self.dayNumber = dayNumber
	self.normalizedTime = normalizedTime
	self.periodLabelKey = periodLabelKey
	self.isRaining = isRaining

	if not dirty then
		return
	end

	self.lastClockText = timeStr
	self.clockNumLabel.Text = timeStr
	if dayChanged then
		self.dayNumLabel.Text = tostring(dayNumber)
	end
	if periodChanged then
		self:_updatePeriodPips()
	end
	if rainChanged then
		self.rainText.Text = Localization.t(self.language, if isRaining then "hud.rain_on" else "hud.rain_off")
		self.rainBtn.BackgroundColor3 = if isRaining then K.BtnBlue else K.WoodMain
	end
end

function HudController:setPhotoMode(enabled: boolean)
	self.photoMode = enabled
	self.hudRoot.Visible = not enabled
	self.photoExitBtn.Visible = enabled
end

function HudController:updateTelemetry(fps: number, visibleSprites: number, usingEditableImage: boolean)
	local fpsStr = Localization.t(self.language, "hud.fps", { fps = math.floor(fps + 0.5) })
	local sprStr = Localization.t(self.language, "hud.instances", { count = visibleSprites })
	local modeTag = if usingEditableImage then "2D-Img" else "2D-Frm"
	self.perfLabel.Text = string.format("%s | %s | %s", fpsStr, sprStr, modeTag)
end

function HudController:showToast(text: string, durationSec: number?)
	self.toastLabel.Text = text
	self.toastFrame.Visible = true
	self.toastExpireClock = os.clock() + (durationSec or 3.2)
end

function HudController:update(nowClock: number)
	if self.toastFrame.Visible and nowClock >= self.toastExpireClock then
		self.toastFrame.Visible = false
	end
end

function HudController:destroy()
	for _, conn in ipairs(self.connections) do
		conn:Disconnect()
	end
	table.clear(self.connections)
	self.hudGui:Destroy()
end

return HudController
