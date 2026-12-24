--!strict
-- RewardService: decide CUÁNTAS monedas gana cada jugador por sus hitos de la ronda y se las
-- pide a DataService. No guarda nada en disco ni escribe el atributo Coins.
--
-- Se entera de lo que pasa porque RoundStatsService le reenvía los avisos (inicio, rescate,
-- conversión, cruce y fin). Las cuentas puras están en RewardRules y los números en Config.
-- Las posiciones para saber si alguien se movió se leen en el servidor, nunca del cliente.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local Attributes = require(ReplicatedStorage.Shared.Attributes)
local Config = require(ReplicatedStorage.Shared.Config)
local RewardRules = require(ReplicatedStorage.Shared.RewardRules)

local CharacterQuery = require(script.Parent.Parent.CharacterQuery)
local DataService = require(script.Parent.DataService)
local InfectionService = require(script.Parent.InfectionService)
local MapService = require(script.Parent.MapService)

-- Estado de la ronda (se vacía en reset).
local active = false -- solo se paga entre startRound y finishRound
local participants: { [Player]: true } = {}
local paidRescues: { [Player]: number } = {}
local paidConversions: { [Player]: number } = {}
local earned: { [Player]: number } = {} -- ganado en la ronda, para el bono de grupo
local moved: { [Player]: number } = {} -- studs recorridos en toda la ronda
local intervalMoved: { [Player]: number } = {} -- studs desde el último pago por sobrevivir
local lastPosition: { [Player]: Vector3 } = {}
local surviveClock = 0
local roundTime = 0 -- segundos de fase Round, contados en sampleTick
local sampleThread: thread? = nil

-- Estado del jugador (dura mientras está en el servidor).
local groupMember: { [Player]: boolean } = {}
local forcedGroup: { [Player]: boolean } = {} -- solo para probar en Studio

local RewardService = {}

-- Devuelve true solo si las monedas se entregaron de verdad.
local function pay(player: Player, amount: number, reason: string): boolean
	if not active or not participants[player] or amount <= 0 then
		return false
	end
	if not DataService.addCoins(player, amount, reason) then
		return false
	end
	earned[player] += amount
	return true
end

local function isMember(player: Player): boolean
	local forced = forcedGroup[player]
	if forced ~= nil then
		return forced
	end
	return groupMember[player] == true
end

-- Una muestra: cuánto se movió cada participante y, si toca, pago por sobrevivir.
local function sampleTick()
	local inRound = ReplicatedStorage:GetAttribute(Attributes.PHASE) == "Round"
	local payNow = false
	if inRound then
		roundTime += Config.REWARD_SAMPLE_INTERVAL
	end
	-- En Estampida no se paga por sobrevivir: ahí se paga cada cruce logrado.
	if inRound and ReplicatedStorage:GetAttribute(Attributes.MODE) ~= "Stampede" then
		surviveClock += Config.REWARD_SAMPLE_INTERVAL
		if surviveClock >= Config.SURVIVE_INTERVAL then
			surviveClock -= Config.SURVIVE_INTERVAL
			payNow = true
		end
	end

	for player in participants do
		local alive = CharacterQuery.getAlive(player)
		if alive then
			local last = lastPosition[player]
			if last then
				local step =
					RewardRules.horizontalStep(last, alive.root.Position, Config.AFK_MAX_STEP)
				moved[player] += step
				if inRound then
					intervalMoved[player] += step
				end
			end
			lastPosition[player] = alive.root.Position
		else
			-- Sin personaje vivo se olvida la posición: reaparecer no cuenta como moverse.
			lastPosition[player] = nil
		end
		if payNow then
			if
				RewardRules.shouldPaySurvive(
					InfectionService.getRol(player) == "Humano",
					alive ~= nil,
					intervalMoved[player],
					Config.AFK_MIN_MOVE
				)
			then
				pay(player, Config.SURVIVE_COINS, "Sobrevivir")
			end
			intervalMoved[player] = 0
		end
	end
end

local function sampleLoop()
	while true do
		task.wait(Config.REWARD_SAMPLE_INTERVAL)
		local ok, err = pcall(sampleTick)
		if not ok then
			warn("[RewardService] el muestreo falló:", err)
		end
	end
end

local function stopSampling()
	if sampleThread then
		task.cancel(sampleThread)
		sampleThread = nil
	end
end

