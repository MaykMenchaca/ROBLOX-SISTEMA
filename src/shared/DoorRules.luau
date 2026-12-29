--!strict
-- Reglas puras de las puertas y puentes que se mueven (etiqueta "EventDoor").
-- Servidor y clientes calculan la posición con la misma hora: no hace falta mandar cada paso.

local ObstacleRules = require(script.Parent.ObstacleRules)

local BODY_RADIUS = 1.4 -- medio ancho del personaje (studs)
local BODY_BELOW = 2.8 -- del centro a los pies (studs)
local BODY_ABOVE = 2 -- del centro a la cabeza (studs)
local GAP = 0.2 -- aire que queda al sacarte (studs)

local DoorRules = {}

-- Avance sin suavizar: 0 = cerrada, 1 = abierta. Abre desde `openedAt` y cierra desde `closesAt`.
function DoorRules.rawAmount(
	now: number,
	openedAt: number?,
	closesAt: number?,
	moveTime: number
): number
	if not openedAt or not closesAt then
		return 0
	end
	local opening = (now - openedAt) / moveTime
	local closing = 1 - (now - closesAt) / moveTime
	return math.clamp(math.min(opening, closing), 0, 1)
end

-- Lo mismo, pero arranca y frena suave: es lo que se dibuja.
function DoorRules.amount(
	now: number,
	openedAt: number?,
	closesAt: number?,
	moveTime: number
): number
	local raw = DoorRules.rawAmount(now, openedAt, closesAt, moveTime)
	return raw * raw * (3 - 2 * raw)
end

-- Si la pieza quedaría encima del personaje, cuánto moverlo para sacarlo; nil si no lo toca.
-- De una pared sales por su lado delgado; de un piso, hacia arriba.
function DoorRules.pushOut(cframe: CFrame, size: Vector3, position: Vector3): Vector3?
	if not ObstacleRules.touches(cframe, size, position, BODY_RADIUS, BODY_BELOW, BODY_ABOVE) then
		return nil
	end
	if size.Y < math.min(size.X, size.Z) then
		local top = cframe.Position.Y + size.Y / 2
		return Vector3.new(0, top + BODY_BELOW + GAP - position.Y, 0)
	end
	local p = cframe:PointToObjectSpace(position)
	if size.X < size.Z then
		local side = if p.X >= 0 then 1 else -1
		return cframe:VectorToWorldSpace(
			Vector3.new(side * (size.X / 2 + BODY_RADIUS + GAP) - p.X, 0, 0)
		)
	end
	local side = if p.Z >= 0 then 1 else -1
	return cframe:VectorToWorldSpace(
		Vector3.new(0, 0, side * (size.Z / 2 + BODY_RADIUS + GAP) - p.Z)
	)
end

return table.freeze(DoorRules)
