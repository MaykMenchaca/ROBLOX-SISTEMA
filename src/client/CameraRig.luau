--!strict
-- Único dueño de Humanoid.CameraOffset en el cliente. Suma dos capas:
--   base  = desplazamiento fijo (por ejemplo, cámara sobre el hombro al apuntar)
--   shake = temblor corto que siempre termina en cero
-- No hace nada por cuadro: escribe solo cuando cambia alguna de las dos capas.
-- Módulo de apoyo: el arranque no lo carga como controlador.

local GuiService = game:GetService("GuiService")
local Players = game:GetService("Players")
local TweenService = game:GetService("TweenService")

local SHOULDER_TWEEN_INFO = TweenInfo.new(0.2, Enum.EasingStyle.Quad, Enum.EasingDirection.Out)

-- Temblor: pasos cada vez más pequeños y un último paso suave a cero.
local SHAKE_STEPS = 4

local CameraRig = {}

local rng = Random.new()

-- Las dos capas. Son Vector3Value sueltos (sin padre) solo para poder usar tweens y Changed.
local baseValue = Instance.new("Vector3Value")
baseValue.Name = "CameraRigBase"
local shakeValue = Instance.new("Vector3Value")
shakeValue.Name = "CameraRigShake"

local baseTween: Tween? = nil
local shakeTween: Tween? = nil
local shakeThread: thread? = nil
local connected = false

-- Única escritura de CameraOffset: suma de las capas sobre el Humanoid actual.
local function apply()
	local character = Players.LocalPlayer.Character
	local humanoid = character and character:FindFirstChildOfClass("Humanoid")
	if humanoid then
		humanoid.CameraOffset = baseValue.Value + shakeValue.Value
	end
end

local function stopShake()
	local thread = shakeThread
	shakeThread = nil
	if thread and coroutine.status(thread) ~= "dead" then
		task.cancel(thread)
	end
	local tween = shakeTween
	shakeTween = nil
	if tween then
		tween:Cancel()
	end
end

function CameraRig.reset()
	stopShake()
	local tween = baseTween
	baseTween = nil
	if tween then
		tween:Cancel()
	end
	baseValue.Value = Vector3.zero
	shakeValue.Value = Vector3.zero
	apply() -- por si ya valían cero y Changed no se disparó
end

-- Conecta (una sola vez) los Changed y el reinicio al reaparecer.
local function ensureConnected()
	if connected then
		return
	end
	connected = true
	baseValue.Changed:Connect(apply)
	shakeValue.Changed:Connect(apply)
	Players.LocalPlayer.CharacterAdded:Connect(function()
		CameraRig.reset()
	end)
end

-- ¿El jugador activó "reducir movimiento" en los ajustes de Roblox?
-- Se lee dentro de pcall: si la propiedad no existe, cuenta como que no.
function CameraRig.isReducedMotion(): boolean
	local ok, value = pcall(function(): unknown
		return (GuiService :: any).ReducedMotionEnabled
	end)
	return ok and value == true
end

-- Mueve la cámara a `offset` en 0.2 s (Vector3.zero = normal).
function CameraRig.setShoulder(offset: Vector3)
	ensureConnected()
	local previous = baseTween
	if previous then
		previous:Cancel()
	end
	local tween = TweenService:Create(baseValue, SHOULDER_TWEEN_INFO, { Value = offset })
	baseTween = tween
	tween:Play()
end

-- Temblor de `strength` studs durante `duration` segundos; termina siempre en cero.
function CameraRig.shake(strength: number, duration: number)
	if CameraRig.isReducedMotion() then
		return
	end
	ensureConnected()
	stopShake()

	local stepInfo =
		TweenInfo.new(duration / SHAKE_STEPS, Enum.EasingStyle.Sine, Enum.EasingDirection.InOut)
	shakeThread = task.spawn(function()
		for i = 0, SHAKE_STEPS - 1 do
			-- Cada empujón es más pequeño: 100 %, 75 %, 50 %; el último vuelve a cero.
			local target = Vector3.zero
			if i < SHAKE_STEPS - 1 then
				target = rng:NextUnitVector() * (strength * (1 - i / SHAKE_STEPS))
			end
			local tween = TweenService:Create(shakeValue, stepInfo, { Value = target })
			shakeTween = tween
			tween:Play()
			task.wait(stepInfo.Time)
		end
		-- Se cancela el último tween ANTES de poner el cero para que no llegue tarde.
		local last = shakeTween
		if last then
			last:Cancel()
		end
		shakeTween = nil
		shakeThread = nil
		shakeValue.Value = Vector3.zero
	end)
end

return CameraRig
