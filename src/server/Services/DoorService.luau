--!strict
-- DoorService: dueño de las puertas y puentes que se mueven (etiqueta "EventDoor") y de las
-- palancas que los activan (etiqueta "Lever"). MapEventService le pide abrir el grupo "Evento".
-- El servidor decide cuándo se abren y lo escribe en atributos de la pieza (OpenedAt, ClosesAt);
-- cada cliente dibuja el movimiento con esa hora (DoorController). Aquí la pieza solo salta a su
-- lugar al terminar de moverse, para no mandar un mensaje por cuadro.

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Workspace = game:GetService("Workspace")

local Attributes = require(ReplicatedStorage.Shared.Attributes)
local Config = require(ReplicatedStorage.Shared.Config)
local DoorRules = require(ReplicatedStorage.Shared.DoorRules)
local Pieces = require(ReplicatedStorage.Shared.Pieces)
local TransportRules = require(ReplicatedStorage.Shared.TransportRules)
local Trove = require(ReplicatedStorage.Packages.Trove)

local CharacterQuery = require(script.Parent.Parent.CharacterQuery)
local PlayerStateService = require(script.Parent.PlayerStateService)

type TroveObject = typeof(Trove.new())

type Door = {
	closed: CFrame, -- donde la puso el mapa
	openedAt: number?, -- nil = cerrada y quieta
	closesAt: number?,
	thread: thread?, -- espera para ponerla en su lugar
}

local DoorService = {}

local doors: { [BasePart]: Door } = {}
local levers: { [Instance]: TroveObject } = {}
local prompts: { [Instance]: ProximityPrompt } = {}
-- Grupos en uso o en recarga: el hilo que vuelve a encender sus palancas.
local groupTimers: { [string]: thread } = {}

-- Único lugar que cambia los tiempos de una puerta (tabla y atributos visibles).
local function setTimes(part: BasePart, door: Door, openedAt: number?, closesAt: number?)
	door.openedAt = openedAt
	door.closesAt = closesAt
	part:SetAttribute(Attributes.DOOR_OPENED_AT, openedAt)
	part:SetAttribute(Attributes.DOOR_CLOSES_AT, closesAt)
end

local function cancelThread(door: Door)
	local thread = door.thread
	if thread then
		door.thread = nil
		task.cancel(thread)
	end
end

local function waitUntil(serverTime: number)
	local remaining = serverTime - Workspace:GetServerTimeNow()
	while remaining > 0 do
		task.wait(remaining)
		remaining = serverTime - Workspace:GetServerTimeNow()
	end
end

-- Hilo de una puerta. En el servidor la puerta salta de un lado al otro a la mitad del
-- movimiento, que es cuando mejor coincide con la que ve cada jugador.
local function follow(part: BasePart, door: Door, openedAt: number, closesAt: number)
	local half = Config.DOOR_MOVE_TIME / 2
	if openedAt + half < closesAt then
		waitUntil(openedAt + half)
		local offset = Pieces.vector(part, "Offset", Vector3.new(0, part.Size.Y, 0))
		part.CFrame = door.closed + offset
	end
	waitUntil(closesAt + half)
	part.CFrame = door.closed
	waitUntil(closesAt + Config.DOOR_MOVE_TIME)
	door.thread = nil
	setTimes(part, door, nil, nil)
end

local function schedule(part: BasePart, door: Door, openedAt: number, closesAt: number)
	cancelThread(door)
	setTimes(part, door, openedAt, closesAt)
	door.thread = task.defer(follow, part, door, openedAt, closesAt)
end

local function openDoor(part: BasePart, door: Door, duration: number)
	local now = Workspace:GetServerTimeNow()
	-- Si ya se estaba moviendo, sigue desde donde va (sin brincos).
	local amount = DoorRules.rawAmount(now, door.openedAt, door.closesAt, Config.DOOR_MOVE_TIME)
	local closesAt = now + duration
	if door.closesAt and door.closesAt > now then
		closesAt = math.max(closesAt, door.closesAt) -- otra cosa la abrió por más tiempo
	end
	schedule(part, door, now - amount * Config.DOOR_MOVE_TIME, closesAt)
end

-- Deja la puerta cerrada de golpe (cambio de mapa).
local function resetDoor(part: BasePart, door: Door)
	cancelThread(door)
	part.CFrame = door.closed
	setTimes(part, door, nil, nil)
end

local function doorsOf(group: string): { BasePart }
	local list: { BasePart } = {}
	for _, instance in Pieces.inMap(Pieces.TAGS.EVENT_DOOR) do
		if instance:IsA("BasePart") and doors[instance] and Pieces.group(instance) == group then
			table.insert(list, instance)
		end
	end
	return list
end

-- ¿El mapa puesto tiene puertas de ese grupo?
function DoorService.hasGroup(group: string): boolean
	return #doorsOf(group) > 0
