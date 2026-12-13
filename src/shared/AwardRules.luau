--!strict
-- Reglas puras de los premios de la ronda: reciben los contadores y devuelven las 3 tarjetas.
-- No usan nada del juego (ni Players ni remotes), así se pueden probar solas en SelfTests.

export type Winner = "Humanos" | "Zombies"
export type AwardKind = "Hero" | "BestZombie" | "LastSurvivor" | "Survivors"

export type PlayerStats = {
	userId: number,
	name: string,
	rescues: number,
	conversions: number,
	present: boolean, -- false si se fue antes de terminar: no puede ganar
}

export type AwardInput = {
	winner: Winner,
	stats: { PlayerStats },
	convertedOrder: { number }, -- userId de humanos convertidos, en orden
	survivors: { number }, -- userId de humanos vivos al final
}

export type AwardCard = {
	kind: AwardKind,
	names: { string }, -- solo los primeros maxNames
	extra: number, -- cuántos ganadores más hay (el "+N")
	score: number,
	winnerIds: { number }, -- todos los ganadores, también los del "+N"
}

export type RoundAwards = {
	winner: Winner,
	cards: { AwardCard },
}

local AwardRules = {}

-- Devuelve una copia ordenada por nombre (sin mayúsculas) y, si empatan, por userId.
local function sortWinners(list: { PlayerStats }): { PlayerStats }
	local sorted = table.clone(list)
	table.sort(sorted, function(a: PlayerStats, b: PlayerStats): boolean
		local nameA = string.lower(a.name)
		local nameB = string.lower(b.name)
		if nameA ~= nameB then
			return nameA < nameB
		end
		return a.userId < b.userId
	end)
	return sorted
end

local function makeCard(
	kind: AwardKind,
	winners: { PlayerStats },
	score: number,
	maxNames: number
): AwardCard
	local names: { string } = {}
	local winnerIds: { number } = {}
	for _, player in sortWinners(winners) do
		table.insert(winnerIds, player.userId)
		if #names < maxNames then
			table.insert(names, player.name)
		end
	end
	return {
		kind = kind,
		names = names,
		extra = #winnerIds - #names,
		score = score,
		winnerIds = winnerIds,
	}
end

-- Ganan todos los que tengan el valor más alto, siempre que llegue al mínimo.
local function bestCard(
	kind: AwardKind,
	players: { PlayerStats },
	getScore: (PlayerStats) -> number,
	minScore: number,
	maxNames: number
): AwardCard
	local best = 0
	for _, player in players do
		best = math.max(best, getScore(player))
	end
	if best < minScore then
		return makeCard(kind, {}, 0, maxNames)
	end

	local winners: { PlayerStats } = {}
	for _, player in players do
		if getScore(player) == best then
			table.insert(winners, player)
		end
	end
	return makeCard(kind, winners, best, maxNames)
end

function AwardRules.compute(input: AwardInput, minScore: number, maxNames: number): RoundAwards
	-- Solo cuentan los que siguen en la partida.
	local present: { PlayerStats } = {}
	local byId: { [number]: PlayerStats } = {}
	for _, player in input.stats do
		if player.present then
			table.insert(present, player)
			byId[player.userId] = player
		end
	end

	local hero = bestCard("Hero", present, function(player)
		return player.rescues
	end, minScore, maxNames)
	local bestZombie = bestCard("BestZombie", present, function(player)
		return player.conversions
	end, minScore, maxNames)

	local third: AwardCard
	if input.winner == "Zombies" then
		-- El último convertido que siga presente.
		local last: { PlayerStats } = {}
		for index = #input.convertedOrder, 1, -1 do
			local player = byId[input.convertedOrder[index]]
			if player then
				table.insert(last, player)
				break
			end
		end
		third = makeCard("LastSurvivor", last, 0, maxNames)
	else
		local survivors: { PlayerStats } = {}
		local added: { [number]: boolean } = {}
		for _, userId in input.survivors do
			local player = byId[userId]
			if player and not added[userId] then
				added[userId] = true
				table.insert(survivors, player)
			end
		end
		third = makeCard("Survivors", survivors, 0, maxNames)
	end

	return {
		winner = input.winner,
		cards = { hero, bestZombie, third },
	}
end

return AwardRules
