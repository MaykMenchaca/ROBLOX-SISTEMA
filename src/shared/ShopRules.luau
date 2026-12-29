--!strict
-- Reglas de la tienda (4.6) sin tocar el juego: solo cuentas y decisiones.
-- El servidor las usa para decidir (comprar, equipar) y el cliente solo para dibujar.
-- No usa require a propósito, para poder probarlas con SelfTests.

export type Side = "Humano" | "Zombie"
export type ItemKind = "Skin" | "Skill"
-- friendsOnly: solo la ven y la usan el dueño del juego y sus amigos de Roblox (artículos de prueba).
export type ItemInfo = {
	kind: ItemKind,
	side: Side,
	price: number,
	label: string,
	color: Color3,
	friendsOnly: boolean?,
}
export type Inventory = { Skins: { [string]: boolean }, Skills: { [string]: boolean } }
export type BuyResult = "Ok" | "Closed" | "Unknown" | "NoData" | "Owned" | "NotEnough"
export type EquipResult = "Ok" | "Closed" | "Unknown" | "NoData" | "NotOwned"
export type CardState = "Buy" | "CantAfford" | "Equip" | "Equipped" | "Unequip"

local ShopRules = {}

-- La tienda solo abre entre rondas.
function ShopRules.isShopOpen(phase: unknown): boolean
	return phase == "Lobby" or phase == "Intermission" or phase == "Results"
end

-- ¿Lo que mandó el cliente es el nombre de un artículo del catálogo?
function ShopRules.findItem(
	value: unknown,
	catalog: { [string]: ItemInfo },
	maxLength: number
): (string?, ItemInfo?)
	if typeof(value) ~= "string" then
		return nil, nil
	end
	if #value > maxLength then
		return nil, nil
	end
	-- rawget: un texto como "__index" no debe encontrar nada raro.
	local item = rawget(catalog, value)
	if item == nil then
		return nil, nil
	end
	return value, item
end

-- ¿Este jugador puede ver y usar el artículo? Los de prueba, solo con acceso de amigo.
function ShopRules.canSeeItem(item: ItemInfo, hasFriendAccess: boolean): boolean
	return item.friendsOnly ~= true or hasFriendAccess
end

-- Lo gratis siempre es tuyo; lo demás, solo si ya lo compraste.
function ShopRules.isOwned(item: ItemInfo, inInventory: boolean): boolean
	return item.price == 0 or inInventory
end

-- Habilidades de `order` que el jugador lleva a la ronda: las gratis y las que compró.
function ShopRules.carried(
	order: { string },
	catalog: { [string]: ItemInfo },
	owned: { [string]: true }
): { string }
	local list: { string } = {}
	for _, id in order do
		local item = catalog[id]
		if item and ShopRules.isOwned(item, owned[id] == true) then
			table.insert(list, id)
		end
	end
	return list
end

function ShopRules.canBuy(item: ItemInfo?, owned: boolean, coins: number?): BuyResult
	if item == nil then
		return "Unknown"
	end
	if coins == nil then
		return "NoData"
	end
	if owned then
		return "Owned"
	end
	if coins < item.price then
		return "NotEnough"
	end
	return "Ok"
end

function ShopRules.canEquip(item: ItemInfo?, owned: boolean): EquipResult
	if item == nil then
		return "Unknown"
	end
	if not owned then
		return "NotOwned"
	end
	return "Ok"
end

-- Tocar la skin puesta la quita; tocar otra la pone.
function ShopRules.nextSkin(current: string, id: string): string
	if current == id then
		return ""
	end
	return id
end

-- Devuelve `id` solo si sigue siendo válido (existe, mismo tipo y bando, y es tuyo); si no, `fallback`.
function ShopRules.validEquipped(
	catalog: { [string]: ItemInfo },
	kind: ItemKind,
	side: Side,
	id: string,
	isOwned: (id: string) -> boolean,
	fallback: string
): string
	if id == "" then
		return fallback
	end
	local item = rawget(catalog, id)
	if item == nil or item.kind ~= kind or item.side ~= side or not isOwned(id) then
		return fallback
	end
	return id
end

-- Lista de lo comprado como texto (para un atributo): ids ordenados separados por coma.
function ShopRules.encodeOwned(inventory: Inventory): string
	local ids: { string } = {}
	for id, has in inventory.Skins do
		if has == true then
			table.insert(ids, id)
		end
	end
	for id, has in inventory.Skills do
		if has == true then
			table.insert(ids, id)
		end
	end
	table.sort(ids)
	return table.concat(ids, ",")
end

function ShopRules.decodeOwned(value: unknown): { [string]: true }
	local result: { [string]: true } = {}
	if typeof(value) ~= "string" then
		return result
	end
	for id in string.gmatch(value, "[^,]+") do
		result[id] = true
	end
	return result
end

-- Qué botón enseña la tarjeta de un artículo.
function ShopRules.cardState(
	item: ItemInfo,
	owned: boolean,
	equipped: boolean,
	coins: number?
): CardState
	if owned then
		if equipped then
			if item.kind == "Skin" then
				return "Unequip"
			end
			return "Equipped"
		end
		return "Equip"
	end
	if coins ~= nil and coins >= item.price then
		return "Buy"
	end
	return "CantAfford"
end

return ShopRules
