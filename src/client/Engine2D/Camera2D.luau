--!strict
--[[
	Camera2D.luau
	Smooth 2D Top-Down camera with platform-aware Virtual Height scaling
	(PC: 270px, Mobile: 184px), Photo Mode zoom-out, and viewport culling bounds.
]]

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local UserInputService = game:GetService("UserInputService")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local EngineConfig = require(Shared.Config.EngineConfig)
local GridMath = require(Shared.Util.GridMath)

local Camera2D = {}
Camera2D.__index = Camera2D

export type CameraState = {
	pos: Vector2,
	viewportSize: Vector2,
	virtualHeight: number,
	pixelScale: number,
	pixelsPerTile: number,
	visibleMinTx: number,
	visibleMaxTx: number,
	visibleMinTy: number,
	visibleMaxTy: number,
}

export type Camera2D = typeof(setmetatable({} :: {
	worldWidthTiles: number,
	worldHeightTiles: number,
	pos: Vector2,
	targetPos: Vector2,
	isMobile: boolean,
	baseVirtualHeight: number,
	userZoomOffset: number,
	currentVirtualHeight: number,
	photoMode: boolean,
	viewportSize: Vector2,
	pixelScale: number,
	pixelsPerTile: number,
	visibleMinTx: number,
	visibleMaxTx: number,
	visibleMinTy: number,
	visibleMaxTy: number,
}, Camera2D))

local function detectMobile(viewportSize: Vector2): boolean
	if UserInputService.TouchEnabled and not UserInputService.KeyboardEnabled then
		return true
	end
	if UserInputService.TouchEnabled and viewportSize.Y > 0 and viewportSize.Y <= 540 then
		return true
	end
	return false
end

function Camera2D.new(worldWidthTiles: number, worldHeightTiles: number): Camera2D
	local initialViewport = Vector2.new(1280, 720)
	local isMobile = detectMobile(initialViewport)
	local baseVH = if isMobile then EngineConfig.MobileVirtualHeight else EngineConfig.PCVirtualHeight

	local self = setmetatable({
		worldWidthTiles = worldWidthTiles,
		worldHeightTiles = worldHeightTiles,
		pos = Vector2.new(worldWidthTiles * 0.5, worldHeightTiles * 0.5),
		targetPos = Vector2.new(worldWidthTiles * 0.5, worldHeightTiles * 0.5),
		isMobile = isMobile,
		baseVirtualHeight = baseVH,
		userZoomOffset = 0,
		currentVirtualHeight = baseVH,
		photoMode = false,
		viewportSize = initialViewport,
		pixelScale = initialViewport.Y / baseVH,
		pixelsPerTile = (initialViewport.Y / baseVH) * EngineConfig.TileSize,
		visibleMinTx = 1,
		visibleMaxTx = worldWidthTiles,
		visibleMinTy = 1,
		visibleMaxTy = worldHeightTiles,
	}, Camera2D)

	return self
end

function Camera2D:setTarget(wx: number, wy: number)
	self.targetPos = Vector2.new(wx, wy)
end

function Camera2D:snapTo(wx: number, wy: number)
	local p = Vector2.new(wx, wy)
	self.targetPos = p
	self.pos = p
end

function Camera2D:setPhotoMode(enabled: boolean)
	self.photoMode = enabled
end

function Camera2D:isPhotoMode(): boolean
	return self.photoMode
end

function Camera2D:adjustZoom(deltaVirtualHeight: number)
	if self.photoMode then
		return
	end
	self.userZoomOffset = math.clamp(
		self.userZoomOffset + deltaVirtualHeight,
		EngineConfig.MinVirtualHeight - self.baseVirtualHeight,
		EngineConfig.MaxVirtualHeight - self.baseVirtualHeight
	)
end

function Camera2D:resetZoom()
	self.userZoomOffset = 0
end

