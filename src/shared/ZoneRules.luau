--!strict
-- Reglas puras de zonas: ¿un punto está dentro de una caja (aunque esté girada)?
-- La usan los portales de voto (servidor) y la tienda del lobby (cliente).

local ZoneRules = {}

function ZoneRules.contains(cframe: CFrame, size: Vector3, position: Vector3): boolean
	local point = cframe:PointToObjectSpace(position)
	return math.abs(point.X) <= size.X / 2
		and math.abs(point.Y) <= size.Y / 2
		and math.abs(point.Z) <= size.Z / 2
end

return ZoneRules
