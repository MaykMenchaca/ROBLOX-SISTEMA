--!strict
-- Reglas puras de las habilidades (4.8): solo cuentas y decisiones, sin tocar el juego.
-- No usa require a propósito, para poder probarlas con SelfTests.

export type SkillId = "Water" | "Pusher" | "Leap" | "Roar"
export type Side = "Humano" | "Zombie"
export type SkillInfo = { side: Side, label: string, cooldown: number }
export type SkillResult = "Ok" | "NotRound" | "NoRol" | "BadState" | "Cooldown" | "Dead"
export type Candidate = { id: number, position: Vector3 }

-- Por debajo de esta distancia (studs) dos puntos se consideran el mismo.
local TINY = 0.01

local SkillRules = {}

-- Quita la altura (Y): las habilidades solo miran el plano del suelo.
local function flatten(vector: Vector3): Vector3
	return Vector3.new(vector.X, 0, vector.Z)
end

-- ¿Lo que mandó el cliente es el nombre de una habilidad del catálogo?
function SkillRules.isSkillId(
	value: unknown,
	catalog: { [string]: SkillInfo },
	maxLength: number
): boolean
	if typeof(value) ~= "string" then
		return false
	end
	-- rawget: un texto como "__index" no debe encontrar nada raro.
	return #value <= maxLength and rawget(catalog, value) ~= nil
end

-- ¿La fase, el bando y el estado permiten usar una habilidad? (la recarga se revisa aparte)
function SkillRules.canUse(phase: string?, rol: string?, state: string?): SkillResult
	if phase ~= "Round" then
		return "NotRound"
	end
	if rol == "Humano" then
		return if state == "Libre" or state == "Inmune" then "Ok" else "BadState"
	end
	if rol == "Zombie" then
		return if state == "Libre" then "Ok" else "BadState"
	end
	return "NoRol"
end

-- ¿Puede practicar en el lobby? Solo sin bando, Libre y con una habilidad prestada.
function SkillRules.canTry(rol: string?, state: string?, trial: string?): boolean
	return rol == nil and state == "Libre" and trial ~= nil
end

-- La habilidad que se usa ahora: la equipada del bando o, sin bando, la prestada.
function SkillRules.currentSkill(
	rol: string?,
	equippedHuman: string?,
	equippedZombie: string?,
	trial: string?
): string?
	if rol == "Humano" then
		return equippedHuman
	elseif rol == "Zombie" then
		return equippedZombie
	end
	return if rol == nil then trial else nil
end

-- ¿Ya terminó la recarga? Sin hora guardada significa que está lista.
function SkillRules.isReady(readyAt: number?, now: number): boolean
	return readyAt == nil or now >= readyAt
end

-- La habilidad que sigue en la lista (da la vuelta). Si la actual no está, la primera.
function SkillRules.nextSkill(order: { string }, current: string?): string
	local index = if current then table.find(order, current) else nil
	if not index then
		return order[1]
	end
	return order[index % #order + 1]
end

-- Dirección horizontal de largo 1 desde `from` hasta `to`, con dos respaldos.
function SkillRules.flatDirection(from: Vector3, to: Vector3, fallback: Vector3): Vector3
	local direction = flatten(to - from)
	if direction.Magnitude >= TINY then
		return direction.Unit
	end
	local backup = flatten(fallback)
	if backup.Magnitude >= TINY then
		return backup.Unit
	end
	return Vector3.new(0, 0, -1)
end

-- ¿El objetivo está al alcance y dentro del cono de `coneDegrees` grados frente a `look`?
function SkillRules.inCone(
	origin: Vector3,
	look: Vector3,
	target: Vector3,
	range: number,
	coneDegrees: number
): boolean
	local offset = flatten(target - origin)
	local distance = offset.Magnitude
	if distance > range then
		return false
	end
	if distance < TINY or coneDegrees >= 360 then
		return true
	end
	local flatLook = SkillRules.flatDirection(Vector3.zero, look, Vector3.zero)
	-- clamp: los decimales pueden dar 1.0000001 y acos fallaría.
	local angle = math.deg(math.acos(math.clamp(flatLook:Dot(offset.Unit), -1, 1)))
	return angle <= coneDegrees / 2
end

-- Ids de los candidatos dentro del cono, del más cercano al más lejano (empate: id menor).
function SkillRules.pickInCone(
	origin: Vector3,
	look: Vector3,
	candidates: { Candidate },
	range: number,
	coneDegrees: number
): { number }
	local found: { { id: number, distance: number } } = {}
	for _, candidate in candidates do
		if SkillRules.inCone(origin, look, candidate.position, range, coneDegrees) then
			local distance = flatten(candidate.position - origin).Magnitude
			table.insert(found, { id = candidate.id, distance = distance })
		end
	end
	table.sort(found, function(a, b)
		if a.distance ~= b.distance then
			return a.distance < b.distance
		end
		return a.id < b.id
	end)
	local ids: { number } = {}
	for _, entry in found do
		table.insert(ids, entry.id)
	end
	return ids
end

-- Velocidad para recorrer `distance` studs en `duration` segundos (velocidad = distancia / tiempo).
function SkillRules.pushVelocity(distance: number, duration: number, direction: Vector3): Vector3
	if duration <= 0 then
		return Vector3.zero
	end
	return direction * (distance / duration)
end

return SkillRules
