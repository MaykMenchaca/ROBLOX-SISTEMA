--!strict
-- Modo apuntar (cliente): con la pistola de agua en ronda, la cámara pasa sobre el hombro,
-- aparece una cruz en el centro de la pantalla y el personaje gira con la cámara.
-- Aquí también se calcula hacia dónde apunta la cruz: esa dirección se manda al servidor
-- al disparar (el servidor la valida; el cliente solo manda su intención).
-- Único dueño de UserGameSettings.RotationType y de Mouse.MouseBehavior en el cliente.
-- Solo mientras se apunta hay un paso por cuadro: reaplica CameraRelative (y en PC, en la ronda, el ratón al centro).

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local TweenService = game:GetService("TweenService")
local UserInputService = game:GetService("UserInputService")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local AimRules = require(Shared:WaitForChild("AimRules"))
local Attributes = require(Shared:WaitForChild("Attributes"))
local Config = require(Shared:WaitForChild("Config"))
local Trove = require(ReplicatedStorage:WaitForChild("Packages"):WaitForChild("Trove"))

local AnimationPlayer = require(script.Parent.Parent.AnimationPlayer)
local CameraRig = require(script.Parent.Parent.CameraRig)
local UiTheme = require(script.Parent.Parent.UiTheme)

type TroveObject = typeof(Trove.new())

local Colors = UiTheme.Colors

local AIM_STEP = "AimStep"
local AIM_MIN_ZOOM = 4 -- zoom mínimo mientras se apunta (studs): evita la primera persona
local CROSSHAIR_BOX = 28 -- caja de la cruz (px)
local BAR_LENGTH = 8 -- largo de cada rayita (px)
local BAR_THICKNESS = 2 -- grosor de cada rayita (px)
local DOT_SIZE = 4 -- punto del centro (px)
local MIN_AIM_LENGTH = 0.01 -- debajo de esto no hay dirección útil
local HIT_MARKER_BOX = 24 -- caja de la X de acierto (px)
local HIT_MARKER_BAR = Vector2.new(18, 3) -- largo y grosor de cada barra de la X (px)
local HIT_MARKER_START_SCALE = 0.6
local HIT_MARKER_END_SCALE = 1.2
local HIT_MARKER_TIME = 0.3 -- segundos
local HIT_MARKER_TWEEN =
	TweenInfo.new(HIT_MARKER_TIME, Enum.EasingStyle.Quad, Enum.EasingDirection.Out)

local AimController = {}

local crosshair: ScreenGui? = nil
local hitMarker: Frame? = nil -- la X de acierto (dentro de la cruz)
local hitMarkerScale: UIScale? = nil
local hitMarkerTweens: { Tween } = {}
local aimingTrove: TroveObject? = nil -- nil = no se está apuntando
local characterTrove: TroveObject? = nil -- conexiones del personaje actual
-- false desde CharacterAdded hasta que el Humanoid existe: así el hombro no lo borra CameraRig.reset.
local characterReady = false

-- ¿Ahora toca apuntar? Mismas reglas puras que usa el servidor, y el personaje vivo.
local function shouldAim(): boolean
	local player = Players.LocalPlayer
	local humanoid = player.Character and player.Character:FindFirstChildOfClass("Humanoid")
	if not humanoid or humanoid.Health <= 0 then
		return false
	end
	return AimRules.isAimMode(
		ReplicatedStorage:GetAttribute(Attributes.PHASE) :: string?,
		player:GetAttribute(Attributes.ROL) :: string?,
		player:GetAttribute(Attributes.HUMAN_SKILL) :: string?,
		player:GetAttribute(Attributes.STATE) :: string?,
		player:GetAttribute(Attributes.TRIAL_SKILL) :: string?
	)
end

