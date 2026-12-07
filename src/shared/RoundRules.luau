--!strict
-- Reglas puras de la ronda (solo cálculos, sin tocar el juego).
-- Sin require a propósito: así se podrá probar con Lune (subfase 1.5).

local RoundRules = {}

-- Un escalón de la tabla de zombies iniciales: desde `minPlayers` jugadores salen `zombies`.
export type ZombieStep = { minPlayers: number, zombies: number }

-- Cuántos zombies empiezan según cuántos participan (tabla de Config, D-09).
-- Usa el escalón con el `minPlayers` más alto que se alcanza (el orden de la tabla no importa).
-- Siempre sale al menos 1 zombie y queda al menos 1 humano.
function RoundRules.countInitialZombies(participantCount: number, steps: { ZombieStep }): number
	local reached = -math.huge
	local zombies = 1
	for _, step in steps do
		if participantCount >= step.minPlayers and step.minPlayers > reached then
			reached = step.minPlayers
			zombies = step.zombies
		end
	end
	return math.clamp(zombies, 1, math.max(1, participantCount - 1))
end

-- Elige `count` participantes al azar sin modificar la lista original.
-- nextInt(min, max) devuelve un entero al azar entre min y max (incluidos).
function RoundRules.pickZombies<T>(
	participants: { T },
	count: number,
	nextInt: (min: number, max: number) -> number
): { T }
	local copy = table.clone(participants)
	local total = #copy
	local amount = math.min(count, total)
	-- Fisher-Yates parcial: solo mezclamos las primeras `amount` posiciones.
	for i = 1, amount do
		local j = nextInt(i, total)
		copy[i], copy[j] = copy[j], copy[i]
	end
	local picked: { T } = {}
	for i = 1, amount do
		picked[i] = copy[i]
	end
	return picked
end

-- Solo pruebas en Studio: asegura que `forced` esté entre los zombies sin cambiar cuántos son.
-- Si no está, ocupa el lugar del primero (con la lista vacía, se añade). No modifica la lista original.
function RoundRules.forceZombie<T>(zombies: { T }, forced: T?): { T }
	local result = table.clone(zombies)
	if forced == nil or table.find(result, forced) then
		return result
	end
	result[1] = forced
	return result
end

-- Devuelve el índice del candidato más lejano a todos los puntos de `avoid`
-- (el que tiene la mayor distancia mínima). nil si no hay candidatos o puntos
-- que evitar: entonces quien llama elige al azar. Empate: gana el primero.
function RoundRules.pickFarthest(candidates: { Vector3 }, avoid: { Vector3 }): number?
	if #candidates == 0 or #avoid == 0 then
		return nil
	end
	local bestIndex = 1
	local bestDistance = -1.0
	for i, candidate in candidates do
		-- Distancia al punto a evitar más cercano.
		local nearest = math.huge
		for _, point in avoid do
			nearest = math.min(nearest, (candidate - point).Magnitude)
		end
		if nearest > bestDistance then
			bestDistance = nearest
			bestIndex = i
		end
	end
	return bestIndex
end

-- Quién gana ahora mismo, o nil si la ronda sigue.
function RoundRules.getWinner(
	humans: number,
	zombies: number,
	timeLeft: number
): ("Humanos" | "Zombies")?
	if humans <= 0 then
		return "Zombies"
	end
	if zombies <= 0 then
		return "Humanos"
	end
	if timeLeft <= 0 then
		return "Humanos"
	end
	return nil
end

return RoundRules
