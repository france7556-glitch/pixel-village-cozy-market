--!strict
--[[
	Phase1UI.luau
	Kairosoft Pocket-Harvest Styled Pixel UI for Phase 1 Core Gameplay:
	- Bottom-Center 6-Slot Pixel Hotbar (Hand, Hoe, Water, Seed Pouch, Fishing Rod, Bag)
	- Tabbed Kairosoft Pixel Modals: General Store, Roadside Stall, Carpenter, Town Board, Backpack
	- Stardew-Style 2D Fishing Bar Minigame (Mouse / Space / Touch Hold)
	Follows ADR-003 strict pixel styling: 0px corners, #3A200C Miter strokes, wood & cream headers.
]]

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local UserInputService = game:GetService("UserInputService")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local EngineConfig = require(Shared.Config.EngineConfig)
local Localization = require(Shared.Data.Localization)
local ItemRegistry = require(Shared.Data.ItemRegistry)

export type ToolKind = "Hand" | "Hoe" | "Water" | "Seed" | "Rod"
export type ModalKind = "GeneralStore" | "Roadside" | "Carpenter" | "TownBoard" | "Bag"

export type ProfileState = {
	gold: number,
	starStamps: number,
	plotTier: number,
	houseLevel: number,
	inventory: { [string]: number },
	plantedCount: number,
	produceCount: number,
	almanacCount: number,
	neighborWaterCount: number,
	completedOrders: { [string]: boolean },
	hotItemId: number,
	dailyOrders: { { index: number, itemId: number, qty: number, rewardGold: number, rewardStamps: number } },
}

export type Phase1Callbacks = {
	onBuySeed: (seedId: number, qty: number) -> (),
	onSellItem: (invKey: number, qty: number?) -> (),
	onSellAll: () -> (),
	onDeliverOrder: (orderIdx: number) -> (),
	onPurchaseUpgrade: (kind: string) -> (),
	onFinishFishing: (sessionId: number, success: boolean) -> (),
}

-- Kairosoft Pixel Palette (matches HudController ADR-003)
local K = {
	Border = Color3.fromHex("#3A200C"),
	WoodDark = Color3.fromHex("#7D4A1F"),
	WoodMain = Color3.fromHex("#9E622B"),
	WoodHi = Color3.fromHex("#C88A4B"),
	Cream = Color3.fromHex("#F5E7CC"),
	CreamHi = Color3.fromHex("#FFF8E8"),
	CreamShade = Color3.fromHex("#DFC8A0"),
	Green = Color3.fromHex("#5CA844"),
	GreenDark = Color3.fromHex("#3E782C"),
	Blue = Color3.fromHex("#468DC4"),
	Amber = Color3.fromHex("#E6A335"),
	Red = Color3.fromHex("#C95042"),
	GoldText = Color3.fromHex("#FFE66D"),
	ActiveSlot = Color3.fromHex("#FFE899"),
	TextDark = Color3.fromHex("#3A200C"),
	TextWhite = Color3.fromHex("#FFFDF5"),
}

local Phase1UI = {}
Phase1UI.__index = Phase1UI

export type Phase1UI = typeof(setmetatable({} :: {
	gui: ScreenGui,
	lang: Localization.LanguageCode,
	callbacks: Phase1Callbacks,
	profile: ProfileState,
	selectedTool: ToolKind,
	selectedSeedId: number,
	activeModal: ModalKind?,
	shopTab: "Seeds" | "Sell",
	photoMode: boolean,

	hotbarFrame: Frame,
	slotButtons: { [string]: TextButton },
	slotLabels: { [string]: TextLabel },
	seedCountBadge: TextLabel,
	seedColorSwatch: Frame,

	modalBackdrop: TextButton,
	modalFrame: Frame,
	modalTitle: TextLabel,
	modalSubBanner: TextLabel,
	modalCloseBtn: TextButton,
	tabRow: Frame,
	tabSeedsBtn: TextButton,
	tabSellBtn: TextButton,
	modalScroll: ScrollingFrame,
	modalFooterBtn: TextButton,

	-- Fishing minigame state
	fishFrame: Frame,
	fishTitle: TextLabel,
	fishTrack: Frame,
	fishZone: Frame,
	fishIcon: Frame,
	fishProgFill: Frame,
	fishHoldBtn: TextButton,
	fishingActive: boolean,
	fishSessionId: number,
	fishDifficulty: number,
	fishPos: number, -- 0..1
	fishTarget: number, -- 0..1
	fishTimer: number,
	barPos: number, -- 0..1
	barVel: number,
	barHeight: number,
	catchProgress: number, -- 0..1
	holdingReel: boolean,

	connections: { RBXScriptConnection },
}, Phase1UI))

local function addStroke(parent: GuiObject, thickness: number?, color: Color3?)
	local s = Instance.new("UIStroke")
	s.Color = color or K.Border
	s.Thickness = thickness or 2
	s.LineJoinMode = Enum.LineJoinMode.Miter
	s.Parent = parent
end

local function makePixelButton(
	parent: Instance,
	name: string,
	bg: Color3,
	text: string,
	size: UDim2,
	pos: UDim2,
	z: number
): TextButton
	local btn = Instance.new("TextButton")
	btn.Name = name
	btn.Size = size
	btn.Position = pos
	btn.BackgroundColor3 = bg
	btn.BorderSizePixel = 0
	btn.AutoButtonColor = true
	btn.Font = Enum.Font.GothamBold
	btn.TextSize = 12
	btn.TextColor3 = K.TextWhite
	btn.Text = text
	btn.ZIndex = z
	btn.Parent = parent
	addStroke(btn, 2, K.Border)

	local textStroke = Instance.new("UIStroke")
	textStroke.Color = K.Border
	textStroke.Thickness = 1.5
	textStroke.ApplyStrokeMode = Enum.ApplyStrokeMode.Contextual
	textStroke.Parent = btn

	return btn
end

