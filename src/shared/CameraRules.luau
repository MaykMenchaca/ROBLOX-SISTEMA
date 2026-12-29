--!strict
-- Reglas puras de la cámara frente a las paredes de los mapas dibujados en Blender.

local MIN_WALL = 8 -- más chico que esto (postes, barandales) no acerca la cámara (studs)
local GAP = 0.6 -- aire entre la cámara y la pared (studs)
local MIN_DISTANCE = 2 -- lo más cerca que queda de la cabeza (studs)

local CameraRules = {}

-- Una pared o un piso tiene al menos dos lados grandes; un poste o un barandal, uno solo.
function CameraRules.blocksView(size: Vector3): boolean
	local sides = { size.X, size.Y, size.Z }
	table.sort(sides)
	return sides[2] >= MIN_WALL
end

-- Distancia a la que se queda la cámara si hay una pared a `wall` studs de la cabeza.
function CameraRules.distance(wanted: number, wall: number): number
	return math.min(wanted, math.max(MIN_DISTANCE, wall - GAP))
end

return table.freeze(CameraRules)
