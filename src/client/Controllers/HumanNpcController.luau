--!strict
-- Humanos del mapa (lado del cliente): la línea que lleva al refugio cuando cargas a uno, la
-- tarjeta del zombie que ganaste y el giro del zombie que sale. Solo muestra; no decide nada.

local ContentProvider = game:GetService("ContentProvider")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local Workspace = game:GetService("Workspace")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Attributes = require(Shared:WaitForChild("Attributes"))
local Collectibles = require(Shared:WaitForChild("Collectibles"))
local Config = require(Shared:WaitForChild("Config"))
local RemoteNames = require(Shared:WaitForChild("RemoteNames"))
local Trove = require(ReplicatedStorage:WaitForChild("Packages"):WaitForChild("Trove"))

local GrabEffects = require(script.Parent.Parent.GrabEffects)
local GuideLine = require(script.Parent.Parent.GuideLine)
local UiTheme = require(script.Parent.Parent.UiTheme)
local ZombieWonCard = require(script.Parent.Parent.ZombieWonCard)
local GrabFxController = require(script.Parent.GrabFxController)
local HudController = require(script.Parent.HudController)

type TroveObject = typeof(Trove.new())

local SPIN_SPEED = 1.6 -- giro del zombie que sale (radianes por segundo)
local REFUGE_WAIT = 5 -- espera máxima a que llegue el refugio (segundos)

local HumanNpcController = {}

local card: ZombieWonCard.Card? = nil
local guideTrove: TroveObject? = nil

local function clearGuide()
	local trove = guideTrove
	guideTrove = nil
	if trove then
		trove:Destroy()
	end
end

local function showGuide()
	clearGuide()
	local player = Players.LocalPlayer
	if player:GetAttribute(Attributes.CARRYING) ~= true then
		return
	end
	if ReplicatedStorage:GetAttribute(Attributes.MODE) == "Stampede" then
		-- El cruce ya tiene su propia flecha hacia la zona.
		HudController.announce("¡LLÉVALO A LA ZONA SEGURA!", UiTheme.Colors.Turquoise)
		return
	end
	HudController.announce("¡LLÉVALO AL REFUGIO!", UiTheme.Colors.Turquoise)
	local trove = Trove.new()
	guideTrove = trove
	task.spawn(function()
		local folder = Workspace:WaitForChild(Config.REFUGE_FOLDER, REFUGE_WAIT)
		local refuge = folder and folder:WaitForChild(`Refuge{player.UserId}`, REFUGE_WAIT)
		local base = refuge and refuge:WaitForChild("Base", REFUGE_WAIT)
		-- Mientras llegaba pudo haberlo soltado.
		if guideTrove == trove and base and base:IsA("BasePart") then
			GuideLine.show(trove, base)
		end
	end)
end

-- Los argumentos llegan de la red: se validan antes de usarlos.
local function onZombieWon(id: unknown, copies: unknown)
	local info = Collectibles.get(id)
	if not info or typeof(id) ~= "string" or typeof(copies) ~= "number" or copies < 1 then
		return
	end
	local current = card
	if current then
		current.show(id, copies, Config.NPC_REVEAL_TIME)
	end
	GrabFxController.confetti(Players.LocalPlayer, Collectibles.RARITIES[info.rarity].color)
	GrabEffects.playUiSound(if info.rarity == "Comun" then "Convert" else "Streak")
end

function HumanNpcController.Init()
	card = ZombieWonCard.create(Players.LocalPlayer:WaitForChild("PlayerGui"))
end

function HumanNpcController.Start()
	local player = Players.LocalPlayer
	player:GetAttributeChangedSignal(Attributes.CARRYING):Connect(showGuide)

	-- Start no espera: el remote y la carpeta (los crea el servidor) se buscan en otro hilo.
	task.spawn(function()
		local remote = ReplicatedStorage:WaitForChild(RemoteNames.FOLDER)
			:WaitForChild(RemoteNames.ZOMBIE_WON)
		if remote:IsA("RemoteEvent") then
			remote.OnClientEvent:Connect(onZombieWon)
		end
	end)
	-- Los modelos se cargan desde el principio: el primer zombie que salga ya se ve completo.
	task.spawn(function()
		local models = ReplicatedStorage:WaitForChild(Config.ZOMBIE_MODELS_FOLDER)
		pcall(function()
			ContentProvider:PreloadAsync({ models })
		end)
	end)
	task.spawn(function()
		local folder = Workspace:WaitForChild(Config.NPC_FOLDER)
		RunService.Heartbeat:Connect(function(dt: number)
			for _, child in folder:GetChildren() do
				local base = if child.Name == "Reveal" then child:FindFirstChild("Base") else nil
				if base and base:IsA("BasePart") then
					local spin = CFrame.Angles(0, SPIN_SPEED * dt, 0)
					base.CFrame = CFrame.new(base.Position) * spin * base.CFrame.Rotation
				end
			end
		end)
	end)
end

return HumanNpcController
