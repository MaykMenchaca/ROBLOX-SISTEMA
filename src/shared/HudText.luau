--!strict
-- Textos del HUD. Módulo puro (sin require): solo convierte el estado de la ronda en texto.

export type HudState = {
	phase: string,
	timeLeft: number,
	playerCount: number,
	minPlayers: number,
	humansLeft: number,
	winner: string,
	lastSurvivor: string,
}

local HudText = {}

-- Convierte segundos en "m:ss". Los negativos cuentan como 0.
function HudText.formatTime(seconds: number): string
	local total = math.max(0, math.floor(seconds))
	return string.format("%d:%02d", total // 60, total % 60)
end

-- Devuelve el texto que se muestra arriba de la pantalla según la fase.
function HudText.build(state: HudState): string
	local phase = state.phase
	if phase == "Lobby" then
		return `Esperando jugadores ({state.playerCount}/{state.minPlayers})`
	elseif phase == "Intermission" then
		return `Empieza en {state.timeLeft}`
	elseif phase == "HeadStart" then
		return `¡Corre! Los zombies salen en {state.timeLeft}`
	elseif phase == "Round" then
		return `Tiempo {HudText.formatTime(state.timeLeft)} · Humanos {state.humansLeft}`
	elseif phase == "Results" then
		if state.winner == "Zombies" then
			if state.lastSurvivor == "" then
				return "¡Ganan los zombies!"
			end
			return `¡Ganan los zombies! Último sobreviviente: {state.lastSurvivor}`
		elseif state.winner == "Humanos" then
			return `¡Ganan los humanos! Sobrevivientes: {state.humansLeft}`
		end
	end
	return ""
end

return HudText
