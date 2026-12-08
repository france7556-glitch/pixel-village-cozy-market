--!strict
--[[
	GridMath.luau
	Coordinate conversion, Plot-Local <-> World mapping, Smart Tap Magnetism,
	and axis-separated 2D AABB vs Tile Grid collision resolution.

	Coordinate convention:
	- Tile coordinates (tx, ty) are 1-based integers: tx in [1..WorldWidth], ty in [1..WorldHeight].
	- World coordinates (wx, wy) are continuous Tile units where tile (tx, ty)
	  occupies [tx - 1, tx) x [ty - 1, ty), with center at (tx - 0.5, ty - 0.5).
]]

local EngineConfig = require(script.Parent.Parent.Config.EngineConfig)

local GridMath = {}

export type SolidCheckFn = (tx: number, ty: number) -> boolean
export type InteractableCheckFn = (tx: number, ty: number) -> boolean

function GridMath.worldToTile(worldX: number, worldY: number): (number, number)
	return math.floor(worldX) + 1, math.floor(worldY) + 1
end

function GridMath.tileCenterToWorld(tx: number, ty: number): (number, number)
	return tx - 0.5, ty - 0.5
end

function GridMath.tileToVirtualPx(worldX: number, worldY: number): (number, number)
	local ts = EngineConfig.TileSize
	return worldX * ts, worldY * ts
end

function GridMath.plotLocalToWorldTile(originTx: number, originTy: number, localX: number, localY: number): (number, number)
	return originTx + localX - 1, originTy + localY - 1
end

function GridMath.worldTileToPlotLocal(originTx: number, originTy: number, tx: number, ty: number): (number, number)
	return tx - originTx + 1, ty - originTy + 1
end

function GridMath.tileToChunk(tx: number, ty: number, chunkSize: number?): (number, number)
	local cs = chunkSize or EngineConfig.ChunkSize
	return math.floor((tx - 1) / cs) + 1, math.floor((ty - 1) / cs) + 1
end

function GridMath.tileIndex(tx: number, ty: number, width: number): number
	return (ty - 1) * width + tx
end

function GridMath.computeYOrderZIndex(worldY: number, subOffset: number?): number
	return EngineConfig.ZLayers.EntitiesBase + math.floor(worldY * EngineConfig.TileSize * 10) + (subOffset or 0)
end

function GridMath.screenToWorld(
	screenPos: Vector2,
	viewportSize: Vector2,
	cameraWorldPos: Vector2,
	pixelsPerTile: number
): Vector2
	if pixelsPerTile <= 0 then
		return cameraWorldPos
	end
	local dx = (screenPos.X - viewportSize.X * 0.5) / pixelsPerTile
	local dy = (screenPos.Y - viewportSize.Y * 0.5) / pixelsPerTile
	return Vector2.new(cameraWorldPos.X + dx, cameraWorldPos.Y + dy)
end

function GridMath.worldToScreen(
	worldPos: Vector2,
	viewportSize: Vector2,
	cameraWorldPos: Vector2,
	pixelsPerTile: number
): Vector2
	local sx = viewportSize.X * 0.5 + (worldPos.X - cameraWorldPos.X) * pixelsPerTile
	local sy = viewportSize.Y * 0.5 + (worldPos.Y - cameraWorldPos.Y) * pixelsPerTile
	return Vector2.new(sx, sy)
end

--[[
	Distance from a point (wx, wy) in tile units to the axis-aligned box of tile (tx, ty).
]]
function GridMath.pointToTileDistance(wx: number, wy: number, tx: number, ty: number): number
	local minX = tx - 1
	local maxX = tx
	local minY = ty - 1
	local maxY = ty

	local cx = math.clamp(wx, minX, maxX)
	local cy = math.clamp(wy, minY, maxY)
	local dx = wx - cx
	local dy = wy - cy
	return math.sqrt(dx * dx + dy * dy)
end

--[[
	Converts a screen tap/click to a world tile with Smart Tap Magnetism.
	If the tapped tile is not directly interactable, searches neighboring tiles within
	magnetRadiusTiles (default 0.5) and snaps to the closest interactable tile.
]]
function GridMath.screenToWorldTileWithMagnetism(
	screenPos: Vector2,
	viewportSize: Vector2,
	cameraWorldPos: Vector2,
	pixelsPerTile: number,
	isInteractable: InteractableCheckFn?,
	magnetRadiusTiles: number?
): (number, number, boolean)
	local worldPos = GridMath.screenToWorld(screenPos, viewportSize, cameraWorldPos, pixelsPerTile)
	local baseTx, baseTy = GridMath.worldToTile(worldPos.X, worldPos.Y)

	if not isInteractable then
		return baseTx, baseTy, false
	end

	if isInteractable(baseTx, baseTy) then
		return baseTx, baseTy, true
	end

	local radius = magnetRadiusTiles or EngineConfig.TapMagnetismRadiusTiles
	local bestTx = baseTx
	local bestTy = baseTy
	local bestDist = radius + 0.0001
	local snapped = false

	for dy = -1, 1 do
		for dx = -1, 1 do
			if dx ~= 0 or dy ~= 0 then
				local ntx = baseTx + dx
				local nty = baseTy + dy
				if isInteractable(ntx, nty) then
					local dist = GridMath.pointToTileDistance(worldPos.X, worldPos.Y, ntx, nty)
					if dist <= radius and dist < bestDist then
						bestDist = dist
						bestTx = ntx
						bestTy = nty
						snapped = true
					end
				end
			end
		end
	end

	return bestTx, bestTy, snapped
