--!strict
--[[
	InputController.luau
	Unified Cross-Platform Input Controller for Pixel Village: Cozy Market [2D].
	- PC: WASD / Arrows, Mouse Hover, Click-to-Walk/Interact, E/Space, H (Home), P (Photo), Scroll Zoom.
	- Mobile: Floating Virtual Joystick (left screen), Big Context Action Button (Hold-to-Action), Direct Tap.
	- Console: Gamepad Left Thumbstick, ButtonA (Hold-to-Action), ButtonY (Home), ButtonSelect (Photo).
]]

local GuiService = game:GetService("GuiService")
local UserInputService = game:GetService("UserInputService")

local InputController = {}
InputController.__index = InputController

local function toFullScreenPos(pos: Vector3): Vector2
	local inset = GuiService:GetGuiInset()
	return Vector2.new(pos.X + inset.X, pos.Y + inset.Y)
end

export type InputMode = "PC" | "Mobile" | "Console"

export type InputCallbacks = {
	onInteract: (() -> ())?,
	onWorldTap: ((screenPos: Vector2) -> ())?,
	onHomeShortcut: (() -> ())?,
	onPhotoShortcut: (() -> ())?,
	onZoomDelta: ((deltaVirtualHeight: number) -> ())?,
}

export type InputController = typeof(setmetatable({} :: {
	inputMode: InputMode,
	callbacks: InputCallbacks,
	connections: { RBXScriptConnection },
	keysDown: { [Enum.KeyCode]: boolean },
	gamepadMove: Vector2,
	joystickMove: Vector2,
	joystickTouch: InputObject?,
	joystickOrigin: Vector2,
	joystickMoved: boolean,
	joystickStartTime: number,
	hoverScreenPos: Vector2?,
	actionHeld: boolean,
	actionTouchInput: InputObject?,
	actionRepeatAccum: number,
	photoHidden: boolean,
	mobileLayer: Frame,
	joystickBase: Frame,
	joystickKnob: Frame,
	actionButton: TextButton,
	actionLabel: TextLabel,
}, InputController))

local JOYSTICK_RADIUS = 52
local JOYSTICK_DEADZONE = 0.14
local GAMEPAD_DEADZONE = 0.18
local HOLD_REPEAT_INTERVAL = 0.28
local TAP_MAX_DIST = 14
local TAP_MAX_DURATION = 0.25

local function makeCorner(parent: Instance, radiusPx: number)
	local c = Instance.new("UICorner")
	c.CornerRadius = UDim.new(0, radiusPx)
	c.Parent = parent
end

local function makeStroke(parent: Instance, color: Color3, thickness: number, transparency: number?)
	local s = Instance.new("UIStroke")
	s.Color = color
	s.Thickness = thickness
	s.Transparency = transparency or 0
	s.Parent = parent
end

