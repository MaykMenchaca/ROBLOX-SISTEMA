--!strict
-- Habilidades (lado del cliente): botón para usar la habilidad equipada y botón pequeño
-- "cambiar" para alternar entre las dos de tu bando.
-- El cliente solo PIDE (RequestSkill, sin argumentos; RequestEquipSkill, con el nombre)
-- y MUESTRA lo que dicen los atributos del servidor. Si se puede usar, la recarga y
-- los efectos los decide el servidor.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Attributes = require(Shared:WaitForChild("Attributes"))
local Config = require(Shared:WaitForChild("Config"))
local RemoteNames = require(Shared:WaitForChild("RemoteNames"))
local SkillRules = require(Shared:WaitForChild("SkillRules"))
local Trove = require(ReplicatedStorage:WaitForChild("Packages"):WaitForChild("Trove"))

local ActionButton = require(script.Parent.Parent.ActionButton)

type TroveObject = typeof(Trove.new())

-- Constantes del botón de habilidad.
local ACTION_NAME = "Skill"
local KEY_HINT = "Q"
local BUTTON_SCREEN_FRACTION = 0.23 -- lado del botón = fracción del alto de la pantalla
local HUMAN_COLOR = Color3.fromRGB(60, 160, 255)
local ZOMBIE_COLOR = Color3.fromRGB(70, 200, 90)
local DISABLED_COLOR = Color3.fromRGB(120, 120, 120)

-- Constantes del botón "cambiar".
local SWAP_TITLE = "cambiar"
-- ActionButton pone un UIPadding del 8 % por lado y los hijos se miden sobre el 84 %
-- que queda. Estos valores lo compensan: "cambiar" mide ~0.8 x 0.6 del lado del botón,
-- con su borde derecho en el borde izquierdo del botón y el mismo borde inferior.
local SWAP_POSITION = UDim2.fromScale(-0.095, 1.095)
local SWAP_SIZE = UDim2.fromScale(0.95, 0.71)
local SWAP_MIN_TEXT_SIZE = 12

local SkillController = {}

local hud: ScreenGui? = nil
local skillButton: TextButton? = nil
local swapButton: TextButton? = nil
-- Los remotes llegan después (los crea el servidor); mientras sean nil, se ignoran los toques.
local skillRemote: RemoteEvent? = nil
local equipRemote: RemoteEvent? = nil
-- Trove de lo que existe solo mientras el botón se ve; nil = está oculto.
local visibleTrove: TroveObject? = nil

-- Tu bando, solo si ahora toca mostrar el botón (ventaja o ronda); si no, nil.
local function getVisibleSide(): SkillRules.Side?
	local phase = ReplicatedStorage:GetAttribute(Attributes.PHASE)
	if phase ~= "HeadStart" and phase ~= "Round" then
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

-- El ÚNICO sitio que pide usar la habilidad (lo usan el botón y el teclado/mando).
local function sendSkill()
	-- En recarga ni se envía; de todas formas el servidor decide.
	if not SkillRules.isReady(getReadyAt(), workspace:GetServerTimeNow()) then
		return
	end
	local remote = skillRemote
	if remote then
		remote:FireServer()
	end
end

-- Pide equipar la otra habilidad de tu bando.
local function sendSwap()
	local side = getVisibleSide()
	local remote = equipRemote
	if side and remote then
		remote:FireServer(SkillRules.nextSkill(Config.SKILL_ORDER[side], getEquipped(side)))
	end
end

local function show()
	local trove = Trove.new()
	visibleTrove = trove

	-- Botón y teclas (Q y R1 del mando) piden la habilidad mientras se ve.
	local button = skillButton
	if button then
		ActionButton.bind(
			trove,
			button,
			ACTION_NAME,
			{ Enum.KeyCode.Q, Enum.KeyCode.ButtonR1 },
			sendSkill
		)
	end

	local swap = swapButton
	if swap then
		trove:Connect(swap.Activated, sendSwap)
	end

	local gui = hud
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

-- Pone el texto y el color del botón. Solo escribe lo que cambió.
local function draw(button: TextButton, side: SkillRules.Side)
	local player = Players.LocalPlayer
	local readyAt = getReadyAt()
	local now = workspace:GetServerTimeNow()

	local text = Config.SKILLS[getEquipped(side)].label
	local color = if side == "Humano" then HUMAN_COLOR else ZOMBIE_COLOR

	if readyAt and not SkillRules.isReady(readyAt, now) then
		text = `{text}\n{math.ceil(readyAt - now)}`
		color = DISABLED_COLOR
	else
		local result = SkillRules.canUse(
			ReplicatedStorage:GetAttribute(Attributes.PHASE) :: string?,
			side,
			player:GetAttribute(Attributes.STATE) :: string?
		)
		if result ~= "Ok" then
			color = DISABLED_COLOR
		end
	end

	if button.Text ~= text then
		button.Text = text
	end
	if button.BackgroundColor3 ~= color then
		button.BackgroundColor3 = color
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
	local button = skillButton
	if button then
		draw(button, side)
	end
end

-- Botón pequeño "cambiar", pegado a la esquina inferior izquierda del de habilidad.
local function createSwapButton(parent: TextButton): TextButton
	local swap = Instance.new("TextButton")
	swap.Name = "SwapButton"
	swap.AnchorPoint = Vector2.new(1, 1)
	swap.Position = SWAP_POSITION
	swap.Size = SWAP_SIZE
	swap.BackgroundColor3 = DISABLED_COLOR
	swap.BorderSizePixel = 0
	swap.TextScaled = true
	swap.Font = Enum.Font.BuilderSansBold
	swap.TextColor3 = Color3.new(1, 1, 1)
	swap.TextStrokeTransparency = 0.3
	swap.Text = SWAP_TITLE

	local corner = Instance.new("UICorner")
	corner.CornerRadius = UDim.new(0.2, 0)
	corner.Parent = swap

	local textSize = Instance.new("UITextSizeConstraint")
	textSize.MinTextSize = SWAP_MIN_TEXT_SIZE
	textSize.Parent = swap

	swap.Parent = parent
	return swap
end

function SkillController.Init()
	local playerGui = Players.LocalPlayer:WaitForChild("PlayerGui")

	local screenGui = Instance.new("ScreenGui")
	screenGui.Name = "SkillHud"
	screenGui.ResetOnSpawn = false
	screenGui.Enabled = false

	-- Justo encima de ¡RESCATAR!. El texto y el color los pone `draw`.
	local button = ActionButton.create(screenGui, {
		name = "SkillButton",
		title = "",
		color = DISABLED_COLOR,
		position = UDim2.fromScale(0.95, 0.34),
		sizeFraction = BUTTON_SCREEN_FRACTION,
		keyHint = KEY_HINT,
	})

	swapButton = createSwapButton(button)
	screenGui.Parent = playerGui
	hud = screenGui
	skillButton = button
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
	-- Start no espera: los remotes se buscan en otro hilo.
	task.spawn(function()
		skillRemote = waitForRemote(RemoteNames.REQUEST_SKILL)
		equipRemote = waitForRemote(RemoteNames.REQUEST_EQUIP_SKILL)
	end)

	-- Cada cuadro actualiza la visibilidad, la cuenta atrás y el color (no decide nada).
	RunService.Heartbeat:Connect(refresh)
end

return SkillController
