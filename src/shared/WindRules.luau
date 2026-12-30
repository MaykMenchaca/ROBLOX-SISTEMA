--!strict
-- Reglas puras del viento de los ventiladores: qué tan fuerte sopla y cómo te lleva por el aire.
-- Una zona de viento es una caja: si estás en el aire dentro de ella, te sube hasta `height` y te
-- empuja hacia `push`. Pisando algo no te mueve. Números: propuesta hasta el playtest.

local MapEventRules = require(script.Parent.MapEventRules)

export type Zone = {
	cframe: CFrame,
	size: Vector3,
	push: Vector3, -- hacia dónde empuja (studs/s); cero = solo te sube
	height: number, -- altura del mundo a la que te lleva (studs)
}

local WARNING_POWER = 0.35 -- giro de los ventiladores durante el aviso (fracción)
local SPIN_UP = 0.6 -- lo que gana o pierde de fuerza por segundo
local STEER = 16 -- lo que te mueves tú mismo en el aire (studs/s)
local RISE_GAIN = 2.5 -- studs/s de subida por cada stud que te falta
local MAX_RISE = 30 -- studs/s
local MAX_FALL = 14 -- studs/s: con viento, bajas planeando
local RESPONSE = 5 -- qué tan rápido te agarra el viento (por segundo)

local WindRules = {}

-- Fuerza que deben tener los ventiladores en esta etapa (0 = apagados, 1 = al máximo).
function WindRules.targetPower(kind: string, stage: MapEventRules.Stage): number
	if kind ~= "Wind" or stage == "Idle" then
		return 0
	end
	return if stage == "Active" then 1 else WARNING_POWER
end

-- Acerca la fuerza actual a la deseada, sin brincos.
function WindRules.spin(power: number, target: number, deltaTime: number): number
	local limit = SPIN_UP * deltaTime
	return power + math.clamp(target - power, -limit, limit)
end

function WindRules.contains(zone: Zone, position: Vector3): boolean
	local p = zone.cframe:PointToObjectSpace(position)
	local half = zone.size / 2
	return math.abs(p.X) <= half.X and math.abs(p.Y) <= half.Y and math.abs(p.Z) <= half.Z
end

-- Velocidad nueva de quien va en el aire dentro de la zona. `steer` = hacia dónde camina (0 a 1).
function WindRules.velocity(
	zone: Zone,
	position: Vector3,
	current: Vector3,
	steer: Vector3,
	deltaTime: number
): Vector3
	local rise = math.clamp((zone.height - position.Y) * RISE_GAIN, -MAX_FALL, MAX_RISE)
	local target = Vector3.new(zone.push.X + steer.X * STEER, rise, zone.push.Z + steer.Z * STEER)
	return current:Lerp(target, 1 - math.exp(-RESPONSE * deltaTime))
end

return table.freeze(WindRules)
