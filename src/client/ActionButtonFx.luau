--!strict
-- Aspecto y efectos de los botones grandes de acción (AGARRAR, ¡RESCATAR!): redondos, oscuros
-- con neón, con ícono, ondas, destello, sacudida y recarga.
-- Módulo de apoyo: el arranque no lo carga como controlador. Solo dibuja; no decide nada.
-- Todo se mueve desde `step` (lo llama el controlador en cada cuadro mientras se ve).

local UiTheme = require(script.Parent.UiTheme)

-- glow = hay a quién agarrar; idle = nadie al alcance; blocked = no puedes agarrar ahora.
export type Look = "glow" | "idle" | "blocked"

-- `icon` se dibuja en la parte de arriba; `paintIcon(iconColor, backColor)` lo recolorea.
export type Options = {
	title: string,
	accent: Color3, -- color de neón del botón
	icon: Frame,
	paintIcon: (iconColor: Color3, backColor: Color3) -> (),
}

export type ActionButtonFx = {
	setLook: (look: Look) -> (),
	press: () -> (), -- destello y mano que se cierra
	miss: () -> (), -- la mano se sacude: "no había nadie"
	recharge: (seconds: number) -> (), -- sombra que se va mientras dura la espera
	step: (now: number) -> (),
	reset: () -> (), -- corta los efectos (al ocultar el botón)
}

local Colors = UiTheme.Colors

type Style = { back: Color3, icon: Color3, stroke: Color3, thickness: number, text: Color3 }

-- Colores de cada aspecto a partir del color de neón del botón.
local function styleFor(look: Look, accent: Color3): Style
	if look == "glow" then
		return {
			back = accent,
			icon = Colors.White,
			stroke = Colors.White,
			thickness = 5,
			text = Colors.White,
		}
	elseif look == "idle" then
		return {
			back = Colors.Panel,
			icon = accent,
			stroke = UiTheme.darken(accent, 0.25),
			thickness = 3,
			text = Colors.White,
		}
	end
	return {
		back = Colors.Panel,
		icon = Colors.Gray,
		stroke = Colors.Gray,
		thickness = 3,
		text = Colors.Muted,
	}
end

local WAVE_COUNT = 2 -- ondas que salen del botón cuando hay a quién agarrar
local WAVE_TIME = 1.1 -- segundos que tarda cada onda
local WAVE_GROW = 0.45 -- cuánto crece la onda (fracción del botón)
local PULSE_SPEED = 9 -- rapidez del latido de la mano (radianes por segundo)
local PULSE_SIZE = 0.08 -- tamaño del latido (fracción)
local PRESS_TIME = 0.28 -- duración del destello y de la mano que se cierra (segundos)
local PRESS_SQUEEZE = 0.35 -- cuánto se encoge la mano al cerrarse (fracción)
local MISS_TIME = 0.4 -- duración de la sacudida (segundos)
local MISS_ANGLE = 22 -- giro máximo de la sacudida (grados)
local MISS_SHAKES = 3 -- idas y vueltas de la sacudida

local ActionButtonFx = {}

-- Círculo del tamaño del botón (para el destello y la recarga).
local function cover(parent: Instance, name: string, color: Color3, zIndex: number): Frame
	local frame = Instance.new("Frame")
	frame.Name = name
	frame.AnchorPoint = Vector2.new(0.5, 0.5)
	frame.Position = UDim2.fromScale(0.5, 0.5)
	frame.Size = UDim2.fromScale(1, 1)
	frame.BackgroundColor3 = color
	frame.BackgroundTransparency = 1
	frame.BorderSizePixel = 0
	frame.ZIndex = zIndex
	UiTheme.corner(frame, UiTheme.Radius.Round)
	frame.Parent = parent
	return frame
end

