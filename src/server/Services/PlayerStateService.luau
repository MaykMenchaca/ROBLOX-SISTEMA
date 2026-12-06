--!strict
-- PlayerStateService: ÚNICO dueño del estado del jugador (atributo "State").
-- Estados: Libre, Agarrando, Atrapado, Aturdido, Inmune. El movimiento asociado
-- se pide a MovementService con un modificador de id "State".
-- Servicio pasivo (sin Init/Start): el bootstrap llama OnPlayerAdded/OnPlayerRemoving.

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Attributes = require(ReplicatedStorage.Shared.Attributes)
local Config = require(ReplicatedStorage.Shared.Config)
local PlayerStateRules = require(ReplicatedStorage.Shared.PlayerStateRules)
local Types = require(ReplicatedStorage.Shared.Types)

local Trove = require(ReplicatedStorage.Packages.Trove)

local MovementService = require(script.Parent.MovementService)

type TroveObject = typeof(Trove.new())

local STATE_MODIFIER_ID = "State"

-- Estados que terminan solos y vuelven a Libre (segundos).
local DURATIONS: { [Types.PlayerState]: number } = {
	Aturdido = Config.STUN_TIME,
	Inmune = Config.IMMUNITY_TIME,
}

local states: { [Player]: Types.PlayerState } = {}
local timers: { [Player]: thread } = {}
local playerTroves: { [Player]: TroveObject } = {}
local characterTroves: { [Player]: TroveObject } = {}

local PlayerStateService = {}

local function cancelTimer(player: Player)
	local timer = timers[player]
	if timer then
		timers[player] = nil
		task.cancel(timer)
	end
end

-- Único lugar que escribe states[player] y el atributo State.
local function setState(player: Player, state: Types.PlayerState)
	states[player] = state
	player:SetAttribute(Attributes.STATE, state)
	cancelTimer(player)

	local modifier = PlayerStateRules.movementFor(state, Config.STUN_SPEED_MULTIPLIER)
	if modifier then
		MovementService.add(player, STATE_MODIFIER_ID, modifier)
	else
		MovementService.remove(player, STATE_MODIFIER_ID)
	end

	local duration = DURATIONS[state]
	if duration then
		timers[player] = task.delay(duration, function()
			-- Se borra la referencia ANTES de cambiar de estado: así setState
			-- no cancela este mismo hilo.
			timers[player] = nil
			if states[player] == state then
				setState(player, "Libre")
			end
		end)
	end
end

function PlayerStateService.get(player: Player): Types.PlayerState
	return states[player] or "Libre"
end

function PlayerStateService.trySet(player: Player, state: Types.PlayerState): boolean
	local current = states[player]
	if current == nil or not PlayerStateRules.canTransition(current, state) then
		return false
	end
	setState(player, state)
	return true
end

-- Vuelve a Libre sin mirar las transiciones (muerte, reaparición, fin de ronda).
function PlayerStateService.reset(player: Player)
	if states[player] == nil then
		return
	end
	setState(player, "Libre")
end

function PlayerStateService.resetAll()
	local list: { Player } = {}
	for player in states do
		table.insert(list, player)
	end
	for _, player in list do
		PlayerStateService.reset(player)
	end
end

local function onCharacter(player: Player, character: Model)
	PlayerStateService.reset(player)

	local previous = characterTroves[player]
	if previous then
		characterTroves[player] = nil
		previous:Destroy()
	end
	local playerTrove = playerTroves[player]
	if not playerTrove then
		return
	end
	local characterTrove = Trove.new()
	characterTroves[player] = characterTrove

	task.spawn(function()
		local humanoid = character:WaitForChild("Humanoid", 5)
		-- Si mientras esperábamos cambió el personaje o salió el jugador, no conectar.
		if
			characterTroves[player] ~= characterTrove
			or not humanoid
			or not humanoid:IsA("Humanoid")
		then
			return
		end
		characterTrove:Connect(humanoid.Died, function()
			PlayerStateService.reset(player)
		end)
	end)
end

function PlayerStateService.OnPlayerAdded(player: Player)
	setState(player, "Libre")

	local trove = Trove.new()
	playerTroves[player] = trove
	trove:Connect(player.CharacterAdded, function(character: Model)
		onCharacter(player, character)
	end)

	local existing = player.Character
	if existing then
		task.spawn(onCharacter, player, existing)
	end
end

function PlayerStateService.OnPlayerRemoving(player: Player)
	cancelTimer(player)
	local characterTrove = characterTroves[player]
	if characterTrove then
		characterTroves[player] = nil
		characterTrove:Destroy()
	end
	local trove = playerTroves[player]
	if trove then
		playerTroves[player] = nil
		trove:Destroy()
	end
	states[player] = nil
end

return PlayerStateService
