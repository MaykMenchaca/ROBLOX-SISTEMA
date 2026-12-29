--!strict
-- RoundService: dueño del ciclo de fases (Lobby, Intermission, HeadStart, Round, Results).
-- Escribe el estado en atributos de ReplicatedStorage para que el cliente lo muestre.
-- Toda la lógica corre en el servidor; el cliente solo lee.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local Attributes = require(ReplicatedStorage.Shared.Attributes)
local Config = require(ReplicatedStorage.Shared.Config)
local MapRules = require(ReplicatedStorage.Shared.MapRules)
local Maps = require(ReplicatedStorage.Shared.Maps)
local RoundRules = require(ReplicatedStorage.Shared.RoundRules)
local StampedeRules = require(ReplicatedStorage.Shared.StampedeRules)
local Types = require(ReplicatedStorage.Shared.Types)
local GrabService = require(script.Parent.GrabService)
local HumanNpcService = require(script.Parent.HumanNpcService)
local InfectionService = require(script.Parent.InfectionService)
local MapService = require(script.Parent.MapService)
local MapVoteService = require(script.Parent.MapVoteService)
local MovementService = require(script.Parent.MovementService)
local PlayerStateService = require(script.Parent.PlayerStateService)
local RoundStatsService = require(script.Parent.RoundStatsService)
local StampedeService = require(script.Parent.StampedeService)

local Trove = require(ReplicatedStorage.Packages.Trove)

type TroveObject = typeof(Trove.new())

local REVEAL_ID = "Reveal" -- modificador que deja quietos a los zombies

local rng = Random.new()
local playerTroves: { [Player]: TroveObject } = {}

local RoundService = {}

-- Estado del módulo (la Task 5 lo usa desde este mismo archivo).
local currentPhase: Types.Phase = "Lobby"
local participants: { [Player]: true } = {}
-- Solo pruebas en Studio: este jugador empieza siempre como zombie (lo pone DevCommands).
local forcedZombie: Player? = nil
-- Modo de juego: el de la ronda actual, el de la última que empezó y el fijado en Studio.
local currentMode: Types.Mode = "Infection"
local lastMode: Types.Mode? = nil
local forcedMode: Types.Mode? = nil
-- Solo pruebas en Studio: la ronda empieza con un jugador y dura hasta que se acaba el tiempo.
local soloTest = false
-- Mapa de la última ronda (para no repetirlo) y el elegido por el dueño (nil = al azar).
local lastMap: string? = nil
local forcedMap: string? = nil
local revealing = false -- los zombies están quietos viendo las siluetas
local stampedeDone = false -- true cuando ya se jugaron todos los cruces

-- Único lugar que cambia el modo (variable y atributo visible).
local function setMode(mode: Types.Mode)
	currentMode = mode
	ReplicatedStorage:SetAttribute(Attributes.MODE, mode)
end

-- Único lugar que cambia la fase (variable y atributo visible).
local function setPhase(phase: Types.Phase)
	currentPhase = phase
	ReplicatedStorage:SetAttribute(Attributes.PHASE, phase)
end

local function minPlayers(): number
	return if soloTest then 1 else Config.MIN_PLAYERS
end

local function minStampedePlayers(): number
	return if soloTest then 1 else Config.STAMPEDE_MIN_PLAYERS
end

local function updatePlayerCount(): number
	local count = #Players:GetPlayers()
	ReplicatedStorage:SetAttribute(Attributes.PLAYER_COUNT, count)
	return count
end

-- Espera en el lobby hasta que haya suficientes jugadores.
local function waitForPlayers()
	setPhase("Lobby")
	while updatePlayerCount() < minPlayers() do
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

-- Posiciones de los humanos vivos en el mapa (para que el zombie aparezca lejos de ellos).
local function humanPositions(): { Vector3 }
	local positions: { Vector3 } = {}
	for player in participants do
		if InfectionService.getRol(player) == "Humano" then
			local root = player.Character and player.Character:FindFirstChild("HumanoidRootPart")
			if root and root:IsA("BasePart") then
				table.insert(positions, root.Position)
			end
		end
	end
	return positions
