--!strict
-- NameTagController: en los mapas no se ve el nombre de nadie, para que esconderse sirva.
-- En el lobby los nombres se ven normales. Solo cambia esta pantalla.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Config = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("Config"))

local INTERVAL = 0.25 -- cada cuánto se revisa dónde está cada quien (segundos)

local NameTagController = {}

local function update()
	for _, player in Players:GetPlayers() do
		local character = player.Character
		local humanoid = character and character:FindFirstChildOfClass("Humanoid")
		local root = character and character:FindFirstChild("HumanoidRootPart")
		if not humanoid then
			continue
		end
		-- Lejos no llega el cuerpo (streaming): sin él no hay nombre que esconder.
		local inMap = root ~= nil and root:IsA("BasePart") and root.Position.Z < Config.LOBBY_MIN_Z
		local wanted = if inMap
			then Enum.HumanoidDisplayDistanceType.None
			else Enum.HumanoidDisplayDistanceType.Viewer
		if humanoid.DisplayDistanceType ~= wanted then
			humanoid.DisplayDistanceType = wanted
		end
	end
end

function NameTagController.Start()
	task.spawn(function()
		while true do
			update()
			task.wait(INTERVAL)
		end
	end)
end

return NameTagController
