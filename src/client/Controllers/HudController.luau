--!strict
-- HUD de la ronda: tarjeta arriba al centro con la fase, el tiempo y cuántos humanos y
-- zombies quedan, y avisos grandes en el centro que aparecen y se van solos.
-- Solo lee atributos que pone el servidor; no manda nada.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TweenService = game:GetService("TweenService")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Attributes = require(Shared:WaitForChild("Attributes"))
local Config = require(Shared:WaitForChild("Config"))
local Maps = require(Shared:WaitForChild("Maps"))
local HudText = require(Shared:WaitForChild("HudText"))
local MomentRules = require(Shared:WaitForChild("MomentRules"))

local GrabEffects = require(script.Parent.Parent.GrabEffects)
local UiIcons = require(script.Parent.Parent.UiIcons)
local UiTheme = require(script.Parent.Parent.UiTheme)

local Colors = UiTheme.Colors

local CARD_ORDER = 1 -- a la izquierda de las monedas
local CARD_SIZE = UDim2.fromScale(0.26, 1) -- fracción de la fila de arriba
local CARD_MIN_SIZE = Vector2.new(164, 0)
local CARD_MAX_SIZE = Vector2.new(220, math.huge)
local COUNT_WIDTH = 0.24 -- ancho de cada conteo dentro de la tarjeta
local ANNOUNCE_SECONDS = 2 -- cuánto se ve un aviso (segundos)
local WELCOME_SECONDS = 3 -- cuánto se ve el nombre del juego al entrar (segundos)
local ANNOUNCE_FADE = TweenInfo.new(0.3, Enum.EasingStyle.Quad, Enum.EasingDirection.In)
local ZONE_COLORS: { [string]: Color3 } = {
	ZonaA = Color3.fromRGB(90, 170, 230), -- azul (como el piso del mapa)
	ZonaB = Color3.fromRGB(250, 190, 70), -- naranja
}

local HudController = {}

type CardRefs = {
	root: Frame,
	face: Frame,
	center: Frame,
	title: TextLabel,
	main: TextLabel,
	humans: Frame,
	humansText: TextLabel,
	zombies: Frame,
	zombiesText: TextLabel,
}

local card: CardRefs? = nil
local lastCountdown: number? = nil -- último número de la cuenta final mostrado
local resultsHidden = false -- true mientras se ve el panel de premios
local announceLabel: TextLabel? = nil
local announceScale: UIScale? = nil
local announceCount = 0 -- así un aviso viejo no esconde al nuevo

local function readNumber(name: string): number
	local value = ReplicatedStorage:GetAttribute(name)
	if typeof(value) == "number" then
		return value
	end
	return 0
end

local function readString(name: string): string
	local value = ReplicatedStorage:GetAttribute(name)
	if typeof(value) == "string" then
		return value
	end
	return ""
end

-- Zombies en la partida (lo que dice el atributo Rol de cada jugador; solo para mostrar).
local function countZombies(): number
	local count = 0
	for _, player in Players:GetPlayers() do
		if player:GetAttribute(Attributes.ROL) == "Zombie" then
			count += 1
		end
	end
	return count
end

-- Cuenta final: número grande en rojo cada segundo; la tarjeta late mientras dura.
local function updateCountdown(
	refs: CardRefs,
	phase: string,
	mode: string,
	crossTarget: string,
	timeLeft: number
)
	local n =
		MomentRules.countdownNumber(phase, mode, crossTarget, timeLeft, Config.FINAL_COUNTDOWN_FROM)
	if n and n ~= lastCountdown then
		HudController.announce(tostring(n), Colors.Red, math.min(0.8, Config.MOMENT_TEXT_TIME))
		GrabEffects.playUiSound("Tick")
	end
	if lastCountdown == nil and n then
		-- Empieza la cuenta: la tarjeta late en rojo.
		UiTheme.play(refs.face, UiTheme.Tweens.Pulse, {
			BackgroundColor3 = UiTheme.darken(Colors.Red, 0.3),
		})
	elseif n == nil and lastCountdown then
		-- Termina: la tarjeta vuelve a su color y se cancela el latido.
		UiTheme.play(refs.face, UiTheme.Tweens.Fast, { BackgroundColor3 = Colors.Panel })
	end
	lastCountdown = n
end

