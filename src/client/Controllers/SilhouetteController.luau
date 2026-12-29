--!strict
-- SilhouetteController: el zombie ve la silueta de los humanos a través de las paredes en dos
-- momentos: los segundos antes de que empiece la ronda (atributo Revealing) y, a oscuras, un
-- destello cada SIGHT_PULSE_EVERY segundos. Solo dibuja en esta pantalla y solo si eres zombie.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TweenService = game:GetService("TweenService")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Attributes = require(Shared:WaitForChild("Attributes"))
local Config = require(Shared:WaitForChild("Config"))
local SightRules = require(Shared:WaitForChild("SightRules"))

local MapEventState = require(script.Parent.Parent.MapEventState)

local INTERVAL = 0.1 -- cada cuánto se revisa (segundos)
local COLOR = Color3.fromRGB(255, 176, 66) -- naranja: se distingue de noche y del brillo verde
local FILL = 0.35 -- transparencia del relleno
local FADE = TweenInfo.new(0.35, Enum.EasingStyle.Sine)

local SilhouetteController = {}

-- Las que se ven ahora. Las que se están borrando ya no están aquí.
local shown: { [Player]: Highlight } = {}

-- El cuerpo de un humano vivo que está en el mapa; nil si no toca verlo.
local function humanBody(player: Player): Model?
	local character = player.Character
	local humanoid = character and character:FindFirstChildOfClass("Humanoid")
	local root = character and character:FindFirstChild("HumanoidRootPart")
	if
		player == Players.LocalPlayer
		or player:GetAttribute(Attributes.ROL) ~= "Humano"
		or not humanoid
		or humanoid.Health <= 0
		or not root
		or not root:IsA("BasePart")
		or root.Position.Z >= Config.LOBBY_MIN_Z
	then
		return nil
	end
	return character
end

local function show(player: Player, character: Model)
	local highlight = Instance.new("Highlight")
	highlight.Name = "Silhouette"
	highlight.Adornee = character
	highlight.DepthMode = Enum.HighlightDepthMode.AlwaysOnTop
	highlight.FillColor = COLOR
	highlight.OutlineColor = COLOR
	highlight.FillTransparency = FILL
	highlight.OutlineTransparency = 0
	highlight.Parent = character
	shown[player] = highlight
end

-- Se borra poco a poco y se destruye: un Highlight apagado sigue ocupando lugar.
local function hide(player: Player)
	local highlight = shown[player]
	if not highlight then
		return
	end
	shown[player] = nil
	local fade = TweenService:Create(highlight, FADE, {
		FillTransparency = 1,
		OutlineTransparency = 1,
	})
	fade.Completed:Once(function()
		highlight:Destroy()
	end)
	fade:Play()
end

local function update()
	local event = MapEventState.get()
	local isPulse = SightRules.isDark(event.kind, event.stage)
		and SightRules.pulseOn(
			event.now,
			event.startsAt,
			Config.SIGHT_PULSE_EVERY,
			Config.SIGHT_PULSE_TIME
		)
	local sees = SightRules.seesHumans(
		Players.LocalPlayer:GetAttribute(Attributes.ROL),
		ReplicatedStorage:GetAttribute(Attributes.REVEALING) == true,
		isPulse
	)
	for _, player in Players:GetPlayers() do
		local body = if sees then humanBody(player) else nil
		local current = shown[player]
		if current and (current.Adornee ~= body or current.Parent == nil) then
			hide(player)
			current = nil
		end
		if body and not current then
			show(player, body)
		end
	end
end

function SilhouetteController.Start()
	Players.PlayerRemoving:Connect(hide)
	task.spawn(function()
		while true do
			update()
			task.wait(INTERVAL)
		end
	end)
end

return SilhouetteController
