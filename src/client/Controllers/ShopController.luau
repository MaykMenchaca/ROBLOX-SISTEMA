--!strict
-- Tienda (lado del cliente): botón TIENDA, pestañas, tarjetas y confirmación de compra.
-- Solo pide (id) y muestra; no decide nada: el precio, el saldo y si se puede
-- comprar o equipar los decide el servidor (ShopService).

local CollectionService = game:GetService("CollectionService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Attributes = require(Shared:WaitForChild("Attributes"))
local Config = require(Shared:WaitForChild("Config"))
local HudText = require(Shared:WaitForChild("HudText"))
local RemoteNames = require(Shared:WaitForChild("RemoteNames"))
local ShopRules = require(Shared:WaitForChild("ShopRules"))
local ZoneRules = require(Shared:WaitForChild("ZoneRules"))

local ShopPanel = require(script.Parent.Parent.ShopPanel)
local SprintStick = require(script.Parent.Parent.SprintStick)
local UiTheme = require(script.Parent.Parent.UiTheme)

local Colors = UiTheme.Colors
local STATUS_SECONDS = 3 -- cuánto se ve el aviso de abajo (segundos)
local ZONE_TAG = "ShopZone" -- piso de la tienda del lobby
local ZONE_INTERVAL = 0.2 -- cada cuánto se mira si entraste (segundos)
local BUY_TIMEOUT = 3 -- si en este tiempo no llega la compra, se avisa (segundos)

local TRY_HINT = "¿No sabes cuál? Pruébalas gratis en el lobby, sobre el tapete morado"

local ShopController = {}

local refs: ShopPanel.Refs? = nil
local buyRemote: RemoteEvent? = nil
local equipRemote: RemoteEvent? = nil
local pendingId: string? = nil -- artículo que espera confirmación
local buyingId: string? = nil -- compra enviada que espera respuesta del servidor
local statusToken = 0 -- para que un aviso viejo no borre uno nuevo
local currentTab: ShopPanel.Tab = "Skill"
local hiddenByAwards = false -- true mientras se ve el panel de premios

-- Aviso de abajo. Con `sticky` no se borra solo (lo reemplaza el siguiente aviso).
local function setStatus(r: ShopPanel.Refs, text: string, color: Color3?, sticky: boolean?)
	statusToken += 1
	local token = statusToken
	r.status.Text = text
	r.status.TextColor3 = color or Colors.White
	if text ~= "" and not sticky then
		task.delay(STATUS_SECONDS, function()
			if statusToken == token then
				r.status.Text = ""
			end
		end)
	end
end

local function closeConfirm(r: ShopPanel.Refs)
	pendingId = nil
	r.confirm.Visible = false
	r.blocker.Visible = false
end

local function closePanel(r: ShopPanel.Refs)
	closeConfirm(r)
	r.panel.Visible = false
	SprintStick.setBlocked(false, "Shop")
end

-- ¿El artículo está puesto ahora mismo (según los atributos del servidor)?
local function isEquipped(id: string, item: ShopRules.ItemInfo): boolean
	local attribute: string
	if item.kind == "Skin" then
		attribute = if item.side == "Humano" then Attributes.HUMAN_SKIN else Attributes.ZOMBIE_SKIN
	else
		attribute = if item.side == "Humano"
			then Attributes.HUMAN_SKILL
			else Attributes.ZOMBIE_SKILL
	end
	return Players.LocalPlayer:GetAttribute(attribute) == id
end

local function getCoins(): number?
	local value = Players.LocalPlayer:GetAttribute(Attributes.COINS)
	if typeof(value) == "number" then
		return value
	end
	return nil
end

local function getOwned(): { [string]: true }
	return ShopRules.decodeOwned(Players.LocalPlayer:GetAttribute(Attributes.OWNED))
end

local function stateOf(
	id: string,
	item: ShopRules.ItemInfo,
	owned: { [string]: true },
	coins: number?
)
	return ShopRules.cardState(
		item,
		ShopRules.isOwned(item, owned[id] == true),
		isEquipped(id, item),
		coins
	)
end

-- ¿Alcanza para algo que todavía no tienes? (enciende el brillo del botón).
local function canAffordSomethingNew(owned: { [string]: true }, coins: number): boolean
	for id, item in Config.SHOP_ITEMS do
		if not ShopRules.isOwned(item, owned[id] == true) and coins >= item.price then
			return true
		end
	end
	return false
end

-- Revisa si la compra que esperábamos ya llegó (el servidor actualizó Owned).
local function checkBuying(r: ShopPanel.Refs, owned: { [string]: true })
	local id = buyingId
	if not id or not owned[id] then
		return
	end
	buyingId = nil
	local item = Config.SHOP_ITEMS[id]
	local name = if item then item.label else id
	setStatus(r, `¡Compraste {name}!`, Colors.Green)
	local card = r.cards[id]
	if card then
		UiTheme.bounce(card.scale, 1.12)
	end
end

local function refresh()
	local r = refs
	if not r then
		return
	end
	local coins = getCoins()
	local phase = ReplicatedStorage:GetAttribute(Attributes.PHASE)
	local open = ShopRules.isShopOpen(phase) and coins ~= nil
	local owned = getOwned()
	r.openButton.Visible = open and not r.panel.Visible and not hiddenByAwards
	ShopPanel.setGlow(r, open and coins ~= nil and canAffordSomethingNew(owned, coins))
	if not open then
		buyingId = nil
		if r.panel.Visible then
			closePanel(r)
		end
		return
	end
	checkBuying(r, owned)
	if not r.panel.Visible then
		return
	end

	r.coins.Text = HudText.formatCoins(coins or 0)
	for id, card in r.cards do
		local item = Config.SHOP_ITEMS[id]
		if item then
			local missing = math.max(0, item.price - (coins or 0))
			ShopPanel.drawCard(card, stateOf(id, item, owned, coins), missing)
		end
	end
end

-- Artículos que este jugador no ve (los de prueba, si no es el dueño ni su amigo).
local function hiddenItems(): { [string]: boolean }
	local hasAccess = Players.LocalPlayer:GetAttribute(Attributes.FRIEND_ACCESS) == true
	local hidden: { [string]: boolean } = {}
	for id, item in Config.SHOP_ITEMS do
		if not ShopRules.canSeeItem(item, hasAccess) then
			hidden[id] = true
		end
	end
	return hidden
end

local function selectTab(r: ShopPanel.Refs, tab: ShopPanel.Tab)
	currentTab = tab
	ShopPanel.setTab(r, tab, hiddenItems())
end

local function openPanel(r: ShopPanel.Refs)
	r.panel.Visible = true
	r.openButton.Visible = false
	UiTheme.pop(r.panelScale, 0.85)
	SprintStick.setBlocked(true, "Shop") -- la tienda tapa la palanca: que no corra por detrás
	selectTab(r, currentTab)
	setStatus(r, TRY_HINT, Colors.Muted, true)
	refresh()
end

-- Tocar una tarjeta: el servidor decide al final; aquí solo se pide.
local function onCardTapped(r: ShopPanel.Refs, id: string)
	local item = Config.SHOP_ITEMS[id]
	if not item then
		return
	end
	local coins = getCoins()
	local state = stateOf(id, item, getOwned(), coins)
	if state == "Buy" then
		if buyingId then
			setStatus(r, "Espera, ya estás comprando…", Colors.Yellow)
			return
		end
		pendingId = id
		ShopPanel.showConfirm(r, id, item)
		r.blocker.Visible = true
		r.confirm.Visible = true
		UiTheme.pop(r.confirmScale, 0.7)
	elseif state == "CantAfford" then
		local missing = item.price - (coins or 0)
		setStatus(r, `Te faltan {HudText.formatCoins(missing)} monedas`, Colors.Red)
	elseif state == "Equip" or state == "Unequip" then
		local remote = equipRemote
		if remote then
			remote:FireServer(id)
		end
	end
end

-- Envía la compra y muestra "Comprando…" hasta que llegue o pasen BUY_TIMEOUT segundos.
local function sendBuy(r: ShopPanel.Refs, id: string)
	local remote = buyRemote
	if not remote then
		setStatus(r, "La tienda aún no está lista. Intenta otra vez.", Colors.Red)
		return
	end
	buyingId = id
	setStatus(r, "Comprando…", Colors.Yellow, true)
	remote:FireServer(id)
	local token = statusToken
	task.delay(BUY_TIMEOUT, function()
		if buyingId == id then
			buyingId = nil
			if statusToken == token then
				setStatus(r, "No se pudo comprar. Intenta otra vez.", Colors.Red)
			end
		end
	end)
end

-- Esconde el botón TIENDA mientras se ven los premios (lo llama AwardsController).
function ShopController.setHiddenByAwards(hidden: boolean)
	hiddenByAwards = hidden
	refresh()
end

function ShopController.Init()
	local playerGui = Players.LocalPlayer:WaitForChild("PlayerGui")
	local r = ShopPanel.create(playerGui, Config.SHOP_ORDER, Config.SHOP_ITEMS)
	r.openButton.Visible = false
	refs = r
	selectTab(r, currentTab)

	r.openButton.Activated:Connect(function()
		if r.panel.Visible then
			closePanel(r)
		else
			openPanel(r)
		end
		refresh()
	end)
	r.close.Activated:Connect(function()
		closePanel(r)
		refresh()
	end)
	for tab, button in r.tabs do
		button.root.Activated:Connect(function()
			selectTab(r, tab)
		end)
	end
	r.blocker.Activated:Connect(function()
		closeConfirm(r)
	end)
	r.confirmCancel.Activated:Connect(function()
		closeConfirm(r)
	end)
	r.confirmBuy.Activated:Connect(function()
		local id = pendingId
		closeConfirm(r)
		if id then
			sendBuy(r, id)
		end
	end)
	for id, card in r.cards do
		card.root.Activated:Connect(function()
			onCardTapped(r, id)
		end)
	end
end

-- Espera un RemoteEvent del servidor; devuelve nil (y avisa) si es otra cosa.
local function waitForRemote(name: string): RemoteEvent?
	local remote = ReplicatedStorage:WaitForChild(RemoteNames.FOLDER):WaitForChild(name)
	if remote:IsA("RemoteEvent") then
		return remote
	end
	warn(`[ShopController] {name} no es un RemoteEvent: {remote.ClassName}`)
	return nil
end

-- Entrar a la tienda del lobby (etiqueta "ShopZone") abre el panel; salir lo cierra.
local function watchShopZone()
	local wasInside = false
	while true do
		task.wait(ZONE_INTERVAL)
		local character = Players.LocalPlayer.Character
		local root = character and character:FindFirstChild("HumanoidRootPart")
		local inside = false
		if root and root:IsA("BasePart") then
			for _, zone in CollectionService:GetTagged(ZONE_TAG) do
				if
					zone:IsA("BasePart")
					and ZoneRules.contains(zone.CFrame, zone.Size, root.Position)
				then
					inside = true
				end
			end
		end
		local r = refs
		if r and inside ~= wasInside then
			-- El botón TIENDA se ve justo cuando la tienda se puede abrir.
			if inside and r.openButton.Visible then
				openPanel(r)
			elseif not inside and r.panel.Visible then
				closePanel(r)
				refresh()
			end
		end
		-- Si el botón estaba oculto al entrar (por ejemplo, en los premios), se vuelve a intentar.
		wasInside = inside and (wasInside or (r ~= nil and r.panel.Visible))
	end
end

function ShopController.Start()
	task.spawn(watchShopZone)
	-- Start no espera: los remotes se buscan en otro hilo.
	task.spawn(function()
		buyRemote = waitForRemote(RemoteNames.REQUEST_BUY_ITEM)
	end)
	task.spawn(function()
		equipRemote = waitForRemote(RemoteNames.REQUEST_EQUIP_ITEM)
	end)

	-- Se redibuja solo cuando cambia la fase o algún dato del jugador.
	local player = Players.LocalPlayer
	ReplicatedStorage:GetAttributeChangedSignal(Attributes.PHASE):Connect(refresh)
	for _, name in
		{
			Attributes.COINS,
			Attributes.OWNED,
			Attributes.HUMAN_SKIN,
			Attributes.ZOMBIE_SKIN,
			Attributes.HUMAN_SKILL,
			Attributes.ZOMBIE_SKILL,
		}
	do
		player:GetAttributeChangedSignal(name):Connect(refresh)
	end
	player:GetAttributeChangedSignal(Attributes.FRIEND_ACCESS):Connect(function()
		if refs then
			selectTab(refs, currentTab)
		end
	end)
	refresh()
end

return ShopController
