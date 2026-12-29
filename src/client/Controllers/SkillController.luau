--!strict
-- Habilidades (lado del cliente): botón redondo para usar la habilidad equipada.
-- Con el bate, el botón también es una palanca: si lo arrastras, pega hacia ese lado (360°);
-- con un toque va al zombie más cercano. El agua siempre va sola al más cercano.
-- El cliente solo PIDE (RequestSkill, con hacia dónde apunta) y MUESTRA lo que dicen los
-- atributos del servidor. Si se puede usar, la recarga y los efectos los decide el servidor.
-- Sin trabajo por cuadro: se redibuja al cambiar un atributo y el anillo de recarga
-- se llena con un tween.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local UserInputService = game:GetService("UserInputService")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local AimRules = require(Shared:WaitForChild("AimRules"))
local Attributes = require(Shared:WaitForChild("Attributes"))
local Config = require(Shared:WaitForChild("Config"))
local RemoteNames = require(Shared:WaitForChild("RemoteNames"))
local SkillRules = require(Shared:WaitForChild("SkillRules"))
local Animations = require(Shared:WaitForChild("Animations"))
local Trove = require(ReplicatedStorage:WaitForChild("Packages"):WaitForChild("Trove"))

local AimController = require(script.Parent.AimController)
local HudController = require(script.Parent.HudController)
local ActionButton = require(script.Parent.Parent.ActionButton)
local AnimationPlayer = require(script.Parent.Parent.AnimationPlayer)
local DragAim = require(script.Parent.Parent.DragAim)
local TouchLayout = require(script.Parent.Parent.TouchLayout)
local UiIcons = require(script.Parent.Parent.UiIcons)
local UiTheme = require(script.Parent.Parent.UiTheme)

type TroveObject = typeof(Trove.new())

local Colors = UiTheme.Colors

-- Animación que acompaña a cada habilidad al usarla (id vacío = no pasa nada).
local SKILL_ANIMATION: { [string]: Animations.AnimationName } = {
	Water = "WaterShoot",
	Pusher = "BatSwing",
	Leap = "ZombieLeap",
	Roar = "ZombieRoar",
}

-- Constantes del botón de habilidad.
local ACTION_NAME = "Skill"
local KEY_HINT = "Q"
-- En lugar del nombre cuando hay a quién darle.
local REACH_TITLES: { [string]: string } = { Pusher = "¡PÉGALE!", Water = "¡MÓJALO!" }
local STICK_REACH = 0.22 -- cuánto se corre la cara del botón al arrastrar (fracción del botón)
local WAVE_TWEEN = TweenInfo.new(0.35, Enum.EasingStyle.Sine, Enum.EasingDirection.InOut, -1, true)
local FACE_SIZE = 0.86 -- la cara ocupa esto del botón; el resto es el anillo
-- Transparencias del anillo: 0 = se ve, 1 = no se ve (corte en la mitad del degradado).
local RIGHT_HALF = NumberSequence.new({
	NumberSequenceKeypoint.new(0, 0),
	NumberSequenceKeypoint.new(0.499, 0),
	NumberSequenceKeypoint.new(0.5, 1),
	NumberSequenceKeypoint.new(1, 1),
})
local LEFT_HALF = NumberSequence.new({
	NumberSequenceKeypoint.new(0, 1),
	NumberSequenceKeypoint.new(0.499, 1),
	NumberSequenceKeypoint.new(0.5, 0),
	NumberSequenceKeypoint.new(1, 0),
})

type ButtonRefs = {
	root: TextButton,
	face: Frame,
	iconSlot: Frame,
	name: TextLabel,
	shade: Frame,
	countdown: TextLabel,
	ringRight: UIGradient,
	ringLeft: UIGradient,
	ringFills: { Frame },
	bounce: UIScale,
	keyStroke: UIStroke,
	wave: UIStroke, -- aro que late cuando hay a quién darle
}

local SkillController = {}

