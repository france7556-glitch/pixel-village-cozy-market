--!strict
--[[
	Main.client.luau
	Client entry point for Pixel Village: Cozy Market [2D] (Phase 0 Tech Spike).
	Boots the Pure ScreenGui 2D Engine:
	- Locks 3D camera away from world so 3D rendering overhead is minimal
	- Runs Client-Side 2D Movement Prediction + Tap-to-Walk + Smart Tap Magnetism
	- Sends packed 8-byte movement buffers at 20Hz via UnreliableRemoteEvent
	- Receives PlotSync, WorldState (Day/Night + Rain), and Remote Movement Snapshots
]]

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local StarterGui = game:GetService("StarterGui")

local localPlayer = Players.LocalPlayer
local playerGui = localPlayer:WaitForChild("PlayerGui") :: PlayerGui

local Shared = ReplicatedStorage:WaitForChild("Shared")
local SharedConfig = Shared:WaitForChild("Config")
local SharedUtil = Shared:WaitForChild("Util")
local SharedNet = Shared:WaitForChild("Net")
local SharedMaps = Shared:WaitForChild("Maps")
local SharedData = Shared:WaitForChild("Data")

local EngineConfig = require(SharedConfig:WaitForChild("EngineConfig"))
local GridMath = require(SharedUtil:WaitForChild("GridMath"))
local NetProtocol = require(SharedNet:WaitForChild("NetProtocol"))
local OverworldSpring = require(SharedMaps:WaitForChild("OverworldSpring"))
local Localization = require(SharedData:WaitForChild("Localization"))
local ItemRegistry = require(SharedData:WaitForChild("ItemRegistry"))

local ClientFolder = script.Parent
local Engine2D = ClientFolder:WaitForChild("Engine2D")
local Controllers = ClientFolder:WaitForChild("Controllers")
local UI = ClientFolder:WaitForChild("UI")

local Camera2DModule = require(Engine2D:WaitForChild("Camera2D"))
local SpriteFactory = require(Engine2D:WaitForChild("SpriteFactory"))
local Lighting2DModule = require(Engine2D:WaitForChild("Lighting2D"))
local Renderer2DModule = require(Engine2D:WaitForChild("Renderer2D"))
local InputControllerModule = require(Controllers:WaitForChild("InputController"))
local HudControllerModule = require(UI:WaitForChild("HudController"))
local Phase1UIModule = require(UI:WaitForChild("Phase1UI"))

-- Minimize default 3D CoreGui clutter safely
pcall(function()
	StarterGui:SetCoreGuiEnabled(Enum.CoreGuiType.Backpack, false)
	StarterGui:SetCoreGuiEnabled(Enum.CoreGuiType.Health, false)
end)

-- Park the 3D camera cleanly in empty space (True 2D ScreenGui Engine)
local function park3DCamera()
	local cam = workspace.CurrentCamera
	if cam then
		cam.CameraType = Enum.CameraType.Scriptable
		cam.CFrame = CFrame.new(0, 5000, 0) * CFrame.Angles(math.rad(-90), 0, 0)
	end
end
park3DCamera()
workspace:GetPropertyChangedSignal("CurrentCamera"):Connect(park3DCamera)

-- Connect Remotes
local remotes = NetProtocol.waitForClientRemotes()

-- Boot 2D Engine Subsystems
local currentLang: Localization.LanguageCode = Localization.DefaultLanguage
local renderer = Renderer2DModule.new(playerGui, localPlayer)
local screenGui = renderer:getScreenGui()
local camera2D = Camera2DModule.new(OverworldSpring.Width, OverworldSpring.Height)
local lighting2D = Lighting2DModule.new(screenGui)
local inputController = InputControllerModule.new(screenGui)
local hudController = HudControllerModule.new(playerGui, localPlayer, currentLang)
local phase1UI = Phase1UIModule.new(playerGui, currentLang, {
	onBuySeed = function(seedId: number, qty: number)
		remotes.ActionRequest:FireServer("BuySeed", { seedId = seedId, qty = qty })
	end,
	onSellItem = function(invKey: number, qty: number?)
		remotes.ActionRequest:FireServer("SellItem", { invKey = invKey, qty = qty })
	end,
	onSellAll = function()
		remotes.ActionRequest:FireServer("SellAllProduce")
	end,
	onDeliverOrder = function(orderIdx: number)
		remotes.ActionRequest:FireServer("DeliverOrder", { orderIdx = orderIdx })
	end,
	onPurchaseUpgrade = function(kind: string)
		remotes.ActionRequest:FireServer("PurchaseUpgrade", { kind = kind })
	end,
	onFinishFishing = function(sessionId: number, success: boolean)
		remotes.ActionRequest:FireServer("FinishFishing", { sessionId = sessionId, success = success })
	end,
})

