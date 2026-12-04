--!strict
-- RoundService: dueño del ciclo de fases (Lobby, Intermission, HeadStart, Round, Results).
-- Escribe el estado en atributos de ReplicatedStorage para que el cliente lo muestre.
-- Toda la lógica corre en el servidor; el cliente solo lee.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Attributes = require(ReplicatedStorage.Shared.Attributes)
local Config = require(ReplicatedStorage.Shared.Config)
local RoundRules = require(ReplicatedStorage.Shared.RoundRules)
local Types = require(ReplicatedStorage.Shared.Types)
local InfectionService = require(script.Parent.InfectionService)
local MapService = require(script.Parent.MapService)

local rng = Random.new()

local RoundService = {}

-- Estado del módulo (la Task 5 lo usa desde este mismo archivo).
local currentPhase: Types.Phase = "Lobby"
local participants: { [Player]: true } = {}

-- Único lugar que cambia la fase (variable y atributo visible).
local function setPhase(phase: Types.Phase)
	currentPhase = phase
	ReplicatedStorage:SetAttribute(Attributes.PHASE, phase)
end

local function updatePlayerCount(): number
	local count = #Players:GetPlayers()
	ReplicatedStorage:SetAttribute(Attributes.PLAYER_COUNT, count)
	return count
end

-- Espera en el lobby hasta que haya suficientes jugadores.
local function waitForPlayers()
	setPhase("Lobby")
	while updatePlayerCount() < Config.MIN_PLAYERS do
		task.wait(1)
	end
end

-- Cuenta atrás de una fase. Devuelve false si `shouldStop` pidió cortarla.
local function countdown(
	phase: Types.Phase,
	seconds: number,
	shouldStop: (timeLeft: number) -> boolean
): boolean
	setPhase(phase)
	for timeLeft = seconds, 1, -1 do
		ReplicatedStorage:SetAttribute(Attributes.TIME_LEFT, timeLeft)
		if shouldStop(timeLeft) then
			return false
		end
		task.wait(1)
	end
	ReplicatedStorage:SetAttribute(Attributes.TIME_LEFT, 0)
	return true
end

-- Cierra la ronda y devuelve a todos al lobby.
local function cleanupRound()
	InfectionService.endRound()
	local previous = participants
	participants = {}
	-- Primero se vacía `participants` y se pone Lobby; luego se reaparece,
	-- así nadie es mandado de vuelta al mapa al reaparecer.
	setPhase("Lobby")
	ReplicatedStorage:SetAttribute(Attributes.TIME_LEFT, 0)
	ReplicatedStorage:SetAttribute(Attributes.HUMANS_LEFT, 0)
	ReplicatedStorage:SetAttribute(Attributes.WINNER, "")
	ReplicatedStorage:SetAttribute(Attributes.LAST_SURVIVOR, "")
	for player in previous do
		if player.Parent == Players then
			task.spawn(MapService.sendToLobby, player)
		end
	end
end

-- Un ciclo completo: espera, intermedio, ventaja, ronda y resultados.
local function runCycle()
	waitForPlayers()
	local enough = countdown("Intermission", Config.INTERMISSION_TIME, function()
		return updatePlayerCount() < Config.MIN_PLAYERS
	end)
	if not enough then
		return
	end

	local list = Players:GetPlayers()
	if #list < Config.MIN_PLAYERS then
		return
	end
	participants = {}
	for _, player in list do
		participants[player] = true
	end

	local zombieCount = RoundRules.countInitialZombies(#list, Config.INITIAL_ZOMBIES)
	local zombies = RoundRules.pickZombies(list, zombieCount, function(a: number, b: number): number
		return rng:NextInteger(a, b)
	end)
	InfectionService.startRound(list, zombies)

	-- Los humanos van al mapa; el Paciente Cero se queda en el lobby.
	for _, player in list do
		if InfectionService.getRol(player) == "Humano" then
			MapService.teleportToMap(player)
		end
	end

	local winner: Types.Winner? = nil
	local function check(timeLeft: number): boolean
		local humans, zombiesLeft = InfectionService.getCounts()
		ReplicatedStorage:SetAttribute(Attributes.HUMANS_LEFT, humans)
		winner = RoundRules.getWinner(humans, zombiesLeft, timeLeft)
		return winner ~= nil
	end

	if
		countdown("HeadStart", Config.HEAD_START_TIME, function()
			return check(Config.ROUND_TIME)
		end)
	then
		for _, player in list do
			if InfectionService.getRol(player) == "Zombie" then
				MapService.teleportToMap(player)
			end
		end
		InfectionService.enableTouch()
		if countdown("Round", Config.ROUND_TIME, check) then
			check(0)
		end
	end

	local humansLeft = InfectionService.getCounts()
	ReplicatedStorage:SetAttribute(Attributes.LAST_SURVIVOR, InfectionService.getLastSurvivorName())
	ReplicatedStorage:SetAttribute(Attributes.WINNER, winner or "Humanos")
	ReplicatedStorage:SetAttribute(Attributes.HUMANS_LEFT, humansLeft)
	InfectionService.endRound() -- se apaga el toque y se quitan Rol y brillos

	countdown("Results", Config.RESULTS_TIME, function()
		return false
	end)
	cleanupRound()
end

-- Fase actual (solo lectura para otros módulos).
function RoundService.getPhase(): Types.Phase
	return currentPhase
end

function RoundService.Init()
	ReplicatedStorage:SetAttribute(Attributes.PHASE, "Lobby")
	ReplicatedStorage:SetAttribute(Attributes.TIME_LEFT, 0)
	ReplicatedStorage:SetAttribute(Attributes.PLAYER_COUNT, 0)
	ReplicatedStorage:SetAttribute(Attributes.HUMANS_LEFT, 0)
	ReplicatedStorage:SetAttribute(Attributes.WINNER, "")
	ReplicatedStorage:SetAttribute(Attributes.LAST_SURVIVOR, "")
end

function RoundService.Start()
	task.spawn(function()
		while true do
			local ok, err = pcall(runCycle)
			if not ok then
				warn("[RoundService] error en el ciclo: " .. tostring(err))
				cleanupRound()
				task.wait(1)
			end
		end
	end)
end

return RoundService
