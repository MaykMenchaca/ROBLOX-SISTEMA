--!strict
-- Correr con la palanca en pantallas táctiles (como en los juegos de disparos de celular).
-- Módulo de apoyo de SprintController: aquí solo se mira el dedo y se dibuja el candado.
-- No reemplaza la palanca de Roblox: sigue el MISMO dedo y avisa cuando sube lo suficiente.
-- Con el candado puesto, el personaje avanza solo hacia donde mira la cámara; se quita al
-- volver a tocar la zona de la palanca.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local UserInputService = game:GetService("UserInputService")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Config = require(Shared:WaitForChild("Config"))
local StickRules = require(Shared:WaitForChild("StickRules"))

local UiTheme = require(script.Parent.UiTheme)

local Colors = UiTheme.Colors

local AUTO_RUN_STEP = "SprintAutoRun"
local FORWARD = Vector3.new(0, 0, -1) -- "adelante" visto desde la cámara
-- Cuadros donde Roblox escucha la palanca (según el tipo de control que use el jugador).
local STICK_FRAMES = { "DynamicThumbstickFrame", "ThumbstickFrame", "ClassicThumbstickFrame" }
local SMALL_SCREEN = 500 -- lado corto hasta el que la pantalla cuenta como "chica" (px)
local LARGE_SCALE = 1.5 -- en tabletas todo queda un poco más lejos
local MARKER_SIZE = 46 -- lado del candado (px)
local MARKER_MARGIN = 34 -- espacio que se deja arriba de la pantalla (px)
local SHOW_AFTER = 6 -- el candado aparece al mover el dedo esto (px)

local SprintStick = {}

local gui: ScreenGui? = nil
local marker: Frame? = nil
local markerStroke: UIStroke? = nil
local markerLabel: TextLabel? = nil
local lockParts: { Frame } = {}
local lockStroke: UIStroke? = nil

local enabled = false
local blocked = false -- la tienda está abierta: tapa la palanca
local blockers: { [string]: true } = {} -- paneles abiertos que la tapan
local notify: ((wants: boolean) -> ())? = nil
local wants = false
local touch: InputObject? = nil -- el dedo que mueve la palanca
local touchStart = Vector2.zero
local tuning: StickRules.StickTuning = { run = math.huge, lock = math.huge }
local zone: StickRules.Zone = "Walk"
local locked = false

local function toVector2(position: Vector3): Vector2
	return Vector2.new(position.X, position.Y)
end

local function setWants(on: boolean)
	if wants == on then
		return
	end
	wants = on
	local callback = notify
	if callback then
		callback(on)
	end
end

-- Zona de la palanca que se ve ahora mismo (nil en PC o con otro tipo de control).
local function stickFrame(): GuiObject?
	local playerGui = Players.LocalPlayer:FindFirstChildOfClass("PlayerGui")
	local touchGui = playerGui and playerGui:FindFirstChild("TouchGui")
	local controls = touchGui and touchGui:FindFirstChild("TouchControlFrame")
	if not controls then
		return nil
	end
	for _, name in STICK_FRAMES do
		local frame = controls:FindFirstChild(name)
		if frame and frame:IsA("GuiObject") and frame.Visible then
			return frame
		end
	end
	return nil
end

local function contains(object: GuiObject, position: Vector2): boolean
	local corner, size = object.AbsolutePosition, object.AbsoluteSize
	return position.X >= corner.X
		and position.Y >= corner.Y
		and position.X <= corner.X + size.X
		and position.Y <= corner.Y + size.Y
end

-- ¿Hay un botón nuestro ahí? (por ejemplo, TIENDA cae dentro de la zona de la palanca)
local function isOnButton(position: Vector2): boolean
	local playerGui = Players.LocalPlayer:FindFirstChildOfClass("PlayerGui")
	if not playerGui then
		return false
	end
	local touchGui = playerGui:FindFirstChild("TouchGui")
	for _, object in playerGui:GetGuiObjectsAtPosition(position.X, position.Y) do
		if object:IsA("GuiButton") and not (touchGui and object:IsDescendantOf(touchGui)) then
			return true
		end
	end
	return false
end

-- Pinta el candado según la zona: apagado, corriendo o puesto.
local function draw()
	local frame, stroke, label = marker, markerStroke, markerLabel
	if not frame or not stroke or not label then
		return
	end
	local active = locked or zone == "Lock"
	local color = if active
		then Colors.Zombie
		elseif zone == "Run" then Colors.Yellow
		else Colors.Muted
	frame.BackgroundColor3 = if active then Colors.Zombie else Colors.Panel
	frame.BackgroundTransparency = if active then 0.1 else 0.35
	stroke.Color = color
	label.TextColor3 = color
	label.Text = if active then "SIGUE CORRIENDO" elseif zone == "Run" then "¡CORRE!" else "CORRER"
	local ink = if active then Colors.Outline else color
	for _, part in lockParts do
		part.BackgroundColor3 = ink
	end
	local shackle = lockStroke
	if shackle then
		shackle.Color = ink
	end
end

local function setMarkerVisible(visible: boolean)
	local frame = marker
	if frame then
		frame.Visible = visible
	end
end

-- Pone el candado arriba de donde empezó el dedo.
local function placeMarker()
	local screen, frame = gui, marker
	if not screen or not frame then
		return
	end
	local center = touchStart - screen.AbsolutePosition - Vector2.new(0, tuning.lock)
	frame.Position = UDim2.fromOffset(center.X, center.Y)
end

local function stopAutoRun()
	if not locked then
		return
	end
	locked = false
	RunService:UnbindFromRenderStep(AUTO_RUN_STEP)
