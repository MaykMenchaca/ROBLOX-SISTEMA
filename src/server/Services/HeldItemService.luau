--!strict
-- HeldItemService: único dueño del modelo que se ve en la mano (pistola de agua o bate inflable)
-- y de su Weld. Lo ve el humano vivo con la habilidad equipada Water o Pusher, y quien
-- practica con ella en el lobby (TrialSkill).
-- El giro del bate lo hace el servidor (tween del C0 del Weld), así lo ven todos.

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TweenService = game:GetService("TweenService")

local Attributes = require(ReplicatedStorage.Shared.Attributes)
local Animations = require(ReplicatedStorage.Shared.Animations)
local SkillRules = require(ReplicatedStorage.Shared.SkillRules)
local Trove = require(ReplicatedStorage.Packages.Trove)

local ToolModels = require(script.Parent.Parent.ToolModels)

type TroveObject = typeof(Trove.new())
type ToolKind = ToolModels.ToolKind

type Held = {
	kind: ToolKind,
	character: Model,
	hand: BasePart,
	model: Model,
	weld: Weld,
	grip: CFrame,
	tween: Tween?,
}

-- El bate barre de derecha a izquierda (igual que la estela de HitFx) y vuelve.
local SWING_FROM = CFrame.Angles(0, math.rad(-70), 0)
local SWING_TO = CFrame.Angles(0, math.rad(85), 0)
local SWING_INFO = TweenInfo.new(0.16, Enum.EasingStyle.Quad, Enum.EasingDirection.Out)
local RETURN_INFO = TweenInfo.new(0.25, Enum.EasingStyle.Quad, Enum.EasingDirection.InOut)
local WAIT_TIMEOUT = 10

local held: { [Player]: Held } = {}
local playerTroves: { [Player]: TroveObject } = {}
-- Trove hijo por personaje (conexión de Humanoid.Died).
local characterTroves: { [Player]: TroveObject } = {}

local HeldItemService = {}

local function stopTween(entry: Held)
	local tween = entry.tween
	if tween then
		entry.tween = nil
		tween:Cancel()
		tween:Destroy()
		entry.weld.C0 = entry.grip
	end
end

local function clear(player: Player)
	local entry = held[player]
	if entry then
		held[player] = nil
		stopTween(entry)
		entry.model:Destroy()
	end
end

-- Qué debe tener en la mano ahora mismo (nil = nada).
local function wantedKind(player: Player, character: Model): ToolKind?
	local humanoid = character:FindFirstChildOfClass("Humanoid")
	if humanoid == nil or humanoid.Health <= 0 then
		return nil
	end
	local skill = SkillRules.currentSkill(
		player:GetAttribute(Attributes.ROL) :: string?,
		player:GetAttribute(Attributes.HUMAN_SKILL) :: string?,
		nil, -- el zombie no lleva nada en la mano
		player:GetAttribute(Attributes.TRIAL_SKILL) :: string?
	)
	if skill == "Water" or skill == "Pusher" then
		return skill :: ToolKind
	end
	return nil
end

local function findHand(character: Model): (BasePart?, boolean)
	local hand = character:FindFirstChild("RightHand")
	if hand and hand:IsA("BasePart") then
		return hand, false
	end
	local arm = character:FindFirstChild("Right Arm") -- R6
	if arm and arm:IsA("BasePart") then
		return arm, true
	end
	return nil, false
end

local function refresh(player: Player)
	local character = player.Character
	local kind: ToolKind? = if character then wantedKind(player, character) else nil
	local current = held[player]

	if character == nil or kind == nil then
		clear(player)
		return
	end
	local hand, isR6 = findHand(character)
	if hand == nil then
		clear(player)
		return
	end
	if
		current
		and current.kind == kind
		and current.character == character
		and current.hand == hand -- el cuerpo de bloques de una skin trae una mano nueva
		and current.model.Parent == character
	then
		return
	end

	-- Primero se borra la referencia vieja (su modelo pudo morir con el personaje anterior).
	clear(player)

	local model, handle = ToolModels.build(kind)
	local grip = ToolModels.GRIPS[kind]
	if isR6 then
		grip = ToolModels.R6_ARM_OFFSET * grip
	end
	-- Se mueve el modelo entero: mover solo el Handle dejaba las demás piezas tiradas lejos.
	model:PivotTo(hand.CFrame * grip)

	local weld = Instance.new("Weld")
	weld.Name = "HeldItemWeld"
	weld.Part0 = hand
	weld.Part1 = handle
	weld.C0 = grip
	weld.Parent = handle

	held[player] = {
		kind = kind,
		character = character,
		hand = hand,
		model = model,
		weld = weld,
		grip = grip,
		tween = nil,
	}
	model.Parent = character
