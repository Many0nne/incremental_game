-- Les pinceaux du joueur, géants pour que chaque achat se voie. Prise en main à l'origine, poils vers -Z.
-- La pièce nommée "Paint" prend la couleur de la dernière fleur peinte.
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local ModelKit = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("ModelKit"))

local BrushModel = {}

local WOOD = Color3.fromRGB(230, 164, 92)
local STEEL = Color3.fromRGB(206, 214, 230)
local HAIR = Color3.fromRGB(255, 236, 196)
local LINE = 0.09

-- Cette méthode permet de construire le pinceau d'un palier lorsqu'il est tenu ou exposé ; `anchored` vaut faux en main.
function BrushModel.build(tier: number, anchored: boolean?)
	local kit = ModelKit.new("Brush", anchored)
	local forward = ModelKit.FORWARD
	if tier == 1 then
		kit:add({
			shape = "tube",
			size = Vector3.new(4, 0.36, 0.36),
			at = CFrame.new(0, 0, -0.6) * forward,
			color = WOOD,
			outline = LINE,
			name = "Handle",
		})
		kit:add({
			shape = "tube",
			size = Vector3.new(0.7, 0.62, 0.62),
			at = CFrame.new(0, 0, -2.9) * forward,
			color = STEEL,
			outline = LINE,
			name = "Ferrule",
		})
		kit:add({
			shape = "ball",
			size = Vector3.new(0.86, 0.86, 1.5),
			at = CFrame.new(0, 0, -3.6),
			color = HAIR,
			outline = LINE,
			name = "Hair",
		})
		kit:add({
			shape = "ball",
			size = Vector3.new(0.8, 0.8, 1.1),
			at = CFrame.new(0, 0, -4.1),
			color = ModelKit.PAINTS[1],
			outline = LINE,
			name = "Paint",
		})
	elseif tier == 2 then
		kit:add({
			shape = "tube",
			size = Vector3.new(3.6, 0.5, 0.5),
			at = CFrame.new(0, 0, -0.5) * forward,
			color = Color3.fromRGB(255, 92, 92),
			outline = LINE,
			name = "Handle",
		})
		kit:add({
			shape = "ball",
			size = Vector3.new(0.8, 0.6, 0.8),
			at = CFrame.new(0, 0, 1.4),
			color = ModelKit.GOLD,
			outline = LINE,
			name = "Knob",
		})
		kit:add({
			shape = "box",
			size = Vector3.new(2.5, 0.62, 0.8),
			at = CFrame.new(0, 0, -2.6),
			color = STEEL,
			outline = LINE,
			name = "Ferrule",
		})
		kit:add({
			shape = "box",
			size = Vector3.new(2.4, 0.56, 1.0),
			at = CFrame.new(0, 0, -3.5),
			color = HAIR,
			outline = LINE,
			name = "Hair",
		})
		kit:add({
			shape = "box",
			size = Vector3.new(2.44, 0.6, 0.8),
			at = CFrame.new(0, 0, -4.35),
			color = ModelKit.PAINTS[1],
			outline = LINE,
			name = "Paint",
		})
	else
		kit:add({
			shape = "tube",
			size = Vector3.new(2.6, 0.62, 0.62),
			at = CFrame.new(0, 0, 0.1) * forward,
			color = Color3.fromRGB(120, 82, 236),
			outline = LINE,
			name = "Handle",
		})
		kit:add({
			shape = "tube",
			size = Vector3.new(1.6, 0.26, 0.26),
			at = CFrame.new(0, 0, -1.9) * forward,
			color = STEEL,
			outline = LINE,
			name = "Rod",
		})
		kit:add({
			shape = "box",
			size = Vector3.new(5.4, 0.28, 0.28),
			at = CFrame.new(0, 0, -2.7),
			color = STEEL,
			outline = LINE,
			name = "Bar",
		})
		for _, side in { -1, 1 } do
			kit:add({
				shape = "box",
				size = Vector3.new(0.28, 0.28, 1.5),
				at = CFrame.new(side * 2.6, 0, -3.3),
				color = STEEL,
				outline = LINE,
				name = "Fork",
			})
			kit:add({
				shape = "tube",
				size = Vector3.new(0.3, 1.7, 1.7),
				at = CFrame.new(side * 2.3, 0, -4),
				color = ModelKit.GOLD,
				outline = LINE,
				name = "Cap",
			})
		end
		kit:add({
			shape = "tube",
			size = Vector3.new(4.3, 1.5, 1.5),
			at = CFrame.new(0, 0, -4),
			color = ModelKit.PAINTS[1],
			outline = LINE,
			name = "Paint",
		})
	end
	return kit
end

return table.freeze(BrushModel)
