--!strict
-- Aviso para quien apenas aprende (5.5): las primeras veces que atrapan a alguien y tú
-- puedes rescatarlo, sale un aviso con su nombre y una línea que te lleva hasta él.
-- Solo lee atributos que pone el servidor; no decide nada.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Attributes = require(Shared:WaitForChild("Attributes"))
local Config = require(Shared:WaitForChild("Config"))
local GrabRules = require(Shared:WaitForChild("GrabRules"))
local Trove = require(ReplicatedStorage:WaitForChild("Packages"):WaitForChild("Trove"))

local GuideLine = require(script.Parent.Parent.GuideLine)
local UiTheme = require(script.Parent.Parent.UiTheme)
local HudController = require(script.Parent.HudController)

type TroveObject = typeof(Trove.new())

local TICK = 0.2 -- cada cuánto se revisa (segundos)
local MAX_DISTANCE = 120 -- más lejos ya no se llega a tiempo (studs)

local RescueTipController = {}

local shown = 0
local target: Player? = nil
local targetTrove: TroveObject? = nil

local function rootOf(player: Player): BasePart?
	local character = player.Character
	local root = if character then character:FindFirstChild("HumanoidRootPart") else nil
	return if root and root:IsA("BasePart") then root else nil
end

local function isTrapped(player: Player): boolean
	return player.Parent == Players and player:GetAttribute(Attributes.STATE) == "Atrapado"
end

local function canRescue(): boolean
	local me = Players.LocalPlayer
	return me:GetAttribute(Attributes.ROL) == "Humano"
		and me:GetAttribute(Attributes.STATE) == "Libre"
end

local function nearestTrapped(): Player?
	local myRoot = rootOf(Players.LocalPlayer)
	if not myRoot then
		return nil
	end
	local trapped: { Player } = {}
	local candidates: { GrabRules.Candidate } = {}
	for _, player in Players:GetPlayers() do
		local root = rootOf(player)
		if player ~= Players.LocalPlayer and root and isTrapped(player) then
			table.insert(trapped, player)
			table.insert(candidates, { id = #trapped, position = root.Position })
		end
	end
	local index = GrabRules.nearestInRange(myRoot.Position, candidates, MAX_DISTANCE)
	return if index then trapped[index] else nil
end

local function clear()
	local trove = targetTrove
	target = nil
	targetTrove = nil
	if trove then
		trove:Destroy()
	end
end

local function update()
	local current = target
	if current then
		if not isTrapped(current) or not canRescue() then
			clear()
		end
		return
	end
	if not canRescue() then
		return
	end
	local victim = nearestTrapped()
	local character = if victim then victim.Character else nil
	if not victim or not character then
		return
	end
	local trove = Trove.new()
	if not GuideLine.show(trove, character) then
		trove:Destroy()
		return
	end
	shown += 1
	target = victim
	targetTrove = trove
	HudController.announce(
		`¡ATRAPARON A {victim.DisplayName}! ¡RESCÁTALO!`,
		UiTheme.Colors.Yellow
	)
end

function RescueTipController.Start()
	task.spawn(function()
		-- Al mostrar el último aviso se espera a que termine y ya no se revisa más.
		while shown < Config.RESCUE_TIPS or target do
			update()
			task.wait(TICK)
		end
	end)
end

return RescueTipController
