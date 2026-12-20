--!strict
-- Avisos de acierto de las habilidades (cliente). El servidor decide si hubo acierto y manda
-- "Hit" (X en la cruz) o "Bonk" (texto sobre el golpeado); aquí solo se muestra y se suena.

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local RemoteNames = require(Shared:WaitForChild("RemoteNames"))

local AimController = require(script.Parent.AimController)
local GrabEffects = require(script.Parent.Parent.GrabEffects)

local BONK_TEXT = "¡BONK!"
local BONK_OFFSET = Vector3.new(0, 3, 0) -- sobre la cabeza del golpeado

local SkillFeedbackController = {}

-- Los argumentos llegan de la red: se validan antes de usarlos.
local function onFeedback(kind: unknown, position: unknown)
	if typeof(position) ~= "Vector3" then
		return
	end
	if kind == "Hit" then
		AimController.showHitMarker()
		GrabEffects.playUiSound("Hit")
	elseif kind == "Bonk" then
		GrabEffects.floatTextAt(position + BONK_OFFSET, BONK_TEXT, GrabEffects.COLORS.bonk)
		GrabEffects.playUiSound("Bonk")
	end
end

function SkillFeedbackController.Start()
	-- Start no espera: el remote (lo crea el servidor) se busca en otro hilo.
	task.spawn(function()
		local remote = ReplicatedStorage:WaitForChild(RemoteNames.FOLDER)
			:WaitForChild(RemoteNames.SKILL_FEEDBACK)
		if remote:IsA("RemoteEvent") then
			remote.OnClientEvent:Connect(onFeedback)
		else
			warn("[SkillFeedbackController] SkillFeedback no es un RemoteEvent:", remote.ClassName)
		end
	end)
end

return SkillFeedbackController
