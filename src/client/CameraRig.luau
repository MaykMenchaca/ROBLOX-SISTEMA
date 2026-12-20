--!strict
-- Único dueño de Humanoid.CameraOffset en el cliente. Suma dos capas:
--   base  = desplazamiento fijo (por ejemplo, cámara sobre el hombro al apuntar)
--   shake = temblor corto que siempre termina en cero
-- No hace nada por cuadro: escribe solo cuando cambia alguna de las dos capas.
-- También es dueño de Camera.FieldOfView: un impulso extra al correr que vuelve a base.
-- Módulo de apoyo: el arranque no lo carga como controlador.

local GuiService = game:GetService("GuiService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TweenService = game:GetService("TweenService")
local Workspace = game:GetService("Workspace")

local Config = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("Config"))

local SHOULDER_TWEEN_INFO = TweenInfo.new(0.2, Enum.EasingStyle.Quad, Enum.EasingDirection.Out)
local FOV_TWEEN_INFO =
	TweenInfo.new(Config.SPRINT_FOV_TIME, Enum.EasingStyle.Quad, Enum.EasingDirection.Out)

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
local fovTween: Tween? = nil
local baseFov: number? = nil -- FOV sin el impulso de correr; se lee la primera vez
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

	-- El FOV vuelve a su valor base (sin el impulso de correr).
	local fov = fovTween
	fovTween = nil
	if fov then
		fov:Cancel()
	end
	local base = baseFov
	local camera = Workspace.CurrentCamera
	if base ~= nil and camera then
		camera.FieldOfView = base
	end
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

-- Impulso de campo de visión al correr: `delta` grados extra sobre el FOV base.
-- Con "reducir movimiento" el impulso cuenta como cero (la cámara no cambia).
function CameraRig.setFovBoost(delta: number)
	ensureConnected()
	local camera = Workspace.CurrentCamera
	if not camera then
		return
	end
	local fov = baseFov
	if fov == nil then
		fov = camera.FieldOfView
		baseFov = fov
	end
	local boost = if CameraRig.isReducedMotion() then 0 else delta
	local previous = fovTween
	if previous then
		previous:Cancel()
	end
	local tween = TweenService:Create(camera, FOV_TWEEN_INFO, { FieldOfView = fov + boost })
	fovTween = tween
	tween:Play()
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
