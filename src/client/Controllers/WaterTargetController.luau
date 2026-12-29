--!strict
-- Marca del agua: un aro sobre el zombie al que se iría el chorro si disparas ahora.
-- Solo es una ayuda visual: a quién le das lo decide el servidor.
-- Con la niebla del Pueblo no se dibuja, para no delatar a los zombies.

local Players = game:GetService("Players")

local AimController = require(script.Parent.AimController)
local SkillController = require(script.Parent.SkillController)
local MapEventState = require(script.Parent.Parent.MapEventState)
local UiTheme = require(script.Parent.Parent.UiTheme)

local TICK = 0.1 -- cada cuánto se busca objetivo (segundos)
local RING_SIZE = 4.5 -- ancho del aro (studs)
local MIN_PIXELS = 34 -- de lejos no se hace más chico que esto

local WaterTargetController = {}

local marker: BillboardGui? = nil

local function createMarker(): BillboardGui
	local gui = Instance.new("BillboardGui")
	gui.Name = "WaterTarget"
	gui.Size = UDim2.new(RING_SIZE, MIN_PIXELS, RING_SIZE, MIN_PIXELS)
	gui.AlwaysOnTop = true
	gui.LightInfluence = 0
	gui.ResetOnSpawn = false
	gui.Enabled = false

	local ring = Instance.new("Frame")
	ring.Name = "Ring"
	ring.AnchorPoint = Vector2.new(0.5, 0.5)
	ring.Position = UDim2.fromScale(0.5, 0.5)
	ring.Size = UDim2.fromScale(0.8, 0.8)
	ring.BackgroundTransparency = 1
	UiTheme.corner(ring, UiTheme.Radius.Round)
	UiTheme.stroke(ring, UiTheme.Colors.Human, 4)
	ring.Parent = gui

	local dot = Instance.new("Frame")
	dot.Name = "Dot"
	dot.AnchorPoint = Vector2.new(0.5, 0.5)
	dot.Position = UDim2.fromScale(0.5, 0.5)
	dot.Size = UDim2.fromOffset(8, 8)
	dot.BackgroundColor3 = UiTheme.Colors.White
	dot.BorderSizePixel = 0
	UiTheme.corner(dot, UiTheme.Radius.Round)
	UiTheme.stroke(dot, UiTheme.Colors.Outline, 2)
	dot.Parent = gui
	return gui
end

local function isFoggy(): boolean
	return MapEventState.get().kind == "Fog"
end

local shown = false

local function update(gui: BillboardGui)
	local target = if SkillController.usableSkill() == "Water" and not isFoggy()
		then AimController.findTarget("Water")
		else nil
	if target then
		gui.Adornee = target.part
		gui.StudsOffsetWorldSpace = target.offset
		gui.Enabled = true
		shown = true
		SkillController.setInReach(true)
	elseif shown then
		gui.Enabled = false
		gui.Adornee = nil
		shown = false
		SkillController.setInReach(false)
	end
end

function WaterTargetController.Init()
	local gui = createMarker()
	gui.Parent = Players.LocalPlayer:WaitForChild("PlayerGui")
	marker = gui
end

function WaterTargetController.Start()
	local gui = marker
	if not gui then
		return
	end
	task.spawn(function()
		while true do
			update(gui)
			task.wait(TICK)
		end
	end)
end

return WaterTargetController
