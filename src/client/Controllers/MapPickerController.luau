--!strict
-- MapPickerController: botón MAPAS para el dueño del juego. Elige un mapa, lo visita y queda
-- fijo para la siguiente ronda. Aquí solo se dibuja y se pide: el servidor (MapVisitService)
-- revisa quién lo pide. Los demás jugadores nunca ven el botón.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local UserInputService = game:GetService("UserInputService")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Attributes = require(Shared:WaitForChild("Attributes"))
local Maps = require(Shared:WaitForChild("Maps"))
local RemoteNames = require(Shared:WaitForChild("RemoteNames"))

local SprintStick = require(script.Parent.Parent.SprintStick)
local UiTheme = require(script.Parent.Parent.UiTheme)

local Colors = UiTheme.Colors
local BUTTON_SIZE = 46 -- alto del botón (píxeles)
local ROW_HEIGHT = 46
local GAP = 8
local HEADER = 40
local COLUMNS = 2 -- dos columnas: así caben en un teléfono acostado
local COLUMN_WIDTH = 246
local MARGIN = 12
local MODE_NAMES = { Infection = "Infección", Stampede = "Estampida" }

local MapPickerController = {}

local openButton: TextButton? = nil
local panelRoot: Frame? = nil
local rows: { [string]: UiTheme.Button } = {}
local autoRow: UiTheme.Button? = nil

local function send(request: string)
	local folder = ReplicatedStorage:FindFirstChild(RemoteNames.FOLDER)
	local remote = folder and folder:FindFirstChild(RemoteNames.REQUEST_MAP)
	if remote and remote:IsA("RemoteEvent") then
		remote:FireServer(request)
	end
end

local function setOpen(open: boolean)
	if panelRoot then
		panelRoot.Visible = open
	end
	SprintStick.setBlocked(open, "Maps")
end

local function update()
	local button = openButton
	local panel = panelRoot
	if not button or not panel then
		return
	end
	local phase = ReplicatedStorage:GetAttribute(Attributes.PHASE)
	local allowed = Players.LocalPlayer:GetAttribute(Attributes.MAP_ACCESS) == true
		and (phase == "Lobby" or phase == "Intermission")
	button.Visible = allowed
	if not allowed and panel.Visible then
		setOpen(false)
	end
	-- El mapa fijo va relleno; los demás, solo con el borde.
	local forced = ReplicatedStorage:GetAttribute(Attributes.FORCED_MAP)
	for id, row in rows do
		local info = Maps.LIST[id]
		local chosen = forced == id
		row.root.Visible = Maps.isInstalled(ReplicatedStorage:GetAttribute(Attributes.MAP_LIST), id)
		UiTheme.setButtonColor(
			row,
			info.color,
			if chosen then Colors.DarkText else info.color,
			not chosen
		)
	end
	if autoRow then
		local auto = forced == nil or forced == ""
		UiTheme.setButtonColor(
			autoRow,
			Colors.Turquoise,
			if auto then Colors.DarkText else Colors.Turquoise,
			not auto
		)
	end
end

local function addRow(
	parent: Frame,
	order: number,
	text: string,
	color: Color3,
	request: string
): UiTheme.Button
	local row = UiTheme.pillButton(`Row{order}`, text, color, color, 18, true)
	local column = (order - 1) % COLUMNS
	local line = (order - 1) // COLUMNS
	row.root.Position =
		UDim2.fromOffset(MARGIN + column * (COLUMN_WIDTH + GAP), HEADER + line * (ROW_HEIGHT + GAP))
	row.root.Size = UDim2.fromOffset(COLUMN_WIDTH, ROW_HEIGHT)
	row.root.Activated:Connect(function()
		send(request)
		setOpen(false)
	end)
	row.root.Parent = parent
	return row
end

local function createPanel(gui: ScreenGui)
	local count = #Maps.ORDER + 2 -- los mapas, "al azar" y "volver al lobby"
	local height = HEADER + math.ceil(count / COLUMNS) * (ROW_HEIGHT + GAP) + 6
	local width = 2 * MARGIN + COLUMNS * COLUMN_WIDTH + (COLUMNS - 1) * GAP
	local panel = UiTheme.panel("Panel", nil, 0.04)
	local root = panel.root
	root.AnchorPoint = Vector2.new(0.5, 0.5)
	root.Position = UDim2.fromScale(0.5, 0.52)
	root.Size = UDim2.fromOffset(width, height)
	root.Visible = false
	root.Active = true

	local title = UiTheme.label("Title", "ELIGE UN MAPA", Colors.Yellow, 22)
	title.Position = UDim2.fromOffset(14, 8)
	title.Size = UDim2.new(1, -70, 0, 26)
	title.TextXAlignment = Enum.TextXAlignment.Left
	title.Parent = panel.face

	local close = UiTheme.pillButton("Close", "X", Colors.Red, Colors.Red, 18, true)
	close.root.AnchorPoint = Vector2.new(1, 0)
	close.root.Position = UDim2.new(1, 8, 0, -12)
	close.root.Size = UDim2.fromOffset(44, 44)
	close.root.Activated:Connect(function()
		setOpen(false)
	end)
	close.root.Parent = panel.face

	for order, id in Maps.ORDER do
		local info = Maps.LIST[id]
		local names: { string } = {}
		for _, mode in info.modes do
			table.insert(names, MODE_NAMES[mode])
		end
		local text = `{info.name}\n{table.concat(names, " y ")}`
		rows[id] = addRow(panel.face, order, text, info.color, id)
	end
	autoRow = addRow(panel.face, count - 1, "AL AZAR", Colors.Turquoise, "auto")
	addRow(panel.face, count, "VOLVER AL LOBBY", Colors.Muted, "lobby")
	root.Parent = gui
	panelRoot = root
end

function MapPickerController.Init()
	local gui = UiTheme.screenGui("MapPicker", 5)
	local button = UiTheme.pillButton("MapsButton", "MAPAS", Colors.Orange, Colors.Orange, 18, true)
	local root = button.root
	root.Size = UDim2.fromOffset(84, BUTTON_SIZE)
	-- En táctil va a la derecha: a la izquierda están TIENDA, "?" y el candado de correr, y al
	-- centro los letreros. En PC, debajo de TIENDA y "?" (el hueco es su tamaño máximo).
	if UserInputService.TouchEnabled then
		root.AnchorPoint = Vector2.new(1, 0.5)
		root.Position = UDim2.fromScale(0.98, 0.2)
	else
		root.Position = UDim2.new(0.02, 0, 0.35, 46 + 10 + 58 + 12)
	end
	root.Visible = false
	root.Activated:Connect(function()
		setOpen(panelRoot ~= nil and not panelRoot.Visible)
	end)
	root.Parent = gui
	openButton = root
	createPanel(gui)
	gui.Parent = Players.LocalPlayer:WaitForChild("PlayerGui")
end

function MapPickerController.Start()
	Players.LocalPlayer:GetAttributeChangedSignal(Attributes.MAP_ACCESS):Connect(update)
	ReplicatedStorage:GetAttributeChangedSignal(Attributes.PHASE):Connect(update)
	ReplicatedStorage:GetAttributeChangedSignal(Attributes.FORCED_MAP):Connect(update)
	ReplicatedStorage:GetAttributeChangedSignal(Attributes.MAP_LIST):Connect(update)
	update()
end

return MapPickerController