function InputController.new(parentGui: ScreenGui): InputController
	local initialMode: InputMode = "PC"
	if UserInputService.GamepadEnabled and not UserInputService.KeyboardEnabled then
		initialMode = "Console"
	elseif UserInputService.TouchEnabled and not UserInputService.KeyboardEnabled then
		initialMode = "Mobile"
	end

	-- Mobile Touch Controls Layer
	local mobileLayer = Instance.new("Frame")
	mobileLayer.Name = "MobileTouchLayer"
	mobileLayer.Size = UDim2.fromScale(1, 1)
	mobileLayer.BackgroundTransparency = 1
	mobileLayer.ZIndex = 91000
	mobileLayer.Visible = (initialMode == "Mobile")
	mobileLayer.Parent = parentGui

	-- Floating Joystick Ring (hidden until thumb touches left side)
	local joystickBase = Instance.new("Frame")
	joystickBase.Name = "JoystickBase"
	joystickBase.AnchorPoint = Vector2.new(0.5, 0.5)
	joystickBase.Size = UDim2.fromOffset(JOYSTICK_RADIUS * 2, JOYSTICK_RADIUS * 2)
	joystickBase.BackgroundColor3 = Color3.fromRGB(58, 40, 32)
	joystickBase.BackgroundTransparency = 0.65
	joystickBase.Visible = false
	joystickBase.ZIndex = 91010
	joystickBase.Parent = mobileLayer
	makeCorner(joystickBase, JOYSTICK_RADIUS)
	makeStroke(joystickBase, Color3.fromRGB(245, 230, 200), 2, 0.25)

	local joystickKnob = Instance.new("Frame")
	joystickKnob.Name = "JoystickKnob"
	joystickKnob.AnchorPoint = Vector2.new(0.5, 0.5)
	joystickKnob.Position = UDim2.fromScale(0.5, 0.5)
	joystickKnob.Size = UDim2.fromOffset(42, 42)
	joystickKnob.BackgroundColor3 = Color3.fromRGB(245, 230, 200)
	joystickKnob.BackgroundTransparency = 0.2
	joystickKnob.ZIndex = 91020
	joystickKnob.Parent = joystickBase
	makeCorner(joystickKnob, 21)
	makeStroke(joystickKnob, Color3.fromRGB(58, 40, 32), 2, 0)

	-- Big Context Action Button (Bottom-Right, 76x76pt thumb target, Hold-to-Action)
	local actionButton = Instance.new("TextButton")
	actionButton.Name = "MobileActionButton"
	actionButton.AnchorPoint = Vector2.new(1, 1)
	actionButton.Position = UDim2.new(1, -24, 1, -24)
	actionButton.Size = UDim2.fromOffset(78, 78)
	actionButton.BackgroundColor3 = Color3.fromRGB(200, 138, 85)
	actionButton.AutoButtonColor = true
	actionButton.Text = ""
	actionButton.ZIndex = 91030
	actionButton.Parent = mobileLayer
	makeCorner(actionButton, 14)
	makeStroke(actionButton, Color3.fromRGB(58, 40, 32), 3, 0)

	local actionLabel = Instance.new("TextLabel")
	actionLabel.Name = "Label"
	actionLabel.Size = UDim2.new(1, -8, 1, -8)
	actionLabel.Position = UDim2.fromOffset(4, 4)
	actionLabel.BackgroundTransparency = 1
	actionLabel.Font = Enum.Font.GothamBold
	actionLabel.TextColor3 = Color3.fromRGB(255, 250, 238)
	actionLabel.TextScaled = true
	actionLabel.TextWrapped = true
	actionLabel.Text = "ACT"
	actionLabel.ZIndex = 91035
	actionLabel.Parent = actionButton

	local self = setmetatable({
		inputMode = initialMode,
		callbacks = {},
		connections = {},
		keysDown = {},
		gamepadMove = Vector2.zero,
		joystickMove = Vector2.zero,
		joystickTouch = nil,
		joystickOrigin = Vector2.zero,
		joystickMoved = false,
		joystickStartTime = 0,
		hoverScreenPos = nil,
		actionHeld = false,
		actionTouchInput = nil,
		actionRepeatAccum = 0,
		photoHidden = false,
		mobileLayer = mobileLayer,
		joystickBase = joystickBase,
		joystickKnob = joystickKnob,
		actionButton = actionButton,
		actionLabel = actionLabel,
	}, InputController)

	self:_bindEvents()
	return self
end

function InputController:_setMode(mode: InputMode)
	if self.inputMode == mode then
		return
	end
	self.inputMode = mode
	self.mobileLayer.Visible = (mode == "Mobile") and (not self.photoHidden)
end

function InputController:_triggerInteract()
	if self.callbacks.onInteract then
		self.callbacks.onInteract()
	end
end

