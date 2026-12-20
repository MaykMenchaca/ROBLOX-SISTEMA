--!strict
-- Reglas puras de la mira de la pistola de agua (sin Roblox: se prueban en SelfTests).
-- El cliente manda una dirección; el servidor la limpia y decide a quién acierta.

local AimRules = {}

export type Candidate = { id: number, position: Vector3 }
export type AimTuning =
	{ range: number, coneDegrees: number, radius: number, verticalSlack: number }

local EPSILON = 0.01

-- Devuelve la dirección unitaria si el valor es un Vector3 sano, o nil.
function AimRules.sanitizeAim(value: unknown, minY: number, tolerance: number): Vector3?
	if typeof(value) ~= "Vector3" then
		return nil
	end
	local aim = value :: Vector3
	-- NaN e infinito: toda componente debe ser finita.
	for _, component in { aim.X, aim.Y, aim.Z } do
		if component ~= component or component == math.huge or component == -math.huge then
			return nil
		end
	end
	local length = aim.Magnitude
	if length ~= length or math.abs(length - 1) > tolerance then
		return nil
	end
	local unit = aim.Unit
	if unit.Y < minY then
		return nil
	end
	return unit
end

-- ¿Está el jugador en modo mira? Humano con la pistola de agua en la ronda o, sin bando,
-- practicando con ella en el lobby (`trial`).
function AimRules.isAimMode(
	phase: string?,
	rol: string?,
	humanSkill: string?,
	state: string?,
	trial: string?
): boolean
	if rol == nil then
		return trial == "Water" and state ~= "Atrapado"
	end
	return (phase == "HeadStart" or phase == "Round")
		and rol == "Humano"
		and humanSkill == "Water"
		and state ~= "Atrapado"
end

-- Ids de los candidatos acertados, del más cercano al más lejano (empate: id menor).
function AimRules.pickAimTargets(
	origin: Vector3,
	aim: Vector3,
	candidates: { Candidate },
	tuning: AimTuning
): { number }
	local flatAim = Vector3.new(aim.X, 0, aim.Z)
	local flatLength = flatAim.Magnitude
	if flatLength < EPSILON then
		return {}
	end
	local flatUnit = flatAim / flatLength
	local slope = aim.Y / flatLength

	local hits: { { id: number, distance: number } } = {}
	for _, candidate in candidates do
		local offset = candidate.position - origin
		local flatOffset = Vector3.new(offset.X, 0, offset.Z)
		local distance = flatOffset.Magnitude
		if distance > tuning.range then
			continue
		end
		local along = flatUnit:Dot(flatOffset)
		local lateral = math.sqrt(math.max(0, distance * distance - along * along))
		local inFront = distance < EPSILON or along > 0
		if not inFront then
			continue
		end
		local inCone = distance < EPSILON
			or math.deg(math.atan2(lateral, along)) <= tuning.coneDegrees / 2
			or lateral <= tuning.radius
		if not inCone then
			continue
		end
		local expectedY = origin.Y + slope * math.max(0, along)
		if math.abs(candidate.position.Y - expectedY) > tuning.verticalSlack then
			continue
		end
		table.insert(hits, { id = candidate.id, distance = distance })
	end
	table.sort(hits, function(a, b)
		if a.distance ~= b.distance then
			return a.distance < b.distance
		end
		return a.id < b.id
	end)
	local ids: { number } = {}
	for _, hit in hits do
		table.insert(ids, hit.id)
	end
	return ids
end

return AimRules
