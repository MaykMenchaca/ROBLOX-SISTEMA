--!strict
-- SkillPhysics: la parte física de las habilidades (módulo de apoyo del servidor).
-- Es el único dueño de la LinearVelocity "SkillPush". Los efectos los dibuja cada cliente
-- (HitFx y SkillFx) cuando SkillService le avisa.
--
-- El personaje lo simula su propio cliente, así que el servidor no puede moverlo
-- escribiendo su velocidad. En cambio mete una LinearVelocity en su HumanoidRootPart:
-- se replica al cliente, su física la aplica y el borrado también se replica.
-- No hace require de ningún servicio.

local SkillPhysics = {}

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

return SkillPhysics