local function render()
	local refs = card
	if not refs then
		return
	end
	local state: HudText.HudState = {
		phase = readString(Attributes.PHASE),
		timeLeft = readNumber(Attributes.TIME_LEFT),
		playerCount = readNumber(Attributes.PLAYER_COUNT),
		minPlayers = Config.MIN_PLAYERS,
		humansLeft = readNumber(Attributes.HUMANS_LEFT),
		winner = readString(Attributes.WINNER),
		lastSurvivor = readString(Attributes.LAST_SURVIVOR),
		mode = readString(Attributes.MODE),
		crossNumber = readNumber(Attributes.CROSS_NUMBER),
		maxCrosses = readNumber(Attributes.CROSS_COUNT),
		crossTarget = readString(Attributes.CROSS_TARGET),
	}
	local title, main, showCounts = HudText.card(state)
	refs.root.Visible = not resultsHidden and (title ~= "" or main ~= "")
	if refs.title.Text ~= title then
		refs.title.Text = title
	end
	if refs.main.Text ~= main then
		refs.main.Text = main
	end
	refs.title.TextColor3 = ZONE_COLORS[state.crossTarget] or Colors.Yellow

	refs.humans.Visible = showCounts
	refs.zombies.Visible = showCounts
	-- Sin conteos, el centro usa todo el ancho.
	local centerWidth = if showCounts then 1 - COUNT_WIDTH * 2 else 0.94
	refs.center.Size = UDim2.fromScale(centerWidth, 1)
	if showCounts then
		refs.humansText.Text = tostring(state.humansLeft)
		refs.zombiesText.Text = tostring(countZombies())
	end
	updateCountdown(refs, state.phase, state.mode, state.crossTarget, state.timeLeft)
end

-- Esconde o muestra la tarjeta del HUD (lo usa la pantalla de premios).
function HudController.setResultsHidden(hidden: boolean)
	resultsHidden = hidden
	render()
end

-- Aviso grande en el centro: rebota al entrar y se desvanece solo.
function HudController.announce(text: string, color: Color3?, seconds: number?)
	local label = announceLabel
	local scale = announceScale
	if not label or not scale then
		return
	end
	announceCount += 1
	local mine = announceCount
	label.Text = text
	label.TextColor3 = color or Colors.Yellow
	label.TextTransparency = 0
	label.Visible = true
	UiTheme.pop(scale, 0.4)
	task.delay(seconds or ANNOUNCE_SECONDS, function()
		if announceCount ~= mine then
			return
		end
		local fade = TweenService:Create(label, ANNOUNCE_FADE, { TextTransparency = 1 })
		fade.Completed:Once(function()
			if announceCount == mine then
				label.Visible = false
			end
		end)
		fade:Play()
	end)
end

-- Conteo con ícono (persona azul o zombie verde) y número.
local function createCount(
	parent: Frame,
	name: string,
	zombie: boolean,
	anchorX: number
): (Frame, TextLabel)
	local holder = Instance.new("Frame")
	holder.Name = name
	holder.AnchorPoint = Vector2.new(anchorX, 0.5)
	holder.Position = UDim2.fromScale(anchorX, 0.5)
	holder.Size = UDim2.fromScale(COUNT_WIDTH, 0.8)
	holder.BackgroundTransparency = 1
	holder.Parent = parent

	local color = if zombie then Colors.Zombie else Colors.Human
	local icon = UiIcons.person(color, zombie)
	icon.AnchorPoint = Vector2.new(0, 0.5)
	icon.Position = UDim2.fromScale(0.08, 0.5)
	icon.Size = UDim2.fromScale(0.5, 0.9)
	icon.Parent = holder

	local text = UiTheme.label("Count", "0", color, 20)
	text.AnchorPoint = Vector2.new(1, 0.5)
	text.Position = UDim2.fromScale(0.95, 0.5)
	text.Size = UDim2.fromScale(0.45, 0.9)
	UiTheme.textOutline(text, Colors.Outline, 2.5)
	text.Parent = holder
	return holder, text
end

local function createCard(): CardRefs
	local panel = UiTheme.panel("PhaseCard")
	local root = panel.root
	root.LayoutOrder = CARD_ORDER
	root.Size = CARD_SIZE
	UiTheme.sizeLimit(root, CARD_MIN_SIZE, CARD_MAX_SIZE)
	root.Parent = UiTheme.topRow()

	local center = Instance.new("Frame")
	center.Name = "Center"
	center.AnchorPoint = Vector2.new(0.5, 0.5)
	center.Position = UDim2.fromScale(0.5, 0.5)
	center.Size = UDim2.fromScale(0.94, 1)
	center.BackgroundTransparency = 1
	center.Parent = panel.face

	local title = UiTheme.label("Title", "", Colors.Yellow, 14)
	title.AnchorPoint = Vector2.new(0.5, 0)
	title.Position = UDim2.fromScale(0.5, 0.08)
	title.Size = UDim2.fromScale(1, 0.34)
	UiTheme.textOutline(title, Colors.Outline, 2)
	title.Parent = center

	local main = UiTheme.label("Main", "", Colors.White, 26)
	main.AnchorPoint = Vector2.new(0.5, 1)
	main.Position = UDim2.fromScale(0.5, 0.95)
	main.Size = UDim2.fromScale(1, 0.56)
	UiTheme.textOutline(main, Colors.Outline, 3)
	main.Parent = center

	local humans, humansText = createCount(panel.face, "Humans", false, 0)
	local zombies, zombiesText = createCount(panel.face, "Zombies", true, 1)
	return {
		root = root,
		face = panel.face,
		center = center,
		title = title,
		main = main,
		humans = humans,
		humansText = humansText,
		zombies = zombies,
		zombiesText = zombiesText,
	}
