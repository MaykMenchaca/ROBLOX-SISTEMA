--!strict
-- Pantalla de premios (lado del cliente): recibe la tabla de premios que manda el
-- servidor al final de la ronda, muestra el panel y lo cierra.
-- El cliente no decide nada ni le manda nada al servidor: solo recibe y muestra.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Attributes = require(Shared:WaitForChild("Attributes"))
local Config = require(Shared:WaitForChild("Config"))
local RemoteNames = require(Shared:WaitForChild("RemoteNames"))
local Trove = require(ReplicatedStorage:WaitForChild("Packages"):WaitForChild("Trove"))

local AwardsPanel = require(script.Parent.Parent.AwardsPanel)
local HudController = require(script.Parent.HudController)
local ShopController = require(script.Parent.ShopController)
local UiTheme = require(script.Parent.Parent.UiTheme)

type TroveObject = typeof(Trove.new())

-- Segundos extra antes de cerrar el panel si nunca llega el cambio de fase.
local CLOSE_MARGIN = 2

local AwardsController = {}

local screen: ScreenGui? = nil
-- Trove de lo que existe solo mientras el panel se ve; nil = está cerrado.
local panelTrove: TroveObject? = nil

-- ¿La pantalla está en vertical (teléfono parado)?
local function isPortrait(): boolean
	local camera = workspace.CurrentCamera
	if not camera then
		return false
	end
	return camera.ViewportSize.X < camera.ViewportSize.Y
end

-- Cierra el panel y devuelve el texto del HUD. Se puede llamar varias veces.
local function close()
	local trove = panelTrove
	if trove then
		panelTrove = nil
		trove:Destroy()
	end
	HudController.setResultsHidden(false)
	ShopController.setHiddenByAwards(false)
end

local function show(payload: unknown)
	-- Un segundo envío reemplaza al primero.
	close()

	-- Si el panel llega tarde (ya en el lobby o intermedio), taparía el texto del lobby.
	local phase = ReplicatedStorage:GetAttribute(Attributes.PHASE)
	if phase == "Lobby" or phase == "Intermission" then
		return
	end

	local gui = screen
	if not gui then
		return
	end
	if typeof(payload) ~= "table" then
		return
	end
	local data = payload :: any
	if typeof(data.cards) ~= "table" then
		return
	end

	local trove = Trove.new()
	panelTrove = trove

	-- Si la tabla viene mal formada, el dibujo falla y vuelve el texto del HUD.
	local ok, err = pcall(function()
		local panel = trove:Add(AwardsPanel.build(gui, data, Players.LocalPlayer.UserId))
		local function layout()
			AwardsPanel.applyLayout(panel, isPortrait())
		end
		layout()

		-- Al girar el teléfono o cambiar el tamaño de la ventana, se reacomoda.
		local camera = workspace.CurrentCamera
		if camera then
			trove:Connect(camera:GetPropertyChangedSignal("ViewportSize"), layout)
		end

		trove:Add(AwardsPanel.pop(panel), "Cancel")
		trove:Add(task.delay(Config.RESULTS_TIME + CLOSE_MARGIN, close))
	end)

	if not ok then
		warn("[AwardsController] no se pudo mostrar el panel:", err)
		close()
		return
	end
	HudController.setResultsHidden(true)
	ShopController.setHiddenByAwards(true)
end

-- Al volver al lobby o al intermedio, el panel ya no debe verse.
local function onPhaseChanged()
	local phase = ReplicatedStorage:GetAttribute(Attributes.PHASE)
	if phase == "Lobby" or phase == "Intermission" then
		close()
	end
end

function AwardsController.Init()
	local playerGui = Players.LocalPlayer:WaitForChild("PlayerGui")

	-- Por encima del HUD y de los botones; respeta la barra de Roblox.
	local screenGui = UiTheme.screenGui("Awards", 10)
	screenGui.Parent = playerGui
	screen = screenGui
end

function AwardsController.Start()
	-- Start no espera: el remote (lo crea el servidor) se busca en otro hilo.
	task.spawn(function()
		local remote = ReplicatedStorage:WaitForChild(RemoteNames.FOLDER)
			:WaitForChild(RemoteNames.ROUND_AWARDS)
		if remote:IsA("RemoteEvent") then
			remote.OnClientEvent:Connect(show)
		else
			warn("[AwardsController] RoundAwards no es un RemoteEvent:", remote.ClassName)
		end
	end)

	ReplicatedStorage:GetAttributeChangedSignal(Attributes.PHASE):Connect(onPhaseChanged)
end

return AwardsController
