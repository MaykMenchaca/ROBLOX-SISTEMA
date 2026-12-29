--!strict
-- Reglas puras de las linternas y los ojos que brillan (mapas con `flashlight` en Maps):
-- qué lleva cada quien y cuáles linternas alumbran de verdad.

export type Kind = "Light" | "Eyes" | "None"

-- Una linterna de otro jugador: de quién es (UserId) y a qué distancia de la cámara (studs).
export type Candidate = { id: number, distance: number }

local FlashlightRules = {}

local function closer(a: Candidate, b: Candidate): boolean
	return a.distance < b.distance
end

-- Humano = linterna (apagada si lo tienen atrapado); zombie = ojos.
function FlashlightRules.kindFor(
	rol: unknown,
	state: unknown,
	inMap: boolean,
	hasFlashlightMap: boolean
): Kind
	if not inMap or not hasFlashlightMap then
		return "None"
	elseif rol == "Zombie" then
		return "Eyes"
	elseif rol == "Humano" and state ~= "Atrapado" then
		return "Light"
	end
	return "None"
end

-- Deja en `list` solo las `max` más cercanas, en orden. Cambia la lista que recibe (y la
-- devuelve) para no crear tablas nuevas en cada revisión.
function FlashlightRules.nearest(list: { Candidate }, max: number): { Candidate }
	table.sort(list, closer)
	for index = #list, max + 1, -1 do
		list[index] = nil
	end
	return list
end

return table.freeze(FlashlightRules)
