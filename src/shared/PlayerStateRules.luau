--!strict
-- Reglas puras del estado del jugador (solo cálculos, sin tocar el juego).
-- Sin require a propósito: así se podrá probar con Lune (subfase 1.5).

local PlayerStateRules = {}

export type PlayerState = "Libre" | "Agarrando" | "Atrapado" | "Aturdido" | "Inmune"

-- Misma forma que MovementRules.Modifier (se repite porque los módulos puros no hacen require).
export type StateMovement = {
	walkMultiplier: number?,
	jumpMultiplier: number?,
	walkOverride: number?,
	jumpOverride: number?,
}

local allStates: { PlayerState } = { "Libre", "Agarrando", "Atrapado", "Aturdido", "Inmune" }
PlayerStateRules.ALL_STATES = table.freeze(allStates)

-- Transiciones permitidas: ALLOWED[desde][hacia] = true.
local ALLOWED: { [PlayerState]: { [PlayerState]: true } } = {
	Libre = { Agarrando = true, Atrapado = true, Aturdido = true },
	Agarrando = { Libre = true, Aturdido = true },
	Atrapado = { Libre = true, Inmune = true },
	Aturdido = { Libre = true },
	Inmune = { Libre = true },
}

function PlayerStateRules.canTransition(from: PlayerState, to: PlayerState): boolean
	local targets = ALLOWED[from]
	return targets ~= nil and targets[to] == true
end

-- Cómo se mueve el jugador en cada estado (nil = sin cambios). Agarrando/Atrapado quedan
-- congelados; Aturdido se mueve más lento y no salta (D-14).
function PlayerStateRules.movementFor(state: PlayerState, stunMultiplier: number): StateMovement?
	if state == "Agarrando" or state == "Atrapado" then
		return { walkOverride = 0, jumpOverride = 0 }
	elseif state == "Aturdido" then
		return { walkMultiplier = stunMultiplier, jumpOverride = 0 }
	end
	return nil
end

return PlayerStateRules
