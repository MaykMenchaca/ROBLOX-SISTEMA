--!strict
-- Reglas puras del modo Estampida (5.2): solo cuentas, sin tocar el juego.
-- No usa require, así se puede probar con SelfTests.
--
-- "Espacio de la pieza": las posiciones se miden desde el centro de la zona y
-- siguiendo su giro. Así las cuentas sirven aunque alguien gire la pieza en Studio.

export type Mode = "Infection" | "Stampede"
export type ZoneName = "ZonaA" | "ZonaB"
export type Zone = { cframe: CFrame, size: Vector3 }
export type Zones = { ZonaA: Zone, ZonaB: Zone }

local StampedeRules = {}

-- Modo de la próxima ronda. Con pocos jugadores siempre es Infección; si no, manda el
-- modo forzado; si no hay, se alterna (la primera ronda es Infección).
function StampedeRules.pickMode(
	previous: Mode?,
	playerCount: number,
	minPlayers: number,
	forced: Mode?
): Mode
	if playerCount < minPlayers then
		return "Infection"
	end
	if forced then
		return forced
	end
	if previous == "Infection" then
		return "Stampede"
	end
	return "Infection"
end

-- Segundos que dura el cruce número `index` (empieza en 1): cada vez menos, hasta `minimum`.
function StampedeRules.crossTime(
	index: number,
	first: number,
	step: number,
	minimum: number
): number
	return math.max(minimum, first - (index - 1) * step)
end

-- Zona a la que hay que llegar: los cruces impares van a ZonaB y los pares a ZonaA.
function StampedeRules.targetZone(index: number): ZoneName
	if index % 2 == 1 then
		return "ZonaB"
	end
	return "ZonaA"
end

-- Prórroga: ¿ya se puede cerrar el cruce cuyo tiempo acabó en `timeUpAt`?
-- Con agarres abiertos se espera; al terminar el último se dan `grace` segundos más.
-- Nunca se pasa de `maxExtension` segundos.
function StampedeRules.shouldEndCross(
	now: number,
	timeUpAt: number,
	openGrabs: number,
	lastOpenAt: number?,
	grace: number,
	maxExtension: number
): boolean
	if now >= timeUpAt + maxExtension then
		return true
	end
	if openGrabs > 0 then
		return false
	end
	if lastOpenAt == nil then
		return true
	end
	return now >= lastOpenAt + grace
end

-- ¿Ya llegaron todos los humanos que quedan? Entonces no hay que esperar el reloj.
function StampedeRules.everyoneArrived(humans: number, arrivedHumans: number): boolean
	return humans > 0 and arrivedHumans >= humans
end

-- Ganador de la Estampida, o nil si la ronda sigue. Un solo humano gana al instante.
function StampedeRules.getWinner(
	humans: number,
	zombies: number,
	allCrossesDone: boolean
): ("Humanos" | "Zombies")?
	if humans <= 0 then
		return "Zombies"
	end
	if zombies <= 0 or humans == 1 or allCrossesDone then
		return "Humanos"
	end
	return nil
end

-- ¿La posición está dentro de la zona? La altura (Y) no cuenta y el borde sí.
function StampedeRules.isInside(zone: Zone, position: Vector3): boolean
	local p = zone.cframe:PointToObjectSpace(position) -- al espacio de la pieza
	return math.abs(p.X) <= zone.size.X / 2 and math.abs(p.Z) <= zone.size.Z / 2
end

-- Punto justo fuera de la zona, por el lado que mira hacia `towards`.
-- Devuelve nil si la posición no está dentro (no hay que mover a nadie).
function StampedeRules.pushOut(
	zone: Zone,
	position: Vector3,
	towards: Vector3,
	margin: number
): Vector3?
	if not StampedeRules.isInside(zone, position) then
		return nil
	end
	local p = zone.cframe:PointToObjectSpace(position)
	local t = zone.cframe:PointToObjectSpace(towards)
	-- Solo se cambia un eje (X o Z) del espacio de la pieza: el que apunta más hacia `towards`.
	-- No se usa math.sign: con 0 daría 0 y el punto se quedaría dentro de la zona.
	local out: Vector3
	if math.abs(t.X) >= math.abs(t.Z) then
		local side = if t.X >= 0 then 1 else -1
		out = Vector3.new(side * (zone.size.X / 2 + margin), p.Y, p.Z)
	else
		local side = if t.Z >= 0 then 1 else -1
		out = Vector3.new(p.X, p.Y, side * (zone.size.Z / 2 + margin))
	end
	return zone.cframe:PointToWorldSpace(out) -- de vuelta al mundo
end

-- Punto dentro de la zona (a `margin` studs del borde) más cercano a la posición.
-- Devuelve nil si ya está dentro (no hay que mover a nadie).
function StampedeRules.pushIn(zone: Zone, position: Vector3, margin: number): Vector3?
	if StampedeRules.isInside(zone, position) then
		return nil
	end
	local p = zone.cframe:PointToObjectSpace(position)
	-- Si el margen es más grande que la zona, se usa el centro de ese eje.
	local limitX = math.max(0, zone.size.X / 2 - margin)
	local limitZ = math.max(0, zone.size.Z / 2 - margin)
	local inside =
		Vector3.new(math.clamp(p.X, -limitX, limitX), p.Y, math.clamp(p.Z, -limitZ, limitZ))
	return zone.cframe:PointToWorldSpace(inside)
end

-- Punto al azar dentro de la zona, a `inset` studs del borde y `heightOffset` sobre su base.
-- `nextNumber(min, max)` da el número al azar (así las pruebas pueden controlarlo).
function StampedeRules.randomPointIn(
	zone: Zone,
	inset: number,
	heightOffset: number,
	nextNumber: (min: number, max: number) -> number
): Vector3
	local function pick(size: number): number
		local limit = size / 2 - inset
		-- Si el margen es más grande que la zona, el rango queda al revés: se usa el centro.
		if limit < 0 then
			return nextNumber(0, 0)
		end
		return nextNumber(-limit, limit)
	end
	-- El orden importa: primero X y luego Z.
	local x = pick(zone.size.X)
	local z = pick(zone.size.Z)
	local y = -zone.size.Y / 2 + heightOffset
	return zone.cframe:PointToWorldSpace(Vector3.new(x, y, z))
end

return StampedeRules
