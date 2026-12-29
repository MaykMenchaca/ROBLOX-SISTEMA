--!strict
-- RoundStatsService: dueño de los contadores de la ronda y de los premios; nadie más
-- los escribe; se borra todo en `reset()`.
-- Reenvía los avisos a RewardService (monedas) y a LeaderboardService (mejores de la semana);
-- los demás le avisan lo que pasó.
-- Todo se cuenta en el servidor; el cliente solo recibe la tabla de premios y la dibuja.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local AwardRules = require(ReplicatedStorage.Shared.AwardRules)
local Config = require(ReplicatedStorage.Shared.Config)
local RemoteNames = require(ReplicatedStorage.Shared.RemoteNames)
local Types = require(ReplicatedStorage.Shared.Types)

local Net = require(script.Parent.Parent.Net)
local LeaderboardService = require(script.Parent.LeaderboardService)
local RewardService = require(script.Parent.RewardService)

type Counter = { rescues: number, conversions: number }

-- Un contador por participante de la ronda: estar aquí es ser participante.
local counters: { [Player]: Counter } = {}
-- Participantes convertidos a zombie, en el orden en que pasó.
local convertedOrder: { Player } = {}
local active = false -- solo se cuenta entre startRound y finishRound
-- Da un zombie coleccionable a quien atrapó o rescató a un jugador (lo pone HumanNpcService).
local givePrize: ((player: Player) -> ())? = nil

local RoundStatsService = {}

-- Borra todo. Se puede llamar dos veces.
function RoundStatsService.reset()
	active = false
	counters = {}
	convertedOrder = {}
	RewardService.reset()
end

-- La llama HumanNpcService al arrancar: así este servicio no depende de él.
function RoundStatsService.setPrizeGiver(giver: (player: Player) -> ())
	givePrize = giver
end

-- Empieza a contar desde cero para estos participantes.
function RoundStatsService.startRound(participants: { Player })
	RoundStatsService.reset()
	for _, player in participants do
		counters[player] = { rescues = 0, conversions = 0 }
	end
	active = true
	RewardService.startRound(participants)
end

-- Devuelve cuántos rescates lleva en la ronda (0 si no cuenta).
function RoundStatsService.recordRescue(rescuer: Player): number
	local counter = counters[rescuer]
	if active and counter then
		counter.rescues += 1
		RewardService.onRescue(rescuer)
		LeaderboardService.add(rescuer, "Rescues")
		Net.fireClient(RemoteNames.ROUND_MOMENT, rescuer, "Rescue", counter.rescues)
		if givePrize then
			givePrize(rescuer)
		end
		return counter.rescues
	end
	return 0
end

-- `zombie` es nil cuando nadie lo convirtió (Estampida: no llegó a la zona):
-- no suma a nadie, pero la víctima sí cuenta como convertida.
function RoundStatsService.recordConversion(zombie: Player?, victim: Player)
	if not active then
		return
	end
	local counter = if zombie then counters[zombie] else nil
	if counter then
		counter.conversions += 1
		if zombie then
			RewardService.onConversion(zombie)
			LeaderboardService.add(zombie, "Catches")
			Net.fireClient(RemoteNames.ROUND_MOMENT, zombie, "Converted", counter.conversions)
			if givePrize then
				givePrize(zombie)
			end
		end
	end
	if counters[victim] and not table.find(convertedOrder, victim) then
		table.insert(convertedOrder, victim)
	end
end

-- Un humano completó un cruce de la Estampida.
function RoundStatsService.recordCross(player: Player)
	if active and counters[player] then
		RewardService.onCross(player)
	end
end

-- El servidor teletransportó al jugador: se olvida su última posición.
function RoundStatsService.forgetPosition(player: Player)
	RewardService.forgetPosition(player)
end

-- Cierra la cuenta, calcula los premios, los envía a todos y los devuelve.
function RoundStatsService.finishRound(
	winner: Types.Winner,
	survivors: { Player }
): Types.RoundAwards
	active = false

	local stats: { AwardRules.PlayerStats } = {}
	for player, counter in counters do
		table.insert(stats, {
			userId = player.UserId,
			name = player.DisplayName,
			rescues = counter.rescues,
			conversions = counter.conversions,
			present = player.Parent == Players,
		})
	end

	local convertedIds: { number } = {}
	for _, player in convertedOrder do
		table.insert(convertedIds, player.UserId)
	end
	local survivorIds: { number } = {}
	for _, player in survivors do
		table.insert(survivorIds, player.UserId)
	end

	local awards = AwardRules.compute({
		winner = winner,
		stats = stats,
		convertedOrder = convertedIds,
		survivors = survivorIds,
	}, Config.AWARDS_MIN_SCORE, Config.AWARDS_MAX_NAMES)

	Net.fireAll(RemoteNames.ROUND_AWARDS, awards)
	LeaderboardService.finishRound()

	-- Un fallo al pagar no debe dejar la ronda sin premios.
	local ok, err = pcall(RewardService.finishRound, winner, survivors)
	if not ok then
		warn("[RoundStats] monedas fallaron:", err)
	end

	if RunService:IsStudio() then
		for _, card in awards.cards do
			print(
				`[RoundStats] {AwardRules.title(card.kind)}: {AwardRules.namesText(card)} ({card.score})`
			)
		end
	end
	return awards
end

-- Contadores actuales en texto, para las pruebas en Studio.
function RoundStatsService.describe(): string
	local lines: { string } = {}
	for player, counter in counters do
		table.insert(
			lines,
			`{player.Name}: {counter.rescues} rescates, {counter.conversions} conversiones`
		)
	end
	if #lines == 0 then
		return "sin ronda"
	end
	table.sort(lines)
	return table.concat(lines, "\n")
end

function RoundStatsService.Start()
	-- Sumidero: el cliente no tiene nada que decir por este remote. Al escucharlo,
	-- lo que mande un exploit se descarta y no se acumula en la cola.
	Net.on(RemoteNames.ROUND_AWARDS, Config.NET_MAX_PER_SECOND, function() end)
	Net.on(RemoteNames.ROUND_MOMENT, Config.NET_MAX_PER_SECOND, function() end)
end

function RoundStatsService.OnPlayerRemoving(player: Player)
	counters[player] = nil
	local index = table.find(convertedOrder, player)
	if index then
		table.remove(convertedOrder, index)
	end
end

return RoundStatsService
