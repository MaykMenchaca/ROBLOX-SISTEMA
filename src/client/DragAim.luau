--!strict
-- Apuntar arrastrando desde un botón, como una palanca: mantén pulsado, arrastra hacia donde
-- quieras (los 360°) y suelta. Si regresas el dedo al centro antes de soltar, se cancela.
-- Un toque corto no es arrastre: ese lo atiende el `Activated` normal del botón.
-- Sirve igual con el dedo y con el ratón.
-- Módulo de apoyo: el arranque no lo carga como controlador.

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local UserInputService = game:GetService("UserInputService")

local Trove = require(ReplicatedStorage:WaitForChild("Packages"):WaitForChild("Trove"))

type TroveObject = typeof(Trove.new())

export type Handlers = {
	canAim: () -> boolean, -- ¿lo que llevas se apunta?
	onMove: (drag: Vector2?) -> (), -- arrastre en fracciones del botón; nil = ya no apunta
	onRelease: (drag: Vector2) -> (), -- soltó apuntando
}

export type DragAim = { isBusy: () -> boolean }

-- Fracción del ancho del botón que hay que arrastrar para que cuente como apuntar.
local DEAD_ZONE = 0.22
-- Al soltar dentro del botón también llega su `Activated`: se ignora este rato (segundos).
local RELEASE_GUARD = 0.15

local DragAim = {}

function DragAim.bind(trove: TroveObject, button: GuiButton, handlers: Handlers): DragAim
	local tracked: InputObject? = nil
	local start = Vector2.zero
	local aimed = false -- ya salió de la zona muerta en este arrastre
	local releasedAt = -math.huge

	local function dragOf(input: InputObject): Vector2
		local offset = Vector2.new(input.Position.X, input.Position.Y) - start
		return offset / math.max(button.AbsoluteSize.X, 1)
	end

	local function finish(): boolean
		local wasAimed = aimed
		tracked = nil
		aimed = false
		if wasAimed then
			releasedAt = os.clock()
			handlers.onMove(nil)
		end
		return wasAimed
	end

	trove:Connect(button.InputBegan, function(input: InputObject)
		local kind = input.UserInputType
		local isPress = kind == Enum.UserInputType.Touch or kind == Enum.UserInputType.MouseButton1
		if tracked or not isPress or not handlers.canAim() then
			return
		end
		tracked = input
		start = Vector2.new(input.Position.X, input.Position.Y)
	end)

	trove:Connect(UserInputService.InputChanged, function(input: InputObject)
		local current = tracked
		if not current then
			return
		end
		-- El dedo es siempre el mismo InputObject; el ratón avisa con otro (MouseMovement).
		local isMouse = current.UserInputType == Enum.UserInputType.MouseButton1
			and input.UserInputType == Enum.UserInputType.MouseMovement
		if input ~= current and not isMouse then
			return
		end
		local drag = dragOf(input)
		if not aimed and drag.Magnitude < DEAD_ZONE then
			return
		end
		aimed = true
		-- De regreso en el centro ya no apunta a ningún lado: soltar ahí cancela.
		handlers.onMove(if drag.Magnitude < DEAD_ZONE then nil else drag)
	end)

	trove:Connect(UserInputService.InputEnded, function(input: InputObject)
		local current = tracked
		if not current then
			return
		end
		local isMouse = current.UserInputType == Enum.UserInputType.MouseButton1
			and input.UserInputType == Enum.UserInputType.MouseButton1
		if input ~= current and not isMouse then
			return
		end
		local drag = dragOf(input)
		local cancelled = input.UserInputState == Enum.UserInputState.Cancel
		-- `canAim` otra vez: a medio arrastre pudiste cambiar de bando o de habilidad.
		if finish() and not cancelled and drag.Magnitude >= DEAD_ZONE and handlers.canAim() then
			handlers.onRelease(drag)
		end
	end)

	-- Al cambiar de ventana a medio arrastre se puede perder el aviso de soltar.
	trove:Connect(UserInputService.WindowFocusReleased, function()
		finish()
	end)

	-- Si el botón se esconde a medio arrastre (por ejemplo, te atraparon), se olvida.
	trove:Add(function()
		finish()
	end)

	return {
		isBusy = function(): boolean
			return aimed or os.clock() - releasedAt < RELEASE_GUARD
		end,
	}
end

return DragAim
