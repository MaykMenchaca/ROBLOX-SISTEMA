--!strict
-- Reglas puras de los power-ups (más emoción): solo cuentas y decisiones, sin tocar el juego.
-- No usa require a propósito, para poder probarlas con SelfTests.

export type BuffId = "Energy" | "Shield" | "Recharge" | "Scent"
export type Takers = "All" | "Humano" | "Zombie"
export type BuffDef = { takers: Takers }
export type PickupInfo = {
	alive: boolean,
	state: string?,
	rol: string?,
	distance: number,
	maxDistance: number,
}

local BuffRules = {}

-- ¿Es el nombre de un power-up del catálogo?
function BuffRules.isBuffId(value: unknown, defs: { [string]: BuffDef }): boolean
	if typeof(value) ~= "string" then
		return false
	end
	return defs[value] ~= nil
end

-- ¿Este bando puede tomar este power-up? Sin definición, nadie.
function BuffRules.canTake(def: BuffDef?, rol: string?): boolean
	if def == nil then
		return false
	end
	if def.takers == "All" then
		return rol == "Humano" or rol == "Zombie"
	end
	return rol == def.takers
end

-- ¿Puede tomar el power-up? Vivo, libre, a la distancia justa y del bando correcto.
function BuffRules.canPickUp(info: PickupInfo, def: BuffDef?): boolean
	if not info.alive or info.state ~= "Libre" then
		return false
	end
	if info.distance ~= info.distance or info.distance > info.maxDistance then
		return false
	end
	return BuffRules.canTake(def, info.rol)
end

-- ¿Puede probar un power-up del lobby? Solo quien no está jugando (sin bando).
function BuffRules.canPractice(info: PickupInfo): boolean
	if not info.alive or info.state ~= "Libre" or info.rol ~= nil then
		return false
	end
	return info.distance == info.distance and info.distance <= info.maxDistance
end

-- Índice de un punto libre según el dado `roll` (0 a 1). Sin libres, nil.
function BuffRules.pickFreeSpot(
	total: number,
	occupied: { [number]: boolean },
	roll: number
): number?
	local free: { number } = {}
	for i = 1, total do
		if not occupied[i] then
			table.insert(free, i)
		end
	end
	if #free == 0 then
		return nil
	end
	if roll ~= roll then
		roll = 0
	end
	return free[math.clamp(math.floor(roll * #free) + 1, 1, #free)]
end

-- Qué power-up sale según el dado `roll` (0 a 1), siguiendo el orden de la lista.
function BuffRules.pickKind(order: { BuffId }, roll: number): BuffId?
	if #order == 0 then
		return nil
	end
	if roll ~= roll then
		roll = 0
	end
	return order[math.clamp(math.floor(roll * #order) + 1, 1, #order)]
end

-- ¿El escudo sigue activo a esta hora?
function BuffRules.isShielded(value: unknown, now: number): boolean
	if typeof(value) ~= "number" then
		return false
	end
	return value == value and value > now
end

-- ¿Hay power-ups en esta fase y modo? (decisión 3: solo en la ronda de Infección)
function BuffRules.isActivePhase(phase: string?, mode: string?): boolean
	return phase == "Round" and mode == "Infection"
end

return BuffRules
