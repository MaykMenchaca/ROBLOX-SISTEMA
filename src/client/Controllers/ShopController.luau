--!strict
-- Tienda (lado del cliente): botón TIENDA, tarjetas y confirmación de compra.
-- Solo pide (id) y muestra; no decide nada: el precio, el saldo y si se puede
-- comprar o equipar los decide el servidor (ShopService).

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TweenService = game:GetService("TweenService")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Attributes = require(Shared:WaitForChild("Attributes"))
local Config = require(Shared:WaitForChild("Config"))
local HudText = require(Shared:WaitForChild("HudText"))
local RemoteNames = require(Shared:WaitForChild("RemoteNames"))
local ShopRules = require(Shared:WaitForChild("ShopRules"))

local ShopPanel = require(script.Parent.Parent.ShopPanel)

local WHITE = Color3.new(1, 1, 1)
local RED = Color3.fromRGB(255, 90, 90)
local GREEN = Color3.fromRGB(110, 230, 130)
local GOLD = Color3.fromRGB(255, 205, 60)
local STATUS_SECONDS = 3 -- cuánto se ve el aviso de abajo (segundos)
local PANEL_OPEN_SIZE = UDim2.fromScale(0.92, 0.86)
local PANEL_START_SIZE = UDim2.fromScale(0.7, 0.6)
local CONFIRM_OPEN_SIZE = UDim2.fromScale(0.7, 0.5)
local CONFIRM_START_SIZE = UDim2.fromScale(0.5, 0.3)
local POP_TWEEN = TweenInfo.new(0.25, Enum.EasingStyle.Back, Enum.EasingDirection.Out)

local ShopController = {}

local refs: ShopPanel.Refs? = nil
local buyRemote: RemoteEvent? = nil
local equipRemote: RemoteEvent? = nil
local pendingId: string? = nil -- artículo que espera confirmación
local statusToken = 0 -- para que un aviso viejo no borre uno nuevo
local panelTween: Tween? = nil
local confirmTween: Tween? = nil

-- Abre una ventana con una animación corta (cancela la anterior si seguía).
local function popOpen(frame: Frame, startSize: UDim2, endSize: UDim2, previous: Tween?): Tween
	if previous then
		previous:Cancel()
	end
	frame.Size = startSize
	frame.Visible = true
	local tween = TweenService:Create(frame, POP_TWEEN, { Size = endSize })
	tween:Play()
	return tween
end

local function setStatus(r: ShopPanel.Refs, text: string)
	statusToken += 1
	local token = statusToken
	r.status.Text = text
	if text ~= "" then
		task.delay(STATUS_SECONDS, function()
			if statusToken == token then
				r.status.Text = ""
			end
		end)
	end
end

local function closeConfirm(r: ShopPanel.Refs)
	pendingId = nil
	if confirmTween then
		confirmTween:Cancel()
		confirmTween = nil
	end
	r.confirm.Visible = false
end

local function closePanel(r: ShopPanel.Refs)
	closeConfirm(r)
	if panelTween then
		panelTween:Cancel()
		panelTween = nil
	end
	r.panel.Visible = false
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

-- Pone texto y color del botón de una tarjeta según su estado.
local function drawCard(card: ShopPanel.Card, item: ShopRules.ItemInfo, state: ShopRules.CardState)
	local text: string
	local color = WHITE
	if state == "Buy" then
		text = HudText.formatCoins(item.price)
	elseif state == "CantAfford" then
		text = HudText.formatCoins(item.price)
		color = RED
	elseif state == "Equip" then
		text = "EQUIPAR"
		color = GREEN
	elseif state == "Equipped" then
		text = "EQUIPADA"
		color = GOLD
	else
		text = "QUITAR"
		color = GOLD
	end
	if card.action.Text ~= text then
		card.action.Text = text
	end
	card.action.TextColor3 = color
	card.stroke.Enabled = state == "Equipped" or state == "Unequip"
	card.button.BackgroundTransparency = if state == "CantAfford" then 0.35 else 0
end

local function refresh()
	local r = refs
	if not r then
		return
	end
	local coins = getCoins()
	local phase = ReplicatedStorage:GetAttribute(Attributes.PHASE)
	local open = ShopRules.isShopOpen(phase) and coins ~= nil
	r.openButton.Visible = open
	if not open then
		closePanel(r)
		return
	end
	if not r.panel.Visible then
		return
	end

	r.coins.Text = HudText.formatCoins(coins or 0)
	local owned = ShopRules.decodeOwned(Players.LocalPlayer:GetAttribute(Attributes.OWNED))
	for id, card in r.cards do
		local item = Config.SHOP_ITEMS[id]
		if item then
			local state = ShopRules.cardState(
				item,
				ShopRules.isOwned(item, owned[id] == true),
				isEquipped(id, item),
				coins
			)
			drawCard(card, item, state)
		end
	end
end

local function openPanel(r: ShopPanel.Refs)
	panelTween = popOpen(r.panel, PANEL_START_SIZE, PANEL_OPEN_SIZE, panelTween)
	setStatus(r, "")
	refresh()
end

-- Tocar una tarjeta: el servidor decide al final; aquí solo se pide.
local function onCardTapped(r: ShopPanel.Refs, id: string)
	local item = Config.SHOP_ITEMS[id]
	if not item then
		return
	end
	local coins = getCoins()
	local owned = ShopRules.decodeOwned(Players.LocalPlayer:GetAttribute(Attributes.OWNED))
	local state = ShopRules.cardState(
		item,
		ShopRules.isOwned(item, owned[id] == true),
		isEquipped(id, item),
		coins
	)
	if state == "Buy" then
		pendingId = id
		r.confirmText.Text = `¿Comprar {item.label} por {HudText.formatCoins(item.price)} monedas?`
		confirmTween = popOpen(r.confirm, CONFIRM_START_SIZE, CONFIRM_OPEN_SIZE, confirmTween)
	elseif state == "CantAfford" then
		local missing = item.price - (coins or 0)
		setStatus(r, `Te faltan {HudText.formatCoins(missing)} monedas`)
	elseif state == "Equip" or state == "Unequip" then
		local remote = equipRemote
		if remote then
			remote:FireServer(id)
		end
	end
end

function ShopController.Init()
	local playerGui = Players.LocalPlayer:WaitForChild("PlayerGui")
	local r = ShopPanel.create(playerGui, Config.SHOP_ORDER, Config.SHOP_ITEMS)
	r.openButton.Visible = false
	refs = r

	r.openButton.Activated:Connect(function()
		if r.panel.Visible then
			closePanel(r)
		else
			openPanel(r)
		end
	end)
	r.close.Activated:Connect(function()
		closePanel(r)
	end)
	r.confirmCancel.Activated:Connect(function()
		closeConfirm(r)
	end)
	r.confirmBuy.Activated:Connect(function()
		local id = pendingId
		local remote = buyRemote
		closeConfirm(r)
		if id and remote then
			remote:FireServer(id)
		end
	end)
	for id, card in r.cards do
		card.button.Activated:Connect(function()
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

function ShopController.Start()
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
	refresh()
end

return ShopController
