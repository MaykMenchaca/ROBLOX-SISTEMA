--!strict
-- Reglas puras de los transportes: quién los puede usar y las cuentas de la tirolesa.

local CORRECTION = 7 -- qué tan rápido te pega a la línea (por segundo)
local MAX_CORRECTION = 30 -- tope de esa velocidad (studs/s)
local ARRIVE = 1.5 -- a esta distancia del final ya llegaste (studs)

local TransportRules = {}

-- Quien agarra, está atrapado o está aturdido no usa metro, tirolesa, lanzadores ni palancas.
function TransportRules.canUse(state: unknown): boolean
	return state == "Libre" or state == "Inmune"
end

-- Avance sobre la línea (studs desde `from`) y a qué distancia de ella está `position`.
function TransportRules.along(from: Vector3, to: Vector3, position: Vector3): (number, number)
	local line = to - from
	if line.Magnitude < 0.01 then
		return 0, (position - from).Magnitude
	end
	local direction = line.Unit
	local progress = (position - from):Dot(direction)
	local nearest = from + direction * math.clamp(progress, 0, line.Magnitude)
	return progress, (position - nearest).Magnitude
end

-- Velocidad para deslizarse: hacia el final, corrigiendo lo que te separes de la línea.
function TransportRules.slideVelocity(
	from: Vector3,
	to: Vector3,
	position: Vector3,
	speed: number
): Vector3
	local line = to - from
	if line.Magnitude < 0.01 then
		return Vector3.zero
	end
	local direction = line.Unit
	local progress = (position - from):Dot(direction)
	local correction = (from + direction * progress - position) * CORRECTION
	if correction.Magnitude > MAX_CORRECTION then
		correction = correction.Unit * MAX_CORRECTION
	end
	return direction * speed + correction
end

function TransportRules.arrived(from: Vector3, to: Vector3, position: Vector3): boolean
	local progress = TransportRules.along(from, to, position)
	return progress >= (to - from).Magnitude - ARRIVE
end

return table.freeze(TransportRules)
