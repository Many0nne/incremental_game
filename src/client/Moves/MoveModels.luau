-- Les objets que lancent les gribouillis pendant leurs coups, au trait de feutre (ModelKit). Une entrée par modèle : elle reçoit la
-- couleur et renvoie ses pièces. Un objet qui vole part vers -Z.
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local ModelKit = require(Shared:WaitForChild("ModelKit"))
local PencilModel = require(Shared:WaitForChild("Models"):WaitForChild("PencilModel"))

local WHITE = Color3.new(1, 1, 1)
local STEEL = Color3.fromRGB(200, 206, 222)

local MoveModels = {}

-- Grosse goutte de peinture, avec un reflet
function MoveModels.glob(color: Color3)
	local kit = ModelKit.new("Glob")
	kit:add({ shape = "ball", size = Vector3.new(2.6, 2.6, 2.6), color = color, outline = 0.2 })
	kit:add({ shape = "ball", size = Vector3.new(0.7, 0.7, 0.7), at = CFrame.new(-0.6, 0.8, 0.9), color = WHITE })
	return kit
end

-- Gant de boxe : le poing, le pouce, la manchette
function MoveModels.glove(color: Color3)
	local kit = ModelKit.new("Glove")
	kit:add({ shape = "ball", size = Vector3.new(3.4, 3.2, 3.6), color = color, outline = 0.22 })
	kit:add({
		shape = "ball",
		size = Vector3.new(1.3, 1.3, 1.9),
		at = CFrame.new(-1.6, 0.5, 0.1),
		color = color,
		outline = 0.18,
	})
	kit:add({
		shape = "tube",
		size = Vector3.new(1.3, 2.3, 2.3),
		at = CFrame.new(0, 0, 2.1) * ModelKit.FORWARD,
		color = ModelKit.PAPER,
		outline = 0.18,
	})
	return kit
end

-- Avion plié dans un papier de la couleur du dessin : deux ailes, l'une dans l'ombre, et un bord à l'encre
function MoveModels.plane(color: Color3)
	local kit = ModelKit.new("Plane")
	for _, side in { -1, 1 } do
		local paper = if side < 0 then color else color:Lerp(WHITE, 0.45)
		for _, layer in
			{ { grow = 0.5, thick = 0.08, color = ModelKit.INK }, { grow = 0, thick = 0.24, color = paper } }
		do
			local wing = Instance.new("WedgePart")
			wing.Size = Vector3.new(layer.thick, 2.7 + layer.grow, 6.4 + layer.grow * 2.6)
			wing.Color = layer.color
			wing.Material = Enum.Material.SmoothPlastic
			wing.Anchored = true
			wing.CanCollide, wing.CanTouch, wing.CanQuery, wing.CastShadow = false, false, false, false
			wing.Parent = kit.model
			-- Le triangle, debout, se couche de chaque côté du pli ; l'aile se relève un peu
			local flat = CFrame.Angles(0, 0, -side * math.rad(74)) * CFrame.new(0, wing.Size.Y / 2, 0)
			table.insert(kit.pieces, {
				part = wing,
				size = wing.Size,
				group = "body",
				offset = CFrame.new(0, 0, layer.grow * 0.5) * flat,
			})
		end
	end
	kit:add({
		shape = "box",
		size = Vector3.new(0.5, 0.9, 5.6),
		at = CFrame.new(0, -0.4, 0.2),
		color = color:Lerp(ModelKit.INK, 0.35),
	})
	return kit
end

-- Feuille de buvard, de face le long de Z : du papier, et la tache d'encre qu'elle a déjà bue
function MoveModels.sheet(color: Color3)
	local kit = ModelKit.new("Sheet")
	kit:add({ shape = "box", size = Vector3.new(2.6, 3.3, 0.2), color = ModelKit.PAPER, outline = 0.2 })
	for _, spot in { { 0.2, 0.2, 1.5 }, { -0.6, -0.7, 0.8 }, { 0.6, -1, 0.5 } } do
		kit:add({
			shape = "tube",
			size = Vector3.new(0.3, spot[3], spot[3]),
			at = CFrame.new(spot[1], spot[2], 0) * ModelKit.FORWARD,
			color = color,
		})
	end
	return kit
end

-- La tête de Krok : une agrafeuse, charnière à l'origine, gueule vers +X ; les groupes `upper` et `lower` s'ouvrent
function MoveModels.jaws(color: Color3)
	local kit = ModelKit.new("Jaws")
	local dark = color:Lerp(ModelKit.INK, 0.35)
	kit:add({
		shape = "box",
		size = Vector3.new(5, 1.3, 2.4),
		at = CFrame.new(2.3, 0.95, 0),
		color = color,
		outline = 0.2,
		group = "upper",
	})
	kit:add({
		shape = "box",
		size = Vector3.new(5, 1, 2.4),
		at = CFrame.new(2.3, -0.75, 0),
		color = dark,
		outline = 0.2,
		group = "lower",
	})
	for _, jaw in { { group = "upper", y = 0.24, color = STEEL }, { group = "lower", y = -0.2, color = STEEL } } do
		kit:add({
			shape = "box",
			size = Vector3.new(5.05, 0.24, 2.46),
			at = CFrame.new(2.3, jaw.y, 0),
			color = jaw.color,
			group = jaw.group,
		})
		for tooth = 1, 4 do
			local down = if jaw.group == "upper" then -1 else 1
			-- D'un bord à l'autre : elle se montre de ses deux profils
			kit:add({
				shape = "ball",
				size = Vector3.new(0.75, 1, 2.7),
				at = CFrame.new(0.9 + tooth * 0.95, jaw.y + down * 0.32, 0),
				color = WHITE,
				group = jaw.group,
			})
		end
	end
	for _, side in { -1, 1 } do
		kit:add({
			shape = "ball",
			size = Vector3.new(1.3, 1.3, 1.3),
			at = CFrame.new(1.1, 2, side * 0.75),
			color = WHITE,
			outline = 0.16,
			group = "upper",
		})
		kit:add({
			shape = "ball",
			size = Vector3.new(0.6, 0.6, 0.6),
			at = CFrame.new(1.45, 2, side * 1.2),
			color = ModelKit.INK,
			group = "upper",
		})
	end
	return kit
