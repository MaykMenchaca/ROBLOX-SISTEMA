--!strict
-- SkinService: único dueño del aspecto del personaje (colores, ropa oculta y piezas pegadas).
-- El resplandor del zombie es de InfectionService; este servicio nunca cambia tamaños ni colisiones.
-- Todo lo temporal vive en un Trove por personaje: al quitar la skin se restaura el avatar.

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Attributes = require(ReplicatedStorage.Shared.Attributes)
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

local PART_NAME = "SkinPart"

local applied: { [Player]: Applied } = {}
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
end

local function clear(player: Player)
	local entry = applied[player]
	if entry then
		applied[player] = nil
		entry.trove:Destroy()
	end
end

local function doRefresh(player: Player)
	local character = player.Character
	if character == nil then
		return
	end
	if not player:HasAppearanceLoaded() then
		return -- CharacterAppearanceLoaded vuelve a llamar
	end
	local side = if InfectionService.getRol(player) == "Zombie" then "Zombie" else "Humano"
	local id = DataService.getEquipped(player, "Skin", side) or ""
	local current = applied[player]
	if current and current.character == character and current.skinId == id then
		return
	end
	clear(player)
	local look = SkinLooks.LOOKS[id]
	if look == nil then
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
	trove:Connect(player.CharacterAppearanceLoaded, function()
		SkinService.refresh(player)
	end)
	trove:Connect(player.CharacterRemoving, function()
		clear(player)
	end)
	if player.Character ~= nil and player:HasAppearanceLoaded() then
		SkinService.refresh(player)
	end
end

function SkinService.OnPlayerRemoving(player: Player)
	clear(player)
	local trove = playerTroves[player]
	if trove then
		playerTroves[player] = nil
		trove:Destroy()
	end
end

return SkinService
