--!strict
-- Zona de golpe del bate: mientras lo puedes usar, pinta en el piso hasta dónde llega y hacia
-- qué lado pegaría: donde arrastras el botón; si no, al zombie más cercano; si no, al frente.
-- Se pone naranja (y el botón late) cuando hay alguien dentro. Es solo una ayuda visual con
-- las mismas cuentas del servidor (SkillRules); a quién le pegas lo decide él.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Config = require(Shared:WaitForChild("Config"))
local Trove = require(ReplicatedStorage:WaitForChild("Packages"):WaitForChild("Trove"))

local BatRange = require(script.Parent.Parent.BatRange)
local SkillTargets = require(script.Parent.Parent.SkillTargets)
local AimController = require(script.Parent.AimController)
local SkillController = require(script.Parent.SkillController)

type TroveObject = typeof(Trove.new())

local TICK = 0.1 -- cada cuánto se busca a quién pegarle (segundos)

local BatRangeController = {}

local shownTrove: TroveObject? = nil
local shownRoot: BasePart? = nil
local range: BatRange.BatRange? = nil
local target: SkillTargets.Target? = nil -- a quién iría un toque del botón

local function hide()
	local trove = shownTrove
	shownTrove, shownRoot, range, target = nil, nil, nil, nil
	if trove then
		trove:Destroy()
		SkillController.setInReach(false)
	end
end

-- Hacia dónde pegaría si sueltas o tocas el botón ahora.
local function direction(root: BasePart): Vector3
	local aimed = SkillController.getAim()
	if aimed then
		return aimed
	end
	local current = target
	return (if current then AimController.directionTo(current) else nil) or root.CFrame.LookVector
end

local function show(humanoid: Humanoid, root: BasePart)
	local trove = Trove.new()
	local drawn = BatRange.show(trove, humanoid, root)
	shownTrove, shownRoot, range = trove, root, drawn
	-- Por cuadro solo mientras se ve: el personaje gira y el abanico debe seguir apuntando igual.
	trove:Connect(RunService.RenderStepped, function()
		local flat = root.CFrame:VectorToObjectSpace(direction(root))
		drawn.setAngle(math.atan2(-flat.X, -flat.Z))
	end)
end

local function update()
	local humanoid, root = SkillTargets.aliveBody(Players.LocalPlayer)
	if not humanoid or not root or SkillController.usableSkill() ~= "Pusher" then
		hide()
		return
	end
	if shownRoot ~= root then
		hide()
		show(humanoid, root)
	end
	target = AimController.findTarget("Pusher")
	local aimed = SkillController.getAim()
	local hot = if aimed
		then SkillTargets.anyInCone(root.Position, aimed, Config.PUSHER_RANGE, Config.PUSHER_CONE)
		else target ~= nil
	local current = range
	if current then
		current.setHot(hot)
	end
	SkillController.setInReach(hot)
end

function BatRangeController.Start()
	task.spawn(function()
		while true do
			update()
			task.wait(TICK)
		end
	end)
end

return BatRangeController
