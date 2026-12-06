--!strict
-- GrabPhysics: la parte física del agarre (módulo de apoyo del servidor).
-- Es el único dueño de Anchored y de la soldadura del agarre.
--
-- pin() ancla al zombie, lo gira hacia la víctima, pone a la víctima
-- cara a cara delante de él y los suelda. Devuelve una función que
-- deshace todo (se puede llamar varias veces sin problema).

local GrabPhysics = {}

function GrabPhysics.pin(
	zombieRoot: BasePart,
	victimCharacter: Model,
	victimRoot: BasePart,
	faceDistance: number
): () -> ()
	-- 1. Anclar al zombie: así ninguno de los dos se mueve durante el agarre.
	zombieRoot.Anchored = true

	-- 2. Girar al zombie hacia la víctima sin inclinarlo (misma altura Y).
	local target = Vector3.new(victimRoot.Position.X, zombieRoot.Position.Y, victimRoot.Position.Z)
	if (target - zombieRoot.Position).Magnitude > 0.01 then
		-- Si están en el mismo punto no se gira (lookAt daría NaN).
		zombieRoot.CFrame = CFrame.lookAt(zombieRoot.Position, target)
	end

	-- 3. Poner a la víctima delante del zombie, mirándolo de frente.
	victimCharacter:PivotTo(
		zombieRoot.CFrame * CFrame.new(0, 0, -faceDistance) * CFrame.Angles(0, math.pi, 0)
	)

	-- 4. Soldar a la víctima al zombie.
	local newWeld = Instance.new("WeldConstraint")
	newWeld.Name = "GrabWeld"
	newWeld.Part0 = zombieRoot
	newWeld.Part1 = victimRoot
	newWeld.Parent = zombieRoot
	-- Guardamos la soldadura en una variable que puede quedar en nil tras limpiar.
	local weld: WeldConstraint? = newWeld

	-- 5. Limpieza idempotente: primero la soldadura, después el ancla.
	return function()
		if weld then
			weld:Destroy()
			weld = nil
		end
		if zombieRoot.Parent ~= nil then
			zombieRoot.Anchored = false
		end
	end
end

return GrabPhysics
