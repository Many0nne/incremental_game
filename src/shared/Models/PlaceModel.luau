-- Les quatre grands décors en volume : camion à pizzas, panier, mur d'enceintes, château d'eau. Des boîtes et des tubes calés sur
-- les pixels du dessin, et le dessin lui-même collé sur leurs façades : de face, on retrouve l'image ; de côté, un vrai volume.
-- Pied au sol à l'origine, façade vers +Z.
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Art = require(Shared:WaitForChild("Art"))
local ModelKit = require(Shared:WaitForChild("ModelKit"))
local Paper = require(Shared:WaitForChild("Paper"))

local PlaceModel = {}

local RED, ORANGE, YELLOW = Color3.fromRGB(255, 51, 85), Color3.fromRGB(255, 140, 34), Color3.fromRGB(255, 212, 13)
local BLUE, PURPLE = Color3.fromRGB(33, 146, 255), Color3.fromRGB(145, 92, 255)
local STEEL, STEEL_LIGHT = Color3.fromRGB(145, 152, 176), Color3.fromRGB(196, 202, 218)
local SKY, CREAM = Color3.fromRGB(184, 230, 255), Color3.fromRGB(255, 232, 188)
local CRUST = Color3.fromRGB(192, 118, 66)
local LINE = 0.24
-- Ombre de papier sous le pied des dessins, en pixels de leur image
local SHADOW = 8

-- Cette méthode permet de convertir les pixels d'une image en studs, son pied posé au sol ; `width` : largeur de l'image en studs.
function PlaceModel.frame(name: string, width: number)
	local size, box = Art.size(name), Art.box(name)
	local unit = width / size.X
	local ground = (box.y + box.height) * size.Y - SHADOW
	return {
		name = name,
		unit = unit,
		-- De combien l'image descend pour que le dessin touche le sol
		sink = (size.Y - ground) * unit,
		x = function(px: number): number
			return (px - size.X / 2) * unit
		end,
		y = function(px: number): number
			return (ground - px) * unit
		end,
	}
end

-- Cette méthode permet de poser une boîte sur le rectangle { gauche, haut, droite, bas } du dessin, à la profondeur `z`.
function PlaceModel.block(kit, frame, rect: { number }, z: number, depth: number, spec)
	local left, top, right, bottom = frame.x(rect[1]), frame.y(rect[2]), frame.x(rect[3]), frame.y(rect[4])
	spec.shape = "box"
	spec.size = Vector3.new(right - left, top - bottom, depth)
	spec.at = CFrame.new((left + right) / 2, (top + bottom) / 2, z)
	spec.outline = spec.outline or LINE
	kit:add(spec)
end
local block = PlaceModel.block

-- Cette méthode permet de coller un morceau du dessin { gauche, haut, droite, bas } sur une façade, à la profondeur `z` ;
-- `isBack` : sur l'arrière, retourné pour tomber juste sur les mêmes volumes. Pas de tranches empilées comme pour un dessin levé :
-- vues au bord de l'écran, elles passeraient devant la couleur. Renvoie sa toile, en pixels du dessin.
function PlaceModel.panel(kit, frame, rect: { number }, z: number, isBack: boolean?): SurfaceGui
	local width, height = rect[3] - rect[1], rect[4] - rect[2]
	local size = Vector3.new(width * frame.unit, height * frame.unit, 0.05)
	local part = Paper.part("Panel", size)
	local canvas = Paper.canvas(part, if isBack then Enum.NormalId.Front else Enum.NormalId.Back, 1, 1)
	canvas.CanvasSize = Vector2.new(width, height)
	local image = Paper.image(canvas, frame.name, 1)
	image.ImageRectOffset = Vector2.new(if isBack then rect[3] else rect[1], rect[2])
	image.ImageRectSize = Vector2.new(if isBack then -width else width, height)
	part.Parent = kit.model
	local at = CFrame.new(frame.x((rect[1] + rect[3]) / 2), frame.y((rect[2] + rect[4]) / 2), z)
	table.insert(kit.pieces, { part = part, offset = at, size = size, group = "body" })
	return canvas
end
local panel = PlaceModel.panel