function InputController:_bindEvents()
	-- Mobile Action Button (multi-touch safe InputObject tracking + Hold-to-Action)
	table.insert(self.connections, self.actionButton.InputBegan:Connect(function(input: InputObject)
		local iType = input.UserInputType
		if iType == Enum.UserInputType.Touch or iType == Enum.UserInputType.MouseButton1 then
			if iType == Enum.UserInputType.Touch then
				self:_setMode("Mobile")
			end
			self.actionTouchInput = input
			self.actionHeld = true
			self.actionRepeatAccum = 0
			self:_triggerInteract()
		end
	end))

	table.insert(self.connections, UserInputService.InputBegan:Connect(function(input: InputObject, gameProcessed: boolean)
		local iType = input.UserInputType

		if iType == Enum.UserInputType.Keyboard then
			self:_setMode("PC")
			if gameProcessed then
				return
			end
			self.keysDown[input.KeyCode] = true

			if input.KeyCode == Enum.KeyCode.E or input.KeyCode == Enum.KeyCode.Space then
				self.actionHeld = true
				self.actionRepeatAccum = 0
				self:_triggerInteract()
			elseif input.KeyCode == Enum.KeyCode.H then
				if self.callbacks.onHomeShortcut then
					self.callbacks.onHomeShortcut()
				end
			elseif input.KeyCode == Enum.KeyCode.P then
				if self.callbacks.onPhotoShortcut then
					self.callbacks.onPhotoShortcut()
				end
			end
		elseif iType == Enum.UserInputType.MouseButton1 then
			self:_setMode("PC")
			if gameProcessed then
				return
			end
			if self.callbacks.onWorldTap then
				self.callbacks.onWorldTap(toFullScreenPos(input.Position))
			end
		elseif iType == Enum.UserInputType.Touch then
			self:_setMode("Mobile")
			if gameProcessed then
				return
			end

			local pos = toFullScreenPos(input.Position)
			local camera = workspace.CurrentCamera
			local viewW = if camera then camera.ViewportSize.X else 1000

			-- Left 46% of screen activates Floating Virtual Joystick (still supports quick tap!)
			if pos.X <= viewW * 0.46 and self.joystickTouch == nil and not self.photoHidden then
				self.joystickTouch = input
				self.joystickOrigin = pos
				self.joystickMoved = false
				self.joystickStartTime = os.clock()
				self.joystickMove = Vector2.zero
				self.joystickBase.Position = UDim2.fromOffset(pos.X, pos.Y)
				self.joystickKnob.Position = UDim2.fromScale(0.5, 0.5)
				self.joystickBase.Visible = true
			else
				-- Direct Tap-to-Interact / Tap-to-Walk
				if self.callbacks.onWorldTap then
					self.callbacks.onWorldTap(pos)
				end
			end
		elseif iType == Enum.UserInputType.Gamepad1 then
			self:_setMode("Console")
			if gameProcessed then
				return
			end
			if input.KeyCode == Enum.KeyCode.ButtonA then
				self.actionHeld = true
				self.actionRepeatAccum = 0
				self:_triggerInteract()
			elseif input.KeyCode == Enum.KeyCode.ButtonY then
				if self.callbacks.onHomeShortcut then
					self.callbacks.onHomeShortcut()
				end
			elseif input.KeyCode == Enum.KeyCode.ButtonSelect then
				if self.callbacks.onPhotoShortcut then
					self.callbacks.onPhotoShortcut()
				end
			end
		end
	end))

	table.insert(self.connections, UserInputService.InputChanged:Connect(function(input: InputObject, gameProcessed: boolean)
		local iType = input.UserInputType

		if iType == Enum.UserInputType.MouseMovement then
			self.hoverScreenPos = toFullScreenPos(input.Position)
		elseif iType == Enum.UserInputType.MouseWheel then
			if gameProcessed then
				return
			end
			if self.callbacks.onZoomDelta then
				-- Scroll up (Z > 0) = zoom in (smaller virtual height)
				self.callbacks.onZoomDelta(-input.Position.Z * 24)
			end
		elseif iType == Enum.UserInputType.Touch then
			if self.joystickTouch == input then
				local curPos = toFullScreenPos(input.Position)
				local delta = curPos - self.joystickOrigin
				local mag = delta.Magnitude
				if mag > TAP_MAX_DIST then
					self.joystickMoved = true
				end

				local clampedMag = math.min(mag, JOYSTICK_RADIUS)
				local dir = if mag > 0.001 then delta / mag else Vector2.zero
				self.joystickKnob.Position = UDim2.new(0.5, dir.X * clampedMag, 0.5, dir.Y * clampedMag)

				local normMag = clampedMag / JOYSTICK_RADIUS
				if normMag < JOYSTICK_DEADZONE then
					self.joystickMove = Vector2.zero
				else
					self.joystickMove = dir * ((normMag - JOYSTICK_DEADZONE) / (1 - JOYSTICK_DEADZONE))
				end
			end
		elseif iType == Enum.UserInputType.Gamepad1 and input.KeyCode == Enum.KeyCode.Thumbstick1 then
			self:_setMode("Console")
			-- Note: Roblox Thumbstick1 Y is +up, while 2D world Y is +down
			local v = Vector2.new(input.Position.X, -input.Position.Y)
			if v.Magnitude < GAMEPAD_DEADZONE then
				self.gamepadMove = Vector2.zero
			else
				self.gamepadMove = if v.Magnitude > 1 then v.Unit else v
			end
		end
	end))

	table.insert(self.connections, UserInputService.InputEnded:Connect(function(input: InputObject)
		local iType = input.UserInputType

		if self.actionTouchInput == input then
			self.actionTouchInput = nil
			self.actionHeld = false
		end

		if iType == Enum.UserInputType.Keyboard then
			self.keysDown[input.KeyCode] = nil
			if input.KeyCode == Enum.KeyCode.E or input.KeyCode == Enum.KeyCode.Space then
				self.actionHeld = false
			end
		elseif iType == Enum.UserInputType.Gamepad1 then
			if input.KeyCode == Enum.KeyCode.ButtonA then
				self.actionHeld = false
			end
		elseif iType == Enum.UserInputType.Touch then
			if self.joystickTouch == input then
				local elapsed = os.clock() - self.joystickStartTime
				local wasQuickTap = (not self.joystickMoved) and (elapsed <= TAP_MAX_DURATION)
				local tapPos = self.joystickOrigin

				self.joystickTouch = nil
				self.joystickMove = Vector2.zero
				self.joystickBase.Visible = false

				if wasQuickTap and self.callbacks.onWorldTap then
					self.callbacks.onWorldTap(tapPos)
				end
			end
		end
	end))
