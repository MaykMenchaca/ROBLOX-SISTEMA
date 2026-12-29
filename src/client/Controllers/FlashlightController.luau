--!strict
-- FlashlightController: linternas de los humanos y ojos que brillan de los zombies, en los mapas
-- con `flashlight` (Maps) y en los demás mientras están a oscuras (apagón). SOLO dibuja en esta
-- pantalla: el servidor solo dice quién la apagó (atributo LampOff).
-- La luz cuelga de Attachments y la linterna de la mano no pesa, no choca ni cuenta para raycasts.
-- Revisa cada INTERVAL segundos quién lleva qué. Al cambiar de cuerpo, Roblox reemplaza la
-- cabeza: por eso se busca de nuevo en cada revisión y, si es otra, se vuelve a dibujar.
-- También sirve para quien mira la ronda desde el lobby: cuenta dónde está cada jugador.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Workspace = game:GetService("Workspace")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local AimRules = require(Shared:WaitForChild("AimRules"))
local Attributes = require(Shared:WaitForChild("Attributes"))
local Config = require(Shared:WaitForChild("Config"))
local FlashlightRules = require(Shared:WaitForChild("FlashlightRules"))
local Maps = require(Shared:WaitForChild("Maps"))
local SightRules = require(Shared:WaitForChild("SightRules"))
local Trove = require(ReplicatedStorage:WaitForChild("Packages"):WaitForChild("Trove"))

local LampModel = require(script.Parent.Parent.LampModel)
local MapEventState = require(script.Parent.Parent.MapEventState)

type TroveObject = typeof(Trove.new())

local INTERVAL = 0.3 -- cada cuánto se revisa (segundos)
local MAX_OTHERS = 6 -- linternas de otros que alumbran de verdad (cuida el teléfono)

-- Linterna: a la altura del pecho, al frente y un poco hacia el piso.
local CHEST = CFrame.new(0, 0.6, -1) * CFrame.Angles(math.rad(-11), 0, 0)
local LIGHT_COLOR = Color3.fromRGB(255, 238, 200)
local LIGHT_RANGE = 48
local LIGHT_ANGLE = 62
local LIGHT_BRIGHTNESS = 6
local CONE_LENGTH = 16 -- largo del cono que se ve (studs)
local CONE_START = 0.5 -- ancho al salir (studs)
local CONE_END = 9 -- ancho en la punta (studs)
local CONE_TRANSPARENCY = NumberSequence.new(0.7, 1)

-- Ojos: dos círculos con halo, pegados al frente de la cara.
local EYE_COLOR = Color3.fromRGB(190, 255, 90)
local EYE_SIDE = 0.2 -- del centro a cada ojo (fracción del ancho de la cabeza)
local EYE_HEIGHT = 0.1 -- sobre el centro (fracción del alto de la cabeza)
local EYE_FRONT = 0.12 -- separación de la cara (studs)
-- Tamaño con halo (fracción del ancho de la cabeza). EYE_SIDE + EYE_SIZE / 2 debe quedar en
-- menos de 0.5: así la cabeza los tapa por detrás.
local EYE_SIZE = 0.45
local EYE_CORE = 0.5 -- parte del centro que brilla fuerte (fracción)
local EYE_DISTANCE = 260 -- hasta dónde se ven (studs)
local EYE_BRIGHTNESS = 2

-- Lo que se sigue de cada jugador.
type Watched = {
	player: Player,
	trove: TroveObject, -- lo dibujado ahora
	kind: FlashlightRules.Kind,
	part: BasePart?, -- de qué parte cuelga
	hand: BasePart?, -- mano que lleva la linterna (nil = no se encontró)
	raised: boolean, -- lleva los brazos levantados (pistola de agua)
	anchor: Attachment?, -- si alguien lo quita, se dibuja otra vez
	light: SpotLight?,
	eyes: { BillboardGui },
	candidate: FlashlightRules.Candidate, -- se reutiliza en cada revisión
}

local FlashlightController = {}

local watchedByPlayer: { [Player]: Watched } = {}
local candidates: { FlashlightRules.Candidate } = {} -- se reutiliza en cada revisión

local function addAttachment(trove: TroveObject, part: BasePart, name: string, cframe: CFrame)
	local attachment = Instance.new("Attachment")
	attachment.Name = name
	attachment.CFrame = cframe
	attachment.Parent = part
	trove:Add(attachment)
	return attachment
end