end

--[[
	Checks whether an AABB centered at (wx, wy) with half-extents (halfW, halfH)
	overlaps any solid tile or escapes the world bounds.
]]
function GridMath.isBoxBlocked(
	wx: number,
	wy: number,
	halfW: number,
	halfH: number,
	isSolidTile: SolidCheckFn,
	mapWidth: number,
	mapHeight: number
): boolean
	if wx - halfW < 0 or wx + halfW > mapWidth or wy - halfH < 0 or wy + halfH > mapHeight then
		return true
	end

	local eps = 0.0005
	local minTx = math.floor(wx - halfW + eps) + 1
	local maxTx = math.floor(wx + halfW - eps) + 1
	local minTy = math.floor(wy - halfH + eps) + 1
	local maxTy = math.floor(wy + halfH - eps) + 1

	for ty = minTy, maxTy do
		for tx = minTx, maxTx do
			if isSolidTile(tx, ty) then
				return true
			end
		end
	end

	return false
end

--[[
	Axis-separated AABB vs Tile Grid movement resolver.
	Allows smooth wall-sliding when moving diagonally against fences or buildings.
]]
function GridMath.resolveTileCollision(
	curX: number,
	curY: number,
	targetX: number,
	targetY: number,
	halfW: number,
	halfH: number,
	isSolidTile: SolidCheckFn,
	mapWidth: number,
	mapHeight: number
): (number, number)
	local clampedTargetX = math.clamp(targetX, halfW, mapWidth - halfW)
	local clampedTargetY = math.clamp(targetY, halfH, mapHeight - halfH)

	local finalX = curX
	if not GridMath.isBoxBlocked(clampedTargetX, curY, halfW, halfH, isSolidTile, mapWidth, mapHeight) then
		finalX = clampedTargetX
	elseif clampedTargetX ~= curX then
		-- Snap flush to blocking tile edge on X
		if clampedTargetX > curX then
			local edgeTx = math.floor(clampedTargetX + halfW) + 1
			local snappedX = (edgeTx - 1) - halfW - 0.001
			if snappedX > curX and not GridMath.isBoxBlocked(snappedX, curY, halfW, halfH, isSolidTile, mapWidth, mapHeight) then
				finalX = snappedX
			end
		else
			local edgeTx = math.floor(clampedTargetX - halfW) + 1
			local snappedX = edgeTx + halfW + 0.001
			if snappedX < curX and not GridMath.isBoxBlocked(snappedX, curY, halfW, halfH, isSolidTile, mapWidth, mapHeight) then
				finalX = snappedX
			end
		end
	end

	local finalY = curY
	if not GridMath.isBoxBlocked(finalX, clampedTargetY, halfW, halfH, isSolidTile, mapWidth, mapHeight) then
		finalY = clampedTargetY
	elseif clampedTargetY ~= curY then
		-- Snap flush to blocking tile edge on Y
		if clampedTargetY > curY then
			local edgeTy = math.floor(clampedTargetY + halfH) + 1
			local snappedY = (edgeTy - 1) - halfH - 0.001
			if snappedY > curY and not GridMath.isBoxBlocked(finalX, snappedY, halfW, halfH, isSolidTile, mapWidth, mapHeight) then
				finalY = snappedY
			end
		else
			local edgeTy = math.floor(clampedTargetY - halfH) + 1
			local snappedY = edgeTy + halfH + 0.001
			if snappedY < curY and not GridMath.isBoxBlocked(finalX, snappedY, halfW, halfH, isSolidTile, mapWidth, mapHeight) then
				finalY = snappedY
			end
		end
	end

	return finalX, finalY
end

function GridMath.directionFromVector(dx: number, dy: number, fallbackDir: number): number
	if math.abs(dx) < 0.001 and math.abs(dy) < 0.001 then
		return fallbackDir
	end
	if math.abs(dx) > math.abs(dy) then
		return if dx < 0 then EngineConfig.Directions.Left else EngineConfig.Directions.Right
	else
		return if dy < 0 then EngineConfig.Directions.Up else EngineConfig.Directions.Down
	end
end

return GridMath