function Phase1UI.new(playerGui: PlayerGui, lang: Localization.LanguageCode, callbacks: Phase1Callbacks): Phase1UI
	local existing = playerGui:FindFirstChild("PixelVillagePhase1UI")
	if existing then
		existing:Destroy()
	end

	local gui = Instance.new("ScreenGui")
	gui.Name = "PixelVillagePhase1UI"
	gui.IgnoreGuiInset = true
	gui.ResetOnSpawn = false
	gui.DisplayOrder = 25
	gui.ZIndexBehavior = Enum.ZIndexBehavior.Global
	gui.Parent = playerGui

	local baseZ = EngineConfig.ZLayers.Hud + 200

	-- ── 1. Bottom-Center Kairosoft 6-Slot Pixel Hotbar ───────────────────────
	local hotbarFrame = Instance.new("Frame")
	hotbarFrame.Name = "KairoHotbar"
	hotbarFrame.AnchorPoint = Vector2.new(0.5, 1)
	hotbarFrame.Position = UDim2.new(0.5, 0, 1, -10)
	hotbarFrame.Size = UDim2.fromOffset(396, 52)
	hotbarFrame.BackgroundColor3 = K.WoodDark
	hotbarFrame.BorderSizePixel = 0
	hotbarFrame.ZIndex = baseZ
	hotbarFrame.Parent = gui
	addStroke(hotbarFrame, 2, K.Border)

	local hbHi = Instance.new("Frame")
	hbHi.Size = UDim2.new(1, 0, 0, 2)
	hbHi.BackgroundColor3 = K.WoodHi
	hbHi.BorderSizePixel = 0
	hbHi.ZIndex = baseZ + 1
	hbHi.Parent = hotbarFrame

	local slotDefs = {
		{ key = "Hand", num = "1", color = K.Green, icon = "✋", loc = "tool.hand" },
		{ key = "Hoe", num = "2", color = K.WoodMain, icon = "⛏", loc = "tool.hoe" },
		{ key = "Water", num = "3", color = K.Blue, icon = "💧", loc = "tool.water" },
		{ key = "Seed", num = "4", color = K.Amber, icon = "🌱", loc = "tool.seed" },
		{ key = "Rod", num = "5", color = Color3.fromHex("#3D7A9E"), icon = "🎣", loc = "tool.rod" },
		{ key = "Bag", num = "6", color = Color3.fromHex("#B86B35"), icon = "🎒", loc = "tool.bag" },
	}

	local slotButtons: { [string]: TextButton } = {}
	local slotLabels: { [string]: TextLabel } = {}
	local seedCountBadge: TextLabel
	local seedColorSwatch: Frame

	for i, sd in ipairs(slotDefs) do
		local slot = Instance.new("TextButton")
		slot.Name = "Slot_" .. sd.key
		slot.Position = UDim2.fromOffset(6 + (i - 1) * 64, 5)
		slot.Size = UDim2.fromOffset(60, 42)
		slot.BackgroundColor3 = K.Cream
		slot.BorderSizePixel = 0
		slot.Text = ""
		slot.AutoButtonColor = false
		slot.ZIndex = baseZ + 2
		slot.Parent = hotbarFrame
		addStroke(slot, 2, K.Border)

		-- Keybind number tag (1..6)
		local numLbl = Instance.new("TextLabel")
		numLbl.Position = UDim2.fromOffset(2, 1)
		numLbl.Size = UDim2.fromOffset(14, 12)
		numLbl.BackgroundTransparency = 1
		numLbl.Font = Enum.Font.GothamBold
		numLbl.TextSize = 10
		numLbl.TextColor3 = K.WoodDark
		numLbl.TextXAlignment = Enum.TextXAlignment.Left
		numLbl.Text = sd.num
		numLbl.ZIndex = baseZ + 4
		numLbl.Parent = slot

		-- Pixel color swatch badge for tool
		local sw = Instance.new("Frame")
		sw.Position = UDim2.fromOffset(22, 4)
		sw.Size = UDim2.fromOffset(18, 18)
		sw.BackgroundColor3 = sd.color
		sw.BorderSizePixel = 0
		sw.ZIndex = baseZ + 3
		sw.Parent = slot
		addStroke(sw, 1, K.Border)

		local ic = Instance.new("TextLabel")
		ic.Size = UDim2.fromScale(1, 1)
		ic.BackgroundTransparency = 1
		ic.Font = Enum.Font.GothamBold
		ic.TextSize = 12
		ic.TextColor3 = K.TextWhite
		ic.Text = sd.icon
		ic.ZIndex = baseZ + 4
		ic.Parent = sw

		local lbl = Instance.new("TextLabel")
		lbl.Position = UDim2.fromOffset(2, 24)
		lbl.Size = UDim2.new(1, -4, 0, 16)
		lbl.BackgroundTransparency = 1
		lbl.Font = Enum.Font.GothamBold
		lbl.TextSize = 10
		lbl.TextColor3 = K.TextDark
		lbl.TextTruncate = Enum.TextTruncate.AtEnd
		lbl.Text = Localization.t(lang, sd.loc)
		lbl.ZIndex = baseZ + 4
		lbl.Parent = slot

		if sd.key == "Seed" then
			seedColorSwatch = sw
			local badge = Instance.new("TextLabel")
			badge.Name = "SeedCount"
			badge.AnchorPoint = Vector2.new(1, 0)
			badge.Position = UDim2.new(1, -2, 0, 1)
			badge.Size = UDim2.fromOffset(22, 12)
			badge.BackgroundColor3 = K.Border
			badge.BorderSizePixel = 0
			badge.Font = Enum.Font.GothamBold
			badge.TextSize = 9
			badge.TextColor3 = K.GoldText
			badge.Text = "x5"
			badge.ZIndex = baseZ + 5
			badge.Parent = slot
			seedCountBadge = badge
		end

		slotButtons[sd.key] = slot
		slotLabels[sd.key] = lbl
	end

	-- ── 2. Kairosoft Modal Panel (Shops / Carpenter / Town Board / Bag) ──────
	local modalZ = baseZ + 60
	local modalBackdrop = Instance.new("TextButton")
	modalBackdrop.Name = "ModalBackdrop"
	modalBackdrop.Size = UDim2.fromScale(1, 1)
	modalBackdrop.BackgroundColor3 = Color3.fromRGB(20, 14, 10)
	modalBackdrop.BackgroundTransparency = 0.48
	modalBackdrop.BorderSizePixel = 0
	modalBackdrop.Text = ""
	modalBackdrop.AutoButtonColor = false
	modalBackdrop.Visible = false
	modalBackdrop.ZIndex = modalZ
	modalBackdrop.Parent = gui

	local modalFrame = Instance.new("Frame")
	modalFrame.Name = "KairoModal"
	modalFrame.AnchorPoint = Vector2.new(0.5, 0.5)
	modalFrame.Position = UDim2.fromScale(0.5, 0.48)
	modalFrame.Size = UDim2.fromOffset(470, 340)
	modalFrame.BackgroundColor3 = K.Cream
	modalFrame.BorderSizePixel = 0
	modalFrame.Visible = false
	modalFrame.ZIndex = modalZ + 2
	modalFrame.Parent = gui
	addStroke(modalFrame, 3, K.Border)

	-- Wood Header Banner
	local header = Instance.new("Frame")
	header.Size = UDim2.new(1, 0, 0, 34)
	header.BackgroundColor3 = K.WoodMain
	header.BorderSizePixel = 0
	header.ZIndex = modalZ + 3
	header.Parent = modalFrame

	local headerLine = Instance.new("Frame")
	headerLine.Position = UDim2.new(0, 0, 1, -2)
	headerLine.Size = UDim2.new(1, 0, 0, 2)
	headerLine.BackgroundColor3 = K.Border
	headerLine.BorderSizePixel = 0
	headerLine.ZIndex = modalZ + 4
	headerLine.Parent = header

	local modalTitle = Instance.new("TextLabel")
	modalTitle.Position = UDim2.fromOffset(10, 0)
	modalTitle.Size = UDim2.new(1, -80, 1, -2)
	modalTitle.BackgroundTransparency = 1
	modalTitle.Font = Enum.Font.GothamBold
	modalTitle.TextSize = 14
	modalTitle.TextColor3 = K.TextWhite
	modalTitle.TextXAlignment = Enum.TextXAlignment.Left
	modalTitle.Text = ""
	modalTitle.ZIndex = modalZ + 4
	modalTitle.Parent = header
	addStroke(modalTitle, 1.5, K.Border)

	local modalCloseBtn = makePixelButton(
		header,
		"CloseBtn",
		K.Red,
		Localization.t(lang, "ui.close"),
		UDim2.fromOffset(58, 24),
		UDim2.new(1, -64, 0, 4),
		modalZ + 5
	)

	-- Sub Banner (Hot Item / Gold summary)
	local modalSubBanner = Instance.new("TextLabel")
	modalSubBanner.Position = UDim2.fromOffset(10, 38)
	modalSubBanner.Size = UDim2.new(1, -20, 0, 22)
	modalSubBanner.BackgroundColor3 = K.CreamHi
	modalSubBanner.BorderSizePixel = 0
	modalSubBanner.Font = Enum.Font.GothamBold
	modalSubBanner.TextSize = 11
	modalSubBanner.TextColor3 = K.WoodDark
	modalSubBanner.Text = ""
	modalSubBanner.ZIndex = modalZ + 3
	modalSubBanner.Parent = modalFrame
	addStroke(modalSubBanner, 1, K.WoodMain)

	-- Tab row (shown for GeneralStore)
	local tabRow = Instance.new("Frame")
	tabRow.Position = UDim2.fromOffset(10, 64)
	tabRow.Size = UDim2.new(1, -20, 0, 26)
	tabRow.BackgroundTransparency = 1
	tabRow.Visible = false
	tabRow.ZIndex = modalZ + 3
	tabRow.Parent = modalFrame

	local tabSeedsBtn = makePixelButton(tabRow, "TabSeeds", K.Green, Localization.t(lang, "ui.tab_seeds"), UDim2.new(0.5, -4, 1, 0), UDim2.fromOffset(0, 0), modalZ + 4)
	local tabSellBtn = makePixelButton(tabRow, "TabSell", K.Amber, Localization.t(lang, "ui.tab_sell"), UDim2.new(0.5, -4, 1, 0), UDim2.new(0.5, 4, 0, 0), modalZ + 4)

	-- Scrollable content list
	local modalScroll = Instance.new("ScrollingFrame")
	modalScroll.Position = UDim2.fromOffset(10, 96)
	modalScroll.Size = UDim2.new(1, -20, 1, -142)
	modalScroll.BackgroundColor3 = K.CreamShade
	modalScroll.BorderSizePixel = 0
	modalScroll.ScrollBarThickness = 6
	modalScroll.ScrollBarImageColor3 = K.WoodDark
	modalScroll.AutomaticCanvasSize = Enum.AutomaticSize.Y
	modalScroll.CanvasSize = UDim2.fromOffset(0, 0)
	modalScroll.ZIndex = modalZ + 3
	modalScroll.Parent = modalFrame
	addStroke(modalScroll, 2, K.Border)

	local listLayout = Instance.new("UIListLayout")
	listLayout.SortOrder = Enum.SortOrder.LayoutOrder
	listLayout.Padding = UDim.new(0, 5)
	listLayout.Parent = modalScroll

	local listPad = Instance.new("UIPadding")
	listPad.PaddingTop = UDim.new(0, 6)
	listPad.PaddingBottom = UDim.new(0, 6)
	listPad.PaddingLeft = UDim.new(0, 6)
	listPad.PaddingRight = UDim.new(0, 6)
	listPad.Parent = modalScroll

	-- Footer Action Button (e.g., Sell All Produce!)
	local modalFooterBtn = makePixelButton(
		modalFrame,
		"FooterBtn",
		K.Green,
		"",
		UDim2.new(1, -20, 0, 32),
		UDim2.new(0, 10, 1, -40),
		modalZ + 4
	)
	modalFooterBtn.Visible = false

	-- ── 3. Stardew-Style 2D Fishing Bar Minigame ─────────────────────────────
	local fishZ = baseZ + 90
	local fishFrame = Instance.new("Frame")
	fishFrame.Name = "FishingMinigame"
	fishFrame.AnchorPoint = Vector2.new(0.5, 0.5)
	fishFrame.Position = UDim2.fromScale(0.5, 0.48)
	fishFrame.Size = UDim2.fromOffset(320, 140)
	fishFrame.BackgroundColor3 = K.Cream
	fishFrame.BorderSizePixel = 0
	fishFrame.Visible = false
	fishFrame.ZIndex = fishZ
	fishFrame.Parent = gui
	addStroke(fishFrame, 3, K.Border)

	local fishTitle = Instance.new("TextLabel")
	fishTitle.Position = UDim2.fromOffset(8, 6)
	fishTitle.Size = UDim2.new(1, -16, 0, 26)
	fishTitle.BackgroundColor3 = K.Blue
	fishTitle.BorderSizePixel = 0
	fishTitle.Font = Enum.Font.GothamBold
	fishTitle.TextSize = 11
	fishTitle.TextColor3 = K.TextWhite
	fishTitle.TextWrapped = true
	fishTitle.Text = Localization.t(lang, "ui.fish_title")
	fishTitle.ZIndex = fishZ + 1
	fishTitle.Parent = fishFrame
	addStroke(fishTitle, 2, K.Border)

	-- Horizontal Water Track (super readable on PC & Mobile!)
	local fishTrack = Instance.new("Frame")
	fishTrack.Position = UDim2.fromOffset(14, 42)
	fishTrack.Size = UDim2.new(1, -28, 0, 28)
	fishTrack.BackgroundColor3 = Color3.fromHex("#337FA6")
	fishTrack.BorderSizePixel = 0
	fishTrack.ZIndex = fishZ + 1
	fishTrack.Parent = fishFrame
	addStroke(fishTrack, 2, K.Border)

	-- Player's Green Catch Bar
	local fishZone = Instance.new("Frame")
	fishZone.Size = UDim2.new(0.28, 0, 1, -4)
	fishZone.Position = UDim2.new(0.35, 0, 0, 2)
	fishZone.BackgroundColor3 = Color3.fromHex("#7ED348")
	fishZone.BackgroundTransparency = 0.2
	fishZone.BorderSizePixel = 0
	fishZone.ZIndex = fishZ + 2
	fishZone.Parent = fishTrack
	addStroke(fishZone, 2, Color3.fromHex("#24461D"))

	-- Moving Fish Icon
	local fishIcon = Instance.new("Frame")
	fishIcon.AnchorPoint = Vector2.new(0.5, 0.5)
	fishIcon.Position = UDim2.fromScale(0.5, 0.5)
	fishIcon.Size = UDim2.fromOffset(22, 16)
	fishIcon.BackgroundColor3 = Color3.fromHex("#FFD24C")
	fishIcon.BorderSizePixel = 0
	fishIcon.ZIndex = fishZ + 3
	fishIcon.Parent = fishTrack
	addStroke(fishIcon, 2, K.Border)

	local fishEmoji = Instance.new("TextLabel")
	fishEmoji.Size = UDim2.fromScale(1, 1)
	fishEmoji.BackgroundTransparency = 1
	fishEmoji.Font = Enum.Font.GothamBold
	fishEmoji.TextSize = 12
	fishEmoji.Text = "🐟"
	fishEmoji.ZIndex = fishZ + 4
	fishEmoji.Parent = fishIcon

	-- Catch Progress Bar
	local progBg = Instance.new("Frame")
	progBg.Position = UDim2.fromOffset(14, 78)
	progBg.Size = UDim2.new(1, -28, 0, 14)
	progBg.BackgroundColor3 = K.WoodDark
	progBg.BorderSizePixel = 0
	progBg.ZIndex = fishZ + 1
	progBg.Parent = fishFrame
	addStroke(progBg, 2, K.Border)

	local fishProgFill = Instance.new("Frame")
	fishProgFill.Size = UDim2.fromScale(0.3, 1)
	fishProgFill.BackgroundColor3 = K.Amber
	fishProgFill.BorderSizePixel = 0
	fishProgFill.ZIndex = fishZ + 2
	fishProgFill.Parent = progBg

	-- Mobile/Click Hold-to-Reel Big Button
	local fishHoldBtn = makePixelButton(
		fishFrame,
		"HoldReelBtn",
		K.Green,
		Localization.t(lang, "ui.fish_hold"),
		UDim2.new(1, -28, 0, 32),
		UDim2.fromOffset(14, 100),
		fishZ + 2
	)

	local defaultProfile: ProfileState = {
		gold = 50,
		starStamps = 0,
		plotTier = 1,
		houseLevel = 1,
		inventory = { ["101"] = 5 },
		plantedCount = 3,
		produceCount = 0,
		almanacCount = 0,
		neighborWaterCount = 0,
		completedOrders = {},
		hotItemId = 201,
		dailyOrders = {},
	}

	local self = setmetatable({
		gui = gui,
		lang = lang,
		callbacks = callbacks,
		profile = defaultProfile,
		selectedTool = "Hand" :: ToolKind,
		selectedSeedId = 101,
		activeModal = nil :: ModalKind?,
		shopTab = "Seeds" :: "Seeds" | "Sell",
		photoMode = false,

		hotbarFrame = hotbarFrame,
		slotButtons = slotButtons,
		slotLabels = slotLabels,
		seedCountBadge = seedCountBadge,
		seedColorSwatch = seedColorSwatch,

		modalBackdrop = modalBackdrop,
		modalFrame = modalFrame,
		modalTitle = modalTitle,
		modalSubBanner = modalSubBanner,
		modalCloseBtn = modalCloseBtn,
		tabRow = tabRow,
		tabSeedsBtn = tabSeedsBtn,
		tabSellBtn = tabSellBtn,
		modalScroll = modalScroll,
		modalFooterBtn = modalFooterBtn,

		fishFrame = fishFrame,
		fishTitle = fishTitle,
		fishTrack = fishTrack,
		fishZone = fishZone,
		fishIcon = fishIcon,
		fishProgFill = fishProgFill,
		fishHoldBtn = fishHoldBtn,
		fishingActive = false,
		fishSessionId = 0,
		fishDifficulty = 1,
		fishPos = 0.5,
		fishTarget = 0.65,
		fishTimer = 0,
		barPos = 0.5,
		barVel = 0,
		barHeight = 0.28,
		catchProgress = 0.30,
		holdingReel = false,

		connections = {} :: { RBXScriptConnection },
	}, Phase1UI)

	-- Wire Hotbar buttons
	for _, sd in ipairs(slotDefs) do
		table.insert(self.connections, slotButtons[sd.key].Activated:Connect(function()
			if sd.key == "Bag" then
				if self.activeModal == "Bag" then
					self:closeModal()
				else
					self:openModal("Bag")
				end
			elseif sd.key == "Seed" then
				if self.selectedTool == "Seed" then
					self:cycleOwnedSeed()
				else
					self:selectTool("Seed")
				end
			else
				self:selectTool(sd.key :: ToolKind)
			end
		end))
	end

	-- Modal buttons
	table.insert(self.connections, modalCloseBtn.Activated:Connect(function()
		self:closeModal()
	end))
	table.insert(self.connections, modalBackdrop.Activated:Connect(function()
		self:closeModal()
	end))
	table.insert(self.connections, tabSeedsBtn.Activated:Connect(function()
		self.shopTab = "Seeds"
		self:_rebuildModalContent()
	end))
	table.insert(self.connections, tabSellBtn.Activated:Connect(function()
		self.shopTab = "Sell"
		self:_rebuildModalContent()
	end))
	table.insert(self.connections, modalFooterBtn.Activated:Connect(function()
		self.callbacks.onSellAll()
	end))

	-- Fishing reel hold inputs (Button + Spacebar + Mouse Left)
	table.insert(self.connections, fishHoldBtn.MouseButton1Down:Connect(function()
		self.holdingReel = true
	end))
	table.insert(self.connections, fishHoldBtn.MouseButton1Up:Connect(function()
		self.holdingReel = false
	end))
	table.insert(self.connections, UserInputService.InputBegan:Connect(function(input: InputObject, gpe: boolean)
		if self.fishingActive then
			if input.KeyCode == Enum.KeyCode.Space or input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch then
				self.holdingReel = true
			elseif input.KeyCode == Enum.KeyCode.Escape then
				self:_finishFishing(false)
			end
			return
		end
		if gpe then
			return
		end
		if input.KeyCode == Enum.KeyCode.One then
			self:selectTool("Hand")
		elseif input.KeyCode == Enum.KeyCode.Two then
			self:selectTool("Hoe")
		elseif input.KeyCode == Enum.KeyCode.Three then
			self:selectTool("Water")
		elseif input.KeyCode == Enum.KeyCode.Four then
			if self.selectedTool == "Seed" then
				self:cycleOwnedSeed()
			else
				self:selectTool("Seed")
			end
		elseif input.KeyCode == Enum.KeyCode.Five then
			self:selectTool("Rod")
		elseif input.KeyCode == Enum.KeyCode.Six or input.KeyCode == Enum.KeyCode.B then
			if self.activeModal == "Bag" then
				self:closeModal()
			else
				self:openModal("Bag")
			end
		elseif input.KeyCode == Enum.KeyCode.Escape and self.activeModal then
			self:closeModal()
		end
	end))
	table.insert(self.connections, UserInputService.InputEnded:Connect(function(input: InputObject)
		if input.KeyCode == Enum.KeyCode.Space or input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch then
			self.holdingReel = false
		end
	end))

	self:_refreshHotbar()
	return self