function Camera2D:update(dt: number, viewportSize: Vector2)
	if viewportSize.X <= 0 or viewportSize.Y <= 0 then
		return
	end

	self.viewportSize = viewportSize
	self.isMobile = detectMobile(viewportSize)
	self.baseVirtualHeight = if self.isMobile
		then EngineConfig.MobileVirtualHeight
		else EngineConfig.PCVirtualHeight

	local targetVH = if self.photoMode
		then EngineConfig.PhotoModeVirtualHeight
		else math.clamp(
			self.baseVirtualHeight + self.userZoomOffset,
			EngineConfig.MinVirtualHeight,
			EngineConfig.MaxVirtualHeight
		)

	-- Smooth zoom lerp
	local zoomAlpha = 1 - math.exp(-10 * dt)
	self.currentVirtualHeight += (targetVH - self.currentVirtualHeight) * zoomAlpha

	-- Compute pixel scale (use exact continuous scale so transitions are buttery smooth;
	-- ResampleMode.Pixelated guarantees razor-sharp pixels at any scale)
	self.pixelScale = viewportSize.Y / self.currentVirtualHeight
	self.pixelsPerTile = self.pixelScale * EngineConfig.TileSize

	-- Smooth camera follow
	local followAlpha = 1 - math.exp(-12 * dt)
	local nextPos = self.pos:Lerp(self.targetPos, followAlpha)

	-- Clamp camera inside world bounds
	local halfTilesW = (viewportSize.X * 0.5) / self.pixelsPerTile
	local halfTilesH = (viewportSize.Y * 0.5) / self.pixelsPerTile

	local clampedX: number
	if halfTilesW * 2 >= self.worldWidthTiles then
		clampedX = self.worldWidthTiles * 0.5
	else
		clampedX = math.clamp(nextPos.X, halfTilesW, self.worldWidthTiles - halfTilesW)
	end

	local clampedY: number
	if halfTilesH * 2 >= self.worldHeightTiles then
		clampedY = self.worldHeightTiles * 0.5
	else
		clampedY = math.clamp(nextPos.Y, halfTilesH, self.worldHeightTiles - halfTilesH)
	end

	-- Snap camera to nearest screen pixel to prevent chunk seam shimmering
	local invPpt = 1 / self.pixelsPerTile
	clampedX = math.floor(clampedX * self.pixelsPerTile + 0.5) * invPpt
	clampedY = math.floor(clampedY * self.pixelsPerTile + 0.5) * invPpt
	self.pos = Vector2.new(clampedX, clampedY)

	-- Compute visible tile range + culling margin
	local margin = if self.photoMode
		then EngineConfig.PhotoModeCullingMarginTiles
		else EngineConfig.CullingMarginTiles

	self.visibleMinTx = math.clamp(math.floor(clampedX - halfTilesW) + 1 - margin, 1, self.worldWidthTiles)
	self.visibleMaxTx = math.clamp(math.ceil(clampedX + halfTilesW) + margin, 1, self.worldWidthTiles)
	self.visibleMinTy = math.clamp(math.floor(clampedY - halfTilesH) + 1 - margin, 1, self.worldHeightTiles)
	self.visibleMaxTy = math.clamp(math.ceil(clampedY + halfTilesH) + margin, 1, self.worldHeightTiles)
end

function Camera2D:worldToScreen(wx: number, wy: number): Vector2
	return GridMath.worldToScreen(Vector2.new(wx, wy), self.viewportSize, self.pos, self.pixelsPerTile)
end

function Camera2D:screenToWorld(sx: number, sy: number): Vector2
	return GridMath.screenToWorld(Vector2.new(sx, sy), self.viewportSize, self.pos, self.pixelsPerTile)
end

function Camera2D:getState(): CameraState
	return {
		pos = self.pos,
		viewportSize = self.viewportSize,
		virtualHeight = self.currentVirtualHeight,
		pixelScale = self.pixelScale,
		pixelsPerTile = self.pixelsPerTile,
		visibleMinTx = self.visibleMinTx,
		visibleMaxTx = self.visibleMaxTx,
		visibleMinTy = self.visibleMinTy,
		visibleMaxTy = self.visibleMaxTy,
	}
end

return Camera2D
