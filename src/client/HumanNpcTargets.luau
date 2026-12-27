--!strict
-- Encuentra al humano del mapa que se puede atrapar o rescatar ahora (módulo de apoyo del cliente).
-- Solo sirve para mostrar el botón y la marca: quién se lo lleva lo decide el servidor.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Workspace = game:GetService("Workspace")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Attributes = require(Shared:WaitForChild("Attributes"))
local Config = require(Shared:WaitForChild("Config"))
local GrabRules = require(Shared:WaitForChild("GrabRules"))
local HumanNpcRules = require(Shared:WaitForChild("HumanNpcRules"))

local HumanNpcTargets = {}

-- El más cercano a `position`, o nil si no hay o si ya ganaste todos los de esta ronda.
function HumanNpcTargets.nearest(position: Vector3, distance: number): Model?
	local player = Players.LocalPlayer
	local folder = Workspace:FindFirstChild(Config.NPC_FOLDER)
	if
		not folder
		or player:GetAttribute(Attributes.CARRYING) == true
		or not HumanNpcRules.canTake(
			player:GetAttribute(Attributes.NPC_PRIZES),
			Config.NPC_PRIZES_PER_ROUND
		)
	then
		return nil
	end
	local models: { Model } = {}
	local candidates: { GrabRules.Candidate } = {}
	for _, child in folder:GetChildren() do
		if child:IsA("Model") and child:GetAttribute(Attributes.NPC_FREE) == true then
			local root = child:FindFirstChild("HumanoidRootPart")
			if root and root:IsA("BasePart") then
				table.insert(models, child)
				table.insert(candidates, { id = #models, position = root.Position })
			end
		end
	end
	local index = GrabRules.nearestInRange(position, candidates, distance)
	return if index then models[index] else nil
end

return HumanNpcTargets
