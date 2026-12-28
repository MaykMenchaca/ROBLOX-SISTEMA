--!strict
-- Reglas puras para elegir el mapa de la ronda: solo cuentas, sin tocar el juego.
-- No usa require, así se puede probar con SelfTests.

export type Mode = "Infection" | "Stampede"

local MapRules = {}

function MapRules.supports(modes: { Mode }, mode: Mode): boolean
	return table.find(modes, mode) ~= nil
end

-- Modo que se juega en un mapa elegido a mano. Se respeta el que tocaba si el mapa lo
-- permite; si no, el primero del mapa. Con pocos jugadores siempre es Infección.
function MapRules.modeFor(
	modes: { Mode },
	wanted: Mode,
	playerCount: number,
	stampedeMinimum: number
): Mode
	local mode = wanted
	if not MapRules.supports(modes, wanted) then
		mode = modes[1] or wanted
	end
	if mode == "Stampede" and playerCount < stampedeMinimum then
		return "Infection"
	end
	return mode
end

-- Mapa para un modo: al azar entre los que lo permiten, sin repetir el último si hay otro.
-- Devuelve nil si ninguno lo permite. `nextInteger(a, b)` da el número al azar.
function MapRules.pick(
	ids: { string },
	modesOf: (id: string) -> { Mode },
	mode: Mode,
	last: string?,
	nextInteger: (a: number, b: number) -> number
): string?
	local options: { string } = {}
	for _, id in ids do
		if MapRules.supports(modesOf(id), mode) then
			table.insert(options, id)
		end
	end
	if #options > 1 and last then
		local index = table.find(options, last)
		if index then
			table.remove(options, index)
		end
	end
	if #options == 0 then
		return nil
	end
	return options[nextInteger(1, #options)]
end

-- Mapas que se pueden votar: los que tienen un modo jugable con esa cantidad de jugadores.
function MapRules.votable(
	ids: { string },
	modesOf: (id: string) -> { Mode },
	playerCount: number,
	stampedeMinimum: number
): { string }
	local options: { string } = {}
	for _, id in ids do
		local modes = modesOf(id)
		if
			MapRules.supports(modes, "Infection")
			or (MapRules.supports(modes, "Stampede") and playerCount >= stampedeMinimum)
		then
			table.insert(options, id)
		end
	end
	return options
end

-- Mapa con más votos; si hay empate, uno de los empatados al azar. nil si nadie votó.
function MapRules.mostVoted(
	options: { string },
	votes: { [string]: number },
	nextInteger: (a: number, b: number) -> number
): string?
	local best = 0
	local winners: { string } = {}
	for _, id in options do
		local count = votes[id] or 0
		if count > best then
			best = count
			winners = { id }
		elseif count == best and count > 0 then
			table.insert(winners, id)
		end
	end
	if #winners == 0 then
		return nil
	end
	return winners[nextInteger(1, #winners)]
end

return MapRules
