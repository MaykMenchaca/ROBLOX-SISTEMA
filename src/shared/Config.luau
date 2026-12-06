--!strict
-- Valores del juego que se pueden ajustar (tiempos, distancias, velocidades).
-- Ojo: este archivo también lo ve el cliente. No pongas nada secreto aquí, y el
-- servidor nunca confía en un valor de Config que le mande el cliente.

return table.freeze({
	GAME_NAME = "El Zombie", -- nombre provisional (decisión P1 pendiente)

	MIN_PLAYERS = 2, -- jugadores mínimos para empezar una ronda (jugadores)
	INTERMISSION_TIME = 15, -- espera antes de la ronda (segundos)
	HEAD_START_TIME = 10, -- ventaja de los humanos antes de soltar al zombie (segundos)
	-- Zombies al inicio según cuántos juegan (D-09, provisional): desde `minPlayers` jugadores salen `zombies`.
	INITIAL_ZOMBIE_STEPS = table.freeze({
		table.freeze({ minPlayers = 1, zombies = 1 }),
		table.freeze({ minPlayers = 15, zombies = 2 }),
		table.freeze({ minPlayers = 21, zombies = 3 }),
	}),
	ROUND_TIME = 120, -- duración de la ronda (segundos)
	RESULTS_TIME = 5, -- tiempo mostrando el resultado (segundos)
	INFECT_CHECK_INTERVAL = 0.1, -- cada cuánto se revisa el contacto zombie-humano (segundos)
	INFECT_DISTANCE = 5, -- distancia máxima para infectar (studs)
	MAP_FALLBACK_RADIUS = 60, -- radio de los puntos de respaldo si no hay mapa (studs)
	MAP_FALLBACK_MIN_RADIUS = 25, -- radio mínimo del anillo: no caer sobre el lobby (studs)
	SPAWN_HEIGHT_OFFSET = 3, -- altura extra al aparecer para no quedar enterrado (studs)
	ZOMBIE_HIGHLIGHT_COLOR = Color3.fromRGB(60, 220, 90), -- color del resplandor del zombie (RGB)
})
