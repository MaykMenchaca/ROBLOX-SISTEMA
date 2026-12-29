--!strict
-- HotbarController: barra de abajo del humano. Trae todo lo que compró (pistola de agua, bate…)
-- y su linterna. Tocar un cuadro solo ELIGE qué traer en la mano (o prende y apaga la linterna);
-- para usarla sigue el botón grande (SkillController). El servidor decide si es suya.
-- La recarga es compartida: mientras dura, todos los cuadros de herramientas se ven oscuros.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local UserInputService = game:GetService("UserInputService")
local Workspace = game:GetService("Workspace")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Attributes = require(Shared:WaitForChild("Attributes"))
local Config = require(Shared:WaitForChild("Config"))
local RemoteNames = require(Shared:WaitForChild("RemoteNames"))
local ShopRules = require(Shared:WaitForChild("ShopRules"))
local SkillRules = require(Shared:WaitForChild("SkillRules"))
local Trove = require(ReplicatedStorage:WaitForChild("Packages"):WaitForChild("Trove"))

local ActionButton = require(script.Parent.Parent.ActionButton)
local TouchLayout = require(script.Parent.Parent.TouchLayout)
local UiIcons = require(script.Parent.Parent.UiIcons)
local UiTheme = require(script.Parent.Parent.UiTheme)
local FlashlightController = require(script.Parent.FlashlightController)

type TroveObject = typeof(Trove.new())

local Colors = UiTheme.Colors

local LAMP = "Lamp" -- id del cuadro de la linterna (los demás son ids de habilidades)
local INTERVAL = 0.15 -- cada cuánto se revisa qué traes (segundos)
local GAP = 8 -- entre cuadros (píxeles)
local MARGIN = 8 -- con el borde de abajo (píxeles)
-- Tecla y cruceta del mando de cada cuadro de herramienta, de izquierda a derecha.
local TOOL_KEYS = {
	{ Enum.KeyCode.One, Enum.KeyCode.DPadLeft },
	{ Enum.KeyCode.Two, Enum.KeyCode.DPadRight },
	{ Enum.KeyCode.Three },
}
local LAMP_KEYS = { Enum.KeyCode.F, Enum.KeyCode.DPadUp }

type Slot = {
	id: string,
	face: Frame,
	stroke: UIStroke,
	icon: Frame,
	shade: Frame,
	scale: UIScale,
	active: boolean?, -- nil = todavía no se pinta
}

local HotbarController = {}

local gui: ScreenGui? = nil
local row: Frame? = nil
local remotes: { [string]: RemoteEvent } = {} -- llegan después: los crea el servidor
local slots: { Slot } = {}
local slotsTrove: TroveObject? = nil
local drawn = "" -- qué cuadros hay ahora (ids separados por coma)

-- Lo que toca mostrar, en orden; vacío = sin barra.
local function wantedIds(): { string }
	local player = Players.LocalPlayer
	local phase = ReplicatedStorage:GetAttribute(Attributes.PHASE)
	if
		(phase ~= "HeadStart" and phase ~= "Round")
		or player:GetAttribute(Attributes.ROL) ~= "Humano"
		or player:GetAttribute(Attributes.STATE) == "Atrapado"
	then
		return {}
	end
	local owned = ShopRules.decodeOwned(player:GetAttribute(Attributes.OWNED))
	local ids = ShopRules.carried(Config.SKILL_ORDER.Humano, Config.SHOP_ITEMS, owned)
	if FlashlightController.myLamp() then
		table.insert(ids, LAMP)
	end
	return ids
end

local function isActive(id: string): boolean
	if id == LAMP then
		return FlashlightController.myLamp() == "Light"
	end
	return Players.LocalPlayer:GetAttribute(Attributes.HUMAN_SKILL) == id
end

local function press(id: string)
	if id == LAMP then
		local remote = remotes[RemoteNames.REQUEST_LAMP]
		if remote then
			remote:FireServer(not isActive(id))
		end
		return
	end
	local remote = remotes[RemoteNames.REQUEST_SELECT_SKILL]
	if remote and not isActive(id) then
		remote:FireServer(id)
	end
end