end

-- Lleva a un zombie al mapa, lejos de `avoid`, y suma su lugar para que no caigan juntos.
local function placeZombie(player: Player, avoid: { Vector3 })
	if MapService.teleportToMap(player, avoid) then
		local root = player.Character and player.Character:FindFirstChild("HumanoidRootPart")
		if root and root:IsA("BasePart") then
			table.insert(avoid, root.Position)
		end
	end
end

local function freezeZombie(player: Player)
	MovementService.add(player, REVEAL_ID, { walkOverride = 0, jumpOverride = 0 })
end

-- Final de la ventaja: los zombies ya están en el mapa, quietos, y ven dónde está cada humano.
local function startReveal(list: { Player })
	revealing = true
	local avoid = humanPositions()
	for _, player in list do
		if InfectionService.getRol(player) == "Zombie" then
			freezeZombie(player)
			-- En Estampida ya los colocó StampedeService.
			if currentMode == "Infection" then
				placeZombie(player, avoid)
			end
		end
	end
	ReplicatedStorage:SetAttribute(Attributes.REVEALING, true)
end

-- Se acabó: los zombies ya se mueven. Se puede llamar aunque no hubiera empezado.
local function endReveal()
	revealing = false
	ReplicatedStorage:SetAttribute(Attributes.REVEALING, nil)
	for player in participants do
		MovementService.remove(player, REVEAL_ID)
	end
end

-- Cierra la ronda y devuelve a todos al lobby.
local function cleanupRound()
	endReveal()
	HumanNpcService.endRound() -- antes de reaparecer a nadie: suelta a los que van cargados
	-- Primero los agarres: si el State se resetea con una sesión viva, la red de
	-- seguridad de GrabService convertiría a la víctima.
	GrabService.endRound()
	StampedeService.endRound()
	InfectionService.endRound()
	RoundStatsService.reset()
	PlayerStateService.resetAll()
	MovementService.clearAll()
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

-- Elige modo y mapa de la siguiente ronda y pone el mapa. Manda el que fijó el dueño, luego el
-- más votado (`voted`) y, si nadie votó, uno al azar. Se hace unos segundos antes de la ronda:
-- así el cliente lo anuncia y tiene ese tiempo para recibirlo.
local function prepareRound(voted: string?)
	local count = updatePlayerCount()
	local mode = StampedeRules.pickMode(lastMode, count, minStampedePlayers(), forcedMode)
	local mapId: string? = nil
	-- Ganó un mapa de Estampida pero se fue gente y ya no alcanza: se elige otro.
	if voted and #MapRules.votable({ voted }, Maps.modesOf, count, minStampedePlayers()) == 0 then
		voted = nil
	end
	local chosen = forcedMap or voted
	if chosen then
		mapId = chosen
		mode = MapRules.modeFor(Maps.modesOf(chosen), mode, count, minStampedePlayers())
	else
		mapId = MapRules.pick(
			MapService.listIds(),
			Maps.modesOf,
			mode,
			lastMap,
			function(a: number, b: number): number
				return rng:NextInteger(a, b)
			end
		)
	end
	local previous = MapService.getCurrentId()
	-- Sin mapa para ese modo se sigue con el que está puesto.
	if mapId and not MapService.load(mapId) then
		warn(`[RoundService] no existe el mapa {mapId}: se usa el que está puesto.`)
	end
	if MapService.getCurrentId() ~= previous then
		-- A quien recorría el mapa anterior se le acaba de ir el piso: vuelve al lobby.
		for _, player in Players:GetPlayers() do
			if MapService.isVisiting(player) then
				task.spawn(MapService.sendToLobby, player)
			end
		end
	end
	if mode == "Stampede" and not StampedeService.isAvailable() then
		mode = "Infection"
	end
	setMode(mode)
end