end

function Phase1UI:isModalOrMinigameOpen(): boolean
	return self.activeModal ~= nil or self.fishingActive
end

function Phase1UI:getSelectedTool(): ToolKind
	return self.selectedTool
end

function Phase1UI:getSelectedSeedId(): number
	return self.selectedSeedId
end

function Phase1UI:selectTool(tool: ToolKind)
	self.selectedTool = tool
	self:_refreshHotbar()
end

function Phase1UI:selectSeed(seedId: number)
	if ItemRegistry.CropsBySeedId[seedId] then
		self.selectedSeedId = seedId
		self.selectedTool = "Seed"
		self:_refreshHotbar()
		if self.activeModal == "Bag" then
			self:_rebuildModalContent()
		end
	end
end

function Phase1UI:cycleOwnedSeed()
	local ownedSeeds: { number } = {}
	for _, c in ipairs(ItemRegistry.Crops) do
		local cnt = self.profile.inventory[tostring(c.seedId)] or 0
		if cnt > 0 then
			table.insert(ownedSeeds, c.seedId)
		end
	end
	if #ownedSeeds == 0 then
		return
	end
	local curIdx = 1
	for i, sid in ipairs(ownedSeeds) do
		if sid == self.selectedSeedId then
			curIdx = i
			break
		end
	end
	self.selectedSeedId = ownedSeeds[(curIdx % #ownedSeeds) + 1]
	self:_refreshHotbar()
end

function Phase1UI:setPhotoMode(enabled: boolean)
	self.photoMode = enabled
	self.hotbarFrame.Visible = not enabled
	if enabled then
		self:closeModal()
	end
end

function Phase1UI:setLanguage(lang: Localization.LanguageCode)
	self.lang = lang
	self.modalCloseBtn.Text = Localization.t(lang, "ui.close")
	self.tabSeedsBtn.Text = Localization.t(lang, "ui.tab_seeds")
	self.tabSellBtn.Text = Localization.t(lang, "ui.tab_sell")
	self.fishTitle.Text = Localization.t(lang, "ui.fish_title")
	self.fishHoldBtn.Text = Localization.t(lang, "ui.fish_hold")
	self:_refreshHotbar()
	if self.activeModal then
		self:_rebuildModalContent()
	end
end

function Phase1UI:applyProfileSync(data: any)
	if typeof(data) ~= "table" then
		return
	end
	self.profile = {
		gold = data.gold or 0,
		starStamps = data.starStamps or 0,
		plotTier = data.plotTier or 1,
		houseLevel = data.houseLevel or 1,
		inventory = if typeof(data.inventory) == "table" then data.inventory else {},
		plantedCount = data.plantedCount or 0,
		produceCount = data.produceCount or 0,
		almanacCount = data.almanacCount or 0,
		neighborWaterCount = data.neighborWaterCount or 0,
		completedOrders = if typeof(data.completedOrders) == "table" then data.completedOrders else {},
		hotItemId = data.hotItemId or 201,
		dailyOrders = if typeof(data.dailyOrders) == "table" then data.dailyOrders else {},
	}

	-- Auto-select an owned seed if current seed count is 0
	if (self.profile.inventory[tostring(self.selectedSeedId)] or 0) <= 0 then
		for _, c in ipairs(ItemRegistry.Crops) do
			if (self.profile.inventory[tostring(c.seedId)] or 0) > 0 then
				self.selectedSeedId = c.seedId
				break
			end
		end
	end

	self:_refreshHotbar()
	if self.activeModal then
		self:_rebuildModalContent()
	end
end

function Phase1UI:_refreshHotbar()
	local mapKeys: { [string]: string } = {
		Hand = "tool.hand",
		Hoe = "tool.hoe",
		Water = "tool.water",
		Rod = "tool.rod",
		Bag = "tool.bag",
	}
	for key, btn in pairs(self.slotButtons) do
		local isSelected = (key == self.selectedTool) or (key == "Bag" and self.activeModal == "Bag")
		btn.BackgroundColor3 = if isSelected then K.ActiveSlot else K.Cream
		if mapKeys[key] then
			self.slotLabels[key].Text = Localization.t(self.lang, mapKeys[key])
		end
	end

	local seedDef = ItemRegistry.CropsBySeedId[self.selectedSeedId]
	local count = self.profile.inventory[tostring(self.selectedSeedId)] or 0
	self.seedCountBadge.Text = "x" .. tostring(count)
	if seedDef then
		self.slotLabels.Seed.Text = Localization.t(self.lang, seedDef.nameKey)
		self.seedColorSwatch.BackgroundColor3 = seedDef.colorMain
	else
		self.slotLabels.Seed.Text = Localization.t(self.lang, "tool.seed")
	end
end

function Phase1UI:openModal(kind: ModalKind)
	if self.fishingActive then
		return
	end
	self.activeModal = kind
	if kind == "GeneralStore" then
		self.shopTab = "Seeds"
	end
	self.modalBackdrop.Visible = true
	self.modalFrame.Visible = true
	self:_refreshHotbar()
	self:_rebuildModalContent()
end

function Phase1UI:closeModal()
	self.activeModal = nil
	self.modalBackdrop.Visible = false
	self.modalFrame.Visible = false
	self:_refreshHotbar()
end

function Phase1UI:_clearScroll()
	for _, child in ipairs(self.modalScroll:GetChildren()) do
		if child:IsA("GuiObject") then
			child:Destroy()
		end
	end
end

function Phase1UI:_computeTotalSellValue(): number
	local total = 0
	for sk, count in pairs(self.profile.inventory) do
		local invKey = tonumber(sk)
		if invKey and count > 0 then
			local baseId = ItemRegistry.decodeInventoryKey(invKey)
			local def = ItemRegistry.ItemsById[baseId]
			if def and def.category ~= "Seed" then
				total += ItemRegistry.getSellPrice(invKey, self.profile.hotItemId) * count
			end
		end
	end
	return total
end

function Phase1UI:_makeRow(order: number, swatchColor: Color3, titleText: string, subText: string): Frame
	local row = Instance.new("Frame")
	row.LayoutOrder = order
	row.Size = UDim2.new(1, 0, 0, 40)
	row.BackgroundColor3 = K.CreamHi
	row.BorderSizePixel = 0
	row.ZIndex = self.modalScroll.ZIndex + 1
	row.Parent = self.modalScroll
	addStroke(row, 1, K.WoodMain)

	local sw = Instance.new("Frame")
	sw.Position = UDim2.fromOffset(6, 8)
	sw.Size = UDim2.fromOffset(24, 24)
	sw.BackgroundColor3 = swatchColor
	sw.BorderSizePixel = 0
	sw.ZIndex = row.ZIndex + 1
	sw.Parent = row
	addStroke(sw, 1, K.Border)

	local tLbl = Instance.new("TextLabel")
	tLbl.Position = UDim2.fromOffset(38, 3)
	tLbl.Size = UDim2.new(1, -180, 0, 18)
	tLbl.BackgroundTransparency = 1
	tLbl.Font = Enum.Font.GothamBold
	tLbl.TextSize = 12
	tLbl.TextColor3 = K.TextDark
	tLbl.TextXAlignment = Enum.TextXAlignment.Left
	tLbl.TextTruncate = Enum.TextTruncate.AtEnd
	tLbl.Text = titleText
	tLbl.ZIndex = row.ZIndex + 1
	tLbl.Parent = row

	local sLbl = Instance.new("TextLabel")
	sLbl.Position = UDim2.fromOffset(38, 21)
	sLbl.Size = UDim2.new(1, -180, 0, 15)
	sLbl.BackgroundTransparency = 1
	sLbl.Font = Enum.Font.Gotham
	sLbl.TextSize = 10
	sLbl.TextColor3 = K.WoodDark
	sLbl.TextXAlignment = Enum.TextXAlignment.Left
	sLbl.TextTruncate = Enum.TextTruncate.AtEnd
	sLbl.Text = subText
	sLbl.ZIndex = row.ZIndex + 1
	sLbl.Parent = row

	return row
end

function Phase1UI:_rebuildModalContent()
	local kind = self.activeModal
	if not kind then
		return
	end
	self:_clearScroll()

	local hotDef = ItemRegistry.ItemsById[self.profile.hotItemId]
	local hotName = if hotDef then Localization.t(self.lang, hotDef.nameKey) else ""
	local hotBanner = Localization.t(self.lang, "ui.hot_item", { name = hotName })
	local goldSuffix = string.format("  |  %d G  |  %d ★", self.profile.gold, self.profile.starStamps)

	self.tabRow.Visible = (kind == "GeneralStore")
	self.modalFooterBtn.Visible = false
	self.modalScroll.Position = UDim2.fromOffset(10, if kind == "GeneralStore" then 96 else 66)
	self.modalScroll.Size = UDim2.new(1, -20, 1, if kind == "GeneralStore" then -142 else -112)

	if kind == "GeneralStore" then
		self.modalTitle.Text = Localization.t(self.lang, "shop.general_store")
		self.modalSubBanner.Text = hotBanner .. goldSuffix
		self.tabSeedsBtn.BackgroundColor3 = if self.shopTab == "Seeds" then K.Green else K.WoodDark
		self.tabSellBtn.BackgroundColor3 = if self.shopTab == "Sell" then K.Amber else K.WoodDark

		if self.shopTab == "Seeds" then
			self.modalScroll.Size = UDim2.new(1, -20, 1, -106)
			for i, crop in ipairs(ItemRegistry.Crops) do
				local owned = self.profile.inventory[tostring(crop.seedId)] or 0
				local growLabel = if crop.growSec >= 3600
					then string.format("%dh", math.floor(crop.growSec / 3600))
					elseif crop.growSec >= 60 then string.format("%dm", math.floor(crop.growSec / 60))
					else string.format("%ds", crop.growSec)
				local title = string.format("%s (x%d)", Localization.t(self.lang, crop.seedNameKey), owned)
				local sub = string.format("T%d • %s • Buy %dG → Sell %dG", crop.tier, growLabel, crop.seedPrice, crop.sellPrice)
				local row = self:_makeRow(i, crop.colorMain, title, sub)

				local b1 = makePixelButton(row, "Buy1", K.Green, Localization.t(self.lang, "ui.buy_1"), UDim2.fromOffset(62, 26), UDim2.new(1, -134, 0, 7), row.ZIndex + 2)
				local b5 = makePixelButton(row, "Buy5", K.Blue, Localization.t(self.lang, "ui.buy_5"), UDim2.fromOffset(62, 26), UDim2.new(1, -68, 0, 7), row.ZIndex + 2)
				b1.Activated:Connect(function()
					self.callbacks.onBuySeed(crop.seedId, 1)
				end)
				b5.Activated:Connect(function()
					self.callbacks.onBuySeed(crop.seedId, 5)
				end)
			end
		else
			self:_populateSellRows()
		end
	elseif kind == "Roadside" then
		self.modalTitle.Text = Localization.t(self.lang, "ui.roadside_title")
		self.modalSubBanner.Text = hotBanner .. goldSuffix
		self:_populateSellRows()
	elseif kind == "Carpenter" then
		self.modalTitle.Text = Localization.t(self.lang, "ui.carpenter_title")
		self.modalSubBanner.Text = string.format("Plot Tier %d  •  House Lv.%d%s", self.profile.plotTier, self.profile.houseLevel, goldSuffix)
		self.modalScroll.Size = UDim2.new(1, -20, 1, -76)

		-- Upgrade 1: Plot Tier 2 (10x10 -> 16x14)
		local r1 = self:_makeRow(
			1,
			K.Green,
			Localization.t(self.lang, "ui.upgrade_plot_t2"),
			string.format("%d G — 10x10 → 16x14", ItemRegistry.Upgrades.PlotTier2Price)
		)
		local u1Done = self.profile.plotTier >= 2
		local u1Btn = makePixelButton(
			r1,
			"UpPlot2",
			if u1Done then K.WoodDark else K.Green,
			if u1Done then Localization.t(self.lang, "ui.unlocked") else (tostring(ItemRegistry.Upgrades.PlotTier2Price) .. " G"),
			UDim2.fromOffset(100, 26),
			UDim2.new(1, -106, 0, 7),
			r1.ZIndex + 2
		)
		if not u1Done then
			u1Btn.Activated:Connect(function()
				self.callbacks.onPurchaseUpgrade("PlotTier2")
			end)
		end

		-- Upgrade 2: House Level 2
		local r2 = self:_makeRow(
			2,
			K.Red,
			Localization.t(self.lang, "ui.upgrade_house_lv2"),
			string.format("%d G — Cozy Cottage Lv.2", ItemRegistry.Upgrades.HouseLv2Price)
		)
		local u2Done = self.profile.houseLevel >= 2
		local u2Btn = makePixelButton(
			r2,
			"UpHouse2",
			if u2Done then K.WoodDark else K.Amber,
			if u2Done then Localization.t(self.lang, "ui.unlocked") else (tostring(ItemRegistry.Upgrades.HouseLv2Price) .. " G"),
			UDim2.fromOffset(100, 26),
			UDim2.new(1, -106, 0, 7),
			r2.ZIndex + 2
		)
		if not u2Done then
			u2Btn.Activated:Connect(function()
				self.callbacks.onPurchaseUpgrade("HouseLv2")
			end)
		end
	elseif kind == "TownBoard" then
		self.modalTitle.Text = Localization.t(self.lang, "ui.board_title")
		self.modalSubBanner.Text = hotBanner .. goldSuffix
		self.modalScroll.Size = UDim2.new(1, -20, 1, -76)

		for i, order in ipairs(self.profile.dailyOrders) do
			local itemDef = ItemRegistry.ItemsById[order.itemId]
			local name = if itemDef then Localization.t(self.lang, itemDef.nameKey) else tostring(order.itemId)
			local done = self.profile.completedOrders[tostring(order.index)] == true
			local have = 0
			for m = 0, 3 do
				have += self.profile.inventory[tostring(ItemRegistry.encodeInventoryKey(order.itemId, m))] or 0
			end
			local title = string.format("%s (%d / %d)", name, math.min(have, order.qty), order.qty)
			local sub = string.format("+%d G  •  +%d ★ Star Stamps", order.rewardGold, order.rewardStamps)
			local row = self:_makeRow(i, if itemDef then itemDef.colorMain else K.Amber, title, sub)

			local canDeliver = (not done) and (have >= order.qty)
			local btn = makePixelButton(
				row,
				"Deliver_" .. tostring(i),
				if done then K.WoodDark elseif canDeliver then K.Green else K.WoodMain,
				if done then Localization.t(self.lang, "ui.completed") else Localization.t(self.lang, "ui.deliver"),
				UDim2.fromOffset(92, 26),
				UDim2.new(1, -98, 0, 7),
				row.ZIndex + 2
			)
			if canDeliver then
				btn.Activated:Connect(function()
					self.callbacks.onDeliverOrder(order.index)
				end)
			end
		end
	elseif kind == "Bag" then
		self.modalTitle.Text = Localization.t(self.lang, "ui.bag_title")
		self.modalSubBanner.Text = string.format("Almanac: %d/17%s", self.profile.almanacCount, goldSuffix)
		self.modalScroll.Size = UDim2.new(1, -20, 1, -76)

		local rowOrder = 0
		for sk, count in pairs(self.profile.inventory) do
			local invKey = tonumber(sk)
			if invKey and count > 0 then
				local baseId, mutId = ItemRegistry.decodeInventoryKey(invKey)
				local itemDef = ItemRegistry.ItemsById[baseId]
				if itemDef then
					rowOrder += 1
					local mutInfo = ItemRegistry.MutationInfo[mutId] or ItemRegistry.MutationInfo[0]
					local mutPrefix = if mutId > 0 then Localization.t(self.lang, mutInfo.nameKey) else ""
					local name = mutPrefix .. Localization.t(self.lang, itemDef.nameKey)
					local unitSell = ItemRegistry.getSellPrice(invKey, self.profile.hotItemId)
					local sub = if itemDef.category == "Seed"
						then "Seed • Slot 4"
						else string.format("%s • %d G ea", itemDef.category, unitSell)
					local row = self:_makeRow(rowOrder, itemDef.colorMain, string.format("%s  x%d", name, count), sub)

					if itemDef.category == "Seed" then
						local isEq = (self.selectedSeedId == baseId)
						local eqBtn = makePixelButton(
							row,
							"EquipSeed",
							if isEq then K.Amber else K.Blue,
							Localization.t(self.lang, if isEq then "ui.equipped" else "ui.select_seed"),
							UDim2.fromOffset(84, 26),
							UDim2.new(1, -90, 0, 7),
							row.ZIndex + 2
						)
						eqBtn.Activated:Connect(function()
							self:selectSeed(baseId)
						end)
					end
				end
			end
		end
		if rowOrder == 0 then
			self:_makeRow(1, K.WoodMain, Localization.t(self.lang, "ui.bag_empty"), "")
		end
	end
end

function Phase1UI:_populateSellRows()
	local totalGold = self:_computeTotalSellValue()
	self.modalFooterBtn.Visible = true
	self.modalFooterBtn.Text = Localization.t(self.lang, "ui.sell_all", { gold = totalGold })
	self.modalFooterBtn.BackgroundColor3 = if totalGold > 0 then K.Green else K.WoodDark

	local order = 0
	for sk, count in pairs(self.profile.inventory) do
		local invKey = tonumber(sk)
		if invKey and count > 0 then
			local baseId, mutId = ItemRegistry.decodeInventoryKey(invKey)
			local itemDef = ItemRegistry.ItemsById[baseId]
			if itemDef and itemDef.category ~= "Seed" then
				order += 1
				local mutInfo = ItemRegistry.MutationInfo[mutId] or ItemRegistry.MutationInfo[0]
				local mutPrefix = if mutId > 0 then Localization.t(self.lang, mutInfo.nameKey) else ""
				local unitPrice = ItemRegistry.getSellPrice(invKey, self.profile.hotItemId)
				local hotTag = if baseId == self.profile.hotItemId then " (+40% HOT!)" else ""
				local title = string.format("%s%s  x%d", mutPrefix, Localization.t(self.lang, itemDef.nameKey), count)
				local sub = string.format("%d G / ea  (Total %d G)%s", unitPrice, unitPrice * count, hotTag)
				local row = self:_makeRow(order, itemDef.colorMain, title, sub)

				local sellBtn = makePixelButton(
					row,
					"Sell_" .. sk,
					K.Amber,
					string.format("%s (+%dG)", Localization.t(self.lang, "ui.sell_one"), unitPrice * count),
					UDim2.fromOffset(106, 26),
					UDim2.new(1, -112, 0, 7),
					row.ZIndex + 2
				)
				sellBtn.Activated:Connect(function()
					self.callbacks.onSellItem(invKey, count)
				end)
			end
		end
	end

	if order == 0 then
		self:_makeRow(1, K.WoodMain, Localization.t(self.lang, "ui.bag_empty"), "")
	end
end

-- ── Stardew-Style 2D Fishing Bar Minigame ────────────────────────────────────
function Phase1UI:startFishing(payload: any)
	if typeof(payload) ~= "table" or typeof(payload.sessionId) ~= "number" then
		return
	end
	self:closeModal()
	self.fishingActive = true
	self.fishSessionId = payload.sessionId
	self.fishDifficulty = math.clamp(payload.difficulty or 1, 1, 5)
	self.fishPos = 0.5
	self.fishTarget = 0.68
	self.fishTimer = 0.4
	self.barHeight = math.clamp(0.34 - (self.fishDifficulty - 1) * 0.03, 0.20, 0.34)
	self.barPos = 0.45
	self.barVel = 0
	self.catchProgress = 0.30
	self.holdingReel = false

	self.fishZone.Size = UDim2.new(self.barHeight, 0, 1, -4)
	self.fishFrame.Visible = true
end

function Phase1UI:_finishFishing(success: boolean)
	if not self.fishingActive then
		return
	end
	local sid = self.fishSessionId
	self.fishingActive = false
	self.holdingReel = false
	self.fishFrame.Visible = false
	self.callbacks.onFinishFishing(sid, success)
end

function Phase1UI:update(dt: number)
	if not self.fishingActive then
		return
	end

	-- Smooth moving fish AI (speed scales with fish difficulty 1..5)
	self.fishTimer -= dt
	if self.fishTimer <= 0 then
		self.fishTarget = 0.08 + math.random() * 0.84
		self.fishTimer = math.max(0.45, 1.35 - self.fishDifficulty * 0.16)
	end
	local fishSpeed = 0.42 + self.fishDifficulty * 0.14
	local deltaF = self.fishTarget - self.fishPos
	if math.abs(deltaF) > 0.005 then
		local step = math.sign(deltaF) * math.min(math.abs(deltaF), fishSpeed * dt)
		self.fishPos = math.clamp(self.fishPos + step, 0.05, 0.95)
	end

	-- Player bar spring physics (hold = accelerate right, release = drift left)
	local accel = if self.holdingReel then 2.4 else -2.1
	self.barVel = math.clamp(self.barVel + accel * dt, -1.15, 1.15)
	self.barPos += self.barVel * dt
	local maxBar = 1.0 - self.barHeight
	if self.barPos < 0 then
		self.barPos = 0
		self.barVel = math.max(0, -self.barVel * 0.25)
	elseif self.barPos > maxBar then
		self.barPos = maxBar
		self.barVel = math.min(0, -self.barVel * 0.25)
	end

	-- Overlap check
	local inside = (self.fishPos >= self.barPos - 0.02) and (self.fishPos <= self.barPos + self.barHeight + 0.02)
	if inside then
		self.catchProgress = math.min(1, self.catchProgress + dt * 0.32)
		self.fishZone.BackgroundColor3 = Color3.fromHex("#8CE854")
	else
		self.catchProgress = math.max(0, self.catchProgress - dt * 0.16)
		self.fishZone.BackgroundColor3 = Color3.fromHex("#E8A44A")
	end

	-- Apply visuals
	self.fishZone.Position = UDim2.new(self.barPos, 0, 0, 2)
	self.fishIcon.Position = UDim2.fromScale(self.fishPos, 0.5)
	self.fishProgFill.Size = UDim2.fromScale(math.clamp(self.catchProgress, 0, 1), 1)
	self.fishProgFill.BackgroundColor3 = if self.catchProgress > 0.7 then K.Green elseif self.catchProgress > 0.35 then K.Amber else K.Red

	if self.catchProgress >= 1 then
		self:_finishFishing(true)
	elseif self.catchProgress <= 0 then
		self:_finishFishing(false)
	end
end

function Phase1UI:destroy()
	for _, c in ipairs(self.connections) do
		c:Disconnect()
	end
	table.clear(self.connections)
	self.gui:Destroy()
end

return Phase1UI
