--!strict
-- SkinService: único dueño del aspecto del personaje (colores, ropa oculta, piezas pegadas y
-- modelos de cuerpo hechos en Blender).
-- El resplandor del zombie es de InfectionService.
-- Las skins con modelo ponen antes el cuerpo clásico de bloques (R15): cada avatar tiene brazos y
-- piernas de otro tamaño, y estirar las piezas para que cupieran las deformaba.
-- Todo lo temporal vive en un Trove por personaje: al quitar la skin se restaura el avatar.

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local ServerStorage = game:GetService("ServerStorage")

local Attributes = require(ReplicatedStorage.Shared.Attributes)
local Config = require(ReplicatedStorage.Shared.Config)
local ShopRules = require(ReplicatedStorage.Shared.ShopRules)
local Trove = require(ReplicatedStorage.Packages.Trove)

local SkinLooks = require(script.Parent.Parent.SkinLooks)
local DataService = require(script.Parent.DataService)
local InfectionService = require(script.Parent.InfectionService)

type TroveObject = typeof(Trove.new())
type Look = SkinLooks.Look

type Applied = {
	trove: TroveObject,
	character: Model,
	skinId: string,
}

-- Qué cuerpo lleva el personaje. Solo existe si alguna vez se le puso el de bloques.
type Body = {
	character: Model,
	original: HumanoidDescription, -- el avatar tal como llegó, para devolverlo
	isBlock: boolean,
	busy: boolean, -- Roblox está cambiando el cuerpo (tarda un momento)
}

local PART_NAME = "SkinPart"
local MODEL_PART_NAME = "SkinModelPart"
local MODELS_FOLDER = "SkinModels" -- carpeta en ServerStorage con los modelos de cuerpo
-- Atributos de cada pieza del modelo: a qué parte del cuerpo se pega (sin él, a la que se llama
-- igual) y en qué lugar respecto a ella (sin él, justo en su centro).
local ATTACH_ATTRIBUTE = "Attach"
local OFFSET_ATTRIBUTE = "Offset"
-- Partes R15 a las que se puede pegar una pieza.
local R15_PARTS: { [string]: true } = {
	Head = true,
	UpperTorso = true,
	LowerTorso = true,
	LeftUpperArm = true,
	LeftLowerArm = true,
	LeftHand = true,
	RightUpperArm = true,
	RightLowerArm = true,
	RightHand = true,
	LeftUpperLeg = true,
	LeftLowerLeg = true,
	LeftFoot = true,
	RightUpperLeg = true,
	RightLowerLeg = true,
	RightFoot = true,
}

local applied: { [Player]: Applied } = {}
local bodies: { [Player]: Body } = {}
local playerTroves: { [Player]: TroveObject } = {}

local SkinService = {}

local function isClothing(instance: Instance): boolean
	return instance:IsA("Accessory")
		or instance:IsA("Shirt")
		or instance:IsA("Pants")
		or instance:IsA("ShirtGraphic")
end

-- Quita la ropa/accesorio del personaje y deja al Trove devolverlo después.
local function hide(character: Model, item: Instance, trove: TroveObject)
	item.Parent = nil
	trove:Add(function()
		if character.Parent ~= nil then
			item.Parent = character
		end
	end)
end

local function findAttachPart(character: Model, attach: "Head" | "Torso"): BasePart?
	local name = if attach == "Head" then "Head" else "UpperTorso"
	local part = character:FindFirstChild(name)
	if part == nil and attach == "Torso" then
		part = character:FindFirstChild("Torso") -- R6
	end
	if part ~= nil and part:IsA("BasePart") then
		return part
	end
	return nil
end

-- Hace invisible una parte del avatar (y su cara) mientras la tapa una pieza del modelo.
-- Ojo: si algún día otro sistema cambia la Transparency del personaje, al quitar la skin
-- se restaura el valor guardado aquí; ese sistema debería tocar también las SkinModelPart.
local function hidePart(part: BasePart, trove: TroveObject)
	local oldTransparency = part.Transparency
	part.Transparency = 1
	trove:Add(function()
		part.Transparency = oldTransparency
	end)
	for _, child in part:GetChildren() do
		if child:IsA("Decal") then
			local oldDecal = child.Transparency
			child.Transparency = 1
			trove:Add(function()
				child.Transparency = oldDecal
			end)
		end
	end
end

