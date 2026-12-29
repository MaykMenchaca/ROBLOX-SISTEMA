--!strict
-- Reglas puras del Mostro Metro: el horario, el orden de las paradas y dónde cae cada quien.
-- El horario sale de la hora del servidor: servidor y clientes lo calculan igual.

export type Phase = "Closed" | "Warning" | "Open"
export type Timetable = { closed: number, warning: number, open: number } -- segundos

local SEAT_SPACE = 2.8 -- separación entre los que llegan (studs)

local MetroRules = {}

function MetroRules.cycleTime(times: Timetable): number
	return times.closed + times.warning + times.open
end

-- Fase de ahora y cuántos segundos faltan: para abrir (Closed, Warning) o para irse (Open).
function MetroRules.at(now: number, times: Timetable): (Phase, number)
	local elapsed = now % MetroRules.cycleTime(times)
	local opensAt = times.closed + times.warning
	if elapsed < times.closed then
		return "Closed", opensAt - elapsed
	elseif elapsed < opensAt then
		return "Warning", opensAt - elapsed
	end
	return "Open", opensAt + times.open - elapsed
end

-- Cuánto hay que correr el horario para que el aviso empiece justo ahora (pruebas).
function MetroRules.offsetToWarning(now: number, times: Timetable): number
	return times.closed - now % MetroRules.cycleTime(times)
end

-- A qué parada lleva cada una: la siguiente en orden, y la última a la primera.
-- Con menos de dos paradas no hay metro (tabla vacía).
function MetroRules.nextStops(ids: { number }): { [number]: number }
	local sorted: { number } = {}
	for _, id in ids do
		if not table.find(sorted, id) then
			table.insert(sorted, id)
		end
	end
	table.sort(sorted)
	local nextOf: { [number]: number } = {}
	if #sorted >= 2 then
		for index, id in sorted do
			nextOf[id] = sorted[index % #sorted + 1]
		end
	end
	return nextOf
end

-- Lugar del pasajero número `index` (desde 1) en una cuadrícula centrada en la parada.
function MetroRules.seat(index: number, size: Vector3): Vector3
	local columns = math.max(1, math.floor(size.X / SEAT_SPACE))
	local rows = math.max(1, math.floor(size.Z / SEAT_SPACE))
	local slot = (index - 1) % (columns * rows)
	local column = slot % columns
	local row = slot // columns
	return Vector3.new(
		(column - (columns - 1) / 2) * SEAT_SPACE,
		0,
		(row - (rows - 1) / 2) * SEAT_SPACE
	)
end

return table.freeze(MetroRules)
