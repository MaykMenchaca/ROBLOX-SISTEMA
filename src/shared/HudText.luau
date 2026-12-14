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
	mode: string, -- "Infection", "Stampede" o "" si aún no se sabe
	crossNumber: number,
	maxCrosses: number,
	crossTarget: string, -- "ZonaA", "ZonaB" o "" en el descanso
}

local HudText = {}

-- Convierte segundos en "m:ss". Los negativos cuentan como 0.
function HudText.formatTime(seconds: number): string
	local total = math.max(0, math.floor(seconds))
	return string.format("%d:%02d", total // 60, total % 60)
end

-- Monedas con punto cada tres cifras ("1.234"). Un valor raro (NaN, infinito o negativo) es "0".
function HudText.formatCoins(amount: number): string
	if amount ~= amount or amount == math.huge or amount < 0 then
		return "0"
	end
	local digits = string.format("%.0f", math.floor(amount))
	-- Se corta de tres en tres empezando por la derecha.
	local text = string.sub(digits, -3)
	local rest = string.sub(digits, 1, -4)
	while rest ~= "" do
		text = `{string.sub(rest, -3)}.{text}`
		rest = string.sub(rest, 1, -4)
	end
	return text
end

-- Texto de una ganancia: "+15".
function HudText.coinGain(delta: number): string
	return "+" .. HudText.formatCoins(delta)
end

-- Nombre (por color) de la zona destino; "" si no hay destino.
function HudText.zoneLabel(target: string): string
	if target == "ZonaA" then
		return "AZUL"
	elseif target == "ZonaB" then
		return "NARANJA"
	end
	return ""
end

-- Tarjeta de arriba (pantalla v2): título corto, texto grande (casi siempre el tiempo)
-- y si se ven los conteos de humanos y zombies.
function HudText.card(state: HudState): (string, string, boolean)
	local phase = state.phase
	local time = HudText.formatTime(state.timeLeft)
	if phase == "Lobby" then
		return "ESPERANDO JUGADORES", `{state.playerCount}/{state.minPlayers}`, false
	elseif phase == "Intermission" then
		if state.mode == "Stampede" then
			return "MODO ESTAMPIDA", time, false
		elseif state.mode == "Infection" then
			return "MODO INFECCIÓN", time, false
		end
		return "SIGUIENTE RONDA", time, false
	elseif phase == "HeadStart" then
		if state.mode == "Stampede" then
			return "EL SILBATO SUENA EN", time, true
		end
		return "LOS ZOMBIES SALEN EN", time, true
	elseif phase == "Round" then
		if state.mode == "Stampede" then
			local zone = HudText.zoneLabel(state.crossTarget)
			if zone == "" then
				return "DESCANSO", time, true
			end
			return `CRUCE {state.crossNumber}/{state.maxCrosses} · ZONA {zone}`, time, true
		end
		return "¡SOBREVIVE!", time, true
	elseif phase == "Results" then
		if state.winner == "Zombies" then
			return "FIN DE LA RONDA", "¡Ganan los zombies!", false
		elseif state.winner == "Humanos" then
			if state.mode == "Stampede" and state.humansLeft == 1 and state.lastSurvivor ~= "" then
				return "FIN DE LA RONDA", `¡Gana {state.lastSurvivor}!`, false
			end
			return "FIN DE LA RONDA", "¡Ganan los humanos!", false
		end
		return "FIN DE LA RONDA", "", false
	end
	return "", "", false
end

-- Devuelve el texto que se muestra arriba de la pantalla según la fase.
function HudText.build(state: HudState): string
	local phase = state.phase
	if phase == "Lobby" then
		return `Esperando jugadores ({state.playerCount}/{state.minPlayers})`
	elseif phase == "Intermission" then
		if state.mode == "Stampede" then
			return `Modo Estampida · Empieza en {state.timeLeft}`
		elseif state.mode == "Infection" then
			return `Modo Infección · Empieza en {state.timeLeft}`
		end
		return `Empieza en {state.timeLeft}`
	elseif phase == "HeadStart" then
		if state.mode == "Stampede" then
			return `Estampida: el silbato suena en {state.timeLeft}`
		end
		return `¡Corre! Los zombies salen en {state.timeLeft}`
	elseif phase == "Round" then
		if state.mode == "Stampede" then
			local zone = HudText.zoneLabel(state.crossTarget)
			if zone == "" then
				return `Descanso {state.timeLeft} · Humanos {state.humansLeft}`
			end
			return `Cruce {state.crossNumber}/{state.maxCrosses} · ¡A la zona {zone}! {HudText.formatTime(
				state.timeLeft
			)} · Humanos {state.humansLeft}`
		end
		return `Tiempo {HudText.formatTime(state.timeLeft)} · Humanos {state.humansLeft}`
	elseif phase == "Results" then
		if state.winner == "Zombies" then
			if state.lastSurvivor == "" then
				return "¡Ganan los zombies!"
			end
			return `¡Ganan los zombies! Último sobreviviente: {state.lastSurvivor}`
		elseif state.winner == "Humanos" then
			if state.mode == "Stampede" and state.humansLeft == 1 and state.lastSurvivor ~= "" then
				return `¡{state.lastSurvivor} gana: último en pie!`
			end
			return `¡Ganan los humanos! Sobrevivientes: {state.humansLeft}`
		end
	end
	return ""
end

return HudText