-- Cette méthode permet de donner une épaisseur à une découpe : une bande pleine qui suit les points `points` (pixels) de son contour.
local function rim(kit, frame, points: { { number } }, depth: number, color: Color3)
	for index = 1, #points - 1 do
		local from = Vector3.new(frame.x(points[index][1]), frame.y(points[index][2]), 0)
		local to = Vector3.new(frame.x(points[index + 1][1]), frame.y(points[index + 1][2]), 0)
		kit:add({
			shape = "box",
			size = Vector3.new((to - from).Magnitude + 0.2, 0.4, depth),
			at = CFrame.new(from:Lerp(to, 0.5)) * CFrame.Angles(0, 0, math.atan2(to.Y - from.Y, to.X - from.X)),
			color = color,
			name = "Rim",
		})
	end
end

-- Cette méthode permet de tendre un tube ou une poutre carrée entre deux points.
local function beam(
	kit,
	from: Vector3,
	to: Vector3,
	thick: number,
	color: Color3,
	isRound: boolean,
	name: string,
	collide: boolean?
)
	local length = (to - from).Magnitude
	-- Debout, une poutre n'a pas de haut : un axe du sol en tient lieu
	local up = if math.abs((to - from).Unit.Y) > 0.95 then Vector3.xAxis else Vector3.yAxis
	local along = CFrame.lookAt(from:Lerp(to, 0.5), to, up)
	kit:add({
		shape = if isRound then "tube" else "box",
		size = if isRound then Vector3.new(length, thick, thick) else Vector3.new(thick, thick, length),
		at = if isRound then along * ModelKit.FORWARD else along,
		color = color,
		outline = 0.18,
		name = name,
		collide = collide,
	})
end

-- Cette méthode permet de construire le mur d'enceintes : six caisses de profondeurs différentes, chacune avec sa façade, et un cône.
local function speakers(kit, frame)
	local boxes = {
		{ rect = { 107, 364, 344, 598 }, depth = 7, color = BLUE },
		{ rect = { 348, 198, 676, 600 }, depth = 9, color = PURPLE },
		{ rect = { 682, 318, 922, 598 }, depth = 7.6, color = RED },
		{ rect = { 144, 212, 338, 356 }, depth = 5.4, color = RED },
		{ rect = { 396, 94, 626, 192 }, depth = 6, color = YELLOW },
		{ rect = { 694, 170, 896, 310 }, depth = 5.8, color = BLUE },
	}
	for index, box in boxes do
		local rect = box.rect
		block(kit, frame, rect, 0, box.depth, { color = box.color, name = "Speaker", collide = index <= 3 })
		-- Un peu plus large que la caisse : le dessin apporte son propre contour
		local edge = { rect[1] - 10, rect[2] - 10, rect[3] + 10, math.min(rect[4] + 10, 608) }
		panel(kit, frame, edge, box.depth / 2 + LINE + 0.04)
	end
	-- Le cône de chantier oublié dessus
	for step, y in { 158, 130, 101 } do
		kit:add({
			shape = "tube",
			size = Vector3.new(29 * frame.unit, 2.6 - step * 0.55, 2.6 - step * 0.55),
			at = CFrame.new(frame.x(804), frame.y(y), 0) * ModelKit.UPRIGHT,
			color = if step == 2 then Color3.new(1, 1, 1) else ORANGE,
			outline = 0.16,
			name = "Cone",
		})
	end
end

