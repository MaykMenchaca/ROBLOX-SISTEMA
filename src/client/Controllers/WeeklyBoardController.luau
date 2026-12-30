--!strict
-- WeeklyBoardController: dibuja "Mejores de la semana" sobre la tabla del lobby.
-- Solo muestra lo que publica el servidor (LeaderboardService); aquí no se cuenta nada.
-- La tabla es una pieza invisible con la etiqueta "WeeklyBoard", pegada al modelo de Blender.

local CollectionService = game:GetService("CollectionService")
local HttpService = game:GetService("HttpService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Workspace = game:GetService("Workspace")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Attributes = require(Shared:WaitForChild("Attributes"))
local WeeklyRules = require(Shared:WaitForChild("WeeklyRules"))

local UiTheme = require(script.Parent.Parent.UiTheme)

local Colors = UiTheme.Colors
local TAG = "WeeklyBoard"
local PLACES = 5
local PIXELS_PER_STUD = 50
local MAX_DISTANCE = 160 -- desde más lejos no se dibuja (studs)
local CLOCK_INTERVAL = 20 -- cada cuánto se actualiza "RESETS IN" (segundos)
local MEDALS = { Colors.Gold, Color3.fromRGB(205, 215, 230), Color3.fromRGB(225, 145, 80) }

type Row = { root: Frame, place: TextLabel, photo: ImageLabel, name: TextLabel, score: TextLabel }
type Column = { rows: { Row }, empty: TextLabel }
type Board = { gui: SurfaceGui, columns: { [string]: Column }, own: TextLabel, clock: TextLabel }

local COLUMNS: { { id: WeeklyRules.Category, title: string, color: Color3 } } = {
	{ id = "Rescues", title = "RESCUES / RESCATES", color = Colors.Human },
	{ id = "Catches", title = "CATCHES / ATRAPADOS", color = Colors.Zombie },
}

local WeeklyBoardController = {}

local boards: { [Instance]: Board } = {}

local function createRow(parent: Instance, index: number): Row
	local root = Instance.new("Frame")
	root.Name = `Row{index}`
	root.Position = UDim2.fromScale(0, 0.17 + (index - 1) * 0.166)
	root.Size = UDim2.fromScale(1, 0.15)
	root.BackgroundColor3 = Colors.Card
	root.Visible = false
	UiTheme.corner(root, UiTheme.Radius.Medium)

	local place = UiTheme.label("Place", tostring(index), Colors.DarkText, 36)
	place.AnchorPoint = Vector2.new(0, 0.5)
	place.Position = UDim2.fromScale(0.02, 0.5)
	place.Size = UDim2.fromScale(0.1, 0.8)
	place.BackgroundTransparency = 0
	place.BackgroundColor3 = MEDALS[index] or Colors.Muted
	UiTheme.corner(place, UiTheme.Radius.Pill)
	place.Parent = root

	local photo = Instance.new("ImageLabel")
	photo.Name = "Photo"
	photo.AnchorPoint = Vector2.new(0, 0.5)
	photo.Position = UDim2.fromScale(0.14, 0.5)
	photo.Size = UDim2.fromScale(0.12, 0.88)
	photo.BackgroundColor3 = Colors.PanelLight
	UiTheme.corner(photo, UiTheme.Radius.Round)
	UiTheme.aspect(photo, 1)
	photo.Parent = root

	local name = UiTheme.label("PlayerName", "", Colors.White, 36, UiTheme.Fonts.Heavy)
	name.AnchorPoint = Vector2.new(0, 0.5)
	name.Position = UDim2.fromScale(0.29, 0.5)
	name.Size = UDim2.fromScale(0.5, 0.7)
	name.TextXAlignment = Enum.TextXAlignment.Left
	name.TextTruncate = Enum.TextTruncate.AtEnd
	name.Parent = root

	local score = UiTheme.label("Score", "", Colors.Yellow, 42)
	score.AnchorPoint = Vector2.new(1, 0.5)
	score.Position = UDim2.fromScale(0.97, 0.5)
	score.Size = UDim2.fromScale(0.17, 0.8)
	score.TextXAlignment = Enum.TextXAlignment.Right
	score.Parent = root

	root.Parent = parent
	return { root = root, place = place, photo = photo, name = name, score = score }
end

local function createBoard(part: BasePart): Board
	local gui = Instance.new("SurfaceGui")
	gui.Name = "WeeklyBoard"
	gui.Adornee = part
	gui.Face = Enum.NormalId.Back -- el lado que mira al centro de la plaza
	gui.SizingMode = Enum.SurfaceGuiSizingMode.PixelsPerStud
	gui.PixelsPerStud = PIXELS_PER_STUD
	gui.LightInfluence = 0
	gui.MaxDistance = MAX_DISTANCE
	gui.ResetOnSpawn = false

	local columns: { [string]: Column } = {}
	for index, info in COLUMNS do
		local frame = Instance.new("Frame")
		frame.Name = info.id
		frame.Position = UDim2.fromScale(if index == 1 then 0.015 else 0.51, 0.02)
		frame.Size = UDim2.fromScale(0.475, 0.84)
		frame.BackgroundTransparency = 1
		frame.Parent = gui

		local title = UiTheme.label("Title", info.title, info.color, 44)
		title.Size = UDim2.fromScale(1, 0.15)
		UiTheme.textOutline(title)
		title.Parent = frame

		local rows: { Row } = {}
		for place = 1, PLACES do
			rows[place] = createRow(frame, place)
		end
		local empty = UiTheme.label("Empty", "BE THE FIRST!\n¡SÉ EL PRIMERO!", Colors.Muted, 34)
		empty.Position = UDim2.fromScale(0.05, 0.4)
		empty.Size = UDim2.fromScale(0.9, 0.2)
		empty.Parent = frame
		columns[info.id] = { rows = rows, empty = empty }
	end

	local own = UiTheme.label("Own", "", Colors.Yellow, 36)
	own.Position = UDim2.fromScale(0.02, 0.88)
	own.Size = UDim2.fromScale(0.56, 0.1)
	own.TextXAlignment = Enum.TextXAlignment.Left
	own.Parent = gui

	local clock = UiTheme.label("Clock", "", Colors.Muted, 32)
	clock.Position = UDim2.fromScale(0.6, 0.885)
	clock.Size = UDim2.fromScale(0.38, 0.09)
	clock.TextXAlignment = Enum.TextXAlignment.Right
	clock.Parent = gui

	gui.Parent = Players.LocalPlayer:WaitForChild("PlayerGui")
	return { gui = gui, columns = columns, own = own, clock = clock }
end

local function readTop(): { [string]: any }
	local value = ReplicatedStorage:GetAttribute(Attributes.WEEKLY_TOP)
	if typeof(value) ~= "string" or value == "" then
		return {}
	end
	local ok, top = pcall(HttpService.JSONDecode, HttpService, value)
	return if ok and typeof(top) == "table" then top else {}
end

local function plural(count: number, one: string, many: string): string
	return `{count} {if count == 1 then one else many}`
end

local function refresh()
	local top = readTop()
	local player = Players.LocalPlayer
	local rescues = player:GetAttribute(Attributes.WEEK_RESCUES)
	local catches = player:GetAttribute(Attributes.WEEK_CATCHES)
	local ownText = ""
	if typeof(rescues) == "number" and typeof(catches) == "number" then
		ownText = `YOU / TÚ: {plural(rescues, "RESCUE", "RESCUES")} · {plural(
			catches,
			"CATCH",
			"CATCHES"
		)}`
	end
	for _, board in boards do
		for id, column in board.columns do
			local entries = top[id] or {}
			column.empty.Visible = #entries == 0
			for place, row in column.rows do
				local entry = entries[place]
				row.root.Visible = entry ~= nil
				if entry then
					local mine = entry.id == player.UserId
					row.root.BackgroundColor3 = if mine then Colors.Orange else Colors.Card
					row.name.Text = tostring(entry.name)
					row.score.Text = tostring(entry.score)
					row.score.TextColor3 = if mine then Colors.White else Colors.Yellow
					row.photo.Image = `rbxthumb://type=AvatarHeadShot&id={entry.id}&w=48&h=48`
				end
			end
		end
		board.own.Text = ownText
	end
end

local function refreshClock()
	local left = WeeklyRules.secondsLeft(Workspace:GetServerTimeNow())
	for _, board in boards do
		board.clock.Text = `RESETS IN / SE REINICIA EN {WeeklyRules.timeText(left)}`
	end
end

local function add(part: Instance)
	if not part:IsA("BasePart") or boards[part] then
		return
	end
	boards[part] = createBoard(part)
	refresh()
	refreshClock()
end

function WeeklyBoardController.Start()
	CollectionService:GetInstanceAddedSignal(TAG):Connect(add)
	-- La tabla puede descargarse y volver a cargar cuando te vas al mapa y regresas.
	CollectionService:GetInstanceRemovedSignal(TAG):Connect(function(part)
		local board = boards[part]
		boards[part] = nil
		if board then
			board.gui:Destroy()
		end
	end)
	task.spawn(function()
		for _, part in CollectionService:GetTagged(TAG) do
			add(part)
		end
		while true do
			task.wait(CLOCK_INTERVAL)
			refreshClock()
		end
	end)
	ReplicatedStorage:GetAttributeChangedSignal(Attributes.WEEKLY_TOP):Connect(refresh)
	local player = Players.LocalPlayer
	player:GetAttributeChangedSignal(Attributes.WEEK_RESCUES):Connect(refresh)
	player:GetAttributeChangedSignal(Attributes.WEEK_CATCHES):Connect(refresh)
end

return WeeklyBoardController
