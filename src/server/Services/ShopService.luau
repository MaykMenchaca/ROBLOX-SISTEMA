--!strict
-- ShopService: único lugar que compra y equipa artículos de la tienda (4.6).
-- El cliente pide con el id; aquí se decide todo con el precio y el saldo del servidor.
-- Cada petición se revisa en orden: jugador en el juego, fase, artículo, datos y reglas.
-- El cobro y la entrega los hace DataService; este servicio nunca toca las monedas.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local Attributes = require(ReplicatedStorage.Shared.Attributes)
local Config = require(ReplicatedStorage.Shared.Config)
local RemoteNames = require(ReplicatedStorage.Shared.RemoteNames)
local ShopRules = require(ReplicatedStorage.Shared.ShopRules)

local Net = require(script.Parent.Parent.Net)
local DataService = require(script.Parent.DataService)
local SkillService = require(script.Parent.SkillService)
local SkinService = require(script.Parent.SkinService)

local SIDES: { ShopRules.Side } = { "Humano", "Zombie" }

local ShopService = {}

-- ¿Es tuyo este artículo? Lo gratis (Water, Leap) no está en el inventario: cuenta igual.
local function ownsItem(player: Player, id: string, item: ShopRules.ItemInfo): boolean
	return ShopRules.isOwned(item, DataService.owns(player, item.kind, id))
end

-- Los artículos de prueba solo existen para el dueño del juego y sus amigos.
local function canSee(player: Player, item: ShopRules.ItemInfo): boolean
	return ShopRules.canSeeItem(item, player:GetAttribute(Attributes.FRIEND_ACCESS) == true)
end

-- Pone el artículo ya comprado: habilidad en su bando, o skin (tocar la puesta la quita).
local function applyEquip(player: Player, id: string, item: ShopRules.ItemInfo): boolean
	if item.kind == "Skill" then
		if not DataService.setEquipped(player, "Skill", item.side, id) then
			return false
		end
		SkillService.equip(player, id)
	else
		local current = DataService.getEquipped(player, "Skin", item.side) or ""
		if
			not DataService.setEquipped(player, "Skin", item.side, ShopRules.nextSkin(current, id))
		then
			return false
		end
		SkinService.refresh(player)
	end
	return true
end

function ShopService.tryEquip(player: Player, itemId: unknown): ShopRules.EquipResult
	if player.Parent ~= Players then
		return "Unknown"
	end
	if not ShopRules.isShopOpen(ReplicatedStorage:GetAttribute(Attributes.PHASE)) then
		return "Closed"
	end
	local id, item = ShopRules.findItem(itemId, Config.SHOP_ITEMS, Config.SHOP_ID_MAX_LENGTH)
	if id == nil or item == nil or not canSee(player, item) then
		return "Unknown"
	end
	if not DataService.isLoaded(player) then
		return "NoData"
	end
	local result = ShopRules.canEquip(item, ownsItem(player, id, item))
	if result ~= "Ok" then
		return result
	end
	if not applyEquip(player, id, item) then
		return "NoData"
	end
	return "Ok"
end

-- Elegir en la barra de abajo qué herramienta usar. A diferencia de equipar en la tienda, vale en
-- plena ronda, pero solo con habilidades de humano que ya son suyas. No toca la recarga.
function ShopService.trySelect(player: Player, itemId: unknown): ShopRules.EquipResult
	if player.Parent ~= Players then
		return "Unknown"
	end
	local id, item = ShopRules.findItem(itemId, Config.SHOP_ITEMS, Config.SHOP_ID_MAX_LENGTH)
	if id == nil or item == nil or not canSee(player, item) then
		return "Unknown"
	end
	if item.kind ~= "Skill" or item.side ~= "Humano" then
		return "Unknown"
	end
	if not DataService.isLoaded(player) then
		return "NoData"
	end
	local result = ShopRules.canEquip(item, ownsItem(player, id, item))
	if result ~= "Ok" then
		return result
	end
	return if applyEquip(player, id, item) then "Ok" else "NoData"
end

-- Las revisiones de compra, en orden; devuelve el resultado sin imprimir nada.
local function decideBuy(player: Player, itemId: unknown): ShopRules.BuyResult
	if player.Parent ~= Players then
		return "Unknown"
	end
	if not ShopRules.isShopOpen(ReplicatedStorage:GetAttribute(Attributes.PHASE)) then
		return "Closed"
	end
	local id, item = ShopRules.findItem(itemId, Config.SHOP_ITEMS, Config.SHOP_ID_MAX_LENGTH)
	if id == nil or item == nil or not canSee(player, item) then
		return "Unknown"
	end
	if not DataService.isLoaded(player) then
		return "NoData"
	end
	local result = ShopRules.canBuy(item, ownsItem(player, id, item), DataService.getCoins(player))
	if result ~= "Ok" then
		return result
	end
	if not DataService.purchase(player, item.kind, id, item.price) then
		return "NotEnough"
	end
	-- Lo comprado se pone al instante.
	ShopService.tryEquip(player, id)
	return "Ok"
end

function ShopService.tryBuy(player: Player, itemId: unknown): ShopRules.BuyResult
	local result = decideBuy(player, itemId)
	if RunService:IsStudio() then
		print(`[Shop] {player.Name} compra {tostring(itemId)}: {result}`)
	end
	return result
end

-- Al cargar los datos: lo equipado que ya no vale (artículo quitado, bando cambiado) se corrige
-- y se le dice a SkillService y SkinService lo que quedó.
local function applyLoadout(player: Player)
	if player.Parent ~= Players then
		return
	end
	for _, side in SIDES do
		local function isOwnedId(id: string): boolean
			local item = Config.SHOP_ITEMS[id]
			return item ~= nil and ownsItem(player, id, item)
		end

		local storedSkin = DataService.getEquipped(player, "Skin", side) or ""
		local skin =
			ShopRules.validEquipped(Config.SHOP_ITEMS, "Skin", side, storedSkin, isOwnedId, "")
		if skin ~= storedSkin then
			DataService.setEquipped(player, "Skin", side, skin)
		end

		local storedSkill = DataService.getEquipped(player, "Skill", side) or ""
		local skill = ShopRules.validEquipped(
			Config.SHOP_ITEMS,
			"Skill",
			side,
			storedSkill,
			isOwnedId,
			Config.SKILL_ORDER[side][1]
		)
		if skill ~= storedSkill then
			DataService.setEquipped(player, "Skill", side, skill)
		end
		SkillService.equip(player, skill)
	end
	SkinService.refresh(player)
end

function ShopService.Start()
	DataService.onLoaded(applyLoadout)
	for _, player in Players:GetPlayers() do
		if DataService.isLoaded(player) then
			task.spawn(applyLoadout, player)
		end
	end

	-- Cualquier argumento que no sea el id se ignora.
	Net.on(RemoteNames.REQUEST_BUY_ITEM, Config.SHOP_BUY_MAX_PER_SECOND, function(player, itemId)
		ShopService.tryBuy(player, itemId)
	end)
	Net.on(
		RemoteNames.REQUEST_EQUIP_ITEM,
		Config.SHOP_EQUIP_MAX_PER_SECOND,
		function(player, itemId)
			ShopService.tryEquip(player, itemId)
		end
	)
	Net.on(
		RemoteNames.REQUEST_SELECT_SKILL,
		Config.SKILL_SELECT_MAX_PER_SECOND,
		function(player, itemId)
			ShopService.trySelect(player, itemId)
		end
	)
end

return ShopService