end

-- Mueve el bate a `goal`; `onDone` se llama solo si nadie interrumpió el movimiento.
local function playTween(entry: Held, info: TweenInfo, goal: CFrame, onDone: (() -> ())?)
	local tween = TweenService:Create(entry.weld, info, { C0 = goal })
	entry.tween = tween
	tween.Completed:Once(function()
		if entry.tween ~= tween then
			return
		end
		entry.tween = nil
		tween:Destroy()
		if onDone then
			onDone()
		end
	end)
	tween:Play()
end

-- Barre con el bate y vuelve. No hace nada si no tiene el bate.
function HeldItemService.swing(player: Player)
	local entry = held[player]
	if entry == nil or entry.kind ~= "Pusher" or entry.model.Parent == nil then
		return
	end
	-- Con una animación de bate, el giro lo hace la animación y no este tween. Las
	-- animaciones son de R15: un personaje R6 sigue usando el tween.
	local humanoid = entry.character:FindFirstChildOfClass("Humanoid")
	local isR15 = humanoid ~= nil and humanoid.RigType == Enum.HumanoidRigType.R15
	if Animations.BatSwing.id ~= "" and isR15 then
		return
	end
	stopTween(entry)
	entry.weld.C0 = SWING_FROM * entry.grip
	playTween(entry, SWING_INFO, SWING_TO * entry.grip, function()
		playTween(entry, RETURN_INFO, entry.grip, nil)
	end)
end

local function clearCharacterTrove(player: Player)
	local characterTrove = characterTroves[player]
	if characterTrove then
		characterTroves[player] = nil
		local playerTrove = playerTroves[player]
		if playerTrove then
			-- Remove limpia el hijo Y lo saca del Trove del jugador (sin entradas muertas).
			playerTrove:Remove(characterTrove)
		else
			characterTrove:Destroy()
		end
	end
end

local function onCharacter(player: Player, trove: TroveObject, character: Model)
	clearCharacterTrove(player)
	local characterTrove = trove:Extend()
	characterTroves[player] = characterTrove
	-- El Humanoid y la mano pueden tardar un poco: se espera sin bloquear a nadie.
	task.spawn(function()
		local humanoid = character:WaitForChild("Humanoid", WAIT_TIMEOUT)
		if humanoid == nil or not humanoid:IsA("Humanoid") or player.Character ~= character then
			return
		end
		if characterTroves[player] ~= characterTrove then
			return
		end
		characterTrove:Connect(humanoid.Died, function()
			refresh(player)
		end)
		-- SkinService puede cambiar el cuerpo: la mano se reemplaza y hay que volver a pegar el objeto.
		characterTrove:Connect(character.ChildAdded, function(child: Instance)
			if child.Name == "RightHand" then
				refresh(player)
			end
		end)
		refresh(player)
	end)
end

function HeldItemService.OnPlayerAdded(player: Player)
	local trove = Trove.new()
	playerTroves[player] = trove

	trove:Connect(player.CharacterAdded, function(character: Model)
		onCharacter(player, trove, character)
	end)
	trove:Connect(player.CharacterAppearanceLoaded, function()
		refresh(player)
	end)
	trove:Connect(player.CharacterRemoving, function()
		clearCharacterTrove(player)
		clear(player)
	end)
	for _, name in { Attributes.ROL, Attributes.HUMAN_SKILL, Attributes.TRIAL_SKILL } do
		trove:Connect(player:GetAttributeChangedSignal(name), function()
			refresh(player)
		end)
	end

	local character = player.Character
	if character then
		onCharacter(player, trove, character)
	end
end

function HeldItemService.OnPlayerRemoving(player: Player)
	clearCharacterTrove(player)
	clear(player)
	local trove = playerTroves[player]
	if trove then
		playerTroves[player] = nil
		trove:Destroy()
	end
end

return HeldItemService