local function enterAim()
	local trove = Trove.new()
	aimingTrove = trove

	-- La pose de apuntar se mantiene mientras se apunta; al salir se detiene (en el Trove).
	AnimationPlayer.play("WaterAim", true)
	trove:Add(function()
		AnimationPlayer.stop("WaterAim")
	end)

	CameraRig.setShoulder(Config.AIM_SHOULDER_OFFSET)
	trove:Add(function()
		CameraRig.setShoulder(Vector3.zero)
	end)

	-- El personaje gira con la cámara; se guarda el ajuste del jugador para devolverlo.
	local settings = UserSettings():GetService("UserGameSettings")
	local previousRotation = settings.RotationType
	settings.RotationType = Enum.RotationType.CameraRelative
	trove:Add(function()
		settings.RotationType = previousRotation
	end)

	-- Sin primera persona mientras se apunta: ahí el desplazamiento al hombro se rompe.
	local player = Players.LocalPlayer
	local previousMinZoom = player.CameraMinZoomDistance
	if previousMinZoom < AIM_MIN_ZOOM then
		player.CameraMinZoomDistance = AIM_MIN_ZOOM
	end
	trove:Add(function()
		player.CameraMinZoomDistance = previousMinZoom
	end)

	local gui = crosshair
	if gui then
		gui.Enabled = true
		trove:Add(function()
			gui.Enabled = false
		end)
	end

	-- Paso por cuadro (después de la cámara) mientras se apunta: el PlayerModule vuelve a
	-- poner MovementRelative al entrar o salir de primera persona, así que se reaplica
	-- CameraRelative. Con ratón también se bloquea el cursor al centro, pero solo en la ronda:
	-- al practicar en el lobby (sin bando) queda libre para poder abrir la tienda.
	local hasMouse = UserInputService.MouseEnabled
	RunService:BindToRenderStep(AIM_STEP, Enum.RenderPriority.Camera.Value + 1, function()
		if settings.RotationType ~= Enum.RotationType.CameraRelative then
			settings.RotationType = Enum.RotationType.CameraRelative
		end
		if hasMouse and player:GetAttribute(Attributes.ROL) ~= nil then
			UserInputService.MouseBehavior = Enum.MouseBehavior.LockCenter
		end
	end)
	trove:Add(function()
		RunService:UnbindFromRenderStep(AIM_STEP)
		if hasMouse then
			UserInputService.MouseBehavior = Enum.MouseBehavior.Default
		end
	end)
end

local function exitAim()
	local trove = aimingTrove
	if trove then
		aimingTrove = nil
		trove:Clean()
	end
end

local function refresh()
	local wanted = characterReady and shouldAim()
	if wanted and not aimingTrove then
		enterAim()
	elseif not wanted and aimingTrove then
		exitAim()
	end
end

function AimController.isAiming(): boolean
	return aimingTrove ~= nil
end

-- Dirección (unitaria) desde el personaje hacia lo que señala la cruz; nil si no se apunta.
function AimController.getAimDirection(): Vector3?
	if not aimingTrove then
		return nil
	end
	local camera = workspace.CurrentCamera
	local character = Players.LocalPlayer.Character
	local root = character and character:FindFirstChild("HumanoidRootPart")
	if not camera or not character or not root or not root:IsA("BasePart") then
		return nil
	end

	local viewport = camera.ViewportSize
	local ray = camera:ViewportPointToRay(viewport.X / 2, viewport.Y / 2)
	-- El rayo empieza a la altura del personaje: no choca con nada entre la cámara y él.
	local start = ray.Origin
		+ ray.Direction * math.max(0, (root.Position - ray.Origin):Dot(ray.Direction))

	local params = RaycastParams.new()
	params.FilterType = Enum.RaycastFilterType.Exclude
	params.FilterDescendantsInstances = { character }
	params.RespectCanCollide = true -- igual que el servidor: las zonas invisibles no desvían la mira
	local result = workspace:Raycast(start, ray.Direction * Config.AIM_RAY_LENGTH, params)
	local point = if result then result.Position else start + ray.Direction * Config.AIM_RAY_LENGTH

	local offset = point - root.Position
	if offset.Magnitude < MIN_AIM_LENGTH then
		return nil
	end
	return offset.Unit
end

-- Una rayita de la cruz con borde oscuro.
local function bar(parent: Frame, anchor: Vector2, position: UDim2, size: UDim2)
	local frame = Instance.new("Frame")
	frame.Name = "Bar"
	frame.AnchorPoint = anchor
	frame.Position = position
	frame.Size = size
	frame.BackgroundColor3 = Colors.White
	frame.BorderSizePixel = 0
	UiTheme.stroke(frame, Colors.Outline, 1)
	frame.Parent = parent
end

local function createCrosshair(): ScreenGui
	local gui = UiTheme.screenGui("Crosshair", 4)
	gui.IgnoreGuiInset = true
	gui.ScreenInsets = Enum.ScreenInsets.None
	gui.Enabled = false

	local box = Instance.new("Frame")
	box.Name = "Box"
	box.AnchorPoint = Vector2.new(0.5, 0.5)
	box.Position = UDim2.fromScale(0.5, 0.5)
	box.Size = UDim2.fromOffset(CROSSHAIR_BOX, CROSSHAIR_BOX)
	box.BackgroundTransparency = 1
	box.Parent = gui

	local vertical = UDim2.fromOffset(BAR_THICKNESS, BAR_LENGTH)
	local horizontal = UDim2.fromOffset(BAR_LENGTH, BAR_THICKNESS)
	bar(box, Vector2.new(0.5, 0), UDim2.fromScale(0.5, 0), vertical)
	bar(box, Vector2.new(0.5, 1), UDim2.fromScale(0.5, 1), vertical)
	bar(box, Vector2.new(0, 0.5), UDim2.fromScale(0, 0.5), horizontal)
	bar(box, Vector2.new(1, 0.5), UDim2.fromScale(1, 0.5), horizontal)
	bar(box, Vector2.new(0.5, 0.5), UDim2.fromScale(0.5, 0.5), UDim2.fromOffset(DOT_SIZE, DOT_SIZE))
	return gui