-- Mapas que se pueden votar con la gente que hay ahora.
local function votableMaps(): { string }
	return MapRules.votable(
		MapService.listIds(),
		Maps.modesOf,
		updatePlayerCount(),
		minStampedePlayers()
	)
end

-- Intermedio: primero se vota el mapa y, a `VOTE_CLOSE_TIME` segundos de empezar, se pone.
-- Devuelve false si se fue gente y ya no alcanza para jugar.
local function runIntermission(): boolean
	if forcedMap then
		prepareRound()
	else
		-- Modo sin decidir: depende del mapa que gane.
		ReplicatedStorage:SetAttribute(Attributes.MODE, "")
		MapVoteService.open(votableMaps())
	end
	local prepared = forcedMap ~= nil
	local enough = countdown("Intermission", Config.INTERMISSION_TIME, function(timeLeft: number)
		if not prepared and timeLeft <= Config.VOTE_CLOSE_TIME then
			prepared = true
			-- Cerrada antes de tiempo = el dueño fijó un mapa, y ya quedó puesto.
			if MapVoteService.isOpen() or forcedMap == nil then
				prepareRound(MapVoteService.close())
			end
		elseif MapVoteService.isOpen() then
			MapVoteService.updateOptions(votableMaps()) -- pudo entrar o irse gente
		end
		return updatePlayerCount() < minPlayers()
	end)
	if not enough then
		MapVoteService.close()
		setMode(currentMode)
	end
	return enough
end

