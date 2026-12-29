--!strict
-- Reglas puras para apuntar el bate y la pistola de agua (sin Roblox: se prueban en SelfTests).
-- El cliente manda hacia dónde pega el bate; el servidor limpia esa dirección y decide a quién le da.

local AimRules = {}

export type Candidate = { id: number, position: Vector3 }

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

-- ¿Va con la pistola de agua lista (en pose de apuntar)? Humano con la pistola de agua en la ronda o, sin bando,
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

-- Quita la altura y deja largo 1; nil si casi no hay dirección horizontal.
function AimRules.flatten(vector: Vector3): Vector3?
	local flat = Vector3.new(vector.X, 0, vector.Z)
	return if flat.Magnitude >= EPSILON then flat.Unit else nil
end

-- Pasa un arrastre en la pantalla (Y crece hacia abajo) a una dirección en el piso: arrastrar
-- hacia arriba es "hacia donde mira la cámara". nil si no hay dirección útil.
function AimRules.dragDirection(drag: Vector2, cameraLook: Vector3): Vector3?
	local forward = AimRules.flatten(cameraLook)
	if not forward then
		return nil
	end
	local right = forward:Cross(Vector3.yAxis)
	return AimRules.flatten(right * drag.X - forward * drag.Y)
end

-- Ids de los candidatos dentro de `range`, del más cercano al más lejano (empate: id menor).
function AimRules.byDistance(origin: Vector3, candidates: { Candidate }, range: number): { number }
	local found: { { id: number, distance: number } } = {}
	for _, candidate in candidates do
		local distance = (candidate.position - origin).Magnitude
		if distance <= range then
			table.insert(found, { id = candidate.id, distance = distance })
		end
	end
	table.sort(found, function(a, b)
		if a.distance ~= b.distance then
			return a.distance < b.distance
		end
		return a.id < b.id
	end)
	local ids: { number } = {}
	for _, entry in found do
		table.insert(ids, entry.id)
	end
	return ids
end

return AimRules
