--!strict
-- GrabPhysics: la parte física del agarre (módulo de apoyo del servidor).
-- Es el único dueño de Anchored y de la soldadura del agarre.
--
-- pin() ancla al zombie, lo gira hacia la víctima, pone a la víctima
-- cara a cara delante de él y los suelda. Devuelve una función que
-- deshace todo (se puede llamar varias veces sin problema).
-- Es "todo o nada": si algún paso falla, deshace lo hecho y relanza el error,
-- así nadie queda anclado por un agarre que no llegó a abrirse.

local GrabPhysics = {}

function GrabPhysics.pin(
	zombieRoot: BasePart,
	victimCharacter: Model,
	victimRoot: BasePart,
	faceDistance: number
): () -> ()
	-- La soldadura queda en nil hasta que se crea (y otra vez en nil tras limpiar).
	local weld: WeldConstraint? = nil

	-- Limpieza idempotente: primero la soldadura, después el ancla.
	-- Se crea ANTES de tocar nada para poder usarla también si algo falla.
	local function cleanup()
		if weld then
			weld:Destroy()
			weld = nil
		end
		if zombieRoot.Parent ~= nil then
			zombieRoot.Anchored = false
		end
	end

	local ok, err = pcall(function()
		-- 1. Anclar al zombie: así ninguno de los dos se mueve durante el agarre.
		zombieRoot.Anchored = true

		-- 2. Girar al zombie hacia la víctima sin inclinarlo (misma altura Y).
		local target =
			Vector3.new(victimRoot.Position.X, zombieRoot.Position.Y, victimRoot.Position.Z)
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
		-- Se guarda antes de ponerle Parent: si eso falla, cleanup la destruye igual.
		weld = newWeld
		newWeld.Parent = zombieRoot
	end)

	if not ok then
		-- Algo falló a mitad: se deshace lo hecho y el error sigue hacia quien llamó.
		cleanup()
		error(err, 0)
	end

	-- 5. Todo salió bien: quien llamó guarda la limpieza (en el Trove de la sesión).
	return cleanup
end

return GrabPhysics