-- Cette méthode permet de construire le camion à pizzas : la caisse et sa cabine, les roues, le comptoir, et la part géante du toit.
local function truck(kit, frame)
	local half = 4.6
	block(kit, frame, { 98, 246, 672, 508 }, 0, half * 2, { color = RED, name = "Body", collide = true })
	block(kit, frame, { 684, 308, 838, 504 }, 0, half * 2 - 0.6, { color = ORANGE, name = "Cab", collide = true })
	block(kit, frame, { 838, 430, 922, 504 }, 0, half * 2 - 0.6, { color = ORANGE, name = "Hood" })
	-- Le pare-brise penché, du toit de la cabine au capot
	local top, low = Vector3.new(frame.x(842), frame.y(318), 0), Vector3.new(frame.x(918), frame.y(432), 0)
	kit:add({
		shape = "box",
		size = Vector3.new(0.5, (top - low).Magnitude, half * 2 - 1),
		at = CFrame.new(top:Lerp(low, 0.5)) * CFrame.Angles(0, 0, math.atan2(low.X - top.X, top.Y - low.Y)),
		color = SKY,
		outline = 0.18,
		name = "Windshield",
	})
	block(kit, frame, { 884, 480, 966, 514 }, 0, half * 2 + 0.6, { color = STEEL, name = "Bumper" })
	for _, wheel in { { x = 271, y = 535 }, { x = 760, y = 532 } } do
		for _, side in { -1, 1 } do
			kit:add({
				shape = "tube",
				size = Vector3.new(1.8, 146 * frame.unit, 146 * frame.unit),
				at = CFrame.new(frame.x(wheel.x), frame.y(wheel.y), side * (half - 0.7)) * ModelKit.FORWARD,
				color = ModelKit.INK,
				name = "Wheel",
			})
		end
	end
	local side = { 78, 230, 978, 612 }
	panel(kit, frame, side, half + LINE + 0.05)
	panel(kit, frame, side, -half - LINE - 0.05, true)
	-- Le comptoir sort de la caisse, des deux côtés : c'est là que les parts attendent
	for _, facing in { -1, 1 } do
		block(
			kit,
			frame,
			{ 174, 432, 574, 456 },
			facing * (half + 0.9),
			1.6,
			{ color = CREAM, name = "Counter", outline = 0.16 }
		)
	end
	local pizza, thick = { 242, 40, 588, 240 }, 2
	panel(kit, frame, pizza, thick / 2)
	panel(kit, frame, pizza, -thick / 2, true)
	rim(kit, frame, { { 262, 106 }, { 325, 70 }, { 415, 54 }, { 505, 70 }, { 568, 106 } }, thick - 0.1, CRUST)
	rim(kit, frame, { { 298, 122 }, { 412, 240 }, { 532, 122 } }, thick - 0.1, YELLOW)
	kit:add({
		shape = "tube",
		size = Vector3.new(44 * frame.unit, 1.6, 1.6),
		at = CFrame.new(frame.x(142), frame.y(222), 0) * ModelKit.UPRIGHT,
		color = STEEL,
		outline = 0.16,
		name = "Chimney",
	})
	-- Sa fumée
	for _, puff in { { 108, 178, 52 }, { 141, 156, 64 }, { 174, 178, 52 } } do
		kit:add({
			shape = "ball",
			size = Vector3.new(puff[3], puff[3] * 0.9, puff[3]) * frame.unit,
			at = CFrame.new(frame.x(puff[1]), frame.y(puff[2]), 0),
			color = Color3.new(1, 1, 1),
			outline = 0.18,
			name = "Smoke",
		})
	end
end

-- Cette méthode permet de construire le panier : la tête à cornes, sa gueule qui avance en anneau, sa langue, son filet et son mât.
local function hoop(kit, frame)
	block(kit, frame, { 80, 78, 456, 336 }, -1.4, 2.6, { color = PURPLE, name = "Head" })
	block(kit, frame, { 116, 330, 416, 500 }, -1.4, 1.6, { color = ModelKit.INK, name = "Throat", outline = 0.1 })
	local front = 0.15
	panel(kit, frame, { 64, 28, 468, 500 }, front + LINE)
	panel(kit, frame, { 64, 28, 468, 350 }, -2.7 - LINE - 0.05, true)
	-- Le ballon, à moitié dans la gueule, avec ses coutures
	local ball = CFrame.new(frame.x(267), frame.y(412), front - 0.4)
	local size = 196 * frame.unit
	kit:add({ shape = "ball", size = Vector3.one * size, at = ball, color = ORANGE, outline = 0.16, name = "Ball" })
	for _, turn in { CFrame.Angles(0, 0.15, 0), CFrame.Angles(0, 0, math.pi / 2 + 0.12) } do
		kit:add({
			shape = "tube",
			size = Vector3.new(0.16, size + 0.08, size + 0.08),
			at = ball * turn,
			color = ModelKit.INK,
			name = "Seam",
		})
	end
	-- L'anneau, qui est aussi sa lèvre : on y saute
	local center = CFrame.new(frame.x(267), frame.y(517), 3.4)
	local wide, deep, steps = 146 * frame.unit, 3.3, 10
	for step = 1, steps do
		local a, b = (step - 1) / steps * math.pi * 2, step / steps * math.pi * 2
		local from = center * Vector3.new(math.cos(a) * wide, 0, math.sin(a) * deep)
		local to = center * Vector3.new(math.cos(b) * wide, 0, math.sin(b) * deep)
		beam(kit, from, to, 0.8, RED, true, "Lip")
	end
	-- Ses dents par-dessus le ballon, puis la lèvre, la langue et le filet du dessin sur l'avant de l'anneau
	panel(kit, frame, { 112, 322, 420, 380 }, front + 2.3)
	panel(kit, frame, { 62, 484, 438, 606 }, 3.4 + deep + 0.5)
	panel(kit, frame, { 148, 532, 402, 606 }, 3.4 - deep * 0.8)
	-- Le mât coudé et son socle
	local points = { { 458, 208 }, { 520, 212 }, { 560, 250 }, { 572, 310 }, { 573, 530 } }
	for index = 1, #points - 1 do
		local from, to = points[index], points[index + 1]
		beam(
			kit,
			Vector3.new(frame.x(from[1]), frame.y(from[2]), -1.4),
			Vector3.new(frame.x(to[1]), frame.y(to[2]), -1.4),
			1.2,
			BLUE,
			true,
			"Pole",
			index == #points - 1
		)
	end
	block(kit, frame, { 504, 530, 740, 602 }, -1.4, 5, { color = STEEL, name = "Base", collide = true })