-- Borra lo de la ronda. Se puede llamar varias veces.
function RewardService.reset()
	active = false
	stopSampling()
	participants = {}
	paidRescues = {}
	paidConversions = {}
	earned = {}
	moved = {}
	intervalMoved = {}
	lastPosition = {}
	surviveClock = 0
	roundTime = 0
end

function RewardService.startRound(list: { Player })
	RewardService.reset()
	for _, player in list do
		participants[player] = true
		paidRescues[player] = 0
		paidConversions[player] = 0
		earned[player] = 0
		moved[player] = 0
		intervalMoved[player] = 0
	end
	active = true
	sampleThread = task.spawn(sampleLoop)
end

function RewardService.onRescue(rescuer: Player)
	if not participants[rescuer] then
		return
	end
	local amount =
		RewardRules.cappedAmount(paidRescues[rescuer], Config.RESCUE_PAID_MAX, Config.RESCUE_COINS)
	if pay(rescuer, amount, "Rescate") then
		paidRescues[rescuer] += 1
	end
end

function RewardService.onConversion(zombie: Player)
	if not active or not participants[zombie] then
		return
	end
	local amount = RewardRules.cappedAmount(
		paidConversions[zombie],
		Config.INFECT_PAID_MAX,
		Config.INFECT_COINS
	)
	if pay(zombie, amount, "Conversión") then
		paidConversions[zombie] += 1
	end
	-- La estadística no tiene tope: cuenta todas las conversiones.
	DataService.increment(zombie, "Infections")
end

function RewardService.onCross(player: Player)
	pay(player, MapService.getCrossRules().coins, "Cruce")
end

-- Tras un teletransporte del servidor: ese salto no debe contar como "se movió".
function RewardService.forgetPosition(player: Player)
	lastPosition[player] = nil
end

-- Pagos del final de la ronda. Hay que llamarlo mientras los jugadores aún tienen su rol.
function RewardService.finishRound(winner: string, survivors: { Player })
	if not active then
		return
	end
	-- Primero se corta el muestreo, para que no pague nada en medio del cierre.
	stopSampling()
	-- Una ronda muy corta (ganada por abandono) no paga ronda ni victoria, para que no se farmee.
	local longEnough = roundTime >= Config.MIN_PAID_ROUND_TIME

	for player in participants do
		if player.Parent ~= Players then
			continue
		end
		local payout = RewardRules.endOfRound({
			moved = moved[player] >= Config.AFK_MIN_MOVE,
			isSurvivor = table.find(survivors, player) ~= nil,
			isZombie = InfectionService.getRol(player) == "Zombie",
			winner = winner,
		}, {
			roundCoins = Config.ROUND_COINS,
			humanWinCoins = Config.HUMAN_WIN_COINS,
			zombieWinCoins = Config.ZOMBIE_WIN_COINS,
		})
		if longEnough then
			pay(player, payout.round, "Ronda")
			pay(player, payout.win, "Victoria")
			if payout.win > 0 then
				DataService.increment(player, "RoundsWon")
			end
		end
		-- El bono se calcula sobre lo ganado en la ronda; la bienvenida va después y no cuenta.
		pay(
			player,
			RewardRules.groupBonus(earned[player], isMember(player), Config.GROUP_BONUS),
			"Bono de grupo"
		)
		DataService.claimWelcome(player, Config.WELCOME_COINS)
	end

	RewardService.reset()
end

-- Solo Studio: finge que el jugador es (o no es) del grupo; nil vuelve a lo real.
function RewardService.setForcedGroupMember(player: Player, value: boolean?): boolean
	if not RunService:IsStudio() then
		return false
	end
	forcedGroup[player] = value
	return true
end

function RewardService.OnPlayerAdded(player: Player)
	if Config.GROUP_ID == 0 then
		return
	end
	-- IsInGroup consulta a Roblox: puede tardar o fallar.
	local ok, member = pcall(player.IsInGroup, player, Config.GROUP_ID)
	if player.Parent == Players then
		groupMember[player] = ok and member == true
	end
end

function RewardService.OnPlayerRemoving(player: Player)
	participants[player] = nil
	paidRescues[player] = nil
	paidConversions[player] = nil
	earned[player] = nil
	moved[player] = nil
	intervalMoved[player] = nil
	lastPosition[player] = nil
	groupMember[player] = nil
	forcedGroup[player] = nil
end

return RewardService
