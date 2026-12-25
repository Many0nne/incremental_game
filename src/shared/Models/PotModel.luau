-- Les bocaux portés sur le dos : verre transparent, encre visible à l'intérieur. Plus la contenance est grande, plus la
-- silhouette grossit ; le dernier est une baignoire, ouverte : la caméra, au-dessus du joueur, voit l'encre y monter. Centre du dos à
-- l'origine, extérieur vers +Z (dos du personnage).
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
-- La baignoire : largeur, profondeur, hauteur des pattes au bord ; écart au dos ; épaisseur de ses parois et diamètre de ses coins. Pas plus large que
-- les bocaux d'avant : elle cacherait le monstre qu'on combat. `floor` : son fond est haut, pour que l'encre se voie dès le premier quart
local TUB = { wide = 5.1, deep = 2.5, tall = 3.1, gap = 0.35, wall = 0.3, corner = 1, floor = 0.8 }
local ENAMEL, SHELL, STEEL = Color3.fromRGB(250, 252, 255), Color3.fromRGB(64, 200, 210), Color3.fromRGB(206, 214, 230)
local DUCK, BEAK, KNOB = Color3.fromRGB(255, 214, 51), Color3.fromRGB(255, 138, 31), Color3.fromRGB(255, 92, 92)

-- Après elle, les deux nuages de la Cloud Shop : la même cuve, dans un nuage qui la déborde ; celui d'orage est sombre, un éclair devant
local CLOUDS = {
	{ puff = Color3.fromRGB(250, 252, 255), shell = Color3.fromRGB(150, 214, 255) },
	{ puff = Color3.fromRGB(122, 126, 168), shell = Color3.fromRGB(86, 90, 132), bolt = Color3.fromRGB(255, 214, 51) },
}

-- Les boules d'un nuage : place, en parts de la demi-cuve, puis grosseur en studs
local PUFFS: { { number } } = {
	{ -0.92, -0.35, 0.5, 1.9 },
	{ -0.5, -0.7, 0.9, 2.1 },
	{ 0, -0.45, 1, 2.3 },
	{ 0.5, -0.75, 0.9, 2 },
	{ 0.92, -0.35, 0.5, 1.9 },
	{ -0.75, 0.35, 0.85, 1.5 },
	{ 0.7, 0.3, 0.85, 1.6 },
}

-- Cette méthode permet de savoir si un palier est une cuve ouverte : la baignoire, et ce qui vient après elle.
local function isTub(tier: number): boolean
	return tier > #TIERS
end

