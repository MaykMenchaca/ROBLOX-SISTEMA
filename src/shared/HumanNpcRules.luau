--!strict
-- Reglas puras de los humanos que andan por el mapa (sin servicios: se prueban en SelfTests).

local HumanNpcRules = {}

-- Hacia dónde intenta huir: primero derecho, luego cada vez más de lado (grados).
local FLEE_ANGLES = { 0, 40, -40, 80, -80, 120, -120 }

-- Cuántos humanos hay a la vez según cuántos juegan.
function HumanNpcRules.count(
	players: number,
	base: number,
	playersPerExtra: number,
	max: number
): number
	return math.min(base + math.floor(players / playersPerExtra), max)
end

-- Puntos a `distance` de `from`, alejándose de `threat`, del mejor al peor.
function HumanNpcRules.fleePoints(from: Vector3, threat: Vector3, distance: number): { Vector3 }
	local away = Vector3.new(from.X - threat.X, 0, from.Z - threat.Z)
	local direction = if away.Magnitude < 0.01 then Vector3.xAxis else away.Unit
	local points: { Vector3 } = {}
	for _, degrees in FLEE_ANGLES do
		local turned = CFrame.Angles(0, math.rad(degrees), 0):VectorToWorldSpace(direction)
		table.insert(points, from + turned * distance)
	end
	return points
end

-- ¿Puede este jugador llevarse otro en esta ronda? `taken` viene de un atributo.
function HumanNpcRules.canTake(taken: unknown, max: number): boolean
	return typeof(taken) ~= "number" or taken < max
end

return table.freeze(HumanNpcRules)
