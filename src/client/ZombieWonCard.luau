--!strict
-- Tarjeta que sale al ganar un zombie: título, nombre, rareza y cuánto falta para mejorarlo.
-- Módulo de apoyo del cliente: solo dibuja.

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Collectibles = require(Shared:WaitForChild("Collectibles"))

local UiTheme = require(script.Parent.UiTheme)

export type Card = { show: (id: string, copies: number, seconds: number) -> () }

local Colors = UiTheme.Colors

local ZombieWonCard = {}

function ZombieWonCard.create(playerGui: Instance): Card
	local gui = UiTheme.screenGui("ZombieWonHud", 6)
	gui.Enabled = false
	local panel = UiTheme.panel("Card")
	-- Arriba al centro: no tapa los botones ni el zombie, que sale frente a ti.
	panel.root.AnchorPoint = Vector2.new(0.5, 0)
	panel.root.Position = UDim2.fromScale(0.5, 0.05)
	panel.root.Size = UDim2.fromScale(0.42, 0.24)
	UiTheme.sizeLimit(panel.root, Vector2.new(210, 92), Vector2.new(330, 132))
	local scale = Instance.new("UIScale")
	scale.Parent = panel.root
	local edge = UiTheme.stroke(panel.face, Colors.Yellow, 3)

	local function line(
		name: string,
		y: number,
		height: number,
		color: Color3,
		max: number
	): TextLabel
		local label = UiTheme.label(name, "", color, max)
		label.Position = UDim2.fromScale(0.05, y)
		label.Size = UDim2.fromScale(0.9, height)
		label.ZIndex = 2
		UiTheme.textOutline(label)
		label.Parent = panel.face
		return label
	end
	local title = line("Title", 0.06, 0.2, Colors.Yellow, 28)
	local zombie = line("Zombie", 0.27, 0.32, Colors.White, 48)
	local rarity = line("Rarity", 0.6, 0.17, Colors.White, 24)
	local progress = line("Progress", 0.79, 0.15, Colors.Muted, 20)
	panel.root.Parent = gui
	gui.Parent = playerGui

	local shown = 0
	return {
		show = function(id: string, copies: number, seconds: number)
			local info = Collectibles.LIST[id]
			local rarityInfo = Collectibles.RARITIES[info.rarity]
			title.Text, zombie.Text, progress.Text = Collectibles.wonText(id, copies)
			rarity.Text = rarityInfo.label
			rarity.TextColor3 = rarityInfo.color
			edge.Color = rarityInfo.color
			shown += 1
			local mine = shown
			gui.Enabled = true
			UiTheme.pop(scale, 0.4)
			task.delay(seconds, function()
				if shown == mine then
					gui.Enabled = false
				end
			end)
		end,
	}
end

return ZombieWonCard
