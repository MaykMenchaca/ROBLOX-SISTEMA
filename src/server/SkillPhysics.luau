--!strict
-- SkillPhysics: la parte física y visual de las habilidades (módulo de apoyo del servidor).
-- Es el único dueño de la LinearVelocity "SkillPush" y de la carpeta workspace.SkillFx.
--
-- El personaje lo simula su propio cliente, así que el servidor no puede moverlo
-- escribiendo su velocidad. En cambio mete una LinearVelocity en su HumanoidRootPart:
-- se replica al cliente, su física la aplica y el borrado también se replica.
-- No hace require de ningún servicio.

local SkillPhysics = {}

local FX_FOLDER_NAME = "SkillFx"
local BEAM_THICKNESS = 0.6 -- grosor de la barra (studs)
local MIN_BEAM_LENGTH = 0.01 -- por debajo de esto no hay barra que dibujar (studs)
local ARC_PIECE_THICKNESS = 0.4 -- grosor de cada pieza del arco (studs)
local ARC_PIECE_LENGTH = 1.6 -- largo de cada pieza del arco (studs)
local UP = Vector3.new(0, 1, 0)

-- Empuja `root` en horizontal durante `duration` segundos. Devuelve una función que
-- quita el empuje antes de tiempo (se puede llamar varias veces sin problema).
function SkillPhysics.push(
	root: BasePart,
	velocity: Vector3,
	duration: number,
	maxForce: number
): () -> ()
	local attachment = Instance.new("Attachment")
	attachment.Name = "SkillPushAttachment"
	attachment.Parent = root

	local linear = Instance.new("LinearVelocity")
	linear.Name = "SkillPush"
	linear.Attachment0 = attachment
	linear.RelativeTo = Enum.ActuatorRelativeTo.World
	linear.VelocityConstraintMode = Enum.VelocityConstraintMode.Vector
	linear.ForceLimitMode = Enum.ForceLimitMode.PerAxis
	-- Sin fuerza en Y: la gravedad sigue igual y nadie sale volando.
	linear.MaxAxesForce = Vector3.new(maxForce, 0, maxForce)
	linear.VectorVelocity = velocity
	linear.Parent = root

	local done = false
	local function cleanup()
		if done then
			return
		end
		done = true
		linear:Destroy()
		attachment:Destroy()
	end

	task.delay(duration, cleanup)
	return cleanup
end

local function fxFolder(): Instance
	local folder = workspace:FindFirstChild(FX_FOLDER_NAME)
	if folder then
		return folder
	end
	local created = Instance.new("Folder")
	created.Name = FX_FOLDER_NAME
	created.Parent = workspace
	return created
end

-- Pieza de efecto: solo se ve (no choca, no la detectan rayos ni toques).
local function fxPart(color: Color3): Part
	local part = Instance.new("Part")
	part.Anchored = true
	part.CanCollide = false
	part.CanQuery = false
	part.CanTouch = false
	part.CastShadow = false
	part.Material = Enum.Material.Neon
	part.Color = color
	return part
end

local function show(part: Part, duration: number)
	part.Parent = fxFolder()
	task.delay(duration, function()
		part:Destroy()
	end)
end

-- Barra recta entre dos puntos (el chorro de agua).
function SkillPhysics.beam(from: Vector3, to: Vector3, color: Color3, duration: number)
	local length = (to - from).Magnitude
	if length < MIN_BEAM_LENGTH then
		return
	end
	local part = fxPart(color)
	part.Name = "SkillBeam"
	part.Size = Vector3.new(BEAM_THICKNESS, BEAM_THICKNESS, length)
	part.CFrame = CFrame.lookAt((from + to) / 2, to)
	show(part, duration)
end

-- Esfera de radio `radius` (empujador y rugido).
function SkillPhysics.sphere(
	position: Vector3,
	radius: number,
	color: Color3,
	transparency: number,
	duration: number
)
	local part = fxPart(color)
	part.Name = "SkillSphere"
	part.Shape = Enum.PartType.Ball
	part.Size = Vector3.one * radius * 2
	part.Position = position
	part.Transparency = transparency
	show(part, duration)
end

-- Arco de `degrees` grados y radio `radius` centrado en `look` (el golpe del bate).
-- Son piezas cortas, cada una tangente al arco, a la altura de `origin`.
function SkillPhysics.arc(
	origin: Vector3,
	look: Vector3,
	radius: number,
	degrees: number,
	color: Color3,
	duration: number
)
	local flat = Vector3.new(look.X, 0, look.Z)
	if flat.Magnitude < MIN_BEAM_LENGTH or radius <= 0 or degrees <= 0 then
		return
	end
	flat = flat.Unit

	local arcLength = math.rad(degrees) * radius
	local count = math.max(2, math.ceil(arcLength / ARC_PIECE_LENGTH))
	for i = 1, count do
		-- Ángulo de cada pieza: de -degrees/2 a +degrees/2, repartido parejo.
		local angle = math.rad(degrees) * ((i - 0.5) / count - 0.5)
		local rotation = CFrame.fromAxisAngle(UP, angle)
		local radial = rotation:VectorToWorldSpace(flat)
		local position = origin + radial * radius
		-- La pieza mira a lo largo del arco (la tangente), no hacia afuera.
		local tangent = UP:Cross(radial)

		local part = fxPart(color)
		part.Name = "SkillArc"
		part.Size = Vector3.new(ARC_PIECE_THICKNESS, ARC_PIECE_THICKNESS, ARC_PIECE_LENGTH)
		part.CFrame = CFrame.lookAt(position, position + tangent)
		show(part, duration)
	end
end

return SkillPhysics
