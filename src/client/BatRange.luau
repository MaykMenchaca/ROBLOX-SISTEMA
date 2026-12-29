--!strict
-- Zona de golpe del bate, pintada en el piso: un abanico con el alcance y la apertura reales
-- (los mismos que usa el servidor). Azul = nadie; naranja = si golpeas ahora, le das.
-- Módulo de apoyo: solo dibuja en este cliente. Va pegado a la raíz del personaje y se puede
-- girar para apuntar a cualquier lado. Todo queda en el Trove que recibe.

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Config = require(Shared:WaitForChild("Config"))
local Trove = require(ReplicatedStorage:WaitForChild("Packages"):WaitForChild("Trove"))

local FxKit = require(script.Parent.FxKit)
local UiTheme = require(script.Parent.UiTheme)

type TroveObject = typeof(Trove.new())
type Look = { color: Color3, fillNear: number, fillFar: number, edge: number }

export type BatRange = {
	setHot: (hot: boolean) -> (),
	setAngle: (angle: number) -> (), -- giro respecto al frente del personaje (radianes)
}

local WEDGES = 6 -- triángulos que forman el relleno
local ARCS = 2 -- curvas que forman el borde redondo
local EDGE_WIDTH = 0.22 -- grosor del borde (studs)
local LIFT = 0.45 -- separación del piso: libra los tapetes y banquetas que se dibujan más altos (studs)
-- Un Beam plano: su ancho sigue el eje Y del Attachment, así que se acuesta girándolo en X.
local FLAT = CFrame.Angles(math.rad(90), 0, 0)

-- Transparencias: 0 = se ve por completo, 1 = no se ve.
local IDLE: Look = { color = UiTheme.Colors.Human, fillNear = 0.85, fillFar = 0.55, edge = 0 }
local HOT: Look = { color = UiTheme.Colors.Orange, fillNear = 0.7, fillFar = 0.3, edge = 0 }

local BatRange = {}

function BatRange.show(trove: TroveObject, humanoid: Humanoid, root: BasePart): BatRange
	local range = Config.PUSHER_RANGE
	local cone = math.rad(Config.PUSHER_CONE)
	local feet = CFrame.new(0, LIFT - humanoid.HipHeight - root.Size.Y / 2, 0)

	local points: { { attachment: Attachment, cframe: CFrame } } = {}

	local function point(cframe: CFrame): Attachment
		local attachment = Instance.new("Attachment")
		attachment.Name = "BatRange"
		attachment.CFrame = feet * cframe * FLAT
		trove:Add(attachment)
		attachment.Parent = root
		table.insert(points, { attachment = attachment, cframe = cframe * FLAT })
		return attachment
	end
	-- Línea recta desde los pies hacia el ángulo `angle`, de largo `length`.
	local function ray(name: string, angle: number, length: number): Beam
		local turn = CFrame.Angles(0, angle + math.rad(90), 0) -- el eje X queda hacia afuera
		local from = point(turn)
		local beam = FxKit.newBeam(name, from, from, point(turn * CFrame.new(length, 0, 0)), 0)
		beam.FaceCamera = false
		beam.Segments = 1
		return beam
	end

	local fills: { Beam } = {}
	local edges: { Beam } = {}
	local wedge = cone / WEDGES
	for index = 1, WEDGES do
		local angle = -cone / 2 + wedge * (index - 0.5)
		local fill = ray("Fill", angle, range * math.cos(wedge / 2))
		fill.Width0 = 0
		fill.Width1 = 2 * range * math.sin(wedge / 2)
		table.insert(fills, fill)
	end
	for _, side in { -1, 1 } do
		table.insert(edges, ray("Side", side * cone / 2, range))
	end
	local arc = cone / ARCS
	for index = 1, ARCS do
		local start = -cone / 2 + arc * (index - 1)
		local function tip(angle: number): Attachment
			return point(CFrame.Angles(0, angle, 0) * CFrame.new(0, 0, -range))
		end
		local from = tip(start)
		local edge =
			FxKit.newBeam("Edge", from, from, tip(start + arc), -FxKit.arcCurve(arc, range))
		edge.FaceCamera = false
		table.insert(edges, edge)
	end
	for _, edge in edges do
		edge.Width0 = EDGE_WIDTH
		edge.Width1 = EDGE_WIDTH
	end
	-- Color sólido, sin sumar luz: de día, sobre piso claro, un brillo se vería blanco.
	for _, beams in { fills, edges } do
		for _, beam in beams do
			beam.LightEmission = 0
			beam.LightInfluence = 0
		end
	end

	local current: Look? = nil
	local function paint(look: Look)
		if current == look then
			return
		end
		current = look
		local color = ColorSequence.new(look.color)
		local near = NumberSequence.new(look.fillNear, look.fillFar)
		for _, fill in fills do
			fill.Color = color
			fill.Transparency = near
			fill.Enabled = true
		end
		for _, edge in edges do
			edge.Color = color
			edge.Transparency = NumberSequence.new(look.edge)
			edge.Enabled = true
		end
	end
	paint(IDLE)

	local shownAngle = 0
	return {
		setAngle = function(angle: number)
			if math.abs(angle - shownAngle) < 0.005 then
				return
			end
			shownAngle = angle
			local turned = feet * CFrame.Angles(0, angle, 0)
			for _, entry in points do
				entry.attachment.CFrame = turned * entry.cframe
			end
		end,
		setHot = function(hot: boolean)
			paint(if hot then HOT else IDLE)
		end,
	}
end

return BatRange