local liveOnlinePlayers = 1
local latestProfileRes = {
	gold = 50,
	plantedCount = 3,
	produceCount = 0,
	starStamps = 0,
}

local function pushHudResources()
	hudController:setResources({
		gold = latestProfileRes.gold,
		readyCrops = latestProfileRes.plantedCount,
		harvested = latestProfileRes.produceCount,
		starStamps = latestProfileRes.starStamps,
		onlinePlayers = liveOnlinePlayers,
		maxPlayers = EngineConfig.MaxPlayers,
	})
end
pushHudResources()

-- Local Player State
local defaultSpawn = OverworldSpring.Landmarks.DefaultTownSpawn
local localX = defaultSpawn.x - 0.5
local localY = defaultSpawn.y - 0.5
local localDir = EngineConfig.Directions.Down
local localAnimState = EngineConfig.AnimStates.Idle
local hasServerSpawn = false
local moveSeq = 0
local netSendAccum = 0

-- Tap-to-Walk / Auto-Interact target
local walkTargetWorld: Vector2? = nil
local pendingInteractTile: { tx: number, ty: number }? = nil

-- Replicated World Atmosphere State
local worldDayNumber = 1
local worldNormalizedTime = EngineConfig.InitialNormalizedTime
local worldDayLength = EngineConfig.DayLengthSeconds
local worldIsRaining = false

-- FPS rolling tracker for Phase 0 60 FPS Gate
local fpsAccumTime = 0
local fpsFrameCount = 0
local smoothedFps = 60

camera2D:snapTo(localX, localY)

-- Resolve localized toast parameters sent by Server
local function formatServerToast(payload: any): string
	if typeof(payload) ~= "table" or typeof(payload.key) ~= "string" then
		return ""
	end
	local params: Localization.ParamsMap = {}
	if typeof(payload.params) == "table" then
		for k, v in pairs(payload.params) do
			if k == "zoneKey" and typeof(v) == "string" then
				params.zone = Localization.t(currentLang, v)
			elseif k == "labelKey" and typeof(v) == "string" then
				local labelParams: Localization.ParamsMap = {}
				if payload.params.id ~= nil then
					labelParams.id = payload.params.id
				end
				if payload.params.ownerName ~= nil then
					labelParams.name = payload.params.ownerName
				end
				params.label = Localization.t(currentLang, v, labelParams)
			elseif k == "nameKey" and typeof(v) == "string" then
				params.name = Localization.t(currentLang, v)
			elseif k == "mutKey" and typeof(v) == "string" then
				params.mut = Localization.t(currentLang, v)
			elseif typeof(v) == "string" or typeof(v) == "number" then
				params[k] = v
			end
		end
	end
	return Localization.t(currentLang, payload.key, params)
end