end

-- Abre las puertas de un grupo. Sin `duration`, cada una usa la suya. Devuelve los segundos
-- que tarda en cerrarse la última (0 si no hay puertas).
function DoorService.openGroup(group: string, duration: number?): number
	local longest = 0
	for _, part in doorsOf(group) do
		local own = Pieces.number(part, "Duration", Config.DOOR_DURATION)
		local seconds = math.clamp(duration or own, Config.DOOR_MOVE_TIME, 120)
		openDoor(part, doors[part], seconds)
		longest = math.max(longest, seconds)
	end
	return longest
end

-- Empieza a cerrar las puertas de un grupo (si están abiertas).
function DoorService.closeGroup(group: string)
	local now = Workspace:GetServerTimeNow()
	for _, part in doorsOf(group) do
		local door = doors[part]
		local openedAt, closesAt = door.openedAt, door.closesAt
		if openedAt and closesAt and closesAt > now then
			schedule(part, door, openedAt, now)
		end
	end
end

local function setGroupPrompts(group: string, enabled: boolean)
	for lever, prompt in prompts do
		if Pieces.group(lever) == group then
			prompt.Enabled = enabled
		end
	end
end

-- Alguien activó una palanca. El aviso lo manda su cliente, así que aquí se revisa todo.
local function pull(player: Player, lever: BasePart)
	local group = Pieces.group(lever)
	local mapa = Workspace:FindFirstChild("Mapa")
	if group == "" or groupTimers[group] or not mapa or not lever:IsDescendantOf(mapa) then
		return
	end
	local parts = CharacterQuery.getAlive(player)
	if not parts or not TransportRules.canUse(PlayerStateService.get(player)) then
		return
	end
	local distance = (parts.root.Position - lever.Position).Magnitude
	if distance > Config.LEVER_DISTANCE + Config.LEVER_DISTANCE_MARGIN then
		return
	end
	local seconds = DoorService.openGroup(group)
	if seconds <= 0 then
		return
	end
	-- Todas las palancas del grupo descansan juntas.
	setGroupPrompts(group, false)
	groupTimers[group] = task.delay(
		seconds + Config.DOOR_MOVE_TIME + Config.LEVER_COOLDOWN,
		function()
			groupTimers[group] = nil
			setGroupPrompts(group, true)
		end
	)
end

local function addDoor(instance: Instance)
	if not instance:IsA("BasePart") or doors[instance] then
		return
	end
	instance.Anchored = true
	doors[instance] = { closed = instance.CFrame, openedAt = nil, closesAt = nil, thread = nil }
	instance:SetAttribute(Attributes.DOOR_CLOSED, instance.CFrame)
end

local function removeDoor(instance: Instance)
	local door = doors[instance :: BasePart]
	if door then
		doors[instance :: BasePart] = nil
		cancelThread(door)
	end
end

local function addLever(instance: Instance)
	if not instance:IsA("BasePart") or levers[instance] then
		return
	end
	local trove = Trove.new()
	levers[instance] = trove
	local prompt = Instance.new("ProximityPrompt")
	prompt.Name = "LeverPrompt"
	prompt.ObjectText = "LEVER / PALANCA"
	prompt.ActionText = "PULL! / ¡ACTIVAR!"
	-- F e Y: la E y la X ya son de AGARRAR y RESCATAR. En táctil se toca el letrero.
	prompt.KeyboardKeyCode = Enum.KeyCode.F
	prompt.GamepadKeyCode = Enum.KeyCode.ButtonY
	prompt.HoldDuration = 0
	prompt.MaxActivationDistance = Config.LEVER_DISTANCE
	prompt.RequiresLineOfSight = false
	trove:Add(prompt)
	trove:Connect(prompt.Triggered, function(player: Player)
		pull(player, instance)
	end)
	prompts[instance] = prompt
	prompt.Parent = instance
end

local function removeLever(instance: Instance)
	local trove = levers[instance]
	if trove then
		levers[instance] = nil
		prompts[instance] = nil
		trove:Destroy()
	end
end

-- Al cambiar de mapa todo queda cerrado, también en el mapa que se guardó en ServerStorage.
local function resetAll()
	for part, door in doors do
		if door.openedAt then
			resetDoor(part, door)
		end
	end
	for _, thread in groupTimers do
		task.cancel(thread)
	end
	table.clear(groupTimers)
	for _, prompt in prompts do
		prompt.Enabled = true
	end
end

function DoorService.Start()
	Pieces.watch(Pieces.TAGS.EVENT_DOOR, addDoor, removeDoor)
	Pieces.watch(Pieces.TAGS.LEVER, addLever, removeLever)
	ReplicatedStorage:GetAttributeChangedSignal(Attributes.MAP):Connect(resetAll)
end

return DoorService
