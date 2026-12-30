--!strict
-- Reglas puras de los eventos de mapa (apagón, marea, niebla y viento): cuándo tocan y en qué momento van.
-- Todo sale de la hora del servidor, así todos ven lo mismo sin mensajes.

export type Kind = "Blackout" | "Tide" | "Fog" | "Wind"

-- Evento de un mapa (campo `event` de Maps).
export type EventInfo = {
	kind: Kind,
	duration: number, -- cuánto dura (segundos)
	every: number, -- calma antes de cada evento, más o menos (segundos)
}

export type Stage = "Idle" | "Warning" | "Active"

local JITTER = 0.25 -- cuánto cambia `every` al azar (fracción hacia arriba o abajo)

local MapEventRules = {}

-- Espera hasta el siguiente evento. `roll` es un número al azar de 0 a 1.
function MapEventRules.nextDelay(every: number, roll: number): number
	return math.max(1, every * (1 - JITTER + 2 * JITTER * math.clamp(roll, 0, 1)))
end

-- ¿Cabe completo (aviso + evento + margen) antes de que acabe la ronda?
function MapEventRules.fits(
	timeLeft: number,
	warning: number,
	duration: number,
	margin: number
): boolean
	return timeLeft >= warning + duration + margin
end

-- En qué va un evento que empieza en `startsAt` y termina en `endsAt`.
function MapEventRules.stage(now: number, startsAt: number, endsAt: number): Stage
	if now >= endsAt then
		return "Idle"
	end
	return if now < startsAt then "Warning" else "Active"
end

-- Parpadeo del aviso. Lento a propósito (menos de 3 destellos por segundo): los destellos
-- rápidos pueden hacer daño a personas fotosensibles.
function MapEventRules.flickerOn(now: number): boolean
	return math.floor(now * 2.5) % 2 == 0
end

return table.freeze(MapEventRules)