-- Find nearest interactable landmark/plot tile around the local player for Auto-Target & Prompt
local function findNearestContextTarget(): (number?, number?, string?, string?)
	-- 1. Check global OverworldSpring.Interactables
	local bestDistSq = 999
	local bestTx: number? = nil
	local bestTy: number? = nil
	local bestPrompt: string? = nil
	local bestActionShort: string? = nil

	for _, def in ipairs(OverworldSpring.Interactables) do
		local wx = def.tileX - 0.5
		local wy = def.tileY - 0.5
		local dx = wx - localX
		local dy = wy - localY
		local dSq = dx * dx + dy * dy
		local maxR = def.radiusTiles
		if dSq <= maxR * maxR and dSq < bestDistSq then
			bestDistSq = dSq
			bestTx = def.tileX
			bestTy = def.tileY
			local stallIdStr = string.match(def.id, "^market_stall_(%d+)$")
			local nameStr = Localization.t(
				currentLang,
				def.labelKey,
				if stallIdStr then { id = tonumber(stallIdStr) or 1 } else nil
			)
			bestPrompt = Localization.t(currentLang, def.promptKey, { name = nameStr })
			bestActionShort = Localization.t(currentLang, if def.kind == "Fishing" then "prompt.fish" else "prompt.interact")
		end
	end

	-- 2. Check nearby plot interactables (starter turnips, roadside stall, shared gate)
	local pTx, pTy = GridMath.worldToTile(localX, localY)
	local nearPlot = OverworldSpring.GetPlotAtTile(pTx, pTy)
	if nearPlot then
		for _, ct in ipairs(nearPlot.starterCropTiles) do
			local dx = (ct.x - 0.5) - localX
			local dy = (ct.y - 0.5) - localY
			local dSq = dx * dx + dy * dy
			if dSq <= 2.2 * 2.2 and dSq < bestDistSq then
				bestDistSq = dSq
				bestTx = ct.x
				bestTy = ct.y
				bestPrompt = Localization.t(currentLang, "prompt.harvest")
				bestActionShort = bestPrompt
			end
		end

		local sdx = (nearPlot.stallTile.x) - localX
		local sdy = (nearPlot.stallTile.y - 0.5) - localY
		local sdSq = sdx * sdx + sdy * sdy
		if sdSq <= 2.3 * 2.3 and sdSq < bestDistSq then
			bestDistSq = sdSq
			bestTx = nearPlot.stallTile.x
			bestTy = nearPlot.stallTile.y
			bestPrompt = Localization.t(currentLang, "prompt.use_stall")
			bestActionShort = bestPrompt
		end

		for _, gt in ipairs(nearPlot.sharedGateTiles) do
			local gdx = (gt.x - 0.5) - localX
			local gdy = (gt.y - 0.5) - localY
			local gdSq = gdx * gdx + gdy * gdy
			if gdSq <= 2.0 * 2.0 and gdSq < bestDistSq then
				bestDistSq = gdSq
				bestTx = gt.x
				bestTy = gt.y
				bestPrompt = Localization.t(currentLang, "prompt.open_gate")
				bestActionShort = Localization.t(currentLang, "prompt.interact")
			end
		end

		local bht = nearPlot.backyardHookTile
		local bdx = (bht.x - 0.5) - localX
		local bdy = (bht.y - 0.5) - localY
		local bdSq = bdx * bdx + bdy * bdy
		if bdSq <= 2.4 * 2.4 and bdSq < bestDistSq then
			bestDistSq = bdSq
			bestTx = bht.x
			bestTy = bht.y
			local hookName = Localization.t(currentLang, "hook.backyard_tier3")
			bestPrompt = Localization.t(currentLang, "prompt.coming_soon", { name = hookName })
			bestActionShort = Localization.t(currentLang, "prompt.interact")
		end
	end

	return bestTx, bestTy, bestPrompt, bestActionShort
end

local function togglePhotoMode()
	local nextState = not camera2D:isPhotoMode()
	camera2D:setPhotoMode(nextState)
	hudController:setPhotoMode(nextState)
	phase1UI:setPhotoMode(nextState)
	inputController:setPhotoModeHidden(nextState)
	if nextState then
		hudController:showToast(Localization.t(currentLang, "toast.photo_mode_hint"), 2.8)
	end
end

local function toggleLanguage()
	currentLang = Localization.ToggleLanguage(currentLang)
	renderer:setLanguage(currentLang)
	hudController:setLanguage(currentLang)
	phase1UI:setLanguage(currentLang)
	hudController:showToast(Localization.t(currentLang, "toast.language_changed"), 2.2)
end

local function dispatchToolOnTile(tx: number, ty: number)
	local tool = phase1UI:getSelectedTool()
	if tool == "Hoe" then
		remotes.ActionRequest:FireServer("TillTile", { tx = tx, ty = ty })
	elseif tool == "Water" then
		remotes.ActionRequest:FireServer("WaterTile", { tx = tx, ty = ty })
	elseif tool == "Seed" then
		remotes.ActionRequest:FireServer("PlantSeed", { tx = tx, ty = ty, seedId = phase1UI:getSelectedSeedId() })
	elseif tool == "Rod" then
		remotes.ActionRequest:FireServer("StartFishing")
	else
		remotes.ActionRequest:FireServer("InteractTile", { tx = tx, ty = ty })
	end
end

local function getFacingTile(): (number, number)
	local curTx, curTy = GridMath.worldToTile(localX, localY)
	if localDir == EngineConfig.Directions.Up then
		return curTx, curTy - 1
	elseif localDir == EngineConfig.Directions.Down then
		return curTx, curTy + 1
	elseif localDir == EngineConfig.Directions.Left then
		return curTx - 1, curTy
	else
		return curTx + 1, curTy
	end
end

local function triggerHomeTeleport()
	walkTargetWorld = nil
	pendingInteractTile = nil
	remotes.ActionRequest:FireServer("HomeTeleport")
