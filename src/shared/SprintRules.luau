--!strict
-- Reglas puras de la energía del sprint (sin require, sin Instance).
-- Ninguna función modifica la tabla que recibe: siempre devuelve una nueva.
-- El servidor las usa para decidir; el cliente puede usarlas para mostrar la barra.

local SprintRules = {}

-- stamina: energía de 0 a 1. waitLeft: segundos de espera antes de recargar.
-- locked: se vació y hay que soltar el botón antes de volver a correr.
export type SprintState = {
	stamina: number,
	sprinting: boolean,
	waitLeft: number,
	locked: boolean,
}

-- drainTime: segundos de llena a vacía. regenDelay: espera antes de recargar.
-- regenTime: segundos de vacía a llena. minStart: energía mínima para empezar a correr.
export type SprintTuning = {
	drainTime: number,
	regenDelay: number,
	regenTime: number,
	minStart: number,
}

local function copy(state: SprintState): SprintState
	return {
		stamina = state.stamina,
		sprinting = state.sprinting,
		waitLeft = state.waitLeft,
		locked = state.locked,
	}
end

-- Estado inicial: energía llena y sin correr.
function SprintRules.full(): SprintState
	return { stamina = 1, sprinting = false, waitLeft = 0, locked = false }
end

-- Llena la energía sin cambiar si estaba corriendo (power-up Rayo).
function SprintRules.topUp(state: SprintState): SprintState
	return {
		stamina = 1,
		sprinting = state.sprinting,
		waitLeft = 0,
		locked = false,
	}
end

-- Deja sin energía y sin correr; no recarga durante `waitTime` segundos (rugido del zombie).
-- No queda "locked": como la energía está en 0, no se puede volver a correr hasta recargar.
function SprintRules.exhaust(waitTime: number): SprintState
	return { stamina = 0, sprinting = false, waitLeft = math.max(0, waitTime), locked = false }
end

-- El jugador aprieta (on = true) o suelta (on = false) el botón de correr.
function SprintRules.press(state: SprintState, on: boolean, tuning: SprintTuning): SprintState
	local new = copy(state)
	if on then
		local tooTired = state.stamina <= 0 or state.stamina < tuning.minStart
		if state.sprinting or state.locked or tooTired then
			return new
		end
		new.sprinting = true
	else
		new.locked = false
		if state.sprinting then
			new.sprinting = false
			new.waitLeft = tuning.regenDelay
		end
	end
	return new
end

-- Avanza el tiempo `dt` segundos: gasta o recarga la energía.
function SprintRules.step(state: SprintState, dt: number, tuning: SprintTuning): SprintState
	local new = copy(state)
	if typeof(dt) ~= "number" or dt ~= dt or dt <= 0 then
		return new
	end
	if state.sprinting then
		if tuning.drainTime <= 0 then
			new.stamina = 0
		else
			new.stamina = state.stamina - dt / tuning.drainTime
		end
		if new.stamina <= 0 then
			new.stamina = 0
			new.sprinting = false
			new.locked = true
			new.waitLeft = tuning.regenDelay
		end
	elseif state.waitLeft > 0 then
		-- Primero se espera; lo que sobra del dt no recarga.
		new.waitLeft = math.max(0, state.waitLeft - dt)
	elseif tuning.regenTime <= 0 then
		new.stamina = 1
	else
		new.stamina = math.min(1, state.stamina + dt / tuning.regenTime)
	end
	return new
end

-- Solo se corre vivo y en estado Libre o Inmune.
function SprintRules.canSprint(state: string?, alive: boolean): boolean
	return alive and (state == "Libre" or state == "Inmune")
end

-- Redondea la energía a múltiplos de `step` (para no replicar cada cambio mínimo).
function SprintRules.rounded(stamina: number, step: number): number
	if step <= 0 then
		return math.clamp(stamina, 0, 1)
	end
	return math.clamp(math.floor(stamina / step + 0.5) * step, 0, 1)
end

return SprintRules
