--!strict
-- Reglas puras para ver la ronda desde el lobby (sin servicios de Roblox).

local SpectateRules = {}

-- ¿Se puede ver la ronda? Solo mientras se juega y solo quien no está jugando.
function SpectateRules.canWatch(phase: unknown, rol: unknown): boolean
	return (phase == "HeadStart" or phase == "Round") and (rol == nil or rol == "")
end

-- ¿Es alguien a quien se puede mirar? Solo quien juega la ronda.
function SpectateRules.isTarget(rol: unknown): boolean
	return rol == "Humano" or rol == "Zombie"
end

-- Siguiente jugador (step = 1) o anterior (-1) en una lista ordenada, dando la vuelta.
-- Si el actual ya no está, sigue desde donde estaría.
function SpectateRules.next(ids: { number }, current: number?, step: number): number?
	if #ids == 0 then
		return nil
	end
	local sorted = table.clone(ids)
	table.sort(sorted)
	if current == nil then
		return sorted[1]
	end
	if step > 0 then
		for _, id in sorted do
			if id > current then
				return id
			end
		end
		return sorted[1]
	end
	for i = #sorted, 1, -1 do
		if sorted[i] < current then
			return sorted[i]
		end
	end
	return sorted[#sorted]
end

return SpectateRules