end

-- Petit crayon de Mine : sa pointe à l'origine, vers +X
function MoveModels.pencil(color: Color3)
	return PencilModel.build(8, color)
end

-- Pièce d'or, de face le long de Z
function MoveModels.coin(color: Color3)
	local kit = ModelKit.new("Coin")
	kit:add({
		shape = "tube",
		size = Vector3.new(0.7, 3, 3),
		at = ModelKit.FORWARD,
		color = color,
		outline = 0.2,
	})
	kit:add({
		shape = "tube",
		size = Vector3.new(0.8, 1.9, 1.9),
		at = ModelKit.FORWARD,
		color = color:Lerp(Color3.fromRGB(190, 120, 0), 0.4),
	})
	return kit
end

-- Double croche ratée de Boucan : deux têtes, deux queues, une barre
function MoveModels.note(color: Color3)
	local kit = ModelKit.new("Note")
	for _, side in { -1, 1 } do
		kit:add({
			shape = "ball",
			size = Vector3.new(1.7, 1.3, 1.1),
			at = CFrame.new(side * 1.1 - 0.4, -1.1, 0) * CFrame.Angles(0, 0, 0.35),
			color = color,
			outline = 0.18,
		})
		kit:add({
			shape = "box",
			size = Vector3.new(0.4, 2.8, 0.4),
			at = CFrame.new(side * 1.1 + 0.3, 0.3, 0),
			color = ModelKit.INK,
		})
	end
	kit:add({
		shape = "box",
		size = Vector3.new(2.6, 0.7, 0.6),
		at = CFrame.new(0.3, 1.6, 0) * CFrame.Angles(0, 0, 0.12),
		color = color,
		outline = 0.16,
	})
	return kit
end

-- Piquant de Piko : des disques de plus en plus larges, serrés, qui se lisent comme un cône ; la pointe vers -Z
function MoveModels.spike(color: Color3)
	local kit = ModelKit.new("Spike")
	for step = 1, 7 do
		local wide = 0.12 + step * 0.17
		kit:add({
			shape = "tube",
			size = Vector3.new(0.55, wide, wide),
			at = CFrame.new(0, 0, (step - 0.5) * 0.5) * ModelKit.FORWARD,
			color = if step >= 6 then color else ModelKit.PAPER,
			outline = 0.13,
		})
	end
	return kit
end

-- La vague de Splaf : un rouleau qui file vers +X. Vu par la tranche, comme la caméra le voit, il se dresse et se recourbe ; { x, y, diamètre, longueur }
local CURL = { { -2.2, 0.6, 5.6, 12 }, { -1.5, 3, 5, 11.6 }, { -0.2, 5.2, 4, 11.2 }, { 1.7, 6.3, 2.9, 10.8 } }
-- Son écume : le bout de la crête, puis ce qui mousse à son pied
local FOAM = { { 3.3, 5.9, 2.3 }, { 3.9, 4.6, 1.6 }, { 1.4, 0.7, 2 }, { 2.8, 0.4, 1.5 } }

function MoveModels.wave(color: Color3)
	local kit = ModelKit.new("Wave")
	for order, roll in CURL do
		kit:add({
			shape = "tube",
			size = Vector3.new(roll[4], roll[3], roll[3]),
			at = CFrame.new(roll[1], roll[2], 0) * ModelKit.FORWARD,
			-- De plus en plus claire vers la crête
			color = color:Lerp(WHITE, 0.12 * (order - 1)),
			outline = 0.24,
		})
	end
	for _, blob in FOAM do
		kit:add({
			shape = "tube",
			size = Vector3.new(11.4, blob[3], blob[3]),
			at = CFrame.new(blob[1], blob[2], 0) * ModelKit.FORWARD,
			color = WHITE,
			outline = 0.2,
		})
	end
	return kit
end

-- Cette méthode permet de bâtir le nuage de Ouate lorsqu'elle bêle : quatre boules, trois côte à côte et une dessous, de face le long de Z.
function MoveModels.cloud(color: Color3)
	local kit = ModelKit.new("Cloud")
	for _, puff in { { 0, 0.7, 4 }, { -2.6, 0, 3 }, { 2.6, 0, 3 }, { 0, -0.4, 3.2 } } do
		kit:add({
			shape = "ball",
			size = Vector3.new(puff[3], puff[3] * 0.85, 2.4),
			at = CFrame.new(puff[1], puff[2], 0),
			color = color,
			outline = 0.2,
		})
	end
	return kit
end

return table.freeze(MoveModels)
