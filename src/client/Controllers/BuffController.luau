--!strict
-- Esferas de los power-ups en este cliente y aviso al tomar uno.
-- El servidor crea una parte invisible por power-up en Workspace.Buffs (con su BuffId);
-- aquí solo se dibuja encima una esfera que gira y flota. La toma la decide el servidor:
-- este módulo no pide nada. Sirve igual para los de la ronda y los de práctica del lobby.

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local Workspace = game:GetService("Workspace")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Attributes = require(Shared:WaitForChild("Attributes"))
local BuffRules = require(Shared:WaitForChild("BuffRules"))
local Config = require(Shared:WaitForChild("Config"))
local RemoteNames = require(Shared:WaitForChild("RemoteNames"))

local GrabEffects = require(script.Parent.Parent.GrabEffects)
local HudController = require(script.Parent.HudController)

type Look = { name: string, label: string, color: Color3 }
type Orb = { base: BasePart, core: Part, ring: Part }

local LOOKS: { [string]: Look } = {
	Energy = { name = "¡RAYO!", label = "BOLT\nRAYO", color = Color3.fromRGB(255, 220, 60) },
	Shield = {
		name = "¡BURBUJA!",
		label = "BUBBLE\nBURBUJA",
		color = Color3.fromRGB(120, 210, 255),
	},
	Recharge = {
		name = "¡RECARGA!",
		label = "RECHARGE\nRECARGA",
		color = Color3.fromRGB(60, 120, 255),
	},
	Scent = { name = "¡OLFATO!", label = "SCENT\nOLFATO", color = Color3.fromRGB(90, 220, 110) },
}

local CORE_SIZE = 1.7 -- diámetro del centro que brilla (studs)
local RING_SIZE = 3 -- diámetro del aro que gira (studs)
local LABEL_DISTANCE = 80 -- desde cuándo se lee el nombre (studs)

local BuffController = {}

local orbs: { [Instance]: Orb } = {}
local renderConn: RBXScriptConnection? = nil -- uno solo mientras haya esferas

local function newPart(name: string, color: Color3, material: Enum.Material): Part
	local part = Instance.new("Part")
	part.Name = name
	part.Color = color
	part.Material = material
	part.Anchored = true
	part.CanCollide = false
	part.CanQuery = false
	part.CanTouch = false
	part.CastShadow = false
	return part
end

-- Todas las esferas suben, bajan y giran con la misma conexión.
local function onFrame()
	local t = os.clock()
	for _, orb in orbs do
		local center = CFrame.new(orb.base.Position + Vector3.new(0, math.sin(t * 2) * 0.5, 0))
		orb.core.CFrame = center
		orb.ring.CFrame = center * CFrame.Angles(0, t * 1.5, 0) * CFrame.Angles(0, 0, math.rad(65))
	end
end

local function refreshRender()
	local any = next(orbs) ~= nil
	if any and not renderConn then
		renderConn = RunService.RenderStepped:Connect(onFrame)
	elseif not any and renderConn then
		renderConn:Disconnect()
		renderConn = nil
	end
end

local function addOrb(instance: Instance)
	if orbs[instance] or not instance:IsA("BasePart") then
		return
	end
	local id = instance:GetAttribute(Attributes.BUFF_ID)
	if not BuffRules.isBuffId(id, Config.BUFFS) then
		return
	end
	local look = LOOKS[id :: string]

	local core = newPart("BuffCore", look.color, Enum.Material.Neon)
	core.Shape = Enum.PartType.Ball
	core.Size = Vector3.new(CORE_SIZE, CORE_SIZE, CORE_SIZE)
	-- Disco oscuro alrededor, como un planeta con su anillo.
	local ring = newPart("BuffRing", Color3.fromRGB(34, 36, 42), Enum.Material.Metal)
	ring.Shape = Enum.PartType.Cylinder
	ring.Size = Vector3.new(0.15, RING_SIZE, RING_SIZE)

	local gui = Instance.new("BillboardGui")
	gui.Name = "BuffLabel"
	gui.Size = UDim2.fromScale(5, 1.8)
	gui.StudsOffset = Vector3.new(0, 2.6, 0)
	gui.MaxDistance = LABEL_DISTANCE
	gui.AlwaysOnTop = false
	gui.LightInfluence = 0
	local label = Instance.new("TextLabel")
	label.Size = UDim2.fromScale(1, 1)
	label.BackgroundTransparency = 1
	label.Font = Enum.Font.GothamBlack
	label.TextScaled = true
	label.TextColor3 = look.color
	label.TextStrokeTransparency = 0.2
	label.Text = look.label
	label.Parent = gui
	gui.Parent = core

	-- Hijas de la parte del servidor: cuando él la borra, se van solas.
	orbs[instance] = { base = instance, core = core, ring = ring }
	onFrame()
	core.Parent = instance
	ring.Parent = instance
	refreshRender()
end

local function removeOrb(instance: Instance)
	local orb = orbs[instance]
	if not orb then
		return
	end
	orbs[instance] = nil
	orb.core:Destroy()
	orb.ring:Destroy()
	refreshRender()
end

-- El id llega de la red: se valida antes de usarlo.
local function onBuffTaken(id: unknown)
	if not BuffRules.isBuffId(id, Config.BUFFS) then
		return
	end
	local look = LOOKS[id :: string]
	HudController.announce(look.name, look.color, Config.MOMENT_TEXT_TIME)
	GrabEffects.playUiSound("BuffPickup")
end

-- Sin trabajo: existe por simetría con los demás controladores.
function BuffController.Init() end

function BuffController.Start()
	-- Start no espera: la carpeta y el remote (los crea el servidor) se buscan en otro hilo.
	task.spawn(function()
		local folder = Workspace:WaitForChild(Config.BUFF_FOLDER)
		folder.ChildAdded:Connect(addOrb)
		folder.ChildRemoved:Connect(removeOrb)
		for _, child in folder:GetChildren() do
			addOrb(child)
		end
	end)
	task.spawn(function()
		local remote = ReplicatedStorage:WaitForChild(RemoteNames.FOLDER)
			:WaitForChild(RemoteNames.BUFF_TAKEN)
		if remote:IsA("RemoteEvent") then
			remote.OnClientEvent:Connect(onBuffTaken)
		else
			warn("[BuffController] BuffTaken no es un RemoteEvent:", remote.ClassName)
		end
	end)
end

return BuffController