end

-- Wire HUD Callbacks
hudController:setCallbacks({
	onHomeClicked = triggerHomeTeleport,
	onToggleLanguage = toggleLanguage,
	onTogglePhotoMode = togglePhotoMode,
	onToggleRain = function()
		remotes.ActionRequest:FireServer("ToggleRain")
	end,
	onAdvanceTime = function()
		remotes.ActionRequest:FireServer("AdvanceTime")
	end,
})

-- Wire Unified Cross-Platform Input Callbacks
inputController:setCallbacks({
	onInteract = function()
		if phase1UI:isModalOrMinigameOpen() then
			return
		end
		local tool = phase1UI:getSelectedTool()
		if tool == "Rod" then
			remotes.ActionRequest:FireServer("StartFishing")
			return
		end
		if tool == "Hoe" or tool == "Water" or tool == "Seed" then
			local ftx, fty = getFacingTile()
			dispatchToolOnTile(ftx, fty)
			return
		end

		local tx, ty = findNearestContextTarget()
		if tx and ty then
			remotes.ActionRequest:FireServer("InteractTile", { tx = tx, ty = ty })
		else
			local ftx, fty = getFacingTile()
			local _, farmData = renderer:getFarmTileAt(ftx, fty)
			if farmData and farmData.cropId then
				remotes.ActionRequest:FireServer("HarvestTile", { tx = ftx, ty = fty })
			elseif OverworldSpring.IsInteractable(ftx, fty) then
				remotes.ActionRequest:FireServer("InteractTile", { tx = ftx, ty = fty })
			end
		end
	end,

	onWorldTap = function(screenPos: Vector2)
		if not hasServerSpawn or camera2D:isPhotoMode() or phase1UI:isModalOrMinigameOpen() then
			return
		end
		local camState = camera2D:getState()
		local tool = phase1UI:getSelectedTool()
		local isFarmTool = (tool == "Hoe" or tool == "Water" or tool == "Seed")

		if tool == "Rod" then
			remotes.ActionRequest:FireServer("StartFishing")
			return
		end

		local function checkTileActionable(tx: number, ty: number): boolean
			if isFarmTool then
				return OverworldSpring.GetPlotAtTile(tx, ty) ~= nil
			end
			local _, fd = renderer:getFarmTileAt(tx, ty)
			if fd and fd.cropId then
				return true
			end
			return OverworldSpring.IsInteractable(tx, ty)
		end

		local tx, ty, isInteractable = GridMath.screenToWorldTileWithMagnetism(
			screenPos,
			camState.viewportSize,
			camState.pos,
			camState.pixelsPerTile,
			checkTileActionable,
			EngineConfig.TapMagnetismRadiusTiles
		)

		local targetX, targetY = GridMath.tileCenterToWorld(tx, ty)
		local dist = Vector2.new(targetX - localX, targetY - localY).Magnitude

		if isInteractable and dist <= 3.2 then
			dispatchToolOnTile(tx, ty)
			walkTargetWorld = nil
			pendingInteractTile = nil
		else
			walkTargetWorld = Vector2.new(targetX, targetY)
			pendingInteractTile = if isInteractable then { tx = tx, ty = ty } else nil
		end
	end,

	onHomeShortcut = triggerHomeTeleport,
	onPhotoShortcut = togglePhotoMode,
	onZoomDelta = function(deltaVH: number)
		camera2D:adjustZoom(deltaVH)
	end,
})

-- Network Event Listeners
remotes.PlotSync.OnClientEvent:Connect(function(kind: any, payload: any)
	if kind == "PlotSync" and typeof(payload) == "table" then
		renderer:applyPlotSync(localPlayer.UserId, payload)
		local count = if typeof(payload.players) == "table" then #payload.players else 1
		liveOnlinePlayers = math.max(1, count)
		pushHudResources()
	elseif kind == "FarmPlotSync" and typeof(payload) == "table" then
		if typeof(payload.plotId) == "number" and typeof(payload.tiles) == "table" then
			renderer:applyFarmPlotSync(payload.plotId, payload.tiles)
		end
	end
end)