end

-- Avanza solo. Va justo después de los controles de Roblox, que sin dedo mandan "quieto".
local function startAutoRun()
	if locked then
		return
	end
	locked = true
	RunService:BindToRenderStep(AUTO_RUN_STEP, Enum.RenderPriority.Input.Value + 1, function()
		Players.LocalPlayer:Move(FORWARD, true)
	end)
end

-- Suelta todo: deja de correr y esconde el candado.
function SprintStick.cancel()
	stopAutoRun()
	touch = nil
	zone = "Walk"
	setMarkerVisible(false)
	draw()
	setWants(false)
end

-- Se apaga mientras no se puede correr (atrapado, muerto o en los resultados).
function SprintStick.setEnabled(on: boolean)
	if enabled == on then
		return
	end
	enabled = on
	if not on then
		-- Si el dedo sigue en la palanca se recuerda: al liberarse vuelve a correr.
		local current = touch
		SprintStick.cancel()
		touch = current
	end
end

-- Mientras la tienda esté abierta, un dedo sobre el panel no debe contar como palanca.
-- Cada panel usa su propio `owner`: cerrar uno no quita el bloqueo del otro.
function SprintStick.setBlocked(on: boolean, owner: string)
	blockers[owner] = if on then true else nil
	blocked = next(blockers) ~= nil
	if on then
		SprintStick.cancel()
	end
end

local function onBegan(input: InputObject)
	if blocked then
		return
	end
	if input.UserInputType ~= Enum.UserInputType.Touch or touch or not enabled then
		return
	end
	local position = toVector2(input.Position)
	local frame = stickFrame()
	local onMarker = locked and marker ~= nil and contains(marker, position)
	if not onMarker and not (frame and contains(frame, position)) then
		return
	end
	if isOnButton(position) then
		return
	end
	SprintStick.cancel() -- tocar la palanca quita el candado

	local screen = gui
	if not screen then
		return
	end
	touch = input
	touchStart = position
	local size = screen.AbsoluteSize
	local scale = if math.min(size.X, size.Y) <= SMALL_SCREEN then 1 else LARGE_SCALE
	tuning = StickRules.tuningFor(
		Config.STICK_RUN_DISTANCE,
		Config.STICK_LOCK_DISTANCE,
		scale,
		position.Y - screen.AbsolutePosition.Y - MARKER_MARGIN
	)
	placeMarker()
end

local function onChanged(input: InputObject)
	if input ~= touch or not enabled then
		return
	end
	local offset = toVector2(input.Position) - touchStart
	if offset.Magnitude >= SHOW_AFTER then
		setMarkerVisible(true)
	end
	local newZone = StickRules.zone(offset, zone, tuning)
	if newZone ~= zone then
		zone = newZone
		draw()
		setWants(zone ~= "Walk")
	end
end

local function onEnded(input: InputObject)
	if input ~= touch then
		return
	end
	if zone == "Lock" then
		touch = nil
		startAutoRun()
		draw()
	else
		SprintStick.cancel()
	end
end

-- Candado dibujado con cuadros: el arco (solo borde) y el cuerpo.
local function createMarker(parent: ScreenGui)
	local frame = Instance.new("Frame")
	frame.Name = "RunLock"
	frame.AnchorPoint = Vector2.new(0.5, 0.5)
	frame.Size = UDim2.fromOffset(MARKER_SIZE, MARKER_SIZE)
	frame.BorderSizePixel = 0
	frame.Visible = false
	UiTheme.corner(frame, UiTheme.Radius.Round)
	markerStroke = UiTheme.stroke(frame, Colors.Muted, 2)

	local shackle = Instance.new("Frame")
	shackle.Name = "Shackle"
	shackle.AnchorPoint = Vector2.new(0.5, 0)
	shackle.Position = UDim2.fromScale(0.5, 0.24)
	shackle.Size = UDim2.fromScale(0.24, 0.34)
	shackle.BackgroundTransparency = 1
	UiTheme.corner(shackle, UiTheme.Radius.Pill)
	lockStroke = UiTheme.stroke(shackle, Colors.Muted, 3)
	shackle.Parent = frame

	local body = Instance.new("Frame")
	body.Name = "Body"
	body.AnchorPoint = Vector2.new(0.5, 0)
	body.Position = UDim2.fromScale(0.5, 0.46)
	body.Size = UDim2.fromScale(0.42, 0.3)
	body.BorderSizePixel = 0
	UiTheme.corner(body, UDim.new(0.2, 0))
	body.Parent = frame
	table.insert(lockParts, body)

	local label = UiTheme.label("Text", "CORRER", Colors.Muted, 13, UiTheme.Fonts.Heavy)
	label.AnchorPoint = Vector2.new(0, 0.5)
	label.Position = UDim2.new(1, 8, 0.5, 0)
	label.Size = UDim2.fromOffset(120, 16)
	label.TextXAlignment = Enum.TextXAlignment.Left
	UiTheme.textOutline(label, Colors.Outline, 1.5)
	label.Parent = frame

	frame.Parent = parent
	marker = frame
	markerLabel = label
	draw()
end

-- `onWants` recibe true al empezar a pedir correr y false al dejar de hacerlo.
function SprintStick.start(playerGui: Instance, onWants: (wants: boolean) -> ())
	notify = onWants
	local screen = UiTheme.screenGui("SprintStick", 1)
	createMarker(screen)
	screen.Parent = playerGui
	gui = screen

	UserInputService.InputBegan:Connect(onBegan)
	UserInputService.InputChanged:Connect(onChanged)
	UserInputService.InputEnded:Connect(onEnded)
end

return SprintStick
