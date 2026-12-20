--!strict
-- Reglas puras de correr con la palanca (sin require, sin Instance).
-- La palanca se empuja hacia arriba: un poco = caminar, más = correr y, hasta el candado,
-- se queda corriendo aunque se suelte el dedo.

local StickRules = {}

export type Zone = "Walk" | "Run" | "Lock"
-- run y lock: cuánto hay que subir el dedo (píxeles).
export type StickTuning = { run: number, lock: number }

local RUN_ANGLE = 50 -- qué tan de lado se puede ir y empezar a correr (grados desde arriba)
local KEEP_ANGLE = 70 -- ya corriendo se permite girar más, para no cortar en las curvas
local LOCK_ANGLE = 40 -- el candado está justo arriba
local KEEP = 0.75 -- ya dentro de una zona, se sale al bajar de esta fracción (evita parpadeos)

-- En qué zona está el dedo. `offset` va desde donde empezó el toque (Y positiva = abajo).
function StickRules.zone(offset: Vector2, current: Zone, tuning: StickTuning): Zone
	local up = -offset.Y
	if not (up > 0) then
		return "Walk" -- abajo, quieto o un valor roto
	end
	local angle = math.deg(math.atan2(math.abs(offset.X), up))
	local lockAt = if current == "Lock" then tuning.lock * KEEP else tuning.lock
	if up >= lockAt and angle <= LOCK_ANGLE then
		return "Lock"
	end
	local running = current ~= "Walk"
	local runAt = if running then tuning.run * KEEP else tuning.run
	if up >= runAt and angle <= (if running then KEEP_ANGLE else RUN_ANGLE) then
		return "Run"
	end
	return "Walk"
end

-- Distancias para este toque. Si empezó muy arriba en la pantalla, el candado se acerca
-- para que el dedo lo alcance, pero siempre queda más lejos que correr.
function StickRules.tuningFor(
	run: number,
	lock: number,
	scale: number,
	roomAbove: number
): StickTuning
	local runAt = run * scale
	return {
		run = runAt,
		lock = math.max(math.min(lock * scale, roomAbove), runAt * 1.4),
	}
end

return StickRules