remotes.WorldState.OnClientEvent:Connect(function(kind: any, payload: any)
	if kind == "WorldState" and typeof(payload) == "table" then
		worldDayNumber = payload.dayNumber or worldDayNumber
		worldNormalizedTime = payload.normalizedTime or worldNormalizedTime
		worldDayLength = payload.dayLengthSeconds or worldDayLength
		worldIsRaining = (payload.isRaining == true)
		lighting2D:setAtmosphere(worldNormalizedTime, worldIsRaining)
		renderer:setRaining(worldIsRaining)
	elseif kind == "ProfileSync" and typeof(payload) == "table" then
		phase1UI:applyProfileSync(payload)
		latestProfileRes.gold = payload.gold or latestProfileRes.gold
		latestProfileRes.plantedCount = payload.plantedCount or latestProfileRes.plantedCount
		latestProfileRes.produceCount = payload.produceCount or latestProfileRes.produceCount
		latestProfileRes.starStamps = payload.starStamps or latestProfileRes.starStamps
		pushHudResources()
	elseif kind == "OpenUI" and typeof(payload) == "table" and typeof(payload.kind) == "string" then
		phase1UI:openModal(payload.kind)
	elseif kind == "FishingStart" and typeof(payload) == "table" then
		walkTargetWorld = nil
		pendingInteractTile = nil
		phase1UI:startFishing(payload)
	elseif kind == "ForcePosition" and typeof(payload) == "table" then
		if typeof(payload.x) == "number" and typeof(payload.y) == "number" then
			localX = payload.x
			localY = payload.y
			localDir = payload.dir or EngineConfig.Directions.Down
			hasServerSpawn = true
			walkTargetWorld = nil
			pendingInteractTile = nil
			camera2D:snapTo(localX, localY)
		end
	elseif kind == "Toast" then
		local msg = formatServerToast(payload)
		if #msg > 0 then
			hudController:showToast(msg, 3.2)
		end
	end
end)

remotes.MoveUnreliable.OnClientEvent:Connect(function(rawBuf: any)
	local entities = NetProtocol.unpackSnapshot(rawBuf)
	if #entities > 0 then
		renderer:pushRemoteSnapshot(entities, os.clock())
	end
end)

-- Notify Server that client listeners are connected for deterministic PlotSync & ForcePosition
remotes.ActionRequest:FireServer("ClientReady")

-- Brief non-blocking Welcome Banner on start (Zero Wall-of-Text!)
hudController:showToast(
	Localization.t(currentLang, "welcome.banner") .. " — " .. Localization.t(currentLang, "welcome.subtitle"),
	4.0
)

