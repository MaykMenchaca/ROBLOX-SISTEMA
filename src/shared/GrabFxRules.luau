--!strict
-- Reglas puras: qué efecto toca según el cambio de atributo; sin `require` para poder
-- probarlas. El cliente compara el valor anterior y el nuevo de `State`, `Rol` o
-- `GrabEndsAt` y estas funciones dicen qué efecto mostrar (o ninguno).

local GrabFxRules = {}

-- Margen para comparar números con decimales.
local EPSILON = 1e-6

-- Los efectos que puede disparar un cambio de atributo.
export type FxKind = "Grabbed" | "Stunned" | "Freed" | "Converted"

-- Cambio del atributo `State`: agarrado, zombie aturdido o víctima liberada.
function GrabFxRules.stateEffect(previous: string?, current: string?): FxKind?
	if previous == current then
		return nil
	end
	if current == "Atrapado" then
		return "Grabbed"
	end
	if previous == "Agarrando" and current == "Aturdido" then
		return "Stunned"
	end
	if previous == "Atrapado" and current == "Inmune" then
		return "Freed"
	end
	return nil
end

-- Cambio del atributo `Rol`: solo un humano que pasa a zombie es una conversión.
function GrabFxRules.rolEffect(previous: string?, current: string?): FxKind?
	if previous == "Humano" and current == "Zombie" then
		return "Converted"
	end
	return nil
end

-- ¿El final del agarre se atrasó? (un toque de forcejeo aceptado por el servidor).
function GrabFxRules.isStruggle(previous: number?, current: number?): boolean
	if previous == nil or current == nil then
		return false
	end
	return current > previous + EPSILON
end

return GrabFxRules
