--!strict
-- MetroController: letrero con cuenta atrás y piso de color en cada parada del Mostro Metro, y
-- pantalla corta mientras viajas. Todo es dibujo: quién viaja lo decide MetroService.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TweenService = game:GetService("TweenService")
local Workspace = game:GetService("Workspace")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Attributes = require(Shared:WaitForChild("Attributes"))
local Config = require(Shared:WaitForChild("Config"))
local MetroRules = require(Shared:WaitForChild("MetroRules"))
local Pieces = require(Shared:WaitForChild("Pieces"))
local Trove = require(ReplicatedStorage:WaitForChild("Packages"):WaitForChild("Trove"))

local FxKit = require(script.Parent.Parent.FxKit)
local GrabEffects = require(script.Parent.Parent.GrabEffects)
local UiTheme = require(script.Parent.Parent.UiTheme)

type TroveObject = typeof(Trove.new())
type Stop = { trove: TroveObject, sign: BillboardGui, label: TextLabel, floor: Part }

local Colors = UiTheme.Colors

local INTERVAL = 0.1 -- cada cuánto se revisa el horario (segundos)
local SIGN_SIZE = UDim2.fromScale(13, 4) -- studs
local SIGN_DISTANCE = 130 -- desde dónde se lee (studs)
local FADE_IN = TweenInfo.new(Config.METRO_FADE * 0.75, Enum.EasingStyle.Sine)
local FADE_OUT = TweenInfo.new(0.35, Enum.EasingStyle.Sine)
local PHASE_COLORS: { [MetroRules.Phase]: Color3 } = {
	Closed = Colors.Red,
	Warning = Colors.Yellow,
	Open = Colors.Green,
}

local MetroController = {}

local stops: { [BasePart]: Stop } = {}
local curtain: Frame? = nil
local curtainText: TextLabel? = nil

local function addStop(instance: Instance)
	if not instance:IsA("BasePart") or stops[instance] then
		return
	end
	local trove = Trove.new()

	local sign = Instance.new("BillboardGui")
	sign.Name = "MetroSign"
	sign.Size = SIGN_SIZE
	sign.StudsOffsetWorldSpace = Vector3.new(0, instance.Size.Y / 2 + 2.5, 0)
	sign.LightInfluence = 0 -- se lee también en el apagón
	sign.MaxDistance = SIGN_DISTANCE
	sign.Enabled = false
	local label = UiTheme.label("Text", "", Colors.White, 60)
	label.Size = UDim2.fromScale(1, 1)
	UiTheme.textOutline(label, Colors.Outline, 3)
	label.Parent = sign
	trove:Add(sign)
	sign.Parent = instance

	-- Piso de color: rojo = cerrado, amarillo = ya llega, verde = súbete.
	local floor = FxKit.newPart("MetroFloor")
	floor.Material = Enum.Material.Neon
	floor.Size = Vector3.new(instance.Size.X, 0.1, instance.Size.Z)
	floor.CFrame = instance.CFrame * CFrame.new(0, 0.1 - instance.Size.Y / 2, 0)
	trove:Add(floor)
	floor.Parent = instance

	stops[instance] = { trove = trove, sign = sign, label = label, floor = floor }
end

local function removeStop(instance: Instance)
	local stop = stops[instance :: BasePart]
	if stop then
		stops[instance :: BasePart] = nil
		stop.trove:Destroy()
	end
end

local function textFor(phase: MetroRules.Phase, seconds: number, nextStop: number): string
	local left = math.ceil(seconds)
	if phase == "Open" then
		return `HOP ON! / ¡SÚBETE! {left}\nTO STOP / PARADA {nextStop}`
	elseif phase == "Warning" then
		return `ARRIVING / YA LLEGA {left}\nTO STOP / PARADA {nextStop}`
	end
	return `METRO {left}\nTO STOP / PARADA {nextStop}`
end

local function update()
	if next(stops) == nil then
		return
	end
	local offset = Pieces.number(ReplicatedStorage, Attributes.METRO_OFFSET, 0)
	local phase, seconds = MetroRules.at(Workspace:GetServerTimeNow() + offset, Config.METRO_TIMES)
	local color = PHASE_COLORS[phase]
	for part, stop in stops do
		local nextStop = part:GetAttribute(Attributes.METRO_NEXT)
		local works = typeof(nextStop) == "number" -- sin otra parada no hay viaje
		stop.sign.Enabled = works
		stop.floor.Transparency = if not works then 1 elseif phase == "Closed" then 0.8 else 0.45
		if works then
			local text = textFor(phase, seconds, nextStop :: number)
			if stop.label.Text ~= text then
				stop.label.Text = text
			end
			stop.label.TextColor3 = color
			stop.floor.Color = color
		end
	end
end

-- Telón mientras viajas: se tapa la pantalla, el servidor te mueve y se destapa.
local function onRide()
	local frame, text = curtain, curtainText
	if not frame or not text then
		return
	end
	local stopId = Players.LocalPlayer:GetAttribute(Attributes.METRO_RIDE)
	local riding = typeof(stopId) == "number"
	if riding then
		text.Text = `MOSTRO METRO\nSTOP / PARADA {stopId}`
		GrabEffects.playUiSound("Whistle")
	end
	local goal = if riding then 0 else 1
	local info = if riding then FADE_IN else FADE_OUT
	UiTheme.play(frame, info, { BackgroundTransparency = goal })
	UiTheme.play(text, info, { TextTransparency = goal })
	local outline = text:FindFirstChildOfClass("UIStroke")
	if outline then
		TweenService:Create(outline, info, { Transparency = goal }):Play()
	end
end

function MetroController.Init()
	local gui = UiTheme.screenGui("MetroRide", 8)
	gui.ScreenInsets = Enum.ScreenInsets.None -- tapa también las orillas del teléfono
	local frame = Instance.new("Frame")
	frame.Name = "Curtain"
	frame.Size = UDim2.fromScale(1, 1)
	frame.BackgroundColor3 = Colors.Outline
	frame.BackgroundTransparency = 1
	frame.BorderSizePixel = 0
	frame.Active = false -- no roba toques
	local text = UiTheme.label("Text", "", Colors.Yellow, 60)
	text.AnchorPoint = Vector2.new(0.5, 0.5)
	text.Position = UDim2.fromScale(0.5, 0.5)
	text.Size = UDim2.fromScale(0.8, 0.3)
	text.TextTransparency = 1
	UiTheme.textOutline(text, Colors.Shadow, 3).Transparency = 1
	text.Parent = frame
	frame.Parent = gui
	gui.Parent = Players.LocalPlayer:WaitForChild("PlayerGui")
	curtain = frame
	curtainText = text
end

function MetroController.Start()
	Pieces.watch(Pieces.TAGS.METRO_STOP, addStop, removeStop)
	Players.LocalPlayer:GetAttributeChangedSignal(Attributes.METRO_RIDE):Connect(onRide)
	task.spawn(function()
		while true do
			update()
			task.wait(INTERVAL)
		end
	end)
end

return MetroController