-- Un ciclo completo: espera, intermedio, ventaja, ronda y resultados.
local function runCycle()
	waitForPlayers()
	if not runIntermission() then
		return
	end

	local list = Players:GetPlayers()
	if #list < minPlayers() then
		return
	end
	participants = {}
	for _, player in list do
		participants[player] = true
	end
	-- Pudo irse gente durante el intermedio.
	if currentMode == "Stampede" and #list < minStampedePlayers() then
		-- Un mapa que es solo de Estampida no sirve para Infección: se vuelve a votar.
		local modes = Maps.modesOf(MapService.getCurrentId())
		if not forcedMap and not MapRules.supports(modes, "Infection") then
			return
		end
		setMode("Infection")
	end
	lastMode = currentMode
	lastMap = MapService.getCurrentId()
	stampedeDone = false

	local zombieCount = RoundRules.countInitialZombies(#list, Config.INITIAL_ZOMBIE_STEPS)
	local zombies = RoundRules.pickZombies(list, zombieCount, function(a: number, b: number): number
		return rng:NextInteger(a, b)
	end)
	if soloTest then
		zombies = {}
	end
	if forcedZombie and participants[forcedZombie] then
		zombies = RoundRules.forceZombie(zombies, forcedZombie)
	end
	InfectionService.startRound(list, zombies)
	RoundStatsService.startRound(list)
	-- Nada del lobby (estados o modificadores) entra a la ronda; clearAll conserva las bases.
	PlayerStateService.resetAll()
	MovementService.clearAll()

	-- En Estampida coloca StampedeService a todos; si no puede, se juega Infección.
	if currentMode == "Stampede" and not StampedeService.startRound(list) then
		warn("[RoundService] La Estampida no pudo empezar: se juega Infección.")
		setMode("Infection")
		lastMode = currentMode
	end
	if currentMode == "Infection" then
		-- Los humanos van al mapa; el Paciente Cero se queda en el lobby.
		for _, player in list do
			if InfectionService.getRol(player) == "Humano" then
				MapService.teleportToMap(player)
			elseif MapService.isVisiting(player) then
				-- Estaba recorriendo el mapa: vuelve al lobby para no salir con ventaja.
				task.spawn(MapService.sendToLobby, player)
			end
		end
	end

	HumanNpcService.startRound()

	local winner: Types.Winner? = nil
	local function check(timeLeft: number): boolean
		local humans, zombiesLeft = InfectionService.getCounts()
		ReplicatedStorage:SetAttribute(Attributes.HUMANS_LEFT, humans)
		if soloTest then
			return false
		end
		-- En Estampida no gana nadie por reloj: manda si ya se jugaron los cruces.
		if currentMode == "Stampede" then
			winner = StampedeRules.getWinner(humans, zombiesLeft, stampedeDone)
		else
			winner = RoundRules.getWinner(humans, zombiesLeft, timeLeft)
		end
		return winner ~= nil
	end

	if
		countdown("HeadStart", Config.HEAD_START_TIME, function(timeLeft: number)
			if not revealing and timeLeft <= Config.REVEAL_TIME then
				startReveal(list)
			end
			return check(Config.ROUND_TIME)
		end)
	then
		endReveal()
		if currentMode == "Stampede" then
			-- Los cruces (y sus agarres) los lleva StampedeService; aquí solo se le
			-- presta la cuenta atrás y el chequeo de ganador.
			stampedeDone = StampedeService.runCrosses({
				countdown = function(seconds: number, isOver: () -> boolean): boolean
					local finished = countdown("Round", seconds, function()
						return isOver()
					end)
					if not finished then
						-- Cortado antes: que la pantalla no se quede con segundos de sobra.
						ReplicatedStorage:SetAttribute(Attributes.TIME_LEFT, 0)
					end
					return finished
				end,
				isOver = function(): boolean
					return check(0)
				end,
			})
			check(0)
		else
			GrabService.enable()
			if countdown("Round", Config.ROUND_TIME, check) then
				check(0)
			end
		end
	end

	endReveal() -- por si la ventaja se cortó antes de tiempo
	-- Se cierran los agarres YA (sin esperas desde el último check). endRound convierte
	-- a las víctimas cuyo tiempo ya venció y corta sin convertir los agarres a medias.
	GrabService.endRound()
	HumanNpcService.endRound()
	StampedeService.endRound()
	-- Se vuelve a contar: si esas conversiones dejaron 0 humanos, ganan los zombies.
	local humansLeft = InfectionService.getCounts()
	if humansLeft == 0 then
		winner = "Zombies"
	end
	ReplicatedStorage:SetAttribute(Attributes.LAST_SURVIVOR, InfectionService.getLastSurvivorName())
	ReplicatedStorage:SetAttribute(Attributes.WINNER, winner or "Humanos")
	ReplicatedStorage:SetAttribute(Attributes.HUMANS_LEFT, humansLeft)
	-- Premios ANTES de quitar los roles (getHumans los necesita). Si fallan, la ronda
	-- sigue y el jugador ve el texto del HUD.
	local ok, err =
		pcall(RoundStatsService.finishRound, winner or "Humanos", InfectionService.getHumans())
	if not ok then
		warn("[RoundService] premios fallaron:", err)
	end
	InfectionService.endRound() -- se quitan Rol y brillos
	PlayerStateService.resetAll()
	MovementService.clearAll()

	countdown("Results", Config.RESULTS_TIME, function()
		return false
	end)
	cleanupRound()
end

-- Al reaparecer: quien participa vuelve al mapa con el mismo bando.
local function onCharacterAdded(player: Player, character: Model)
	if not participants[player] then
		return
	end
	local root = character:WaitForChild("HumanoidRootPart", 5)
	if not root then
		return
	end
	task.wait() -- Roblox coloca al personaje en el SpawnLocation justo después de CharacterAdded
	if not participants[player] or player.Character ~= character then
		return
	end
	local rol = InfectionService.getRol(player)
	if currentMode == "Stampede" and (currentPhase == "HeadStart" or currentPhase == "Round") then
		StampedeService.respawn(player)
	elseif currentPhase == "Round" then
		-- El zombie reaparece lejos de los humanos; el humano, al azar.
		local avoid: { Vector3 }? = nil
		if rol == "Zombie" then
			avoid = humanPositions()
		end
		MapService.teleportToMap(player, avoid) -- puede devolver false; no pasa nada
	elseif currentPhase == "HeadStart" and rol == "Humano" then
		MapService.teleportToMap(player)
	elseif currentPhase == "HeadStart" and revealing then
		placeZombie(player, humanPositions())
	end
	if revealing and rol == "Zombie" then
		freezeZombie(player) -- el cuerpo nuevo no trae el freno
	end
end

-- Quien entra a mitad de ronda no se agrega a `participants`: espera en el lobby.
function RoundService.OnPlayerAdded(player: Player)
	local trove = Trove.new()
	playerTroves[player] = trove
	trove:Connect(player.CharacterAdded, function(character: Model)
		onCharacterAdded(player, character)
	end)
	if player.Character then
		task.spawn(onCharacterAdded, player, player.Character)
	end
end

-- Solo pruebas en Studio: fija (o quita con nil) quién empieza siempre como zombie.
-- En el juego publicado no hace nada y devuelve false.
function RoundService.setForcedZombie(player: Player?): boolean
	if not RunService:IsStudio() then
		return false
	end
	forcedZombie = player
	return true
end

-- Solo pruebas en Studio: fija (o quita con nil) el modo de las próximas rondas.
-- En el juego publicado no hace nada y devuelve false.
function RoundService.setForcedMode(mode: Types.Mode?): boolean
	if not RunService:IsStudio() then
		return false
	end
	forcedMode = mode
	return true
end

-- Solo pruebas en Studio: jugar una ronda completa con una sola persona.
-- En el juego publicado no hace nada y devuelve false.
function RoundService.setSoloTest(enabled: boolean): boolean
	if not RunService:IsStudio() then
		return false
	end
	soloTest = enabled
	return true
end

-- ¿Se puede cambiar de mapa ahora? Solo sin ronda en marcha.
function RoundService.canChangeMap(): boolean
	return currentPhase == "Lobby" or currentPhase == "Intermission"
end

-- Fija (o quita con nil) el mapa de las próximas rondas. Quien llama ya revisó el permiso.
-- Devuelve false si hay ronda o el mapa no existe. Quitarlo se puede siempre.
function RoundService.setForcedMap(id: string?): boolean
	if id and not RoundService.canChangeMap() then
		return false
	end
	if id and (not Maps.get(id) or not MapService.load(id)) then
		return false
	end
	forcedMap = id
	ReplicatedStorage:SetAttribute(Attributes.FORCED_MAP, id or "")
	-- Fijar un mapa en pleno intermedio cierra la votación. Quitarlo no la toca.
	if id and currentPhase == "Intermission" then
		MapVoteService.close()
		prepareRound()
	end
	return true
end

function RoundService.OnPlayerRemoving(player: Player)
	participants[player] = nil
	if forcedZombie == player then
		forcedZombie = nil
	end
	local trove = playerTroves[player]
	if trove then
		playerTroves[player] = nil
		trove:Destroy()
	end
end

function RoundService.Init()
	setPhase("Lobby")
	setMode("Infection")
	ReplicatedStorage:SetAttribute(Attributes.TIME_LEFT, 0)
	ReplicatedStorage:SetAttribute(Attributes.PLAYER_COUNT, 0)
	ReplicatedStorage:SetAttribute(Attributes.HUMANS_LEFT, 0)
	ReplicatedStorage:SetAttribute(Attributes.WINNER, "")
	ReplicatedStorage:SetAttribute(Attributes.LAST_SURVIVOR, "")
	ReplicatedStorage:SetAttribute(Attributes.FORCED_MAP, "")
end

function RoundService.Start()
	task.spawn(function()
		while true do
			local ok, err = pcall(runCycle)
			if not ok then
				warn("[RoundService] error en el ciclo: " .. tostring(err))
				-- pcall también aquí: si la limpieza falla, el hilo de rondas no debe morir.
				local okClean, cleanErr = pcall(cleanupRound)
				if not okClean then
					warn("[Atrapa al Humano] cleanupRound falló:", cleanErr)
				end
				task.wait(1)
			end
		end
	end)
end

return RoundService
