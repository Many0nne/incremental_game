-- Les bocaux portés sur le dos : verre transparent, encre visible à l'intérieur. Plus la contenance est grande, plus la
-- silhouette grossit. Centre du dos à l'origine, extérieur vers +Z (dos du personnage).
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local ModelKit = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("ModelKit"))

local PotModel = {}

local GLASS = Color3.fromRGB(222, 240, 255)
local LINE = 0.08

-- Rayon, hauteur, positions des bocaux et couleur des couvercles de chaque palier
local TIERS = {
	{ radius = 0.62, height = 1.5, spots = { 0 }, lid = Color3.fromRGB(255, 92, 92) },
	{ radius = 0.82, height = 1.9, spots = { 0 }, lid = Color3.fromRGB(64, 146, 255) },
	{ radius = 0.7, height = 2.1, spots = { -0.8, 0.8 }, lid = Color3.fromRGB(120, 82, 236) },
	{ radius = 0.68, height = 2.3, spots = { -1.5, 0, 1.5 }, lid = Color3.fromRGB(40, 184, 132) },
	{ radius = 0.84, height = 2.8, spots = { -1.8, 0, 1.8 }, lid = Color3.fromRGB(255, 190, 30) },
	{ radius = 0.88, height = 3, spots = { -1.87, 0, 1.87 }, lid = Color3.fromRGB(255, 61, 180) },
	{ radius = 0.92, height = 3.2, spots = { -1.95, 0, 1.95 }, lid = Color3.fromRGB(47, 201, 186) },
	{ radius = 0.96, height = 3.4, spots = { -2.03, 0, 2.03 }, lid = Color3.fromRGB(38, 32, 58) },
}

-- Cette méthode permet de situer le dos des bocaux d'un palier, là où s'écrit le compteur d'encre : distance au centre du dos (vers
-- l'extérieur), largeur de tout le rang et hauteur d'un bocal, en studs.
function PotModel.back(tier: number): (number, number, number)
	local spec = TIERS[math.min(tier, #TIERS)]
	local reach = spec.radius * 2 + 0.35
	return reach, (spec.spots[#spec.spots] - spec.spots[1]) + spec.radius * 2, spec.height
end

-- Cette méthode permet de construire les bocaux d'un palier lorsqu'ils sont portés ou exposés. Renvoie le kit et la
-- liste `liquids` des colonnes d'encre, à passer à `PotModel.setLevel`. Au-delà du dernier modèle, on le réutilise.
function PotModel.build(tier: number, anchored: boolean?)
	local spec = TIERS[math.min(tier, #TIERS)]
	local kit = ModelKit.new("Pots", anchored)
	local liquids = {}
	local width = spec.radius * 2
	local depth = spec.radius + 0.35
	for _, x in spec.spots do
		local base = CFrame.new(x, 0, depth)
		local bottom = -spec.height / 2
		local paint = kit:add({
			shape = "tube",
			size = Vector3.new(spec.height - 0.3, width - 0.24, width - 0.24),
			at = base * ModelKit.UPRIGHT,
			color = ModelKit.PAINTS[1],
			name = "Paint",
		})
		table.insert(liquids, {
			part = paint,
			piece = kit.pieces[#kit.pieces],
			base = base,
			bottom = bottom + 0.15,
			height = spec.height - 0.3,
			width = width - 0.24,
		})
		kit:add({
			shape = "tube",
			size = Vector3.new(spec.height, width, width),
			at = base * ModelKit.UPRIGHT,
			color = GLASS,
			transparency = 0.78,
			material = Enum.Material.Glass,
			name = "Glass",
		})
		kit:add({
			shape = "tube",
			size = Vector3.new(0.22, width + 0.1, width + 0.1),
			at = base * CFrame.new(0, bottom, 0) * ModelKit.UPRIGHT,
			color = spec.lid,
			outline = LINE,
			name = "Foot",
		})
		kit:add({
			shape = "tube",
			size = Vector3.new(0.4, width + 0.14, width + 0.14),
			at = base * CFrame.new(0, -bottom + 0.1, 0) * ModelKit.UPRIGHT,
			color = spec.lid,
			outline = LINE,
			name = "Lid",
		})
		kit:add({
			shape = "ball",
			size = Vector3.new(0.5, 0.36, 0.5),
			at = base * CFrame.new(0, -bottom + 0.42, 0),
			color = ModelKit.PAPER,
			outline = LINE,
			name = "Knob",
		})
	end
	-- Planche et bretelles qui tiennent l'ensemble contre le dos
	kit:add({
		shape = "box",
		size = Vector3.new(math.max(1.5, #spec.spots * 1.9), 0.4, 0.34),
		at = CFrame.new(0, 0.3, 0.2),
		color = Color3.fromRGB(230, 164, 92),
		outline = LINE,
		name = "Board",
	})
	return kit, liquids
end

-- Cette méthode permet de monter ou descendre l'encre lorsque le remplissage change (0 à 1) ; suit les soudures si le
-- modèle est porté.
function PotModel.setLevel(liquids, level: number)
	for _, liquid in liquids do
		local height = math.max(liquid.height * math.clamp(level, 0, 1), 0.05)
		liquid.part.Size = Vector3.new(height, liquid.width, liquid.width)
		liquid.part.Transparency = if level <= 0.001 then 1 else 0
		local at = liquid.base * CFrame.new(0, liquid.bottom + height / 2, 0) * ModelKit.UPRIGHT
		liquid.piece.offset = at
		if liquid.piece.weld then
			liquid.piece.weld.C0 = at
		end
	end
end

return table.freeze(PotModel)