-- Cette méthode permet de situer le dos des bocaux d'un palier, là où s'écrit le compteur d'encre : distance au centre du dos (vers
-- l'extérieur), largeur de tout le rang et hauteur d'un bocal, en studs.
function PotModel.back(tier: number): (number, number, number)
	if isTub(tier) then
		return TUB.deep + TUB.gap + 0.3, TUB.wide + 0.5, TUB.tall
	end
	local spec = TIERS[math.min(tier, #TIERS)]
	local reach = spec.radius * 2 + 0.35
	return reach, (spec.spots[#spec.spots] - spec.spots[1]) + spec.radius * 2, spec.height
end

-- Cette méthode permet de construire la baignoire : quatre parois et leurs coins ronds, un gros bord, des pattes de lion, un robinet, et un canard
-- qui flotte sur l'encre.
local function buildTub(kit, cloud)
	local shell = if cloud then cloud.shell else SHELL
	local enamel = if cloud then cloud.puff else ENAMEL
	local middle = CFrame.new(0, 0, TUB.gap + TUB.deep / 2)
	local halfX, halfZ, low, high = TUB.wide / 2, TUB.deep / 2, -TUB.tall / 2 + 0.6, TUB.tall / 2 - 0.45
	local tall, at = high - low, (high + low) / 2
	-- Cette méthode permet d'ajouter une pièce de la baignoire, située depuis son milieu.
	local function add(name: string, shape: string, size: Vector3, place: CFrame, color: Color3, isPlain: boolean?)
		kit:add({
			name = name,
			shape = shape,
			size = size,
			at = middle * place,
			color = color,
			outline = if isPlain then nil else LINE,
		})
	end
	add("Floor", "box", Vector3.new(TUB.wide - 0.4, 0.3, TUB.deep - 0.4), CFrame.new(0, low + 0.15, 0), shell)
	local inset = TUB.corner / 2
	for _, side in { -1, 1 } do
		add(
			"Wall",
			"box",
			Vector3.new(TUB.wide - TUB.corner, tall, TUB.wall),
			CFrame.new(0, at, side * (halfZ - TUB.wall / 2)),
			shell
		)
		add(
			"Wall",
			"box",
			Vector3.new(TUB.wall, tall, TUB.deep - TUB.corner),
			CFrame.new(side * (halfX - TUB.wall / 2), at, 0),
			shell
		)
		-- Le bord, un boudin tout autour
		add("Rim", "tube", Vector3.new(TUB.wide - 0.1, 0.5, 0.5), CFrame.new(0, high, side * (halfZ - 0.05)), enamel)
		add(
			"Rim",
			"tube",
			Vector3.new(TUB.deep - 0.1, 0.5, 0.5),
			CFrame.new(side * (halfX - 0.05), high, 0) * ModelKit.FORWARD,
			enamel
		)
		for _, end_ in { -1, 1 } do
			add(
				"Corner",
				"tube",
				Vector3.new(tall, TUB.corner, TUB.corner),
				CFrame.new(side * (halfX - inset), at, end_ * (halfZ - inset)) * ModelKit.UPRIGHT,
				shell
			)
			add(
				"Rim",
				"ball",
				Vector3.new(0.62, 0.56, 0.62),
				CFrame.new(side * (halfX - 0.05), high, end_ * (halfZ - 0.05)),
				enamel
			)
			if not cloud then
				add(
					"Claw",
					"ball",
					Vector3.new(0.9, 0.8, 0.9),
					CFrame.new(side * (halfX - 0.8), -TUB.tall / 2 + 0.29, end_ * (halfZ - 0.5)),
					ModelKit.GOLD
				)
			end
		end
	end
	-- Les boules du nuage, tout autour sauf contre le dos ; sous le bord : l'encre se voit d'en haut
	local puffs: { { number } } = if cloud then PUFFS else {}
	for index, puff in puffs do
		add(
			"Puff",
			"ball",
			Vector3.new(puff[4], puff[4] * 0.86, puff[4] * 0.8),
			CFrame.new(puff[1] * halfX, at + puff[2] * tall / 2, puff[3] * halfZ),
			if index % 2 == 0 then cloud.puff else cloud.puff:Lerp(cloud.shell, 0.18)
		)
	end
	if cloud and cloud.bolt then
		for index, bolt in { { 0.3, -0.1, 0.5 }, { -0.1, -0.9, -0.6 } } do
			add(
				"Bolt",
				"box",
				Vector3.new(0.42, 1.2, 0.3),
				CFrame.new(bolt[1], at + bolt[2], halfZ + 1.02)
					* CFrame.Angles(0, 0, bolt[3] * (if index == 1 then 1 else -1)),
				cloud.bolt
			)
		end
	end
	local tap = halfX - 0.35
	add("Tap", "tube", Vector3.new(1, 0.36, 0.36), CFrame.new(tap, high + 0.45, 0) * ModelKit.UPRIGHT, STEEL)
	add("Tap", "tube", Vector3.new(1.1, 0.36, 0.36), CFrame.new(tap - 0.45, high + 0.85, 0), STEEL)
	add("Knob", "ball", Vector3.new(0.5, 0.5, 0.5), CFrame.new(tap + 0.05, high + 0.95, 0), KNOB)

	local paint = kit:add({
		shape = "box",
		size = Vector3.new(TUB.wide - 0.5, tall, TUB.deep - 0.5),
		at = middle * CFrame.new(0, at, 0),
		color = ModelKit.PAINTS[1],
		name = "Paint",
	})
	local piece, first = kit.pieces[#kit.pieces], #kit.pieces + 1
	add("Duck", "ball", Vector3.new(1.3, 0.8, 1), CFrame.new(-0.9, 0.2, 0), DUCK)
	add("Duck", "ball", Vector3.new(0.8, 0.76, 0.76), CFrame.new(-1.22, 0.82, 0), DUCK)
	add("Beak", "ball", Vector3.new(0.44, 0.2, 0.42), CFrame.new(-1.66, 0.78, 0), BEAK)
	local riders = {}
	for index = first, #kit.pieces do
		table.insert(riders, { piece = kit.pieces[index], above = kit.pieces[index].offset })
	end
	return {
		{
			part = paint,
			piece = piece,
			base = middle,
			bottom = low + TUB.floor,
			-- Pleine, l'encre affleure sous le bord
			height = tall - TUB.floor,
			width = TUB.wide - 0.5,
			deep = TUB.deep - 0.5,
			riders = riders,
		},
	}
end

-- Cette méthode permet de construire les bocaux d'un palier lorsqu'ils sont portés ou exposés. Renvoie le kit et la
-- liste `liquids` des colonnes d'encre, à passer à `PotModel.setLevel`. Au-delà du dernier modèle, on le réutilise.
function PotModel.build(tier: number, anchored: boolean?)
	if isTub(tier) then
		local tub = ModelKit.new("Pots", anchored)
		return tub, buildTub(tub, (CLOUDS :: any)[tier - #TIERS - 1])
	end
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
-- modèle est porté. `deep` : l'encre est un bloc, pas une colonne ; `riders` : ce qui flotte dessus.
function PotModel.setLevel(liquids, level: number)
	-- Cette méthode permet de déplacer une pièce du modèle, portée ou posée.
	local function put(piece, at: CFrame)
		piece.offset = at
		if piece.weld then
			piece.weld.C0 = at
		end
	end
	for _, liquid in liquids do
		local height = math.max(liquid.height * math.clamp(level, 0, 1), 0.05)
		liquid.part.Size = if liquid.deep
			then Vector3.new(liquid.width, height, liquid.deep)
			else Vector3.new(height, liquid.width, liquid.width)
		liquid.part.Transparency = if level <= 0.001 then 1 else 0
		local at = liquid.base * CFrame.new(0, liquid.bottom + height / 2, 0)
		put(liquid.piece, if liquid.deep then at else at * ModelKit.UPRIGHT)
		for _, rider in liquid.riders or {} do
			put(rider.piece, rider.above + Vector3.new(0, liquid.bottom + height, 0))
		end
	end
end

return table.freeze(PotModel)
