-- Les pinceaux du joueur, géants pour que chaque achat se voie. Prise en main à l'origine, poils vers -Z.
-- La pièce nommée "Paint" prend la couleur du dernier dessin peint.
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
	elseif tier == 4 then
		-- L'aérographe : un long canon, un godet d'encre penché sur le côté (on le voit de dos comme sur l'étagère), et son nuage au bout
		local cup = CFrame.new(0, 0, -1.75) * CFrame.Angles(0, 0, math.rad(-40))
		-- { nom, forme, taille, place, couleur }
		for _, piece in
			{
				{
					"Handle",
					"tube",
					Vector3.new(2.6, 0.66, 0.66),
					CFrame.new(0, 0, 0.1) * forward,
					Color3.fromRGB(40, 190, 176),
				},
				{ "Body", "tube", Vector3.new(1.5, 0.96, 0.96), CFrame.new(0, 0, -1.75) * forward, STEEL },
				{ "Ring", "tube", Vector3.new(0.24, 1.14, 1.14), CFrame.new(0, 0, -1.1) * forward, ModelKit.GOLD },
				{ "Ring", "tube", Vector3.new(0.24, 1.14, 1.14), CFrame.new(0, 0, -2.45) * forward, ModelKit.GOLD },
				{ "Barrel", "tube", Vector3.new(1, 0.44, 0.44), CFrame.new(0, 0, -3) * forward, STEEL },
				-- Le bec évasé, la goutte qui en sort, et celle qui file devant
				{ "Nozzle", "tube", Vector3.new(0.3, 1, 1), CFrame.new(0, 0, -3.6) * forward, ModelKit.GOLD },
				{
					"Cup",
					"tube",
					Vector3.new(1, 1.24, 1.24),
					cup * CFrame.new(0, 0.95, 0) * ModelKit.UPRIGHT,
					ModelKit.PAPER,
				},
				{
					"Paint",
					"tube",
					Vector3.new(0.24, 1, 1),
					cup * CFrame.new(0, 1.52, 0) * ModelKit.UPRIGHT,
					ModelKit.PAINTS[1],
				},
				{ "Paint", "ball", Vector3.new(0.8, 0.8, 0.95), CFrame.new(0, 0, -3.95), ModelKit.PAINTS[1] },
				{ "Paint", "ball", Vector3.new(0.34, 0.34, 0.4), CFrame.new(0.08, 0, -4.56), ModelKit.PAINTS[1] },
			} :: { any }
		do
			kit:add({
				name = piece[1],
				shape = piece[2],
				size = piece[3],
				at = piece[4],
				color = piece[5],
				outline = LINE,
			})
		end
	else
		kit:add({
			shape = "tube",
			size = Vector3.new(2.6, 0.62, 0.62),
			at = CFrame.new(0, 0, 0.1) * forward,
			color = if tier == 5 then Color3.fromRGB(64, 160, 255) else Color3.fromRGB(120, 82, 236),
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
		if tier == 5 then
			-- Le Cloud Roller : son manchon est un nuage, qui déborde de tous les côtés
			for index = 1, 5 do
				local side = (index - 3) / 2
				kit:add({
					shape = "ball",
					size = Vector3.new(1.7, 2.3 - math.abs(side) * 0.3, 2.3 - math.abs(side) * 0.3),
					at = CFrame.new(side * 1.75, if index % 2 == 0 then 0.18 else -0.08, -4),
					color = Color3.fromRGB(250, 252, 255),
					outline = LINE,
					name = "Puff",
				})
			end
		end
	end
	return kit
end

return table.freeze(BrushModel)