local hud: ScreenGui? = nil
local button: ButtonRefs? = nil
-- Los remotes llegan después (los crea el servidor); mientras sean nil, se ignoran los toques.
local skillRemote: RemoteEvent? = nil
-- Trove de lo que existe solo mientras el botón se ve; nil = está oculto.
local visibleTrove: TroveObject? = nil
local drawnSkill: string? = nil -- habilidad cuyo ícono está dibujado
local progress = Instance.new("NumberValue") -- 0 = recién usada, 1 = lista
local accent = Colors.Gray -- color de neón de ahora: el del bando, o gris si no se puede usar
local hidden = false -- la práctica para nuevos lo esconde: ahí va ¡FORCEJEAR!
local inReach = false -- hay alguien al alcance (lo avisan BatRangeController y WaterTargetController)
local drag: Vector2? = nil -- arrastre del botón mientras se apunta el bate
local chargingUntil: number? = nil -- SkillReadyAt del tween en marcha

-- Habilidad prestada para practicar en el lobby (nil si ya tienes bando o no hay).
local function getTrial(): string?
	local player = Players.LocalPlayer
	local value = player:GetAttribute(Attributes.TRIAL_SKILL)
	if
		player:GetAttribute(Attributes.ROL) == nil
		and typeof(value) == "string"
		and Config.SKILLS[value]
	then
		return value
	end
	return nil
end

-- Al practicar en el lobby cuenta el bando de la habilidad prestada. Si no:
-- Tu bando, solo si ahora toca mostrar el botón (ventaja o ronda, y no atrapado); si no, nil.
local function getVisibleSide(): SkillRules.Side?
	if hidden then
		return nil
	end
	local trial = getTrial()
	if trial then
		return Config.SKILLS[trial].side
	end
	local phase = ReplicatedStorage:GetAttribute(Attributes.PHASE)
	if phase ~= "HeadStart" and phase ~= "Round" then
		return nil
	end
	-- Atrapado no puede usarla y ahí va el botón ¡FORCEJEAR!: se esconde.
	if Players.LocalPlayer:GetAttribute(Attributes.STATE) == "Atrapado" then
		return nil
	end
	local rol = Players.LocalPlayer:GetAttribute(Attributes.ROL)
	if rol == "Humano" or rol == "Zombie" then
		return rol :: SkillRules.Side
	end
	return nil
end

-- La habilidad equipada de ese bando según el servidor (o la primera, si aún no llegó).
local function getEquipped(side: SkillRules.Side): string
	local trial = getTrial()
	if trial then
		return trial
	end
	local attribute = if side == "Humano" then Attributes.HUMAN_SKILL else Attributes.ZOMBIE_SKILL
	local value = Players.LocalPlayer:GetAttribute(attribute)
	if typeof(value) == "string" and Config.SKILLS[value] then
		return value
	end
	return Config.SKILL_ORDER[side][1]
end

local function getReadyAt(): number?
	local value = Players.LocalPlayer:GetAttribute(Attributes.SKILL_READY_AT)
	return if typeof(value) == "number" then value else nil
end

-- Hacia dónde apunta el arrastre del botón, visto desde la cámara; nil si no se arrastra.
local function dragToWorld(value: Vector2?): Vector3?
	local camera = workspace.CurrentCamera
	return if value and camera then AimRules.dragDirection(value, camera.CFrame.LookVector) else nil
end

-- El ÚNICO sitio que pide usar la habilidad (lo usan el botón y el teclado/mando).
-- `aimed` = hacia dónde se arrastró; sin arrastre va al zombie más cercano, si hay.
local function sendSkill(aimed: Vector3?)
	-- En recarga ni se envía; de todas formas el servidor decide.
	if not SkillRules.isReady(getReadyAt(), workspace:GetServerTimeNow()) then
		return
	end
	local remote = skillRemote
	local side = getVisibleSide()
	if not remote or not side then
		return
	end
	local id = getEquipped(side)
	local target = if aimed then nil else AimController.findTarget(id)
	local direction = if target then AimController.directionTo(target) else aimed
	-- Sin dirección (nil) el servidor usa hacia dónde mira el personaje.
	remote:FireServer(direction)
	if direction and SkillController.usableSkill() == id then
		AimController.face(direction)
	end
	-- La animación la reproduce el cliente dueño (se replica sola).
	local animation = SKILL_ANIMATION[id]
	if animation then
		AnimationPlayer.play(animation)
	end
