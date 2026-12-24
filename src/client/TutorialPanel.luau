--!strict
-- Pantalla de la práctica: cartel de arriba (qué pasa y qué hacer), botón SALTAR y botón "?".
-- Módulo de apoyo del cliente: solo dibuja; TutorialController decide qué se muestra.

local UserInputService = game:GetService("UserInputService")

local UiTheme = require(script.Parent.UiTheme)

export type Refs = {
	banner: Frame,
	title: TextLabel,
	hint: TextLabel,
	part: TextLabel,
	scale: UIScale,
	skip: TextButton,
	help: TextButton,
}

local Colors = UiTheme.Colors

local BANNER_TOP = 6 -- píxeles; debajo (90 px) va la barra del forcejeo
local BANNER_HEIGHT = 66
local HELP_GAP = 10 -- separación con el botón TIENDA (píxeles)

local TutorialPanel = {}

-- Botón redondo "?" junto a TIENDA. En táctil va a su derecha: debajo está el candado de correr.
local function createHelp(gui: ScreenGui): TextButton
	local button =
		UiTheme.pillButton("HelpButton", "?", Colors.Turquoise, Colors.Turquoise, 34, true)
	local root = button.root
	root.SizeConstraint = Enum.SizeConstraint.RelativeYY
	root.Size = UDim2.fromScale(0.12, 0.12)
	UiTheme.aspect(root, 1)
	UiTheme.sizeLimit(root, Vector2.new(46, 46), Vector2.new(58, 58))
	if UserInputService.TouchEnabled then
		-- TIENDA mide como máximo 80 px de ancho y está en (0.02, 0.2).
		root.AnchorPoint = Vector2.new(0, 0.5)
		root.Position = UDim2.new(0.02, 80 + HELP_GAP, 0.2, 0)
	else
		-- TIENDA está centrada en 0.35 y mide como máximo 91 px de alto.
		root.AnchorPoint = Vector2.new(0, 0)
		root.Position = UDim2.new(0.02, 0, 0.35, 46 + HELP_GAP)
	end
	root.Visible = false
	root.Parent = gui
	return root
end

function TutorialPanel.create(playerGui: Instance): Refs
	local gui = UiTheme.screenGui("TutorialHud", 3)

	local panel = UiTheme.panel("Banner")
	local banner = panel.root
	banner.AnchorPoint = Vector2.new(0.5, 0)
	banner.Position = UDim2.new(0.5, 0, 0, BANNER_TOP)
	banner.Size = UDim2.new(0.62, 0, 0, BANNER_HEIGHT)
	banner.Visible = false
	UiTheme.sizeLimit(banner, Vector2.new(300, BANNER_HEIGHT), Vector2.new(560, BANNER_HEIGHT))
	local scale = Instance.new("UIScale")
	scale.Parent = banner
	banner.Parent = gui

	local title = UiTheme.label("Title", "", Colors.Yellow, 26)
	title.Position = UDim2.fromScale(0.03, 0.08)
	title.Size = UDim2.new(0.94, -92, 0.46, 0)
	title.TextXAlignment = Enum.TextXAlignment.Left
	UiTheme.textOutline(title, Colors.Outline, 2)
	title.Parent = panel.face

	local hint = UiTheme.label("Hint", "", Colors.White, 18, UiTheme.Fonts.Body)
	hint.Position = UDim2.fromScale(0.03, 0.56)
	hint.Size = UDim2.new(0.94, -92, 0.34, 0)
	hint.TextXAlignment = Enum.TextXAlignment.Left
	hint.Parent = panel.face

	local part = UiTheme.label("Part", "", Colors.Muted, 13, UiTheme.Fonts.Body)
	part.AnchorPoint = Vector2.new(1, 0)
	part.Position = UDim2.new(1, -10, 0, 5)
	part.Size = UDim2.fromOffset(84, 14)
	part.Parent = panel.face

	-- 44 px de alto: el mínimo cómodo para el dedo.
	local skip = UiTheme.pillButton("Skip", "SALTAR", Colors.Muted, nil, 16, true)
	skip.root.AnchorPoint = Vector2.new(1, 1)
	skip.root.Position = UDim2.new(1, -10, 1, -3)
	skip.root.Size = UDim2.fromOffset(84, 42)
	skip.root.Parent = panel.face

	local help = createHelp(gui)
	gui.Parent = playerGui
	return {
		banner = banner,
		title = title,
		hint = hint,
		part = part,
		scale = scale,
		skip = skip.root,
		help = help,
	}
end

-- Muestra un paso. `partText` vacío = mensaje final (ya no hay nada que saltar).
function TutorialPanel.show(refs: Refs, title: string, hint: string, partText: string)
	refs.title.Text = title
	refs.hint.Text = hint
	refs.part.Text = partText
	refs.skip.Visible = partText ~= ""
	refs.banner.Visible = true
	UiTheme.pop(refs.scale, 0.85)
end

function TutorialPanel.hide(refs: Refs)
	refs.banner.Visible = false
end

return TutorialPanel
