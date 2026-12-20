--!strict
-- SprintService: dueño de la energía de correr (Stamina) y del atributo Sprinting.
-- El cliente solo pide "correr / dejar de correr" (un booleano); el servidor decide con
-- SprintRules, su propio reloj y el estado del jugador. La velocidad extra la aplica
-- MovementService con el modificador "Sprint" (aquí nunca se toca el Humanoid).
-- Los atributos Stamina y Sprinting solo se escriben aquí.

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Attributes = require(ReplicatedStorage.Shared.Attributes)
local Config = require(ReplicatedStorage.Shared.Config)
local RemoteNames = require(ReplicatedStorage.Shared.RemoteNames)
local SprintRules = require(ReplicatedStorage.Shared.SprintRules)
local Trove = require(ReplicatedStorage.Packages.Trove)

local CharacterQuery = require(script.Parent.Parent.CharacterQuery)
local Net = require(script.Parent.Parent.Net)
local MovementService = require(script.Parent.MovementService)
local PlayerStateService = require(script.Parent.PlayerStateService)

type TroveObject = typeof(Trove.new())
type PlayerData = {
	state: SprintRules.SprintState,
	-- El jugador mantiene apretado el botón (lo fija request): permite reanudar solo
	-- cuando el servidor cortó el sprint por cambio de fase, bando o estado.
	wants: boolean,
	trove: TroveObject,
}

-- Id del modificador de MovementService.
local SPRINT_ID = "Sprint"

local TUNING: SprintRules.SprintTuning = {
	drainTime = Config.SPRINT_DRAIN_TIME,
	regenDelay = Config.SPRINT_REGEN_DELAY,
	regenTime = Config.SPRINT_REGEN_TIME,
	minStart = Config.SPRINT_MIN_START,
}

local dataByPlayer: { [Player]: PlayerData } = {}

local SprintService = {}

-- Único lugar que escribe Stamina; solo si cambió el valor redondeado.
local function setStamina(player: Player, value: number)
	local rounded = SprintRules.rounded(value, Config.STAMINA_STEP)
	if player:GetAttribute(Attributes.STAMINA) ~= rounded then
		player:SetAttribute(Attributes.STAMINA, rounded)
	end
end

-- Único lugar que escribe Sprinting y el modificador de velocidad; solo si cambia.
-- Devuelve si el jugador quedó corriendo (false si MovementService rechazó el modificador).
local function setSprinting(player: Player, on: boolean): boolean
	if player:GetAttribute(Attributes.SPRINTING) == on then
		return on
	end
	if on then
		if
			not MovementService.add(
				player,
				SPRINT_ID,
				{ walkMultiplier = Config.SPRINT_MULTIPLIER }
			)
		then
			warn(`[SprintService] no se pudo aplicar la velocidad de correr a {player.Name}`)
			return false
		end
	else
		MovementService.remove(player, SPRINT_ID)
	end
	player:SetAttribute(Attributes.SPRINTING, on)
	return on
end

-- Único camino de escritura del estado: guarda, publica Sprinting y Stamina.
local function applyState(player: Player, data: PlayerData, newState: SprintRules.SprintState)
	if newState.sprinting and not setSprinting(player, true) then
		-- No se pudo correr: el estado vuelve a no-corriendo (sin tocar la energía).
		newState = table.clone(newState)
		newState.sprinting = false
	elseif not newState.sprinting then
		setSprinting(player, false)
	end
	data.state = newState
	setStamina(player, newState.stamina)
end

local function canSprintNow(player: Player): boolean
	return SprintRules.canSprint(
		PlayerStateService.get(player),
		CharacterQuery.getAlive(player) ~= nil
	)
end

-- Si corre y ya no puede (cambió su estado o murió), suelta el botón.
local function stopIfCannot(player: Player, data: PlayerData)
	if data.state.sprinting and not canSprintNow(player) then
		applyState(player, data, SprintRules.press(data.state, false, TUNING))
	end
end

-- Energía llena y sin correr (personaje nuevo, cambio de bando o de fase).
function SprintService.refill(player: Player)
	local data = dataByPlayer[player]
	if not data then
		return
	end
	applyState(player, data, SprintRules.full())
end

-- Llena la energía sin cortar el sprint (power-up Rayo).
function SprintService.topUp(player: Player)
	local data = dataByPlayer[player]
	if not data then
		return
	end
	applyState(player, data, SprintRules.topUp(data.state))
end

-- Vacía la energía y corta el sprint; no recarga durante `seconds` (rugido del zombie).
function SprintService.exhaust(player: Player, seconds: number)
	local data = dataByPlayer[player]
	if not data then
		return
	end
	applyState(player, data, SprintRules.exhaust(seconds))
end

-- Pedido del cliente: correr (true) o dejar de correr (false).
function SprintService.request(player: Player, on: unknown)
	if typeof(on) ~= "boolean" then
		return
	end
	local data = dataByPlayer[player]
	if not data then
		return
	end
	data.wants = on
	if on and not canSprintNow(player) then
		return
	end
	applyState(player, data, SprintRules.press(data.state, on, TUNING))
end

local function tick(dt: number)
	for player, data in dataByPlayer do
		stopIfCannot(player, data)
		-- Reanuda si el jugador sigue apretando y el corte no fue por quedarse sin energía.
		if
			data.wants
			and not data.state.sprinting
			and not data.state.locked
			and canSprintNow(player)
		then
			applyState(player, data, SprintRules.press(data.state, true, TUNING))
		end
		local state = data.state
		if state.sprinting or state.stamina < 1 or state.waitLeft > 0 then
			applyState(player, data, SprintRules.step(state, dt, TUNING))
		end
	end
end

function SprintService.Start()
	Net.on(
		RemoteNames.REQUEST_SPRINT,
		Config.SPRINT_MAX_PER_SECOND,
		function(player: Player, on: unknown)
			SprintService.request(player, on)
		end
	)

	-- Al cambiar de fase todos empiezan con la energía llena.
	ReplicatedStorage:GetAttributeChangedSignal(Attributes.PHASE):Connect(function()
		for player in dataByPlayer do
			SprintService.refill(player)
		end
	end)

	task.spawn(function()
		local last = os.clock()
		while true do
			task.wait(Config.SPRINT_TICK)
			local now = os.clock()
			local dt = now - last
			last = now
			local ok, problem = pcall(tick, dt)
			if not ok then
				warn(`[SprintService] falló el tick: {tostring(problem)}`)
			end
		end
	end)
end

function SprintService.OnPlayerAdded(player: Player)
	if dataByPlayer[player] then
		return
	end
	-- Shift ahora es correr, así que se apaga el shift-lock de Roblox
	-- (la cámara al hombro llega con la mira de la pistola).
	player.DevEnableMouseLock = false

	local trove = Trove.new()
	local data: PlayerData = { state = SprintRules.full(), wants = false, trove = trove }
	dataByPlayer[player] = data

	trove:Connect(player.CharacterAdded, function()
		SprintService.refill(player)
	end)
	trove:Connect(player:GetAttributeChangedSignal(Attributes.ROL), function()
		SprintService.refill(player)
	end)
	trove:Connect(player:GetAttributeChangedSignal(Attributes.STATE), function()
		stopIfCannot(player, data)
	end)

	player:SetAttribute(Attributes.STAMINA, 1)
	player:SetAttribute(Attributes.SPRINTING, false)
end

function SprintService.OnPlayerRemoving(player: Player)
	local data = dataByPlayer[player]
	if not data then
		return
	end
	dataByPlayer[player] = nil
	data.trove:Destroy()
end

return SprintService