-- Un cuadro: sombra, fondo oscuro, ícono y su tecla (solo con teclado).
local function createSlot(trove: TroveObject, parent: Frame, id: string, index: number): Slot
	local keys = if id == LAMP then LAMP_KEYS else TOOL_KEYS[index]
	local root = Instance.new("TextButton")
	root.Name = id
	root.LayoutOrder = index
	root.AutoButtonColor = false
	root.BackgroundTransparency = 1
	root.Text = ""
	root.Size = UDim2.fromScale(1, 1)
	UiTheme.aspect(root, 1)
	trove:Add(root)

	local scale = Instance.new("UIScale")
	scale.Name = "BounceScale" -- ActionButton.bind lo usa para el rebote al pulsar
	scale.Parent = root
	UiTheme.shadow(root, UiTheme.Radius.Medium)

	local face = Instance.new("Frame")
	face.Name = "Face"
	face.Size = UDim2.fromScale(1, 1)
	face.BackgroundColor3 = Colors.Panel
	face.BackgroundTransparency = UiTheme.PANEL_TRANSPARENCY
	face.BorderSizePixel = 0
	UiTheme.corner(face, UiTheme.Radius.Medium)
	local stroke = UiTheme.stroke(face)
	face.Parent = root

	local icon = if id == LAMP then UiIcons.lamp() else UiIcons.skill(id)
	icon.AnchorPoint = Vector2.new(0.5, 0.5)
	icon.Position = UDim2.fromScale(0.5, 0.5)
	icon.Size = UDim2.fromScale(0.68, 0.68)
	icon.Parent = face

	local shade = Instance.new("Frame")
	shade.Name = "Shade"
	shade.Size = UDim2.fromScale(1, 1)
	shade.BackgroundColor3 = Colors.Shadow
	shade.BackgroundTransparency = 0.45
	shade.BorderSizePixel = 0
	shade.ZIndex = 5
	shade.Visible = false
	UiTheme.corner(shade, UiTheme.Radius.Medium)
	shade.Parent = face

	local key =
		UiTheme.label("KeyHint", if id == LAMP then "F" else tostring(index), Colors.White, 20)
	key.Visible = UserInputService.KeyboardEnabled
	UiTheme.keyBubble(key, Colors.Human)
	key.Parent = root

	root.Parent = parent
	ActionButton.bind(trove, root, `Hotbar{id}`, keys or {}, function()
		press(id)
	end)
	return {
		id = id,
		face = face,
		stroke = stroke,
		icon = icon,
		shade = shade,
		scale = scale,
		active = nil,
	}
end

local function rebuild(ids: { string })
	local parent, screenGui = row, gui
	if not parent or not screenGui then
		return
	end
	local old = slotsTrove
	if old then
		old:Clean()
	end
	table.clear(slots)
	local trove = Trove.new()
	slotsTrove = trove
	for index, id in ids do
		table.insert(slots, createSlot(trove, parent, id, index))
	end
	screenGui.Enabled = #ids > 0
end

-- El elegido (o la linterna prendida) lleva borde de color y fondo más claro.
local function paint(slot: Slot, isReady: boolean)
	local active = isActive(slot.id)
	if slot.active ~= active then
		if active and slot.active == false then
			UiTheme.bounce(slot.scale, 1.12)
		end
		slot.active = active
		local accent = if slot.id == LAMP then Colors.Yellow else Colors.Human
		slot.stroke.Color = if active then accent else Colors.Outline
		slot.stroke.Thickness = if active then 4 else UiTheme.STROKE
		slot.face.BackgroundColor3 = if active then Colors.PanelLight else Colors.Panel
	end
	-- La linterna no se recarga: oscura = apagada.
	local dim = if slot.id == LAMP then not active else not isReady
	if slot.shade.Visible ~= dim then
		slot.shade.Visible = dim
	end
end

local function update()
	local ids = wantedIds()
	local key = table.concat(ids, ",")
	if key ~= drawn then
		drawn = key
		rebuild(ids)
	end
	local readyAt = Players.LocalPlayer:GetAttribute(Attributes.SKILL_READY_AT)
	local isReady = SkillRules.isReady(
		if typeof(readyAt) == "number" then readyAt else nil,
		Workspace:GetServerTimeNow()
	)
	for _, slot in slots do
		paint(slot, isReady)
	end
end

local function place()
	local parent, screenGui = row, gui
	if parent and screenGui then
		parent.Size = UDim2.new(1, 0, 0, TouchLayout.hotbarSlot(screenGui))
	end
end

function HotbarController.Init()
	local screenGui = UiTheme.screenGui("Hotbar", 3)
	screenGui.Enabled = false
	local frame = Instance.new("Frame")
	frame.Name = "Row"
	frame.AnchorPoint = Vector2.new(0.5, 1)
	frame.Position = UDim2.new(0.5, 0, 1, -MARGIN)
	frame.BackgroundTransparency = 1
	local layout = Instance.new("UIListLayout")
	layout.FillDirection = Enum.FillDirection.Horizontal
	layout.HorizontalAlignment = Enum.HorizontalAlignment.Center
	layout.VerticalAlignment = Enum.VerticalAlignment.Center
	layout.SortOrder = Enum.SortOrder.LayoutOrder
	layout.Padding = UDim.new(0, GAP)
	layout.Parent = frame
	frame.Parent = screenGui
	gui = screenGui
	row = frame
	screenGui:GetPropertyChangedSignal("AbsoluteSize"):Connect(place)
	screenGui.Parent = Players.LocalPlayer:WaitForChild("PlayerGui")
	place()
end

function HotbarController.Start()
	for _, name in { RemoteNames.REQUEST_SELECT_SKILL, RemoteNames.REQUEST_LAMP } do
		task.spawn(function()
			local remote = ReplicatedStorage:WaitForChild(RemoteNames.FOLDER):WaitForChild(name)
			if remote:IsA("RemoteEvent") then
				remotes[name] = remote
			end
		end)
	end
	-- Al tocar un cuadro, responde en cuanto contesta el servidor.
	for _, name in { Attributes.HUMAN_SKILL, Attributes.LAMP_OFF } do
		Players.LocalPlayer:GetAttributeChangedSignal(name):Connect(function()
			task.defer(update) -- después de que FlashlightController vea el cambio
		end)
	end
	task.spawn(function()
		while true do
			update()
			task.wait(INTERVAL)
		end
	end)
end

return HotbarController
