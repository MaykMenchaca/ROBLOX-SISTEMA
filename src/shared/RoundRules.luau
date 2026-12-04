--!strict
-- Reglas puras de la ronda (solo cálculos, sin tocar el juego).
-- Sin require a propósito: así se podrá probar con Lune (subfase 1.5).

local RoundRules = {}

-- Cuántos zombies empiezan. Siempre deja al menos 1 humano.
function RoundRules.countInitialZombies(participantCount: number, configured: number): number
	return math.clamp(configured, 1, math.max(1, participantCount - 1))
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