end

local function createAnnouncer(playerGui: Instance)
	-- Por encima del HUD y de la tienda; por debajo de los premios.
	local gui = UiTheme.screenGui("Announce", 6)
	local label = UiTheme.label("Banner", "", Colors.Yellow, 50)
	label.AnchorPoint = Vector2.new(0.5, 0.5)
	label.Position = UDim2.fromScale(0.5, 0.33)
	label.Size = UDim2.fromScale(0.8, 0.11)
	label.Visible = false
	UiTheme.textOutline(label, Colors.Outline, 4)
	local scale = Instance.new("UIScale")
	scale.Parent = label
	label.Parent = gui
	gui.Parent = playerGui
	announceLabel = label
	announceScale = scale
end

-- El modo se decide junto con el mapa, al cerrar la votación: ahí se anuncia cuál ganó.
local function onMapDecided()
	local map = Maps.get(readString(Attributes.MAP))
	if
		map
		and readString(Attributes.PHASE) == "Intermission"
		and readString(Attributes.MODE) ~= ""
	then
		HudController.announce(`SIGUIENTE MAPA: {map.name}`, map.color)
	end
end

-- Avisos al cambiar de fase (la Estampida usa su propio aviso del silbato).
local function onPhaseChanged()
	local phase = readString(Attributes.PHASE)
	local mode = readString(Attributes.MODE)
	local isZombie = Players.LocalPlayer:GetAttribute(Attributes.ROL) == "Zombie"
	if phase == "Intermission" then
		onMapDecided() -- con un mapa fijo ya viene decidido
	elseif phase == "HeadStart" then
		if isZombie then
			HudController.announce("¡ERES EL ZOMBIE!", Colors.Zombie)
		elseif mode == "Stampede" then
			HudController.announce("¡PREPÁRATE PARA CRUZAR!", Colors.Turquoise)
		else
			HudController.announce("¡CORRE Y ESCÓNDETE!", Colors.Yellow)
		end
	elseif phase == "Round" and mode ~= "Stampede" then
		if isZombie then
			HudController.announce("¡A ATRAPAR HUMANOS!", Colors.Zombie)
		else
			HudController.announce("¡LOS ZOMBIES SALIERON!", Colors.Orange)
		end
	end
end

-- Segundos antes de empezar: los zombies ven dónde está cada humano, y los humanos lo saben.
local function onRevealing()
	if ReplicatedStorage:GetAttribute(Attributes.REVEALING) ~= true then
		return
	end
	local rol = Players.LocalPlayer:GetAttribute(Attributes.ROL)
	if rol == "Zombie" then
		HudController.announce("¡MIRA DÓNDE ESTÁN!", Colors.Zombie, Config.REVEAL_TIME - 1)
	elseif rol == "Humano" then
		HudController.announce("¡LOS ZOMBIES TE ESTÁN VIENDO!", Colors.Orange)
	end
end

-- Si te convierten durante la ronda, un aviso verde.
local function onRolChanged()
	local isZombie = Players.LocalPlayer:GetAttribute(Attributes.ROL) == "Zombie"
	if isZombie and readString(Attributes.PHASE) == "Round" then
		HudController.announce("¡AHORA ERES ZOMBIE!", Colors.Zombie)
	end
end

-- Al entrar se ve el nombre del juego, si no salió antes otro aviso (por ejemplo, el de la ronda).
local function showWelcome()
	if not game:IsLoaded() then
		game.Loaded:Wait()
	end
	if not Players.LocalPlayer.Character then
		Players.LocalPlayer.CharacterAdded:Wait()
	end
	if announceCount == 0 then
		HudController.announce(string.upper(Config.GAME_NAME), Colors.Yellow, WELCOME_SECONDS)
	end
end

function HudController.Init()
	local playerGui = Players.LocalPlayer:WaitForChild("PlayerGui")
	card = createCard()
	createAnnouncer(playerGui)
end

function HudController.Start()
	render()
	ReplicatedStorage.AttributeChanged:Connect(render)
	ReplicatedStorage:GetAttributeChangedSignal(Attributes.PHASE):Connect(onPhaseChanged)
	ReplicatedStorage:GetAttributeChangedSignal(Attributes.REVEALING):Connect(onRevealing)
	ReplicatedStorage:GetAttributeChangedSignal(Attributes.MODE):Connect(onMapDecided)
	ReplicatedStorage:GetAttributeChangedSignal(Attributes.MAP):Connect(onMapDecided)
	Players.LocalPlayer:GetAttributeChangedSignal(Attributes.ROL):Connect(onRolChanged)
	task.spawn(showWelcome)
end

return HudController