end

function InputController:setCallbacks(callbacks: InputCallbacks)
	self.callbacks = callbacks
end

function InputController:setContextActionLabel(text: string, highlighted: boolean)
	self.actionLabel.Text = text
	if highlighted then
		self.actionButton.BackgroundColor3 = Color3.fromRGB(127, 166, 80)
	else
		self.actionButton.BackgroundColor3 = Color3.fromRGB(200, 138, 85)
	end
end

function InputController:setPhotoModeHidden(hidden: boolean)
	self.photoHidden = hidden
	self.mobileLayer.Visible = (self.inputMode == "Mobile") and (not hidden)
	if hidden then
		self.joystickTouch = nil
		self.joystickMove = Vector2.zero
		self.joystickBase.Visible = false
		self.actionTouchInput = nil
		self.actionHeld = false
	end
end

function InputController:getInputMode(): InputMode
	return self.inputMode
end

function InputController:getHoverScreenPos(): Vector2?
	if self.inputMode == "PC" then
		return self.hoverScreenPos
	end
	return nil
end

function InputController:getMoveVector(): Vector2
	local kx = 0
	local ky = 0
	if self.keysDown[Enum.KeyCode.A] or self.keysDown[Enum.KeyCode.Left] then
		kx -= 1
	end
	if self.keysDown[Enum.KeyCode.D] or self.keysDown[Enum.KeyCode.Right] then
		kx += 1
	end
	if self.keysDown[Enum.KeyCode.W] or self.keysDown[Enum.KeyCode.Up] then
		ky -= 1
	end
	if self.keysDown[Enum.KeyCode.S] or self.keysDown[Enum.KeyCode.Down] then
		ky += 1
	end

	local total = Vector2.new(kx, ky) + self.joystickMove + self.gamepadMove
	if total.Magnitude > 1 then
		return total.Unit
	end
	if total.Magnitude < 0.05 then
		return Vector2.zero
	end
	return total
end

function InputController:update(dt: number)
	-- Hold-to-Action repeat (requested in D1 consensus)
	if self.actionHeld then
		self.actionRepeatAccum += dt
		if self.actionRepeatAccum >= HOLD_REPEAT_INTERVAL then
			self.actionRepeatAccum -= HOLD_REPEAT_INTERVAL
			self:_triggerInteract()
		end
	end
end

function InputController:destroy()
	for _, conn in ipairs(self.connections) do
		conn:Disconnect()
	end
	table.clear(self.connections)
	self.mobileLayer:Destroy()
end

return InputController
