--!strict
-- Barra de conversión que se llena sola con un tween hasta `GrabEndsAt`.
-- La usan GrabController (pantalla del atrapado) y GrabFxController (cabeza de cada
-- atrapado). No hace trabajo cada cuadro. Solo muestra; el servidor decide.
-- Módulo de apoyo: el arranque no lo carga como controlador.

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TweenService = game:GetService("TweenService")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Config = require(Shared:WaitForChild("Config"))
local GrabFxRules = require(Shared:WaitForChild("GrabFxRules"))
local GrabRules = require(Shared:WaitForChild("GrabRules"))

local UiTheme = require(script.Parent.UiTheme)

-- Colores y tiempos de la barra.
local BACKGROUND_COLOR = Color3.fromRGB(30, 30, 30)
local FILL_COLOR = Color3.fromRGB(235, 70, 70)
local FLASH_COLOR = Color3.new(1, 1, 1)
local FLASH_TIME = 0.1 -- segundos que tarda el destello en volver al rojo

local FLASH_TWEEN_INFO = TweenInfo.new(FLASH_TIME, Enum.EasingStyle.Linear)

export type Style = {
	anchorPoint: Vector2,
	position: UDim2,
	size: UDim2,
}

local ConversionBar = {}
ConversionBar.__index = ConversionBar

type BarData = {
	root: Frame,
	fill: Frame,
	fillTween: Tween?,
	flashTween: Tween?,
	lastEndsAt: number?,
}

export type Bar = typeof(setmetatable({} :: BarData, ConversionBar))

-- Esquinas redondeadas (la mitad del alto = extremos en forma de píldora).
local function addCorner(frame: Frame)
	local corner = Instance.new("UICorner")
	corner.CornerRadius = UDim.new(0.5, 0)
	corner.Parent = frame
end

-- Crea la barra dentro de `parent` (vacía hasta el primer `update`). Todo en escala.
function ConversionBar.new(parent: Instance, style: Style): Bar
	local root = Instance.new("Frame")
	root.Name = "ConversionBar"
	root.AnchorPoint = style.anchorPoint
	root.Position = style.position
	root.Size = style.size
	root.BackgroundColor3 = BACKGROUND_COLOR
	root.BorderSizePixel = 0
	addCorner(root)
	UiTheme.stroke(root, UiTheme.Colors.Outline, 2)

	-- Relleno rojo que crece de 0 a 1 mientras dura el agarre.
	local fill = Instance.new("Frame")
	fill.Name = "Fill"
	fill.Size = UDim2.fromScale(0, 1)
	fill.BackgroundColor3 = FILL_COLOR
	fill.BorderSizePixel = 0
	addCorner(fill)
	UiTheme.gradient(fill, Color3.new(1, 1, 1), Color3.fromRGB(190, 150, 150))
	fill.Parent = root

	root.Parent = parent

	local data: BarData = {
		root = root,
		fill = fill,
		fillTween = nil,
		flashTween = nil,
		lastEndsAt = nil,
	}
	return setmetatable(data, ConversionBar)
end

-- Coloca el relleno según la hora del servidor y lanza UN tween hasta lleno.
-- Si el final se atrasó (forcejeo aceptado), la barra destella en blanco.
function ConversionBar.update(self: Bar, endsAt: number): ()
	local fraction, seconds =
		GrabRules.barPlan(endsAt, workspace:GetServerTimeNow(), Config.GRAB_CONVERSION_TIME)

	-- Cancela el tween anterior para que no peleen dos tweens por el tamaño.
	local oldFill = self.fillTween
	if oldFill then
		oldFill:Cancel()
		self.fillTween = nil
	end

	self.fill.Size = UDim2.fromScale(fraction, 1)
	if seconds > 0 then
		local tween = TweenService:Create(
			self.fill,
			TweenInfo.new(seconds, Enum.EasingStyle.Linear),
			{ Size = UDim2.fromScale(1, 1) }
		)
		self.fillTween = tween
		tween:Play()
	end

	if GrabFxRules.isStruggle(self.lastEndsAt, endsAt) then
		local oldFlash = self.flashTween
		if oldFlash then
			oldFlash:Cancel()
		end
		self.fill.BackgroundColor3 = FLASH_COLOR
		local flash =
			TweenService:Create(self.fill, FLASH_TWEEN_INFO, { BackgroundColor3 = FILL_COLOR })
		self.flashTween = flash
		flash:Play()
	end

	self.lastEndsAt = endsAt
end

-- Para los tweens y borra la barra. Llamarla dos veces no da error.
function ConversionBar.destroy(self: Bar): ()
	local fillTween = self.fillTween
	if fillTween then
		fillTween:Cancel()
		self.fillTween = nil
	end
	local flashTween = self.flashTween
	if flashTween then
		flashTween:Cancel()
		self.flashTween = nil
	end
	self.root:Destroy()
end

return ConversionBar
