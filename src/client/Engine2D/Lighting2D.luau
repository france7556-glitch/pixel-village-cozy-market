--!strict
--[[
	Lighting2D.luau
	2D Cozy Atmosphere Renderer:
	- Full-screen Day/Night Tint Overlay driven by Palette8Bit.SampleNormalizedTime()
	- Pooled Warm Lantern Glows (#FFD97D) culled to camera viewport with subtle flicker
	- Pooled 8-bit Pixel Rain Particles (48 drops, zero per-frame allocations)
]]

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local EngineConfig = require(Shared.Config.EngineConfig)
local Palette8Bit = require(Shared.Config.Palette8Bit)
local OverworldSpring = require(Shared.Maps.OverworldSpring)

local SpriteFactory = require(script.Parent.SpriteFactory)
local Camera2D = require(script.Parent.Camera2D)

local Lighting2D = {}
Lighting2D.__index = Lighting2D

type RainDrop = {
	frame: Frame,
	xNorm: number,
	yNorm: number,
	speedY: number,
	speedX: number,
}

export type Lighting2D = typeof(setmetatable({} :: {
	tintOverlay: Frame,
	lanternLayer: Frame,
	rainLayer: Frame,
	lanternPool: { GuiObject },
	rainDrops: { RainDrop },
	isRaining: boolean,
	normalizedTime: number,
	activeGlowCount: number,
	activeRainCount: number,
}, Lighting2D))

local RAIN_DROP_COUNT = 48

function Lighting2D.new(parentGui: ScreenGui): Lighting2D
	-- Full-screen Day/Night + Rain Tint Overlay
	local tintOverlay = Instance.new("Frame")
	tintOverlay.Name = "DayNightTintOverlay"
	tintOverlay.Size = UDim2.fromScale(1, 1)
	tintOverlay.BorderSizePixel = 0
	tintOverlay.BackgroundColor3 = Color3.new(1, 1, 1)
	tintOverlay.BackgroundTransparency = 1
	tintOverlay.ZIndex = EngineConfig.ZLayers.Lighting
	tintOverlay.Parent = parentGui

	-- Lantern Glow Layer (sits right on top of Night Tint so lamps shine warmly!)
	local lanternLayer = Instance.new("Frame")
	lanternLayer.Name = "LanternGlowLayer"
	lanternLayer.Size = UDim2.fromScale(1, 1)
	lanternLayer.BackgroundTransparency = 1
	lanternLayer.ZIndex = EngineConfig.ZLayers.Lighting + 10
	lanternLayer.Parent = parentGui

	-- Pre-allocate glow sprites matching OverworldSpring.Lanterns count
	local lanternPool: { GuiObject } = {}
	for i = 1, #OverworldSpring.Lanterns do
		local glow = SpriteFactory.createLanternGlow()
		glow.Name = "LanternGlow_" .. tostring(i)
		glow.Visible = false
		glow.ZIndex = EngineConfig.ZLayers.Lighting + 10
		glow.Parent = lanternLayer
		lanternPool[i] = glow
	end

	-- Pixel Rain Particle Layer
	local rainLayer = Instance.new("Frame")
	rainLayer.Name = "RainLayer"
	rainLayer.Size = UDim2.fromScale(1, 1)
	rainLayer.BackgroundTransparency = 1
	rainLayer.Visible = false
	rainLayer.ZIndex = EngineConfig.ZLayers.Weather
	rainLayer.Parent = parentGui

	local rainDrops: { RainDrop } = {}
	for i = 1, RAIN_DROP_COUNT do
		local drop = Instance.new("Frame")
		drop.Name = "Rain_" .. tostring(i)
		drop.BorderSizePixel = 0
		drop.BackgroundColor3 = Palette8Bit.Weather.RainDropColor
		drop.BackgroundTransparency = 0.35
		drop.Size = UDim2.fromOffset(2, 10 + (i % 3) * 3)
		drop.Rotation = 12 -- Gentle diagonal drizzle
		drop.ZIndex = EngineConfig.ZLayers.Weather
		drop.Parent = rainLayer

		rainDrops[i] = {
			frame = drop,
			xNorm = ((i * 37) % 100) / 100,
			yNorm = ((i * 61) % 100) / 100,
			speedY = 0.72 + (i % 5) * 0.09,
			speedX = -0.14 - (i % 3) * 0.02,
		}
	end

	local self = setmetatable({
		tintOverlay = tintOverlay,
		lanternLayer = lanternLayer,
		rainLayer = rainLayer,
		lanternPool = lanternPool,
		rainDrops = rainDrops,
		isRaining = false,
		normalizedTime = EngineConfig.InitialNormalizedTime,
		activeGlowCount = 0,
		activeRainCount = 0,
	}, Lighting2D)

	return self
end

function Lighting2D:setAtmosphere(normalizedTime: number, isRaining: boolean)
	self.normalizedTime = normalizedTime % 1
	self.isRaining = isRaining
	self.rainLayer.Visible = isRaining
end

function Lighting2D:update(dt: number, camState: Camera2D.CameraState, clockNow: number): Palette8Bit.DayNightSample
	local sample = Palette8Bit.SampleNormalizedTime(self.normalizedTime)

	-- Blend Day/Night tint with gentle rain tint when raining
	local finalColor = sample.tintColor
	local finalAlpha = sample.tintAlpha
	if self.isRaining then
		local rainAlpha = Palette8Bit.Weather.RainTintAlpha
		if finalAlpha <= 0.01 then
			finalColor = Palette8Bit.Weather.RainTintColor
			finalAlpha = rainAlpha
		else
			finalColor = finalColor:Lerp(Palette8Bit.Weather.RainTintColor, 0.38)
			finalAlpha = math.clamp(finalAlpha + rainAlpha * 0.45, 0, 0.56)
		end
	end

	self.tintOverlay.BackgroundColor3 = finalColor
	self.tintOverlay.BackgroundTransparency = 1 - finalAlpha

	-- Update culled Lantern Glows (visible only during dusk/night/dawn)
	local intensity = sample.lanternIntensity
	local glowCount = 0
	local ppt = camState.pixelsPerTile
	local viewW = camState.viewportSize.X
	local viewH = camState.viewportSize.Y
	local camPos = camState.pos

	if intensity > 0.05 then
		for i, lantern in ipairs(OverworldSpring.Lanterns) do
			local glow = self.lanternPool[i]
			if glow then
				local wx = lantern.x - 0.5
				local wy = lantern.y - 0.5
				local sx = viewW * 0.5 + (wx - camPos.X) * ppt
				local sy = viewH * 0.5 + (wy - camPos.Y) * ppt
				local diamPx = lantern.radiusTiles * 2 * ppt
				local halfD = diamPx * 0.5

				if sx + halfD >= 0 and sx - halfD <= viewW and sy + halfD >= 0 and sy - halfD <= viewH then
					local flicker = 0.92 + 0.08 * math.sin(clockNow * 4.5 + i * 1.7)
					local effective = math.clamp(intensity * flicker, 0, 1)
					glow.Visible = true
					glow.Position = UDim2.fromOffset(math.floor(sx + 0.5), math.floor(sy + 0.5))
					glow.Size = UDim2.fromOffset(math.floor(diamPx + 0.5), math.floor(diamPx + 0.5))
					if glow:IsA("ImageLabel") then
						glow.ImageTransparency = 1 - (effective * 0.85)
					elseif glow:IsA("Frame") then
						glow.BackgroundTransparency = 1 - (effective * 0.35)
					end
					glowCount += 1
				else
					glow.Visible = false
				end
			end
		end
	else
		for _, glow in ipairs(self.lanternPool) do
			if glow.Visible then
				glow.Visible = false
			end
		end
	end
	self.activeGlowCount = glowCount

	-- Update pooled Pixel Raindrops
	if self.isRaining then
		for _, drop in ipairs(self.rainDrops) do
			drop.yNorm = (drop.yNorm + drop.speedY * dt) % 1
			drop.xNorm = (drop.xNorm + drop.speedX * dt) % 1
			drop.frame.Position = UDim2.fromScale(drop.xNorm, drop.yNorm)
		end
		self.activeRainCount = #self.rainDrops
	else
		self.activeRainCount = 0
	end

	return sample
end

function Lighting2D:getActiveInstanceCount(): number
	return 1 + self.activeGlowCount + self.activeRainCount
end

function Lighting2D:destroy()
	self.tintOverlay:Destroy()
	self.lanternLayer:Destroy()
	self.rainLayer:Destroy()
end

return Lighting2D