end

-- La cara del botón sigue al dedo, como una palanca (nil = vuelve al centro).
local function moveStick(value: Vector2?)
	drag = value
	local refs = button
	if refs then
		local offset = value or Vector2.zero
		if offset.Magnitude > STICK_REACH then
			offset = offset.Unit * STICK_REACH
		end
		refs.face.Position = UDim2.fromScale(0.5 + offset.X, 0.5 + offset.Y)
	end
end

-- Anillo: dos mitades recortadas; cada degradado gira 0..180 grados (de arriba, en el sentido del reloj).
local function applyProgress(refs: ButtonRefs, value: number)
	refs.ringRight.Rotation = math.clamp(value, 0, 0.5) * 360
	refs.ringLeft.Rotation = math.clamp(value - 0.5, 0, 0.5) * 360
	local readyAt = chargingUntil
	if readyAt and value < 1 then
		local left = math.max(1, math.ceil(readyAt - workspace:GetServerTimeNow()))
		local text = tostring(left)
		if refs.countdown.Text ~= text then
			refs.countdown.Text = text
		end
	end
end

-- Anillo del color de tu bando; más apagado mientras recarga.
local function paintRing(refs: ButtonRefs)
	local color = if chargingUntil then UiTheme.darken(accent, 0.35) else accent
	for _, fill in refs.ringFills do
		if fill.BackgroundColor3 ~= color then
			fill.BackgroundColor3 = color
		end
	end
end

-- Lanza (o retoma) el llenado del anillo hasta `readyAt`.
local function startCharging(refs: ButtonRefs, readyAt: number, cooldown: number)
	chargingUntil = readyAt
	local remaining = readyAt - workspace:GetServerTimeNow()
	local start = math.clamp(1 - remaining / math.max(cooldown, 0.01), 0, 1)
	progress.Value = start
	applyProgress(refs, start)
	refs.shade.Visible = true
	refs.countdown.Visible = true
	paintRing(refs)
	local tween = UiTheme.play(
		progress,
		TweenInfo.new(math.max(remaining, 0), Enum.EasingStyle.Linear),
		{ Value = 1 }
	)
	tween.Completed:Once(function(state: Enum.PlaybackState)
		if state ~= Enum.PlaybackState.Completed or chargingUntil ~= readyAt then
			return
		end
		chargingUntil = nil
		refs.shade.Visible = false
		refs.countdown.Visible = false
		paintRing(refs)
		UiTheme.bounce(refs.bounce, 1.15) -- ¡lista otra vez!
	end)
end

local function stopCharging(refs: ButtonRefs)
	if chargingUntil == nil and not refs.shade.Visible then
		return
	end
	chargingUntil = nil
	UiTheme.play(progress, TweenInfo.new(0), { Value = 1 })
	applyProgress(refs, 1)
	refs.shade.Visible = false
	refs.countdown.Visible = false
end

local function titleOf(id: string): string
	return if inReach and REACH_TITLES[id] then REACH_TITLES[id] else Config.SKILLS[id].label
end

-- Cambia ícono y nombre si cambió la habilidad equipada.
local function drawSkill(refs: ButtonRefs, id: string)
	if drawnSkill == id then
		return
	end
	drawnSkill = id
	for _, child in refs.iconSlot:GetChildren() do
		child:Destroy()
	end
	UiIcons.skill(id).Parent = refs.iconSlot
	refs.name.Text = titleOf(id)
end

