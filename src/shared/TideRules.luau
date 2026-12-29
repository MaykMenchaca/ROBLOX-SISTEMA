--!strict
-- Reglas puras de la marea: a qué altura va el agua y a quién toca.
-- Las usan el cliente (dibuja el agua y te regresa) y el servidor (revisa que nadie la ignore).

-- Una superficie de agua en reposo y cuánto sube con la marea.
export type Plate = { cframe: CFrame, size: Vector3, rise: number }

local BODY_BELOW = 2.8 -- del centro del personaje a sus pies (studs)
local TOLERANCE = 0.3 -- mojarse apenas la suela no cuenta (studs)
-- Más abajo que esto ya no es "tocar el agua": puede ser un túnel debajo del mar (studs).
local DEPTH = 14

local TideRules = {}

function TideRules.plate(cframe: CFrame, size: Vector3, lowY: number, highY: number): Plate
	return { cframe = cframe, size = size, rise = math.max(0, highY - lowY) }
end

-- Marea de 0 (baja) a 1 (alta): sube en `ramp` segundos, se queda y baja en `ramp`.
function TideRules.level(now: number, startsAt: number, endsAt: number, ramp: number): number
	local safeRamp = math.max(0.1, math.min(ramp, (endsAt - startsAt) / 2))
	local raw = math.clamp(math.min(now - startsAt, endsAt - now) / safeRamp, 0, 1)
	return raw * raw * (3 - 2 * raw) -- arranca y frena suave
end

-- Altura de la superficie con esa marea (sirve aunque la pieza esté girada).
function TideRules.surface(plate: Plate, level: number): number
	local cframe, size = plate.cframe, plate.size
	local half = (
		math.abs(cframe.RightVector.Y) * size.X
		+ math.abs(cframe.UpVector.Y) * size.Y
		+ math.abs(cframe.LookVector.Y) * size.Z
	) / 2
	return cframe.Position.Y + half + plate.rise * level
end

-- ¿El punto está encima o debajo de esta agua, vista desde arriba?
local function covers(plate: Plate, position: Vector3): boolean
	local center = plate.cframe.Position
	local p = plate.cframe:PointToObjectSpace(Vector3.new(position.X, center.Y, position.Z))
	local half = plate.size / 2
	return math.abs(p.X) <= half.X and math.abs(p.Y) <= half.Y and math.abs(p.Z) <= half.Z
end

-- ¿El agua toca a un personaje cuyo centro está en `position`?
function TideRules.touches(plate: Plate, level: number, position: Vector3): boolean
	local surface = TideRules.surface(plate, level)
	return position.Y - BODY_BELOW < surface - TOLERANCE
		and position.Y > surface - DEPTH
		and covers(plate, position)
end

-- ¿Un personaje parado en `position` queda fuera de toda esta agua?
function TideRules.isDry(plates: { Plate }, level: number, position: Vector3): boolean
	for _, plate in plates do
		if
			position.Y - BODY_BELOW < TideRules.surface(plate, level) + TOLERANCE
			and covers(plate, position)
		then
			return false
		end
	end
	return true
end

return table.freeze(TideRules)
