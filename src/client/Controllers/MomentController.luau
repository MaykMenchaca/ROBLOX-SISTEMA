--!strict
-- Avisos de los momentos de emoción (cliente): rachas, "¡CONVERTIDO!" y "¡POR POCO!".
-- El servidor decide el momento y manda (kind, count); aquí solo se muestra y se suena.
-- Todo texto grande pasa por HudController.announce (un solo hueco de texto).

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Config = require(Shared:WaitForChild("Config"))
local MomentRules = require(Shared:WaitForChild("MomentRules"))
local RemoteNames = require(Shared:WaitForChild("RemoteNames"))

local CameraRig = require(script.Parent.Parent.CameraRig)
local GrabEffects = require(script.Parent.Parent.GrabEffects)
local UiTheme = require(script.Parent.Parent.UiTheme)
local GrabFxController = require(script.Parent.GrabFxController)
local HudController = require(script.Parent.HudController)

local Colors = UiTheme.Colors

-- Paleta local de racha: el color sube con el conteo y se queda en el último.
local STREAK_PALETTE = {
	Colors.Yellow,
	Colors.Orange,
	Colors.Red,
	Color3.fromRGB(190, 90, 255),
}

local MomentController = {}

-- Los argumentos llegan de la red: se validan antes de usarlos.
local function onMoment(kind: unknown, count: unknown)
	local momentKind, n = MomentRules.readMoment(kind, count, Config.MOMENT_MAX_COUNT)
	if momentKind == nil then
		return
	end

	if momentKind == "Rescue" then
		-- Rescate 1 ya tiene sus efectos: solo se anuncia la racha desde el 2.
		local text = MomentRules.streakText(momentKind, n)
		if text then
			HudController.announce(
				text,
				MomentRules.streakColor(n, STREAK_PALETTE),
				Config.MOMENT_TEXT_TIME
			)
			GrabEffects.playUiSound("Streak")
		end
	elseif momentKind == "Converted" then
		local text = MomentRules.streakText(momentKind, n) or "¡CONVERTIDO!"
		local color = if n >= 2 then MomentRules.streakColor(n, STREAK_PALETTE) else Colors.Zombie
		HudController.announce(text, color, Config.MOMENT_TEXT_TIME)
		GrabFxController.confetti(Players.LocalPlayer, GrabEffects.COLORS.convert)
		GrabEffects.playUiSound(if n >= 2 then "Streak" else "Convert")
	else -- NearMiss
		HudController.announce("¡POR POCO!", Colors.Orange, Config.MOMENT_TEXT_TIME)
		CameraRig.shake(Config.CAMERA_SHAKE_STRENGTH, Config.CAMERA_SHAKE_TIME)
		GrabEffects.playUiSound("NearMiss")
	end
end

function MomentController.Start()
	-- Start no espera: el remote (lo crea el servidor) se busca en otro hilo.
	task.spawn(function()
		local remote = ReplicatedStorage:WaitForChild(RemoteNames.FOLDER)
			:WaitForChild(RemoteNames.ROUND_MOMENT)
		if remote:IsA("RemoteEvent") then
			remote.OnClientEvent:Connect(onMoment)
		else
			warn("[MomentController] RoundMoment no es un RemoteEvent:", remote.ClassName)
		end
	end)
end

return MomentController