local function draw(refs: ButtonRefs, side: SkillRules.Side)
	local id = getEquipped(side)
	drawSkill(refs, id)

	local sideColor = if side == "Humano" then Colors.Human else Colors.Zombie
	local trial = getTrial()
	local state = Players.LocalPlayer:GetAttribute(Attributes.STATE) :: string?
	local phase = ReplicatedStorage:GetAttribute(Attributes.PHASE) :: string?
	local usable = if trial
		then SkillRules.canTry(nil, state, trial)
		else SkillRules.canUse(phase, side, state) == "Ok"
	accent = if usable then sideColor else Colors.Gray
	refs.name.TextColor3 = if usable then Colors.White else Colors.Muted

	local readyAt = getReadyAt()
	if readyAt and not SkillRules.isReady(readyAt, workspace:GetServerTimeNow()) then
		if chargingUntil ~= readyAt then
			startCharging(
				refs,
				readyAt,
				if trial then Config.TRAINING_COOLDOWN else Config.SKILLS[id].cooldown
			)
		end
	else
		stopCharging(refs)
	end
	paintRing(refs)
	refs.keyStroke.Color = accent
end

-- Coloca el botón según TouchLayout (a la izquierda del salto, bajo ¡RESCATAR!).
local function place(root: TextButton, screenGui: ScreenGui)
	if screenGui.AbsoluteSize.Y <= 0 then
		return
	end
	local pos, size = TouchLayout.skillRect(screenGui)
	root.Size = UDim2.fromOffset(size.X, size.Y)
	root.Position = UDim2.fromOffset(pos.X + size.X, pos.Y + size.Y)
end

local function show()
	local trove = Trove.new()
	visibleTrove = trove

	-- Botón y teclas (Q y R1 del mando) piden la habilidad mientras se ve.
	local refs = button
	if refs then
		local aim = DragAim.bind(trove, refs.root, {
			canAim = function(): boolean
				local side = getVisibleSide()
				return side ~= nil and getEquipped(side) == "Pusher"
			end,
			onMove = moveStick,
			onRelease = function(value: Vector2)
				local direction = dragToWorld(value)
				if direction then
					UiTheme.bounce(refs.bounce, 1.1)
					sendSkill(direction)
				end
			end,
		})
		ActionButton.bind(
			trove,
			refs.root,
			ACTION_NAME,
			{ Enum.KeyCode.Q, Enum.KeyCode.ButtonR1 },
			function()
				-- Al soltar un arrastre dentro del botón también llega este aviso: no cuenta.
				if not aim.isBusy() then
					sendSkill(nil)
				end
			end
		)
		UiTheme.pop(refs.bounce, 0.5)
	end

	local gui = hud
	if refs and gui then
		place(refs.root, gui) -- el botón de salto ya pudo aparecer o moverse
	end
	if gui then
		gui.Enabled = true
		trove:Add(function()
			gui.Enabled = false
		end)
	end
end

local function hide()
	local trove = visibleTrove
	if trove then
		visibleTrove = nil
		trove:Clean()
	end
end

local function refresh()
	local side = getVisibleSide()
	if not side then
		hide()
		return
	end
	if not visibleTrove then
		show()
	end
	local refs = button
	if refs then
		draw(refs, side)
	end
end

local function circle(parent: Instance, name: string, color: Color3, size: number): Frame
	local frame = Instance.new("Frame")
	frame.Name = name
	frame.AnchorPoint = Vector2.new(0.5, 0.5)
	frame.Position = UDim2.fromScale(0.5, 0.5)
	frame.Size = UDim2.fromScale(size, size)
	frame.BackgroundColor3 = color
	frame.BorderSizePixel = 0
	UiTheme.corner(frame, UiTheme.Radius.Round)
	frame.Parent = parent
	return frame
end

-- Media vuelta del anillo: un recorte de medio botón con el círculo entero dentro.
local function ringHalf(root: TextButton, name: string, right: boolean): (Frame, UIGradient)
	local clip = Instance.new("Frame")
	clip.Name = name
	clip.Position = UDim2.fromScale(if right then 0.5 else 0, 0)
	clip.Size = UDim2.fromScale(0.5, 1)
	clip.BackgroundTransparency = 1
	clip.ClipsDescendants = true
	clip.ZIndex = 2
	clip.Parent = root
	local fill = Instance.new("Frame")
	fill.Name = "Fill"
	fill.Position = UDim2.fromScale(if right then -1 else 0, 0)
	fill.Size = UDim2.fromScale(2, 1)
	fill.BackgroundColor3 = Colors.Yellow
	fill.BorderSizePixel = 0
	UiTheme.corner(fill, UiTheme.Radius.Round)
	fill.Parent = clip
	local gradient = Instance.new("UIGradient")
	gradient.Transparency = if right then RIGHT_HALF else LEFT_HALF
	gradient.Parent = fill
	return fill, gradient