-- Linterna en la mano; prendida, además alumbra. La luz sale del pecho (así no se mueve con el
-- brazo al correr) y el cono que se ve, de la linterna.
local function drawLamp(watched: Watched, root: BasePart, on: boolean)
	local trove = watched.trove
	local from = addAttachment(trove, root, "FlashlightFrom", CHEST)
	watched.anchor = from
	local start = from
	local hand = watched.hand
	if hand then
		local lamp = LampModel.attach(hand, on, watched.raised)
		trove:Add(lamp.model)
		lamp.model.Parent = hand.Parent
		start = lamp.front
	end
	if not on then
		return
	end

	local to = addAttachment(trove, root, "FlashlightTo", CHEST * CFrame.new(0, 0, -CONE_LENGTH))

	local light = Instance.new("SpotLight")
	light.Face = Enum.NormalId.Front
	light.Range = LIGHT_RANGE
	light.Angle = LIGHT_ANGLE
	light.Brightness = LIGHT_BRIGHTNESS
	light.Color = LIGHT_COLOR
	light.Shadows = false
	light.Enabled = false -- la prende `update` si le toca
	light.Parent = from

	local cone = Instance.new("Beam")
	cone.Attachment0 = start
	cone.Attachment1 = to
	cone.Width0 = CONE_START
	cone.Width1 = CONE_END
	cone.Color = ColorSequence.new(LIGHT_COLOR)
	cone.Transparency = CONE_TRANSPARENCY
	cone.LightEmission = 1
	cone.LightInfluence = 0
	cone.FaceCamera = true
	cone.Parent = from

	watched.light = light
end

local function addCircle(parent: Instance, size: number, transparency: number)
	local circle = Instance.new("Frame")
	circle.AnchorPoint = Vector2.new(0.5, 0.5)
	circle.Position = UDim2.fromScale(0.5, 0.5)
	circle.Size = UDim2.fromScale(size, size)
	circle.BackgroundColor3 = EYE_COLOR
	circle.BackgroundTransparency = transparency
	circle.BorderSizePixel = 0
	local corner = Instance.new("UICorner")
	corner.CornerRadius = UDim.new(0.5, 0)
	corner.Parent = circle
	circle.Parent = parent
end

local function drawEyes(watched: Watched, head: BasePart)
	local size = head.Size
	for side = -1, 1, 2 do
		local place =
			CFrame.new(side * EYE_SIDE * size.X, EYE_HEIGHT * size.Y, -size.Z / 2 - EYE_FRONT)
		local anchor = addAttachment(watched.trove, head, "GlowEye", place)
		local gui = Instance.new("BillboardGui")
		gui.Name = "Eye"
		gui.Size = UDim2.fromScale(EYE_SIZE * size.X, EYE_SIZE * size.X) -- en studs
		gui.LightInfluence = 0
		gui.Brightness = EYE_BRIGHTNESS
		gui.AlwaysOnTop = false
		gui.MaxDistance = EYE_DISTANCE
		addCircle(gui, 1, 0.75)
		addCircle(gui, EYE_CORE, 0)
		gui.Parent = anchor
		table.insert(watched.eyes, gui)
		watched.anchor = anchor
	end
end

-- Quita lo dibujado. Se puede llamar aunque no haya nada.
local function clear(watched: Watched)
	if watched.kind == "None" then
		return
	end
	watched.trove:Clean()
	watched.kind = "None"
	watched.part = nil
	watched.hand = nil
	watched.anchor = nil
	watched.light = nil
	table.clear(watched.eyes)
end

-- Qué lleva ese jugador ahora y de qué parte cuelga (nil = nada).
local function wantedFor(player: Player, hasLamps: boolean): (FlashlightRules.Kind, BasePart?)
	local character = player.Character
	local humanoid = character and character:FindFirstChildOfClass("Humanoid")
	local root = character and character:FindFirstChild("HumanoidRootPart")
	if not character or not humanoid or humanoid.Health <= 0 then
		return "None", nil
	end
	if not root or not root:IsA("BasePart") then
		return "None", nil
	end
	local kind: FlashlightRules.Kind = FlashlightRules.kindFor(
		player:GetAttribute(Attributes.ROL),
		player:GetAttribute(Attributes.STATE),
		root.Position.Z < Config.LOBBY_MIN_Z,
		hasLamps,
		player:GetAttribute(Attributes.LAMP_OFF) == true
	)
	if kind == "Light" or kind == "Off" then
		return kind, root
	elseif kind == "Eyes" then
		local head = character:FindFirstChild("Head")
		if head and head:IsA("BasePart") then
			return kind, head
		end
	end
	return "None", nil