end

-- Cette méthode permet de construire le château d'eau : une cuve à tête, sa plateforme, quatre pieds croisillonnés et le tuyau.
local function tower(kit, frame)
	local depth = 8
	-- La cuve : un ovale épais, dont le dessin est la façade
	kit:add({
		shape = "drum",
		size = Vector3.new(depth, 372 * frame.unit, 512 * frame.unit),
		at = CFrame.new(frame.x(337), frame.y(358), 0) * ModelKit.FORWARD,
		color = SKY,
		outline = 0.2,
		name = "Tank",
	})
	local head = { 70, 162, 604, 548 }
	panel(kit, frame, head, depth / 2 + 0.3)
	panel(kit, frame, head, -depth / 2 - 0.3, true)
	beam(
		kit,
		Vector3.new(frame.x(334), frame.y(176), 0),
		Vector3.new(frame.x(334), frame.y(104), 0),
		0.9,
		STEEL,
		true,
		"Antenna"
	)
	kit:add({
		shape = "ball",
		size = Vector3.one * 1.5,
		at = CFrame.new(frame.x(334), frame.y(93), 0),
		color = YELLOW,
		outline = 0.24,
		name = "Bulb",
	})
	block(kit, frame, { 86, 542, 588, 572 }, 0, depth + 2, { color = STEEL, name = "Deck" })
	-- La langue passe devant la plateforme
	panel(kit, frame, { 362, 474, 462, 612 }, depth / 2 + 1.3)
	for _, z in { -1, 1 } do
		for _, leg in { { 225, 162 }, { 452, 508 } } do
			beam(
				kit,
				Vector3.new(frame.x(leg[1]), frame.y(576), z * 3.4),
				Vector3.new(frame.x(leg[2]), frame.y(988), z * 4.6),
				1.5,
				STEEL,
				false,
				"Leg",
				true
			)
		end
		block(kit, frame, { 186, 708, 490, 730 }, z * 3.9, 0.9, { color = STEEL_LIGHT, name = "Rung", outline = 0.16 })
		block(kit, frame, { 162, 858, 514, 880 }, z * 4.3, 0.9, { color = STEEL_LIGHT, name = "Rung", outline = 0.16 })
		for _, cross in { { 236, 440 }, { 440, 236 } } do
			beam(
				kit,
				Vector3.new(frame.x(cross[1]), frame.y(738), z * 4),
				Vector3.new(frame.x(cross[2]), frame.y(850), z * 4.2),
				0.45,
				STEEL,
				false,
				"Cross"
			)
		end
	end
	beam(
		kit,
		Vector3.new(frame.x(335), frame.y(576), 0),
		Vector3.new(frame.x(335), frame.y(988), 0),
		1.6,
		BLUE,
		true,
		"Pipe",
		true
	)
end

local BUILDERS = { truck = truck, hoop = hoop, speakers = speakers, tower = tower }
-- Image de chaque décor en couleur, et sa largeur en studs
PlaceModel.ART = {
	truck = { fill = "decor/camion_rempli", width = 28 },
	hoop = { fill = "decor/panier_rempli", width = 20 },
	speakers = { fill = "decor/enceintes_rempli", width = 28 },
	tower = { fill = "decor/chateau_rempli", width = 21 },
}

-- Cette méthode permet de construire un grand décor lorsque le joueur a fini de le colorier.
function PlaceModel.build(kind: string)
	local art = PlaceModel.ART[kind]
	local kit = ModelKit.new(kind)
	BUILDERS[kind](kit, PlaceModel.frame(art.fill, art.width))
	return kit
end

return table.freeze(PlaceModel)
