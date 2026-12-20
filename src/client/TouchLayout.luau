--!strict
-- Posiciones de los botones táctiles de la derecha (salto, habilidad, correr).
-- Módulo de apoyo: el arranque no lo carga como controlador.
-- Todos los rectángulos son (esquina de arriba a la izquierda, tamaño) en píxeles
-- relativos a la ScreenGui que se pasa.

local Players = game:GetService("Players")

-- Botón de salto de Roblox (mismas cuentas que los controles táctiles), en píxeles.
local SMALL_SCREEN = 500 -- lado corto hasta el que la pantalla cuenta como "chica"
local JUMP_SMALL = 70
local JUMP_LARGE = 120
local BUTTON_SMALL = 84 -- lado del botón de habilidad en pantalla chica
local BUTTON_LARGE = 124
local SPRINT_SMALL = 72 -- lado del botón CORRER en pantalla chica
local SPRINT_LARGE = 100
local SPRINT_MIN = 64 -- el botón CORRER nunca es más chico que esto (píxeles)
local GAP = 10 -- espacio entre botones vecinos
local EDGE = 4 -- margen mínimo con el borde de abajo (píxeles)
-- ¡RESCATAR! (RescueController) termina en este alto de la pantalla (fracción, su Position.Y).
local RESCUE_BOTTOM = 0.6

local TouchLayout = {}

local function isSmall(screenGui: ScreenGui): boolean
	local screen = screenGui.AbsoluteSize
	return math.min(screen.X, screen.Y) <= SMALL_SCREEN
end

-- Rectángulo del botón de salto de Roblox. Usa el botón real
-- (PlayerGui.TouchGui.TouchControlFrame.JumpButton) y, si no existe, las cuentas de Roblox.
function TouchLayout.jumpRect(screenGui: ScreenGui): (Vector2, Vector2)
	local playerGui = Players.LocalPlayer:FindFirstChildOfClass("PlayerGui")
	local touchGui = playerGui and playerGui:FindFirstChild("TouchGui")
	local frame = touchGui and touchGui:FindFirstChild("TouchControlFrame")
	local jump = frame and frame:FindFirstChild("JumpButton")
	if jump and jump:IsA("GuiObject") and jump.AbsoluteSize.X > 0 then
		return jump.AbsolutePosition - screenGui.AbsolutePosition, jump.AbsoluteSize
	end
	local screen = screenGui.AbsoluteSize
	local small = isSmall(screenGui)
	local size = if small then JUMP_SMALL else JUMP_LARGE
	local left = screen.X - (size * 1.5 - 10)
	local top = screen.Y - (if small then size + 20 else size * 1.75)
	return Vector2.new(left, top), Vector2.new(size, size)
end

-- Botón de habilidad: a la izquierda del salto (sin taparlo) y siempre por debajo de
-- ¡RESCATAR!, que va justo encima del salto: así nunca se rozan.
function TouchLayout.skillRect(screenGui: ScreenGui): (Vector2, Vector2)
	local screen = screenGui.AbsoluteSize
	local jumpPos, jumpSize = TouchLayout.jumpRect(screenGui)
	local side = if isSmall(screenGui) then BUTTON_SMALL else BUTTON_LARGE
	local bottom = jumpPos.Y + jumpSize.Y * 0.5
	local top = math.max(bottom - side, screen.Y * RESCUE_BOTTOM + GAP)
	side = math.max(math.min(side, screen.Y - EDGE - top), JUMP_SMALL * 0.8)
	return Vector2.new(jumpPos.X - GAP - side, top), Vector2.new(side, side)
end

-- Botón CORRER: a la izquierda del de habilidad, en su misma línea de abajo.
function TouchLayout.sprintRect(screenGui: ScreenGui): (Vector2, Vector2)
	local skillPos, skillSize = TouchLayout.skillRect(screenGui)
	-- Normalmente no más alto que el botón de habilidad (que se comprime en pantallas bajas),
	-- pero nunca menor a SPRINT_MIN: crece hacia arriba y sigue a la izquierda de la habilidad,
	-- así no choca con ella ni con el salto.
	local side = math.max(
		math.min(if isSmall(screenGui) then SPRINT_SMALL else SPRINT_LARGE, skillSize.Y),
		SPRINT_MIN
	)
	local right = skillPos.X - GAP
	local bottom = skillPos.Y + skillSize.Y
	return Vector2.new(right - side, bottom - side), Vector2.new(side, side)
end

return TouchLayout