-- Copia una pieza del modelo sin sus uniones ni attachments (solo su apariencia) y la pega a `anchor`.
local function weldPiece(
	character: Model,
	piece: BasePart,
	anchor: BasePart,
	offset: CFrame,
	trove: TroveObject
)
	local clone = piece:Clone()
	for _, child in clone:GetChildren() do
		if not child:IsA("SurfaceAppearance") then
			child:Destroy()
		end
	end
	clone.Name = MODEL_PART_NAME
	clone.Anchored = false
	clone.CanCollide = false
	clone.CanTouch = false
	clone.CanQuery = false
	clone.Massless = true
	clone.CFrame = anchor.CFrame * offset
	local weld = Instance.new("WeldConstraint")
	weld.Part0 = anchor
	weld.Part1 = clone
	weld.Parent = clone
	clone.Parent = character
	trove:Add(clone)
end

-- Viste al personaje (ya con el cuerpo de bloques) con un modelo de ServerStorage.SkinModels.
-- Cada pieza conserva su tamaño y se pega a su parte del cuerpo, así sigue las animaciones.
-- La pieza que se llama como la parte la tapa; las demás (pelo, rodillas) solo se le agregan.
local function dressModel(character: Model, modelName: string, trove: TroveObject)
	local humanoid = character:FindFirstChildOfClass("Humanoid")
	if humanoid == nil or humanoid.RigType ~= Enum.HumanoidRigType.R15 then
		warn(`[Skin] el modelo {modelName} solo sirve en personajes R15`)
		return
	end
	local folder = ServerStorage:FindFirstChild(MODELS_FOLDER)
	local template = if folder ~= nil then folder:FindFirstChild(modelName) else nil
	if template == nil or not template:IsA("Model") then
		warn(`[Skin] falta el modelo {modelName} en ServerStorage.{MODELS_FOLDER}`)
		return
	end
	for _, piece in template:GetChildren() do
		if not piece:IsA("BasePart") then
			continue
		end
		local attach = piece:GetAttribute(ATTACH_ATTRIBUTE)
		local targetName = if type(attach) == "string" then attach else piece.Name
		local target = if R15_PARTS[targetName] then character:FindFirstChild(targetName) else nil
		if target == nil or not target:IsA("BasePart") then
			continue
		end
		if piece.Name == targetName then
			hidePart(target, trove)
		end
		local offset = piece:GetAttribute(OFFSET_ATTRIBUTE)
		weldPiece(
			character,
			piece,
			target,
			if typeof(offset) == "CFrame" then offset else CFrame.identity,
			trove
		)
	end
end

local function apply(character: Model, look: Look, trove: TroveObject)
	-- Lo que llegue después (ropa que carga tarde) también se esconde. Va primero: al limpiar se
	-- desconecta antes de devolver la ropa, y `active` evita esconderla de nuevo mientras se restaura.
	local active = true
	trove:Add(function()
		active = false
	end)
	trove:Connect(character.ChildAdded, function(child: Instance)
		if active and isClothing(child) then
			-- Diferido: cambiar Parent dentro de ChildAdded puede fallar con señales inmediatas.
			task.defer(function()
				if active and child.Parent == character then
					hide(character, child, trove)
				end
			end)
		end
	end)
	for _, child in character:GetChildren() do
		if child:IsA("BasePart") then
			local region = SkinLooks.regionOf(child.Name)
			local color = if region ~= nil then look.colors[region] else nil
			if color ~= nil then
				local oldColor = child.Color
				local oldMaterial = child.Material
				trove:Add(function()
					child.Color = oldColor
					child.Material = oldMaterial
				end)
				child.Color = color
				if look.material ~= nil then
					child.Material = look.material
				end
			end
		elseif isClothing(child) then
			hide(character, child, trove)
		end
	end
	for _, info in look.parts do
		local attachPart = findAttachPart(character, info.attach)
		if attachPart ~= nil then
			local part = Instance.new("Part")
			part.Name = PART_NAME
			part.Shape = info.shape
			part.Size = info.size
			part.Color = info.color
			part.Material = info.material or Enum.Material.SmoothPlastic
			part.Transparency = info.transparency or 0
			part.CanCollide = false
			part.CanTouch = false
			part.CanQuery = false
			part.Massless = true
			part.Anchored = false
			part.CFrame = attachPart.CFrame * info.offset
			local weld = Instance.new("WeldConstraint")
			weld.Part0 = attachPart
			weld.Part1 = part
			weld.Parent = part
			part.Parent = character
			trove:Add(part)
		end
	end
	if look.model ~= nil then
		dressModel(character, look.model, trove)
	end
