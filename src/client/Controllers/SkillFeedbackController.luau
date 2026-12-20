--!strict
-- Avisos de acierto de las habilidades (cliente). El servidor decide si hubo acierto y manda
-- "Hit" (X en la cruz, solo a quien disparó), "Swing" (estela del bate) o "Bonk" (golpe);
-- estos dos los ven todos los que estén cerca. Aquí solo se muestra y se suena.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local RemoteNames = require(Shared:WaitForChild("RemoteNames"))

local AimController = require(script.Parent.AimController)
local GrabEffects = require(script.Parent.Parent.GrabEffects)
local HitFx = require(script.Parent.Parent.HitFx)

local BONK_TEXT = "¡BONK!"
local BONK_DELAY = 0.05 -- el golpe llega un instante después de la estela (segundos)

local SkillFeedbackController = {}

-- Los argumentos llegan de la red: se validan antes de usarlos.
local function onFeedback(kind: unknown, position: unknown, look: unknown, attacker: unknown)
	if typeof(position) ~= "Vector3" then
		return
	end
	if kind == "Hit" then
		AimController.showHitMarker()
		GrabEffects.playUiSound("Hit")
	elseif kind == "Bonk" then
		local isMine = attacker == Players.LocalPlayer
		task.delay(BONK_DELAY, function()
			HitFx.hit(position, BONK_TEXT, GrabEffects.COLORS.bonk, isMine)
		end)
	elseif kind == "Swing" and typeof(look) == "Vector3" then
		HitFx.swing(position, look, GrabEffects.COLORS.bonk)
	end
end

function SkillFeedbackController.Start()
	HitFx.preload()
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
