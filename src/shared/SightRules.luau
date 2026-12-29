--!strict
-- Reglas puras de lo que se ve a oscuras y al empezar: cuándo hay linternas y cuándo el zombie
-- ve la silueta de los humanos. Sin require, para poder probarlas con SelfTests.

local SightRules = {}

-- ¿Está oscuro por un evento del mapa? (apagón o niebla, ya empezado; en el aviso todavía no)
function SightRules.isDark(kind: string, stage: string): boolean
	return stage == "Active" and (kind == "Blackout" or kind == "Fog")
end

-- ¿Hay linternas ahora? Siempre en los mapas de noche y en los demás solo a oscuras.
function SightRules.hasLamps(isNightMap: boolean, isDark: boolean): boolean
	return isNightMap or isDark
end

-- Destello de siluetas: se ven `duration` segundos cada `every`, contando desde `startsAt`.
-- Con la hora del servidor, todos los zombies las ven al mismo tiempo.
function SightRules.pulseOn(now: number, startsAt: number, every: number, duration: number): boolean
	local elapsed = now - startsAt
	return elapsed >= 0 and every > 0 and elapsed % every < duration
end

-- ¿Este jugador ve ahora las siluetas? Solo el zombie: al empezar la ronda o en un destello.
function SightRules.seesHumans(rol: unknown, isRevealing: boolean, isPulse: boolean): boolean
	return rol == "Zombie" and (isRevealing or isPulse)
end

return table.freeze(SightRules)