end

local function clear(player: Player)
	local entry = applied[player]
	if entry then
		applied[player] = nil
		entry.trove:Destroy()
	end
end

-- Deja al personaje con el cuerpo de bloques (`wantsBlock`) o con el de su avatar.
-- Devuelve true si ya lo tiene. Si hay que cambiarlo devuelve false y, al terminar, se vuelve a
-- llamar a refresh: así, si mientras tanto cambió de skin o de bando, gana lo último.
-- Ojo: Roblox reemplaza las partes del cuerpo (menos HumanoidRootPart); nadie debe guardarlas.
local function ensureBody(
	player: Player,
	character: Model,
	humanoid: Humanoid,
	wantsBlock: boolean
): boolean
	local body = bodies[player]
	if body == nil or body.character ~= character then
		if not wantsBlock then
			return true
		end
		body = {
			character = character,
			original = humanoid:GetAppliedDescription(),
			isBlock = false,
			busy = false,
		}
		bodies[player] = body
	end
	if body.busy then
		return false
	end
	if body.isBlock == wantsBlock then
		return true
	end
	body.busy = true
	task.spawn(function()
		local ok, err = pcall(function()
			humanoid:ApplyDescriptionAsync(
				if wantsBlock then SkinLooks.toBlockBody(body.original) else body.original
			)
		end)
		if not ok then
			warn(`[Skin] no se pudo cambiar el cuerpo de {player.Name}: {err}`)
		end
		-- Aunque falle se da por hecho: reintentar sin fin sería peor. Al reaparecer se arregla.
		body.isBlock = wantsBlock
		body.busy = false
		if bodies[player] == body then
			SkinService.refresh(player)
		end
	end)
	return false
end

local function doRefresh(player: Player)
	local character = player.Character
	if character == nil then
		return
	end
	local humanoid = character:FindFirstChildOfClass("Humanoid")
	if humanoid == nil or humanoid.Health <= 0 then
		return -- al reaparecer, CharacterAppearanceLoaded vuelve a llamar
	end
	if not player:HasAppearanceLoaded() then
		return -- CharacterAppearanceLoaded vuelve a llamar
	end
	local side = if InfectionService.getRol(player) == "Zombie" then "Zombie" else "Humano"
	local id = DataService.getEquipped(player, "Skin", side) or ""
	-- Solo skins del catálogo que este jugador pueda usar (las de prueba: dueño y amigos).
	local item = Config.SHOP_ITEMS[id]
	local hasAccess = player:GetAttribute(Attributes.FRIEND_ACCESS) == true
	if item == nil or item.kind ~= "Skin" or not ShopRules.canSeeItem(item, hasAccess) then
		id = ""
	end
	local current = applied[player]
	if current and current.character == character and current.skinId == id then
		return
	end
	clear(player)
	local look = SkinLooks.LOOKS[id]
	local wantsBlock = look ~= nil
		and look.model ~= nil
		and humanoid.RigType == Enum.HumanoidRigType.R15
	if not ensureBody(player, character, humanoid, wantsBlock) or look == nil then
		return
	end
	local trove = Trove.new()
	applied[player] = { trove = trove, character = character, skinId = id }
	apply(character, look, trove)
end

-- Pone (o quita) la skin equipada según el bando actual.
function SkinService.refresh(player: Player)
	local ok, err = pcall(doRefresh, player)
	if not ok then
		warn(`[Skin] no se pudo aplicar la skin de {player.Name}: {err}`)
	end
end

function SkinService.OnPlayerAdded(player: Player)
	local trove = Trove.new()
	playerTroves[player] = trove
	trove:Connect(player:GetAttributeChangedSignal(Attributes.ROL), function()
		SkinService.refresh(player)
	end)
	trove:Connect(player:GetAttributeChangedSignal(Attributes.FRIEND_ACCESS), function()
		SkinService.refresh(player)
	end)
	trove:Connect(player.CharacterAppearanceLoaded, function()
		SkinService.refresh(player)
	end)
	trove:Connect(player.CharacterRemoving, function()
		clear(player)
		bodies[player] = nil
	end)
	if player.Character ~= nil and player:HasAppearanceLoaded() then
		SkinService.refresh(player)
	end
end

function SkinService.OnPlayerRemoving(player: Player)
	clear(player)
	bodies[player] = nil
	local trove = playerTroves[player]
	if trove then
		playerTroves[player] = nil
		trove:Destroy()
	end
end

return SkinService
