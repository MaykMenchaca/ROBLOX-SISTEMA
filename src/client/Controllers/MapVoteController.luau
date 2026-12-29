--!strict
-- MapVoteController: tarjetas para votar el siguiente mapa y número de votos en cada portal.
-- Aquí solo se dibuja y se pide: el voto lo guarda el servidor (MapVoteService) en el atributo
-- "MapVote" de cada jugador, y de ahí se cuentan los votos.

local CollectionService = game:GetService("CollectionService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local SoundService = game:GetService("SoundService")
local Workspace = game:GetService("Workspace")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Attributes = require(Shared:WaitForChild("Attributes"))
local Maps = require(Shared:WaitForChild("Maps"))
local RemoteNames = require(Shared:WaitForChild("RemoteNames"))
local Sounds = require(Shared:WaitForChild("Sounds"))

local HudController = require(script.Parent.HudController)
local UiTheme = require(script.Parent.Parent.UiTheme)

local Colors = UiTheme.Colors
local PORTAL_TAG = "MapPortal"
local CARD_WIDTH = 158 -- medidas en PC (píxeles); en pantallas bajas se encogen juntas
local CARD_HEIGHT = 112
local GAP = 12
local FULL_HEIGHT = 720 -- alto de pantalla desde el que se ven a tamaño completo (píxeles)
local MIN_SCALE = 0.72
local SIDE_MARGIN = 24 -- aire entre las tarjetas y las orillas (píxeles, los dos lados juntos)

type Card = {
	root: TextButton,
	scale: UIScale,
	stroke: UIStroke,
	votes: TextLabel,
	photo: ImageLabel,
	note: TextLabel,
}

local MapVoteController = {}

local gui: ScreenGui? = nil
local cards: { [string]: Card } = {}
local signs: { [Instance]: TextLabel } = {} -- número de votos de cada portal
local voteSound: Sound? = nil

local function send(id: string)
	local folder = ReplicatedStorage:FindFirstChild(RemoteNames.FOLDER)
	local remote = folder and folder:FindFirstChild(RemoteNames.VOTE_MAP)
	if remote and remote:IsA("RemoteEvent") then
		remote:FireServer(id)
	end
end

local function createCard(parent: Instance, order: number, id: string): Card
	local info = Maps.LIST[id]
	local root = Instance.new("TextButton")
	root.Name = id
	root.LayoutOrder = order
	root.Size = UDim2.fromOffset(CARD_WIDTH, CARD_HEIGHT)
	root.AutoButtonColor = false
	root.BackgroundTransparency = 1
	root.Text = ""
	local scale = Instance.new("UIScale")
	scale.Parent = root
	UiTheme.shadow(root)
	UiTheme.bindPress(root, scale)

	local photo = Instance.new("ImageLabel")
	photo.Name = "Photo"
	photo.Size = UDim2.fromScale(1, 1)
	photo.BackgroundColor3 = UiTheme.darken(info.color, 0.35)
	photo.Image = info.photo or ""
	photo.ScaleType = Enum.ScaleType.Crop
	UiTheme.corner(photo)
	local stroke = UiTheme.stroke(photo, info.color, 3)
	photo.Parent = root

	local strip = Instance.new("Frame")
	strip.Name = "Strip"
	strip.AnchorPoint = Vector2.new(0, 1)
	strip.Position = UDim2.fromScale(0, 1)
	strip.Size = UDim2.fromScale(1, 0.32)
	strip.BackgroundColor3 = Colors.Panel
	strip.BackgroundTransparency = 0.15
	UiTheme.corner(strip)
	strip.Parent = photo

	local name = UiTheme.label("Title", info.name, info.color, 17)
	name.AnchorPoint = Vector2.new(0.5, 0.5)
	name.Position = UDim2.fromScale(0.5, 0.5)
	name.Size = UDim2.fromScale(0.92, 0.7)
	name.Parent = strip

	local votes = UiTheme.label("Votes", "0", Colors.DarkText, 22)
	votes.AnchorPoint = Vector2.new(1, 0)
	votes.Position = UDim2.new(1, 8, 0, -8)
	votes.Size = UDim2.fromOffset(34, 34)
	votes.BackgroundTransparency = 0
	votes.BackgroundColor3 = Colors.Yellow
	votes.Visible = false
	UiTheme.corner(votes, UiTheme.Radius.Round)
	UiTheme.stroke(votes)
	votes.Parent = photo

	-- Un mapa que hoy no se puede (la Estampida pide más gente) se ve apagado y dice por qué.
	local note = UiTheme.label("Note", "FALTAN JUGADORES", Colors.White, 16)
	note.AnchorPoint = Vector2.new(0.5, 0.5)
	note.Position = UDim2.fromScale(0.5, 0.36)
	note.Size = UDim2.fromScale(0.86, 0.34)
	note.Visible = false
	UiTheme.textOutline(note)
	note.Parent = photo

	root.Activated:Connect(function()
		send(id)
	end)
	root.Parent = parent
	return { root = root, scale = scale, stroke = stroke, votes = votes, photo = photo, note = note }
end

-- Número grande dentro del portal.
local function addSign(portal: Instance)
	if not portal:IsA("BasePart") or signs[portal] then
		return
	end
	local sign = Instance.new("BillboardGui")
	sign.Name = "VoteSign"
	sign.Size = UDim2.fromScale(7, 7)
	sign.LightInfluence = 0
	sign.StudsOffset = Vector3.new(0, 0, 3) -- hacia quien mira, para que no lo tape el remolino
	sign.MaxDistance = 220
	local label = UiTheme.label("Votes", "", Colors.White, 100)
	label.Size = UDim2.fromScale(1, 1)
	UiTheme.textOutline(label, Colors.Outline, 4)
	label.Parent = sign
	sign.Parent = portal
	signs[portal] = label
end

local function countVotes(): { [string]: number }
	local votes: { [string]: number } = {}
	for _, player in Players:GetPlayers() do
		local id = player:GetAttribute(Attributes.MAP_VOTE)
		if typeof(id) == "string" then
			votes[id] = (votes[id] or 0) + 1
		end
	end
	return votes
end

local function refresh()
	local value = ReplicatedStorage:GetAttribute(Attributes.VOTE_OPTIONS)
	local options = if typeof(value) == "string" and value ~= ""
		then string.split(value, ",")
		else {}
	local open = #options > 0
	local votes = countVotes()
	local mine = Players.LocalPlayer:GetAttribute(Attributes.MAP_VOTE)
	if gui then
		gui.Enabled = open
	end
	for id, card in cards do
		local canVote = table.find(options, id) ~= nil
		local count = votes[id] or 0
		card.root.Active = canVote
		card.root.Visible =
			Maps.isInstalled(ReplicatedStorage:GetAttribute(Attributes.MAP_LIST), id)
		card.photo.ImageTransparency = if canVote then 0 else 0.65
		card.note.Visible = open and not canVote
		card.votes.Text = tostring(count)
		card.votes.Visible = count > 0
		card.stroke.Color = if mine == id then Colors.Yellow else Maps.LIST[id].color
		card.stroke.Thickness = if mine == id then 6 else 3
	end
	for portal, label in signs do
		local id = portal:GetAttribute(Attributes.MAP_ID)
		local count = if typeof(id) == "string" then votes[id] or 0 else 0
		label.Text = if open and count > 0 then tostring(count) else ""
	end
end

local function onMyVote()
	local info = Maps.get(Players.LocalPlayer:GetAttribute(Attributes.MAP_VOTE))
	if not info then
		return
	end
	local card = cards[Players.LocalPlayer:GetAttribute(Attributes.MAP_VOTE) :: string]
	if card then
		UiTheme.bounce(card.scale)
	end
	if voteSound then
		SoundService:PlayLocalSound(voteSound)
	end
	HudController.announce(`VOTASTE: {info.name}`, info.color)
end

local function watchPlayer(player: Player)
	player:GetAttributeChangedSignal(Attributes.MAP_VOTE):Connect(refresh)
end

function MapVoteController.Init()
	local screen = UiTheme.screenGui("MapVote", 3)
	screen.Enabled = false
	local row = Instance.new("Frame")
	row.Name = "Row"
	row.AnchorPoint = Vector2.new(0.5, 1)
	row.Position = UDim2.new(0.5, 0, 1, -12)
	row.Size = UDim2.fromOffset(#Maps.ORDER * CARD_WIDTH + (#Maps.ORDER - 1) * GAP, CARD_HEIGHT)
	row.BackgroundTransparency = 1
	local layout = Instance.new("UIListLayout")
	layout.FillDirection = Enum.FillDirection.Horizontal
	layout.HorizontalAlignment = Enum.HorizontalAlignment.Center
	layout.SortOrder = Enum.SortOrder.LayoutOrder
	layout.Padding = UDim.new(0, GAP)
	layout.Parent = row
	local scale = Instance.new("UIScale")
	scale.Parent = row
	local camera = Workspace.CurrentCamera
	local function fit()
		if camera then
			local screenSize = camera.ViewportSize
			local byHeight = math.clamp(screenSize.Y / FULL_HEIGHT, MIN_SCALE, 1)
			-- Con el teléfono parado, todas las tarjetas tienen que caber a lo ancho.
			scale.Scale = math.min(byHeight, (screenSize.X - SIDE_MARGIN) / row.Size.X.Offset)
		end
	end
	if camera then
		camera:GetPropertyChangedSignal("ViewportSize"):Connect(fit)
	end
	fit()
	for order, id in Maps.ORDER do
		cards[id] = createCard(row, order, id)
	end
	row.Parent = screen
	gui = screen

	local sound = Instance.new("Sound")
	sound.Name = "MapVote"
	sound.SoundId = Sounds.BuffPickup.id
	sound.Volume = Sounds.BuffPickup.volume
	sound.Parent = SoundService
	voteSound = sound
	screen.Parent = Players.LocalPlayer:WaitForChild("PlayerGui")
end

function MapVoteController.Start()
	for _, portal in CollectionService:GetTagged(PORTAL_TAG) do
		addSign(portal)
	end
	CollectionService:GetInstanceAddedSignal(PORTAL_TAG):Connect(function(portal)
		addSign(portal)
		refresh()
	end)
	CollectionService:GetInstanceRemovedSignal(PORTAL_TAG):Connect(function(portal)
		signs[portal] = nil
	end)
	for _, player in Players:GetPlayers() do
		watchPlayer(player)
	end
	Players.PlayerAdded:Connect(watchPlayer)
	Players.PlayerRemoving:Connect(function()
		task.defer(refresh)
	end)
	Players.LocalPlayer:GetAttributeChangedSignal(Attributes.MAP_VOTE):Connect(onMyVote)
	ReplicatedStorage:GetAttributeChangedSignal(Attributes.VOTE_OPTIONS):Connect(refresh)
	ReplicatedStorage:GetAttributeChangedSignal(Attributes.MAP_LIST):Connect(refresh)
	refresh()
end

return MapVoteController