end

-- Crea la X de acierto (dos barras giradas ±45°), invisible hasta que haya un acierto.
local function createHitMarker(parent: ScreenGui)
	local box = Instance.new("Frame")
	box.Name = "HitMarker"
	box.AnchorPoint = Vector2.new(0.5, 0.5)
	box.Position = UDim2.fromScale(0.5, 0.5)
	box.Size = UDim2.fromOffset(HIT_MARKER_BOX, HIT_MARKER_BOX)
	box.BackgroundTransparency = 1
	box.Visible = false
	box.Parent = parent

	local scale = Instance.new("UIScale")
	scale.Scale = HIT_MARKER_START_SCALE
	scale.Parent = box

	for _, rotation in { 45, -45 } do
		local frame = Instance.new("Frame")
		frame.Name = "Arm"
		frame.AnchorPoint = Vector2.new(0.5, 0.5)
		frame.Position = UDim2.fromScale(0.5, 0.5)
		frame.Size = UDim2.fromOffset(HIT_MARKER_BAR.X, HIT_MARKER_BAR.Y)
		frame.Rotation = rotation
		frame.BackgroundColor3 = Colors.White
		frame.BorderSizePixel = 0
		UiTheme.stroke(frame, Colors.Outline, 1)
		frame.Parent = box
	end
	hitMarker = box
	hitMarkerScale = scale
end

-- Muestra la X de acierto: crece de 0.6 a 1.2 y se desvanece en 0.3 s. Si llega otra, reinicia.
function AimController.showHitMarker()
	local box = hitMarker
	local scale = hitMarkerScale
	if not box or not scale then
		return
	end
	for _, tween in hitMarkerTweens do
		tween:Cancel()
	end
	table.clear(hitMarkerTweens)

	box.Visible = true
	scale.Scale = HIT_MARKER_START_SCALE
	local scaleTween =
		TweenService:Create(scale, HIT_MARKER_TWEEN, { Scale = HIT_MARKER_END_SCALE })
	table.insert(hitMarkerTweens, scaleTween)
	for _, arm in box:GetChildren() do
		if arm:IsA("Frame") then
			arm.BackgroundTransparency = 0
			local stroke = arm:FindFirstChildOfClass("UIStroke")
			if stroke then
				stroke.Transparency = 0
				local strokeTween =
					TweenService:Create(stroke, HIT_MARKER_TWEEN, { Transparency = 1 })
				table.insert(hitMarkerTweens, strokeTween)
				strokeTween:Play()
			end
			local fade = TweenService:Create(arm, HIT_MARKER_TWEEN, { BackgroundTransparency = 1 })
			table.insert(hitMarkerTweens, fade)
			fade:Play()
		end
	end
	scaleTween.Completed:Once(function(state: Enum.PlaybackState)
		if state == Enum.PlaybackState.Completed then
			box.Visible = false
		end
	end)
	scaleTween:Play()
end

function AimController.Init()
	local gui = createCrosshair()
	gui.Parent = Players.LocalPlayer:WaitForChild("PlayerGui")
	crosshair = gui
	createHitMarker(gui)
end

-- Engancha un personaje nuevo: al morir se deja de apuntar.
local function onCharacter(character: Model)
	local previous = characterTrove
	if previous then
		characterTrove = nil
		previous:Clean()
	end
	characterReady = false
	-- Al reaparecer se sale del modo (CameraRig.reset limpia el hombro por su cuenta).
	exitAim()

	local trove = Trove.new()
	characterTrove = trove
	-- Se espera al Humanoid y se aplaza un tick: así el hombro nuevo llega DESPUÉS del
	-- CameraRig.reset de CharacterAdded y no se pierde.
	task.defer(function()
		local humanoid = character:WaitForChild("Humanoid", 10)
		if characterTrove ~= trove or not humanoid or not humanoid:IsA("Humanoid") then
			return
		end
		trove:Connect(humanoid.Died, refresh)
		characterReady = true
		refresh()
	end)
end

function AimController.Start()
	local player = Players.LocalPlayer
	ReplicatedStorage:GetAttributeChangedSignal(Attributes.PHASE):Connect(refresh)
	for _, name in
		{ Attributes.ROL, Attributes.HUMAN_SKILL, Attributes.STATE, Attributes.TRIAL_SKILL }
	do
		player:GetAttributeChangedSignal(name):Connect(refresh)
	end
	player.CharacterAdded:Connect(onCharacter)
	if player.Character then
		onCharacter(player.Character)
	end
end

return AimController