end

local function createButton(parent: ScreenGui): ButtonRefs
	local root = Instance.new("TextButton")
	root.Name = "SkillButton"
	root.AnchorPoint = Vector2.new(1, 1)
	root.AutoButtonColor = false
	root.BackgroundTransparency = 1
	root.Text = ""

	local bounce = Instance.new("UIScale")
	bounce.Name = "BounceScale" -- ActionButton.bind lo usa para el rebote al pulsar
	bounce.Parent = root

	local shadow = circle(root, "Shadow", Colors.Shadow, 1)
	shadow.Position = UDim2.new(0.5, 0, 0.5, UiTheme.SHADOW_OFFSET)
	shadow.BackgroundTransparency = UiTheme.SHADOW_TRANSPARENCY
	shadow.ZIndex = 0
	local track = circle(root, "RingTrack", Colors.Outline, 1)
	track.BackgroundTransparency = 0.25
	track.ZIndex = 1
	UiTheme.stroke(track, Colors.Outline, 2)
	local rightFill, ringRight = ringHalf(root, "RingRight", true)
	local leftFill, ringLeft = ringHalf(root, "RingLeft", false)

	local face = circle(root, "Face", Colors.Panel, FACE_SIZE)
	face.ZIndex = 3
	UiTheme.stroke(face, Colors.Outline, UiTheme.STROKE)
	UiTheme.shade(face)

	local iconSlot = Instance.new("Frame")
	iconSlot.Name = "IconSlot"
	iconSlot.AnchorPoint = Vector2.new(0.5, 0.5)
	iconSlot.Position = UDim2.fromScale(0.5, 0.38)
	iconSlot.Size = UDim2.fromScale(0.6, 0.6)
	iconSlot.BackgroundTransparency = 1
	iconSlot.Parent = face

	local name = UiTheme.label("SkillName", "", Colors.White, 22)
	name.AnchorPoint = Vector2.new(0.5, 0)
	name.Position = UDim2.fromScale(0.5, 0.66)
	name.Size = UDim2.fromScale(0.74, 0.2)
	UiTheme.textOutline(name, Colors.Outline, 2)
	name.Parent = face

	-- Sombra oscura y número grande mientras recarga.
	local shade = circle(face, "Shade", Color3.new(0, 0, 0), 1)
	shade.BackgroundTransparency = 0.45
	shade.ZIndex = 2
	shade.Visible = false
	local countdown = UiTheme.label("Countdown", "", Colors.White, 48)
	countdown.AnchorPoint = Vector2.new(0.5, 0.5)
	countdown.Position = UDim2.fromScale(0.5, 0.5)
	countdown.Size = UDim2.fromScale(0.6, 0.5)
	countdown.ZIndex = 3
	countdown.Visible = false
	UiTheme.textOutline(countdown, Colors.Outline, 3)
	countdown.Parent = face

	-- Tecla Q en una bolita (solo con teclado), igual que en los demás botones.
	local key = UiTheme.label("KeyHint", KEY_HINT, Colors.White, 48)
	key.Visible = UserInputService.KeyboardEnabled
	local keyStroke = UiTheme.keyBubble(key, Colors.Human)
	key.Parent = root

	local waveFrame = circle(root, "Wave", Colors.Orange, 1.12)
	waveFrame.BackgroundTransparency = 1
	waveFrame.ZIndex = 1
	local wave = UiTheme.stroke(waveFrame, Colors.Orange, 5)
	wave.Transparency = 1

	root.Parent = parent
	return {
		root = root,
		face = face,
		iconSlot = iconSlot,
		name = name,
		shade = shade,
		countdown = countdown,
		ringRight = ringRight,
		ringLeft = ringLeft,
		ringFills = { rightFill, leftFill },
		bounce = bounce,
		keyStroke = keyStroke,
		wave = wave,
	}
