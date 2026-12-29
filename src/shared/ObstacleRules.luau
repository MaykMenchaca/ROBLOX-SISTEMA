--!strict
-- Cuentas de los obstáculos que se mueven (sin tocar el juego, se prueban con SelfTests).
-- La posición sale solo de la hora del servidor: así todos los clientes ven lo mismo sin que
-- el servidor mande ni un mensaje.

export type BlinkState = "On" | "Warning" | "Off"

-- Flipper: segundos que tarda en subir, en quedarse arriba y en volver a su lugar.
local SWING_UP = 0.14
local SWING_HOLD = 0.2
local SWING_DOWN = 0.45

local ObstacleRules = {}

-- Ángulo (radianes) de una barra que gira a `speed` rad/s.
function ObstacleRules.spinAngle(now: number, speed: number, phase: number): number
	return (now * speed + phase) % (2 * math.pi)
end

-- Avance de una pieza que va y viene: de -1 a 1 en `period` segundos.
function ObstacleRules.slide(now: number, period: number, phase: number): number
	return math.sin((now / math.max(period, 0.1) + phase) * 2 * math.pi)
end

-- Piso que se apaga: encendido `onFraction` del ciclo; los últimos `warning` segundos avisa.
function ObstacleRules.blink(
	now: number,
	period: number,
	phase: number,
	onFraction: number,
	warning: number
): BlinkState
	local safePeriod = math.max(period, 0.1)
	local elapsed = ((now / safePeriod + phase) % 1) * safePeriod
	local onTime = safePeriod * onFraction
	if elapsed >= onTime then
		return "Off"
	elseif elapsed >= onTime - warning then
		return "Warning"
	end
	return "On"
end

-- Flipper: cuánto está levantado (0 = descansa, 1 = arriba) y si va subiendo (solo ahí golpea).
-- El golpe va al final del ciclo: casi todo el tiempo descansa.
function ObstacleRules.swing(now: number, period: number, phase: number): (number, boolean)
	local move = SWING_UP + SWING_HOLD + SWING_DOWN
	local safePeriod = math.max(period, move)
	local elapsed = ((now / safePeriod + phase) % 1) * safePeriod - (safePeriod - move)
	if elapsed < 0 then
		return 0, false
	elseif elapsed < SWING_UP then
		return elapsed / SWING_UP, true
	elseif elapsed < SWING_UP + SWING_HOLD then
		return 1, false
	end
	return 1 - (elapsed - SWING_UP - SWING_HOLD) / SWING_DOWN, false
end

-- Bola que rueda: giro (radianes) después de avanzar `travel` studs.
function ObstacleRules.rollAngle(travel: number, radius: number): number
	return travel / math.max(radius, 0.1)
end

-- ¿Ya entró al juego una pieza que sale hasta el cruce `from`? Fuera de Estampida
-- (cruce 0) se ven las del primero.
function ObstacleRules.hasEntered(from: number, crossNumber: number): boolean
	return math.max(crossNumber, 1) >= from
end

-- ¿La caja (`cframe`, `size`) toca al personaje? Se le trata como un cilindro: centro
-- `position`, `radius` de ancho, `below` hacia los pies y `above` hacia la cabeza.
function ObstacleRules.touches(
	cframe: CFrame,
	size: Vector3,
	position: Vector3,
	radius: number,
	below: number,
	above: number
): boolean
	local half = size / 2
	if
		position.Y - below > cframe.Position.Y + half.Y
		or position.Y + above < cframe.Position.Y - half.Y
	then
		return false
	end
	local p = cframe:PointToObjectSpace(position)
	local dx = math.max(math.abs(p.X) - half.X, 0)
	local dz = math.max(math.abs(p.Z) - half.Z, 0)
	return dx * dx + dz * dz <= radius * radius
end

-- Velocidad para volar de `from` a `to` en `flight` segundos con esa gravedad.
function ObstacleRules.launchVelocity(
	from: Vector3,
	to: Vector3,
	flight: number,
	gravity: number
): Vector3
	local delta = to - from
	return Vector3.new(delta.X / flight, delta.Y / flight + gravity * flight / 2, delta.Z / flight)
end

return ObstacleRules
