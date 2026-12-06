--!strict
-- MovementService: ÚNICO dueño de la velocidad y el salto del personaje.
-- Combina la base (humano/zombie) con modificadores temporales (aturdimiento, etc.).
-- Servicio pasivo: otros servicios lo llaman; el arranque (init.server) conecta OnPlayerAdded/Removing.

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Config = require(ReplicatedStorage.Shared.Config)
local MovementRules = require(ReplicatedStorage.Shared.MovementRules)
local Types = require(ReplicatedStorage.Shared.Types)

local Trove = require(ReplicatedStorage.Packages.Trove)

type TroveObject = typeof(Trove.new())
type Modifier = MovementRules.Modifier

type PlayerData = {
	base: Types.MovementBase?,
	modifiers: { [string]: Modifier },
	timers: { [string]: thread },
	walk: number,
	jump: number,
	trove: TroveObject,
	characterTrove: TroveObject,
	humanoid: Humanoid?,
	warned: boolean,
	applying: boolean,
}

local TOLERANCE = 0.001

local dataByPlayer: { [Player]: PlayerData } = {}

local MovementService = {}

-- Velocidad base según el tipo de jugador (nil = humano).
local function baseWalk(base: Types.MovementBase?): number
	if base == "PacienteCero" then
		return Config.ZOMBIE_SPEED_PATIENT_ZERO
	elseif base == "Convertido" then
		return Config.ZOMBIE_SPEED_CONVERTED
	end
	return Config.HUMAN_WALK_SPEED
end

-- Único lugar que escribe el Humanoid.
local function apply(player: Player)
	local data = dataByPlayer[player]
	if not data then
		return
	end
	local walk, jump = MovementRules.compute(
		baseWalk(data.base),
		Config.BASE_JUMP_HEIGHT,
		data.modifiers,
		Config.MAX_WALK_SPEED
	)
	data.walk = walk
	data.jump = jump
	local humanoid = data.humanoid
	if humanoid and humanoid.Health > 0 then
		data.applying = true
		humanoid.UseJumpPower = false
		humanoid.WalkSpeed = walk
		humanoid.JumpHeight = jump
		data.applying = false
	end
end

local function cancelTimer(data: PlayerData, id: string)
	local timer = data.timers[id]
	if timer then
		data.timers[id] = nil
		task.cancel(timer)
	end
end

local function cancelAllTimers(data: PlayerData)
	for id in data.timers do
		cancelTimer(data, id)
	end
end

local function onCharacterAdded(player: Player, character: Model)
	local data = dataByPlayer[player]
	if not data then
		return
	end
	data.characterTrove:Clean()
	data.humanoid = nil
	-- Personaje nuevo: ningún modificador del anterior sobrevive (antes de esperar).
	data.modifiers = {}
	cancelAllTimers(data)

	local humanoid = character:WaitForChild("Humanoid", 5)
	if not humanoid or not humanoid:IsA("Humanoid") then
		warn("[MovementService] no llegó el Humanoid de " .. player.Name)
		return
	end
	-- Puede haber cambiado el personaje o salido el jugador durante la espera.
	if player.Character ~= character or dataByPlayer[player] ~= data then
		return
	end

	-- Otra llamada ya configuró este mismo Humanoid (CharacterAdded + task.spawn).
	if data.humanoid == humanoid then
		return
	end
	data.humanoid = humanoid

	-- Al morir se pierden todos los modificadores.
	data.characterTrove:Connect(humanoid.Died, function()
		data.modifiers = {}
		cancelAllTimers(data)
		apply(player)
	end)

	-- Guardia de doble dueño: si otro script cambia los valores, avisa y los restaura.
	local function onForeignChange()
		local current = dataByPlayer[player]
		if not current or current.applying then
			return
		end
		if
			math.abs(humanoid.WalkSpeed - current.walk) > TOLERANCE
			or math.abs(humanoid.JumpHeight - current.jump) > TOLERANCE
		then
			if not current.warned then
				current.warned = true
				warn(
					"[MovementService] otro script cambió la velocidad de "
						.. player.Name
						.. ": solo MovementService puede (doble dueño)"
				)
			end
			task.defer(apply, player)
		end
	end
	data.characterTrove:Connect(humanoid:GetPropertyChangedSignal("WalkSpeed"), onForeignChange)
	data.characterTrove:Connect(humanoid:GetPropertyChangedSignal("JumpHeight"), onForeignChange)

	apply(player)
end

function MovementService.OnPlayerAdded(player: Player)
	if dataByPlayer[player] then
		return
	end
	local trove = Trove.new()
	local data: PlayerData = {
		base = nil,
		modifiers = {},
		timers = {},
		walk = 0,
		jump = 0,
		trove = trove,
		characterTrove = Trove.new(),
		humanoid = nil,
		warned = false,
		applying = false,
	}
	dataByPlayer[player] = data
	apply(player) -- calcula los valores esperados aunque aún no haya personaje

	trove:Connect(player.CharacterAdded, function(character)
		onCharacterAdded(player, character)
	end)
	local character = player.Character
	if character then
		task.spawn(onCharacterAdded, player, character)
	end
end

function MovementService.OnPlayerRemoving(player: Player)
	local data = dataByPlayer[player]
	if not data then
		return
	end
	dataByPlayer[player] = nil
	cancelAllTimers(data)
	data.trove:Destroy()
	data.characterTrove:Destroy()
end

function MovementService.setBase(player: Player, base: Types.MovementBase?)
	local data = dataByPlayer[player]
	if not data then
		return
	end
	data.base = base
	apply(player)
end

-- Añade (o reemplaza) un modificador. `duration` en segundos; nil = hasta que se quite.
function MovementService.add(
	player: Player,
	id: string,
	modifier: Modifier,
	duration: number?
): boolean
	local data = dataByPlayer[player]
	if not data then
		return false
	end
	if not MovementRules.isValidModifier(modifier) then
		warn("[MovementService] modificador inválido '" .. id .. "' para " .. player.Name)
		return false
	end
	if duration ~= nil then
		if
			typeof(duration) ~= "number"
			or duration ~= duration
			or duration <= 0
			or duration == math.huge
		then
			warn("[MovementService] duración inválida para '" .. id .. "'")
			return false
		end
	end

	cancelTimer(data, id)
	data.modifiers[id] = table.clone(modifier)
	if duration ~= nil then
		data.timers[id] = task.delay(duration, function()
			data.timers[id] = nil
			data.modifiers[id] = nil
			apply(player)
		end)
	end
	apply(player)
	return true
end

function MovementService.remove(player: Player, id: string)
	local data = dataByPlayer[player]
	if not data then
		return
	end
	cancelTimer(data, id)
	data.modifiers[id] = nil
	apply(player)
end

-- Quita los modificadores de todos los jugadores; conserva la base.
function MovementService.clearAll()
	for player, data in dataByPlayer do
		cancelAllTimers(data)
		data.modifiers = {}
		apply(player)
	end
end

function MovementService.getWalkSpeed(player: Player): number
	local data = dataByPlayer[player]
	return if data then data.walk else 0
end

function MovementService.getJumpHeight(player: Player): number
	local data = dataByPlayer[player]
	return if data then data.jump else 0
end

return MovementService