end

-- Hacia dónde se está apuntando con el botón; nil si no se arrastra.
function SkillController.getAim(): Vector3?
	return dragToWorld(drag)
end

-- La habilidad que usarías ahora mismo si tocas el botón; nil si no puedes o está recargando.
function SkillController.usableSkill(): string?
	local side = getVisibleSide()
	if not side or not SkillRules.isReady(getReadyAt(), workspace:GetServerTimeNow()) then
		return nil
	end
	local trial = getTrial()
	local state = Players.LocalPlayer:GetAttribute(Attributes.STATE) :: string?
	local phase = ReplicatedStorage:GetAttribute(Attributes.PHASE) :: string?
	local usable = if trial
		then SkillRules.canTry(nil, state, trial)
		else SkillRules.canUse(phase, side, state) == "Ok"
	return if usable then getEquipped(side) else nil
end

-- Esconde el botón mientras dura el agarre de práctica (lo usa TutorialController).
function SkillController.setHidden(on: boolean)
	hidden = on
	refresh()
end

-- Avisa en el botón que hay alguien al alcance: cambia el texto y late un aro.
function SkillController.setInReach(on: boolean)
	local refs = button
	if inReach == on or not refs then
		return
	end
	inReach = on
	local id = drawnSkill
	if id then
		refs.name.Text = titleOf(id)
	end
	if on then
		refs.wave.Transparency = 0
		UiTheme.play(refs.wave, WAVE_TWEEN, { Transparency = 0.7 })
	else
		UiTheme.play(refs.wave, UiTheme.Tweens.Fast, { Transparency = 1 })
	end
end

function SkillController.Init()
	local playerGui = Players.LocalPlayer:WaitForChild("PlayerGui")

	local screenGui = UiTheme.screenGui("SkillHud", 3)
	screenGui.Enabled = false
	local refs = createButton(screenGui)
	-- Se recoloca si cambia el tamaño de la pantalla (girar el teléfono).
	screenGui:GetPropertyChangedSignal("AbsoluteSize"):Connect(function()
		place(refs.root, screenGui)
	end)
	screenGui.Parent = playerGui
	place(refs.root, screenGui)

	progress.Value = 1
	applyProgress(refs, 1)
	progress.Changed:Connect(function(value: number)
		applyProgress(refs, value)
	end)

	hud = screenGui
	button = refs
end

-- Espera un RemoteEvent del servidor; devuelve nil (y avisa) si es otra cosa.
local function waitForRemote(name: string): RemoteEvent?
	local remote = ReplicatedStorage:WaitForChild(RemoteNames.FOLDER):WaitForChild(name)
	if remote:IsA("RemoteEvent") then
		return remote
	end
	warn(`[SkillController] {name} no es un RemoteEvent: {remote.ClassName}`)
	return nil
end

function SkillController.Start()
	AnimationPlayer.preload()
	-- Start no espera: los remotes se buscan en otro hilo.
	task.spawn(function()
		skillRemote = waitForRemote(RemoteNames.REQUEST_SKILL)
	end)

	-- Se redibuja solo cuando cambia algo que decide el servidor.
	local player = Players.LocalPlayer
	ReplicatedStorage:GetAttributeChangedSignal(Attributes.PHASE):Connect(refresh)
	for _, name in
		{
			Attributes.ROL,
			Attributes.STATE,
			Attributes.HUMAN_SKILL,
			Attributes.ZOMBIE_SKILL,
			Attributes.SKILL_READY_AT,
			Attributes.TRIAL_SKILL,
		}
	do
		player:GetAttributeChangedSignal(name):Connect(refresh)
	end
	-- Al pisar un pedestal de práctica se avisa cuál te prestaron.
	player:GetAttributeChangedSignal(Attributes.TRIAL_SKILL):Connect(function()
		local trial = getTrial()
		if trial then
			local info = Config.SKILLS[trial]
			local color = if info.side == "Humano" then Colors.Human else Colors.Zombie
			HudController.announce(`PRUEBA: {string.upper(info.label)}`, color)
		end
	end)
	refresh()
end

return SkillController