-- === MAIN 60 FPS RENDER & SIMULATION LOOP ===
RunService.RenderStepped:Connect(function(dt: number)
	local safeDt = math.min(dt, 0.1)
	local nowClock = os.clock()

	-- 1. Advance local smooth Day/Night clock between 5s server syncs
	worldNormalizedTime = (worldNormalizedTime + safeDt / math.max(worldDayLength, 1)) % 1
	lighting2D:setAtmosphere(worldNormalizedTime, worldIsRaining)

	-- 2. Update Unified Input, Fishing Minigame & Movement Prediction
	phase1UI:update(safeDt)
	inputController:update(safeDt)
	if hasServerSpawn and not phase1UI:isModalOrMinigameOpen() then
		local moveVec = inputController:getMoveVector()

		if moveVec.Magnitude > 0.05 then
			-- Manual directional input cancels Tap-to-Walk immediately
			walkTargetWorld = nil
			pendingInteractTile = nil
		elseif walkTargetWorld then
			local toTarget = walkTargetWorld - Vector2.new(localX, localY)
			local dist = toTarget.Magnitude
			if pendingInteractTile and dist <= 1.85 then
				dispatchToolOnTile(pendingInteractTile.tx, pendingInteractTile.ty)
				walkTargetWorld = nil
				pendingInteractTile = nil
			elseif dist <= EngineConfig.TapWalkArrivalTiles then
				walkTargetWorld = nil
				pendingInteractTile = nil
			else
				moveVec = toTarget.Unit
			end
		end

		if moveVec.Magnitude > 0.05 then
			local step = EngineConfig.MoveSpeedTilesPerSec * safeDt
			local targetX = localX + moveVec.X * step
			local targetY = localY + moveVec.Y * step
			local prevX, prevY = localX, localY
			localX, localY = GridMath.resolveTileCollision(
				localX,
				localY,
				targetX,
				targetY,
				EngineConfig.PlayerHitboxHalfW,
				EngineConfig.PlayerHitboxHalfH,
				OverworldSpring.IsBlocked,
				OverworldSpring.Width,
				OverworldSpring.Height
			)
			localDir = GridMath.directionFromVector(moveVec.X, moveVec.Y, localDir)
			local movedDistSq = (localX - prevX) ^ 2 + (localY - prevY) ^ 2
			if movedDistSq < 0.00001 and walkTargetWorld then
				-- Blocked during tap-to-walk -> stop cleanly so character doesn't rub against wall
				walkTargetWorld = nil
				pendingInteractTile = nil
				localAnimState = EngineConfig.AnimStates.Idle
			else
				localAnimState = EngineConfig.AnimStates.Walk
			end
		else
			localAnimState = EngineConfig.AnimStates.Idle
		end

		-- 3. Send 8-byte binary movement update to Server at 20 Hz
		netSendAccum += safeDt
		if netSendAccum >= EngineConfig.NetworkTickInterval then
			netSendAccum -= EngineConfig.NetworkTickInterval
			if netSendAccum > EngineConfig.NetworkTickInterval then
				netSendAccum = 0
			end
			moveSeq = (moveSeq + 1) % 65536
			local buf = NetProtocol.packClientMove(localX, localY, localDir, localAnimState, moveSeq)
			remotes.MoveUnreliable:FireServer(buf)
		end
	end

	-- 4. Update 2D Camera
	local cam3D = workspace.CurrentCamera
	local viewportSize = if cam3D then cam3D.ViewportSize else Vector2.new(1280, 720)
	camera2D:setTarget(localX, localY)
	camera2D:update(safeDt, viewportSize)
	local camState = camera2D:getState()

	-- 5. Render 2D World (Chunks, Crops, Signs, Local & Remote Paper-Doll Sprites)
	local isPhoto = camera2D:isPhotoMode()
	renderer:render(camState, localX, localY, localDir, localAnimState, nowClock, isPhoto)

	-- 6. Render 2D Lighting (Day/Night Tint + Culled Lantern Glows + Pixel Rain)
	local daySample = lighting2D:update(safeDt, camState, nowClock)

	-- 7. Update Hover / Smart-Tap Highlight & Context Prompt
	local ctxTx, ctxTy, ctxPrompt, ctxActionShort = findNearestContextTarget()
	if not isPhoto then
		local hoverPos = inputController:getHoverScreenPos()
		if hoverPos then
			local htx, hty, isInter = GridMath.screenToWorldTileWithMagnetism(
				hoverPos,
				camState.viewportSize,
				camState.pos,
				camState.pixelsPerTile,
				OverworldSpring.IsInteractable,
				EngineConfig.TapMagnetismRadiusTiles
			)
			if isInter then
				renderer:setHighlightTile(htx, hty, camState)
			else
				renderer:setHighlightTile(nil, nil, camState)
			end
		elseif ctxTx and ctxTy then
			renderer:setHighlightTile(ctxTx, ctxTy, camState)
		else
			renderer:setHighlightTile(nil, nil, camState)
		end

		if ctxTx and ctxTy and ctxPrompt then
			local prefix = if inputController:getInputMode() == "PC" then "[E] " else ""
			renderer:setWorldPrompt(prefix .. ctxPrompt, ctxTx - 0.5, ctxTy - 0.5, camState, false)
			inputController:setContextActionLabel(ctxActionShort or Localization.t(currentLang, "prompt.interact"), true)
		else
			renderer:setWorldPrompt(nil, nil, nil, camState, true)
			inputController:setContextActionLabel(Localization.t(currentLang, "prompt.interact"), false)
		end
	else
		renderer:setHighlightTile(nil, nil, camState)
		renderer:setWorldPrompt(nil, nil, nil, camState, true)
	end

	-- 8. Update HUD (Zone, Clock, InputMode, Toasts, FPS/Sprite Telemetry)
	local curTx, curTy = GridMath.worldToTile(localX, localY)
	hudController:setZone(OverworldSpring.GetZoneAtTile(curTx, curTy))
	hudController:setInputMode(inputController:getInputMode())
	hudController:setWorldClock(worldDayNumber, worldNormalizedTime, daySample.labelKey, worldIsRaining)
	hudController:update(nowClock)

	fpsAccumTime += safeDt
	fpsFrameCount += 1
	if fpsAccumTime >= 0.4 then
		smoothedFps = fpsFrameCount / fpsAccumTime
		fpsAccumTime = 0
		fpsFrameCount = 0
		local totalActiveSprites = renderer:getActiveVisibleCount() + lighting2D:getActiveInstanceCount()
		hudController:updateTelemetry(smoothedFps, totalActiveSprites, SpriteFactory.isUsingEditableImage())
	end
end)
