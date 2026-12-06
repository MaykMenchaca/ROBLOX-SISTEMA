--!strict
-- Reglas puras para combinar modificadores de velocidad y salto (solo cálculos).
-- Sin require a propósito: así se podrá probar con Lune (subfase 1.5).

local MovementRules = {}

export type Modifier = {
	walkMultiplier: number?,
	jumpMultiplier: number?,
	walkOverride: number?,
	jumpOverride: number?,
}

local FIELDS = { "walkMultiplier", "jumpMultiplier", "walkOverride", "jumpOverride" }

-- Cada campo presente debe ser un número finito y >= 0.
function MovementRules.isValidModifier(modifier: Modifier): boolean
	local asMap = modifier :: { [string]: unknown }
	for _, field in FIELDS do
		local value = asMap[field]
		if value ~= nil then
			if typeof(value) ~= "number" then
				return false
			end
			local n = value :: number
			if n ~= n or math.abs(n) == math.huge or n < 0 then
				return false
			end
		end
	end
	return true
end

-- Un eje: si hay overrides gana el menor; si no, base por el producto de los multiplicadores.
local function computeAxis(
	base: number,
	modifiers: { [string]: Modifier },
	multiplierKey: string,
	overrideKey: string
): number
	local lowestOverride: number? = nil
	local product = 1
	for _, modifier in modifiers do
		local asMap = modifier :: { [string]: number? }
		local override = asMap[overrideKey]
		if override ~= nil and (lowestOverride == nil or override < lowestOverride) then
			lowestOverride = override
		end
		local multiplier = asMap[multiplierKey]
		if multiplier ~= nil then
			product *= multiplier
		end
	end
	if lowestOverride ~= nil then
		return lowestOverride
	end
	return base * product
end

-- Devuelve (velocidad, salto). El orden de la tabla no cambia el resultado.
function MovementRules.compute(
	baseWalk: number,
	baseJump: number,
	modifiers: { [string]: Modifier },
	maxWalk: number
): (number, number)
	local walk = computeAxis(baseWalk, modifiers, "walkMultiplier", "walkOverride")
	local jump = computeAxis(baseJump, modifiers, "jumpMultiplier", "jumpOverride")
	return math.clamp(walk, 0, maxWalk), math.max(0, jump)
end

return MovementRules