end

local function refresh(watched: Watched, hasLamps: boolean)
	local kind: FlashlightRules.Kind, part: BasePart? = wantedFor(watched.player, hasLamps)
	local hasLamp = kind == "Light" or kind == "Off"
	local character = watched.player.Character
	local hand = if hasLamp and character then LampModel.findHand(character) else nil
	local raised = hasLamp
		and AimRules.isAimMode(
			ReplicatedStorage:GetAttribute(Attributes.PHASE) :: string?,
			watched.player:GetAttribute(Attributes.ROL) :: string?,
			watched.player:GetAttribute(Attributes.HUMAN_SKILL) :: string?,
			watched.player:GetAttribute(Attributes.STATE) :: string?
		)
	local anchor = watched.anchor
	local intact = kind == "None" or (anchor ~= nil and anchor.Parent == part)
	if
		kind == watched.kind
		and part == watched.part
		and hand == watched.hand
		and raised == watched.raised
		and intact
	then
		return
	end
	clear(watched)
	if not part then
		return
	end
	watched.kind = kind
	watched.part = part
	watched.hand = hand
	watched.raised = raised
	if hasLamp then
		drawLamp(watched, part, kind == "Light")
	else
		drawEyes(watched, part)
	end
end

-- En plena niebla el resplandor verde delataría al zombie desde lejos: solo quedan los ojos.
local function hideGlow(watched: Watched, hidden: boolean)
	local character = watched.player.Character
	local glow = character and character:FindFirstChild(Config.ZOMBIE_HIGHLIGHT_NAME)
	if glow and glow:IsA("Highlight") and glow.Enabled == hidden then
		glow.Enabled = not hidden
	end
end

local function update()
	local info = Maps.get(ReplicatedStorage:GetAttribute(Attributes.MAP))
	local camera = Workspace.CurrentCamera
	local eye = if camera then camera.CFrame.Position else Vector3.zero

	local event = MapEventState.get()
	local isDark = SightRules.isDark(event.kind, event.stage)
	local hasLamps = SightRules.hasLamps(info ~= nil and info.flashlight == true, isDark)
	local isFoggy = isDark and event.kind == "Fog"

	table.clear(candidates)
	for player, watched in watchedByPlayer do
		refresh(watched, hasLamps)
		hideGlow(watched, isFoggy)
		local part = watched.part
		if watched.light and part and player ~= Players.LocalPlayer then
			watched.candidate.distance = (part.Position - eye).Magnitude
			table.insert(candidates, watched.candidate)
		end
	end

	FlashlightRules.nearest(candidates, MAX_OTHERS)
	for player, watched in watchedByPlayer do
		local light = watched.light
		if light then
			light.Enabled = player == Players.LocalPlayer
				or table.find(candidates, watched.candidate) ~= nil
		end
	end

	-- En primera persona tus propios ojos te taparían la vista.
	local mine = watchedByPlayer[Players.LocalPlayer]
	if mine and mine.part then
		local visible = mine.part.LocalTransparencyModifier < 0.5
		for _, gui in mine.eyes do
			gui.Enabled = visible
		end
	end
end

local function track(player: Player)
	if watchedByPlayer[player] then
		return
	end
	watchedByPlayer[player] = {
		player = player,
		trove = Trove.new(),
		kind = "None",
		part = nil,
		hand = nil,
		raised = false,
		anchor = nil,
		light = nil,
		eyes = {},
		candidate = { id = player.UserId, distance = 0 },
	}
end

local function untrack(player: Player)
	local watched = watchedByPlayer[player]
	if watched then
		watchedByPlayer[player] = nil
		clear(watched)
		watched.trove:Destroy()
	end
end

-- Tu linterna ahora: "Light" (prendida), "Off" (apagada) o nil si no llevas.
function FlashlightController.myLamp(): string?
	local mine = watchedByPlayer[Players.LocalPlayer]
	local kind = if mine then mine.kind else "None"
	return if kind == "Light" or kind == "Off" then kind else nil
end

function FlashlightController.Start()
	Players.PlayerAdded:Connect(track)
	Players.PlayerRemoving:Connect(untrack)
	for _, player in Players:GetPlayers() do
		track(player)
	end
	-- Tu linterna responde al instante, sin esperar la siguiente revisión.
	Players.LocalPlayer:GetAttributeChangedSignal(Attributes.LAMP_OFF):Connect(update)
	task.spawn(function()
		while true do
			update()
			task.wait(INTERVAL)
		end
	end)
end

return FlashlightController
