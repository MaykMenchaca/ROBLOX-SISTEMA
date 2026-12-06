--!strict
-- Reglas puras del agarre y el forcejeo (solo cálculos, sin tocar el juego).
-- Sin require a propósito: así se podrá probar con Lune (subfase 1.5).

local GrabRules = {}

-- Margen para comparar números con decimales (0.2 no se guarda exacto en la computadora).
local EPSILON = 1e-6

-- Por qué terminó un agarre.
export type GrabEndReason =
	"Converted"
	| "ZombieGone"
	| "VictimGone"
	| "VictimDied"
	| "RoundEnd"
	| "Rescued"
	| "Aborted" -- el agarre no se pudo abrir (falló algo al inmovilizar)

-- Un jugador candidato: su id (UserId) y dónde está.
export type Candidate = { id: number, position: Vector3 }

-- Un agarre posible: qué zombie agarra a qué humano.
export type Pair = { zombieId: number, humanId: number }

type Option = { zombieId: number, humanId: number, distance: number }

-- Empareja zombies con humanos cercanos: primero los más cercanos, y cada zombie y
-- cada humano aparece como mucho en un par. No modifica las listas que recibe.
function GrabRules.pairUp(
	zombies: { Candidate },
	humans: { Candidate },
	maxDistance: number
): { Pair }
	-- 1. Todas las combinaciones dentro del rango (el borde cuenta).
	local options: { Option } = {}
	for _, zombie in zombies do
		for _, human in humans do
			local distance = (zombie.position - human.position).Magnitude
			if distance <= maxDistance then
				table.insert(
					options,
					{ zombieId = zombie.id, humanId = human.id, distance = distance }
				)
			end
		end
	end

	-- 2. Más cercano primero; en empate, menor zombieId y luego menor humanId.
	table.sort(options, function(a: Option, b: Option): boolean
		if a.distance ~= b.distance then
			return a.distance < b.distance
		elseif a.zombieId ~= b.zombieId then
			return a.zombieId < b.zombieId
		end
		return a.humanId < b.humanId
	end)

	-- 3. Tomar en orden, saltando zombies o humanos ya usados.
	local usedZombies: { [number]: true } = {}
	local usedHumans: { [number]: true } = {}
	local result: { Pair } = {}
	for _, option in options do
		if not usedZombies[option.zombieId] and not usedHumans[option.humanId] then
			usedZombies[option.zombieId] = true
			usedHumans[option.humanId] = true
			table.insert(result, { zombieId = option.zombieId, humanId = option.humanId })
		end
	end
	return result
end

-- Avance de la barra de conversión, de 0 (recién agarrado) a 1 (convertido).
function GrabRules.progress(endsAt: number, now: number, conversionTime: number): number
	if conversionTime <= 0 then
		return 1
	end
	return math.clamp(1 - (endsAt - now) / conversionTime, 0, 1)
end

-- Un toque de forcejeo atrasa el final del agarre. Tope: la barra no baja de 0.
function GrabRules.applyStruggle(
	endsAt: number,
	now: number,
	reduction: number,
	conversionTime: number
): number
	return math.min(endsAt + reduction, now + conversionTime)
end

-- ¿Cuenta este toque? Solo si pasó el intervalo mínimo desde el último aceptado.
function GrabRules.acceptStruggle(lastAt: number?, now: number, minInterval: number): boolean
	return lastAt == nil or now - lastAt >= minInterval - EPSILON
end

return GrabRules