-- Viste un botón de ActionButton (lo hace redondo) y devuelve sus efectos.
function ActionButtonFx.create(button: TextButton, options: Options): ActionButtonFx
	button.Text = "" -- el texto va abajo, en su propia etiqueta
	local corner = button:FindFirstChildOfClass("UICorner")
	if corner then
		corner.CornerRadius = UiTheme.Radius.Round
	end
	local padding = button:FindFirstChildOfClass("UIPadding")
	if padding then
		padding:Destroy() -- el dibujo ya trae sus márgenes
	end
	local stroke = button:FindFirstChildOfClass("UIStroke") or UiTheme.stroke(button)

	-- La tecla (PC) va en una bolita oscura en la esquina, por fuera del círculo.
	local keyHint = button:FindFirstChild("KeyHint")
	if keyHint and keyHint:IsA("TextLabel") then
		keyHint.AnchorPoint = Vector2.new(0.5, 0.5)
		keyHint.Position = UDim2.fromScale(0.12, 0.12)
		keyHint.Size = UDim2.fromScale(0.26, 0.26)
		keyHint.BackgroundColor3 = Colors.Outline
		keyHint.BackgroundTransparency = 0
		keyHint.ZIndex = 6
		UiTheme.corner(keyHint, UiTheme.Radius.Round)
		UiTheme.stroke(keyHint, options.accent, 2)
		local hintPadding = Instance.new("UIPadding")
		hintPadding.PaddingTop = UDim.new(0.18, 0)
		hintPadding.PaddingBottom = UDim.new(0.18, 0)
		hintPadding.Parent = keyHint
	end

	local waves: { { frame: Frame, stroke: UIStroke } } = {}
	for index = 1, WAVE_COUNT do
		local frame = cover(button, `Wave{index}`, options.accent, 1)
		local waveStroke = UiTheme.stroke(frame, options.accent, 4)
		waveStroke.Transparency = 1
		table.insert(waves, { frame = frame, stroke = waveStroke })
	end

	local hand = options.icon
	hand.Position = UDim2.fromScale(0.5, 0.41)
	hand.Size = UDim2.fromScale(0.58, 0.58)
	hand.ZIndex = 2
	local handScale = Instance.new("UIScale")
	handScale.Parent = hand
	hand.Parent = button

	local label = Instance.new("TextLabel")
	label.Name = "Title"
	label.AnchorPoint = Vector2.new(0.5, 0.5)
	label.Position = UDim2.fromScale(0.5, 0.79)
	label.Size = UDim2.fromScale(0.74, 0.2)
	label.BackgroundTransparency = 1
	label.Font = UiTheme.Fonts.Title
	label.TextScaled = true
	label.Text = options.title
	label.ZIndex = 3
	UiTheme.textOutline(label, Colors.Outline, 2)
	label.Parent = button

	-- Recarga: sombra que se recoge hacia arriba (el degradado es un corte, no un difuminado).
	local shade = cover(button, "Recharge", Colors.Shadow, 4)
	local cut = Instance.new("UIGradient")
	cut.Rotation = 90
	cut.Transparency = NumberSequence.new({
		NumberSequenceKeypoint.new(0, 0),
		NumberSequenceKeypoint.new(0.499, 0),
		NumberSequenceKeypoint.new(0.5, 1),
		NumberSequenceKeypoint.new(1, 1),
	})
	cut.Parent = shade

	local flash = cover(button, "Flash", Colors.White, 5)

	local currentLook: Look? = nil
	local pressedAt: number? = nil
	local missedAt: number? = nil
	local rechargeStart, rechargeEnd = 0, 0

	local function hideWaves()
		for _, wave in waves do
			wave.stroke.Transparency = 1
		end
	end

	local fx = {}

	function fx.setLook(look: Look)
		if look == currentLook then
			return
		end
		currentLook = look
		local style = styleFor(look, options.accent)
		button.BackgroundColor3 = style.back
		stroke.Color = style.stroke
		stroke.Thickness = style.thickness
		label.TextColor3 = style.text
		options.paintIcon(style.icon, style.back)
		if look ~= "glow" then
			hideWaves()
		end
	end

	function fx.press()
		pressedAt = os.clock()
	end

	function fx.miss()
		missedAt = os.clock()
	end

	function fx.recharge(seconds: number)
		rechargeStart = os.clock()
		rechargeEnd = rechargeStart + seconds
	end

	function fx.step(now: number)
		local size = 1
		if currentLook == "glow" then
			size += math.sin(now * PULSE_SPEED) * PULSE_SIZE
			for index, wave in waves do
				local phase = (now / WAVE_TIME + (index - 1) / WAVE_COUNT) % 1
				local side = 1 + WAVE_GROW * phase
				wave.frame.Size = UDim2.fromScale(side, side)
				wave.stroke.Transparency = phase
			end
		end

		if pressedAt then
			local progress = (now - pressedAt) / PRESS_TIME
			if progress >= 1 then
				pressedAt = nil
				flash.BackgroundTransparency = 1
			else
				flash.BackgroundTransparency = 0.35 + 0.65 * progress
				size *= 1 - PRESS_SQUEEZE * math.sin(progress * math.pi)
			end
		end
		handScale.Scale = size

		if missedAt then
			local progress = (now - missedAt) / MISS_TIME
			if progress >= 1 then
				missedAt = nil
				hand.Rotation = 0
			else
				hand.Rotation = math.sin(progress * math.pi * 2 * MISS_SHAKES)
					* MISS_ANGLE
					* (1 - progress)
			end
		end

		if now < rechargeEnd then
			shade.BackgroundTransparency = 0.35
			local progress = (now - rechargeStart) / (rechargeEnd - rechargeStart)
			cut.Offset = Vector2.new(0, 0.5 - progress)
		elseif shade.BackgroundTransparency ~= 1 then
			shade.BackgroundTransparency = 1
		end
	end

	function fx.reset()
		pressedAt, missedAt = nil, nil
		rechargeEnd = 0
		currentLook = nil -- al volver a mostrarse se repinta
		flash.BackgroundTransparency = 1
		shade.BackgroundTransparency = 1
		hand.Rotation = 0
		handScale.Scale = 1
		hideWaves()
	end

	return fx
end

return table.freeze(ActionButtonFx)
