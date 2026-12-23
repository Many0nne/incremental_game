-- Le décor une fois colorié, en vrai volume : rampe de skate, bus tagué, pont en ferraille. Pied au sol à l'origine, façade
-- vers +Z (le sud, d'où vient le joueur). Mêmes couleurs que les images de assets/art/decor.
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local ModelKit = require(Shared:WaitForChild("ModelKit"))
local Paper = require(Shared:WaitForChild("Paper"))
local PlaceModel = require(Shared:WaitForChild("Models"):WaitForChild("PlaceModel"))

local SceneryModel = {}

local RED, YELLOW, BLUE = Color3.fromRGB(242, 73, 111), Color3.fromRGB(251, 203, 35), Color3.fromRGB(47, 157, 244)
local GREEN = Color3.fromRGB(64, 200, 120)
local PLY, PLY_DARK = Color3.fromRGB(236, 182, 116), Color3.fromRGB(190, 128, 72)
local STEEL, STEEL_DARK = Color3.fromRGB(150, 162, 190), Color3.fromRGB(96, 106, 138)
local RUST = Color3.fromRGB(232, 120, 56)
local GLASS, RUBBER = Color3.fromRGB(176, 226, 255), Color3.fromRGB(44, 38, 66)
local CREAM = Color3.fromRGB(255, 232, 188)
local PINK = Color3.fromRGB(255, 130, 180)
local LINE = 0.26

-- Cette méthode permet de coller une éclaboussure de bombe sur une paroi tournée vers le sud.
local function splat(kit, x: number, y: number, z: number, size: number, color: Color3, points: number)
	for point = 1, points do
		local spin = CFrame.new(x, y, z) * CFrame.Angles(0, 0, point / points * math.pi * 2)
		kit:add({
			shape = "ball",
			size = Vector3.new(size * 0.42, size, 0.24),
			at = spin * CFrame.new(0, size * 0.36, 0),
			color = color,
			outline = 0.12,
			name = "Splat",
		})
	end
	kit:add({
		shape = "ball",
		size = Vector3.new(size * 0.8, size * 0.8, 0.34),
		at = CFrame.new(x, y, z),
		color = color,
		name = "SplatCore",
	})
end

-- Tags des tours, découpés dans l'image de la rampe : { x, y, largeur, hauteur } en pixels, et bord gauche de leur tour.
-- L'étoile et la couronne y touchent la courbe : deux découpes chacune la contournent
local RAMP_IMAGE = "decor/rampe_rempli"
local TOWER_TOP, TOWER_WIDTH, TOWER_HEIGHT = 185, 203, 415
local TAGS = {
	[-1] = { left = 62, crops = { { 82, 246, 114, 52 }, { 82, 298, 135, 147 }, { 104, 453, 126, 117 } } },
	[1] = { left = 757, crops = { { 787, 323, 121, 34 }, { 765, 357, 143, 90 }, { 828, 447, 92, 140 } } },
}

-- Cette méthode permet de coller les tags dessinés sur la façade d'une tour (`side` : -1 à gauche, 1 à droite) : des formes
-- pointues que des volumes ronds rendaient méconnaissables.
local function tagTower(kit, side: number, x: number, z: number, size: Vector3)
	local part = Paper.part("Tags", size)
	local canvas = Paper.canvas(part, Enum.NormalId.Back, 1, 1)
	canvas.CanvasSize = Vector2.new(TOWER_WIDTH, TOWER_HEIGHT)
	-- Éclairés comme la tour, pour que leur fond s'y confonde
	canvas.LightInfluence = 1
	local tags = TAGS[side]
	for _, crop in tags.crops do
		local image = Paper.image(canvas, RAMP_IMAGE, 1)
		image.Position = UDim2.fromOffset(crop[1] - tags.left, crop[2] - TOWER_TOP)
		image.Size = UDim2.fromOffset(crop[3], crop[4])
		image.ImageRectOffset = Vector2.new(crop[1], crop[2])
		image.ImageRectSize = Vector2.new(crop[3], crop[4])
	end
	part.Parent = kit.model
	table.insert(kit.pieces, { part = part, offset = CFrame.new(x, size.Y / 2, z), size = size, group = "body" })
end

-- Cette méthode permet de construire un half-pipe : une cuvette que l'on peut traverser, deux tours et leurs plateformes.
local function ramp(kit)
	local deep, high, low, half, steps = 9, 9, 0.7, 7.6, 7
	for _, side in { -1, 1 } do
		-- Cette méthode permet de situer un point de la courbe, de 0 (au fond) à 1 (au bord).
		local function curve(t: number): Vector3
			local angle = t * math.rad(80)
			return Vector3.new(
				side * half * math.sin(angle),
				low + (high - low) * (1 - math.cos(angle)) / (1 - math.cos(math.rad(80))),
				0
			)
		end
		for step = 1, steps do
			local from, to = curve((step - 1) / steps), curve(step / steps)
			local middle = from:Lerp(to, 0.5)
			local slope = math.atan2(to.Y - from.Y, math.abs(to.X - from.X)) * side
			kit:add({
				shape = "box",
				size = Vector3.new((to - from).Magnitude + 0.2, 0.5, deep),
				at = CFrame.new(middle) * CFrame.Angles(0, 0, slope) * CFrame.new(0, -0.2, 0),
				color = if step % 2 == 0 then PLY else PLY:Lerp(Color3.new(1, 1, 1), 0.25),
				outline = 0.16,
				name = "Slope",
				collide = true,
			})
			-- La façade sous la courbe, en planches
			kit:add({
				shape = "box",
				size = Vector3.new(math.abs(to.X - from.X) + 0.05, math.max(middle.Y - 0.5, 0.3), deep - 0.5),
				at = CFrame.new(middle.X, math.max(middle.Y - 0.5, 0.3) / 2, 0),
				color = CREAM,
				name = "Front",
			})
		end
		local x = side * (half + 2)
		kit:add({
			shape = "box",
			size = Vector3.new(4.4, high, deep),
			at = CFrame.new(x, high / 2, 0),
			color = CREAM,
			outline = LINE,
			name = "Tower",
			collide = true,
		})
		kit:add({
			shape = "tube",
			size = Vector3.new(deep + 0.4, 0.7, 0.7),
			at = CFrame.new(side * half, high + 0.1, 0) * ModelKit.FORWARD,
			color = STEEL,
			outline = 0.14,
			name = "Coping",
		})
		for index = 0, 1 do
			kit:add({
				shape = "box",
				size = Vector3.new(0.8, 3, deep - 1),
				at = CFrame.new(x + (index * 2 - 1) * 1.3, high + 1.6, 0),
				color = STEEL_DARK,
				outline = 0.16,
				name = "Post",
				collide = true,
			})
		end
		kit:add({
			shape = "box",
			size = Vector3.new(5, 1.1, deep + 0.4),
			at = CFrame.new(x, high + 3.5, 0),
			color = RED,
			outline = LINE,
			name = "Platform",
			collide = true,
		})
	end
	local front = deep / 2 + 0.1
	for _, side in { -1, 1 } do
		tagTower(kit, side, side * (half + 2), front, Vector3.new(4.4, high, 0.05))
	end
	-- La flèche bleue au fond de la cuvette
	kit:add({
		shape = "box",
		size = Vector3.new(5, 0.7, 0.3),
		at = CFrame.new(-0.6, 0.55, front - 0.1),
		color = BLUE,
		outline = 0.12,
		name = "Arrow",
	})
end

-- Cette méthode permet de construire le vieux bus : une carcasse jaune sur parpaings, bande rouge, vitres, monstre tagué.
local function bus(kit)
	kit:add({
		shape = "box",
		size = Vector3.new(25, 5.4, 9),
		at = CFrame.new(0, 4.3, 0),
		color = YELLOW,
		outline = LINE,
		name = "Body",
		collide = true,
	})
	kit:add({
		shape = "box",
		size = Vector3.new(25.2, 0.9, 9.2),
		at = CFrame.new(0, 6.5, 0),
		color = RED,
		name = "Band",
	})
	kit:add({
		shape = "box",
		size = Vector3.new(24, 4, 8.6),
		at = CFrame.new(0, 8.8, 0),
		color = Color3.fromRGB(255, 226, 130),
		outline = LINE,
		name = "Cabin",
		collide = true,
	})
	kit:add({
		shape = "box",
		size = Vector3.new(23, 0.8, 8),
		at = CFrame.new(0, 11.1, 0),
		color = YELLOW,
		outline = LINE,
		name = "Roof",
		collide = true,
	})
	for _, side in { -1, 1 } do
		for index = 0, 5 do
			kit:add({
				shape = "box",
				size = Vector3.new(2.7, 2.6, 0.3),
				at = CFrame.new((index - 2.5) * 3.7, 8.9, side * 4.35),
				-- Une vitre cassée, bouchée par une planche
				color = if index == 4 and side > 0 then PLY_DARK else GLASS,
				outline = 0.2,
				name = "Window",
			})
		end
		for _, x in { -7.8, 7.8 } do
			-- Plus de roues : deux parpaings, et le passage de roue vide
			kit:add({
				shape = "tube",
				size = Vector3.new(0.3, 4.6, 4.6),
				at = CFrame.new(x, 2.6, side * 4.45) * ModelKit.FORWARD,
				color = RUBBER,
				name = "Arch",
			})
			kit:add({
				shape = "box",
				size = Vector3.new(3, 1.7, 2.6),
				at = CFrame.new(x, 0.9, side * 3.6),
				color = STEEL,
				outline = 0.18,
				name = "Block",
				collide = true,
			})
		end
		kit:add({
			shape = "ball",
			size = Vector3.new(0.6, 1.5, 1.5),
			at = CFrame.new(-12.6, 3.6, side * 2.9),
			color = Color3.new(1, 1, 1),
			outline = 0.18,
			name = "Light",
		})
	end
	kit:add({
		shape = "box",
		size = Vector3.new(0.3, 3, 7),
		at = CFrame.new(-12.1, 8.8, 0),
		color = GLASS,
		outline = 0.2,
		name = "Windshield",
	})
	kit:add({
		shape = "box",
		size = Vector3.new(0.9, 1, 9.4),
		at = CFrame.new(-12.8, 2, 0),
		color = STEEL_DARK,
		outline = 0.2,
		name = "Bumper",
	})
	-- Le monstre rose tagué au milieu, et ses copains
	for _, puff in { { 0, 4.4, 3 }, { -1.7, 3.9, 2.4 }, { 1.7, 3.9, 2.4 }, { -0.9, 5.2, 2 }, { 1, 5.2, 2 } } do
		kit:add({
			shape = "ball",
			size = Vector3.new(puff[3], puff[3] * 0.85, 0.4),
			at = CFrame.new(puff[1], puff[2], 4.6),
			color = PINK,
			outline = 0.16,
			name = "Tag",
		})
	end
	kit:add({
		shape = "box",
		size = Vector3.new(2.4, 0.7, 0.3),
		at = CFrame.new(0, 3.6, 4.9),
		color = Color3.new(1, 1, 1),
		outline = 0.12,
		name = "TagTeeth",
	})
	for _, side in { -1, 1 } do
		kit:add({
			shape = "ball",
			size = Vector3.new(0.9, 0.9, 0.3),
			at = CFrame.new(side * 0.8, 4.8, 4.9),
			color = Color3.new(1, 1, 1),
			outline = 0.1,
			name = "TagEye",
		})
		kit:add({
			shape = "ball",
			size = Vector3.new(0.4, 0.4, 0.2),
			at = CFrame.new(side * 0.7, 4.75, 5.05),
			color = ModelKit.INK,
			name = "TagPupil",
		})
	end
	splat(kit, 4.4, 4, 4.6, 1.2, BLUE, 5)
	splat(kit, -4.6, 4, 4.6, 1.2, GREEN, 4)
	-- Un cône de chantier oublié sur le toit
	for step = 0, 3 do
		kit:add({
			shape = "tube",
			size = Vector3.new(0.75, 2.2 - step * 0.55, 2.2 - step * 0.55),
			at = CFrame.new(-6, 11.9 + step * 0.7, 0) * ModelKit.UPRIGHT,
			color = if step == 2 then Color3.new(1, 1, 1) else RUST,
			outline = 0.14,
			name = "Cone",
		})
	end
end

-- Cette méthode permet de construire le pont en ferraille : des tôles dépareillées, et deux treillis boulonnés.
local function bridge(kit)
	local half, plates, wide = 11, 9, 10
	local colors = { STEEL, RUST, STEEL_DARK, STEEL, YELLOW, STEEL_DARK, STEEL, RUST, STEEL }
	for index = 1, plates do
		local z = ((index - 0.5) / plates * 2 - 1) * half
		-- Posées un peu de travers ; assez basses pour y monter en marchant
		kit:add({
			shape = "box",
			size = Vector3.new(wide, 0.7, half * 2 / plates + 0.5),
			at = CFrame.new(0, 0.55 + (index % 2) * 0.08, z) * CFrame.Angles(0, math.rad((index * 37) % 7 - 3), 0),
			color = colors[index],
			outline = 0.18,
			name = "Plate",
			collide = true,
		})
	end
	-- Cette méthode permet de boulonner une poutrelle entre deux points.
	local function beam(from: Vector3, to: Vector3, thick: number, color: Color3)
		kit:add({
			shape = "box",
			size = Vector3.new(thick, thick, (to - from).Magnitude),
			at = CFrame.lookAt(from:Lerp(to, 0.5), to),
			color = color,
			outline = 0.18,
			name = "Beam",
			collide = true,
		})
	end
	local bays = 8
	-- Cette méthode permet de situer l'arc du treillis au-dessus du tablier, de -1 à 1.
	local function arch(t: number): number
		return 1.4 + 6 * (1 - t * t)
	end
	for _, side in { -1, 1 } do
		local x = side * (wide / 2 + 0.2)
		beam(Vector3.new(x, 0.9, -half), Vector3.new(x, 0.9, half), 1.2, RUST)
		for bay = 1, bays do
			local t1, t2 = (bay - 1) / bays * 2 - 1, bay / bays * 2 - 1
			beam(Vector3.new(x, arch(t1), t1 * half), Vector3.new(x, arch(t2), t2 * half), 0.9, BLUE)
			if bay < bays then
				beam(Vector3.new(x, 1.2, t2 * half), Vector3.new(x, arch(t2), t2 * half), 0.5, STEEL)
			end
		end
		for _, finish in { -1, 1 } do
			kit:add({
				shape = "tube",
				size = Vector3.new(2.4, 2.6, 2.6),
				at = CFrame.new(x, 0.8, finish * half) * ModelKit.UPRIGHT,
				color = if finish > 0 then RED else YELLOW,
				outline = 0.2,
				name = "Pier",
				collide = true,
			})
		end
	end
	-- Le panneau jaune à l'entrée
	kit:add({
		shape = "box",
		size = Vector3.new(2.4, 2.4, 0.3),
		at = CFrame.new(wide / 2 + 0.4, 5, half + 0.6) * CFrame.Angles(0, 0, math.pi / 4),
		color = YELLOW,
		outline = 0.18,
		name = "Warning",
	})
	kit:add({
		shape = "tube",
		size = Vector3.new(3.4, 0.4, 0.4),
		at = CFrame.new(wide / 2 + 0.4, 2.6, half + 0.4) * ModelKit.UPRIGHT,
		color = STEEL_DARK,
		name = "WarningPost",
	})
end

local BUILDERS = { ramp = ramp, bus = bus, bridge = bridge }

-- Cette méthode permet de construire un élément du décor en volume lorsque le joueur a fini de le colorier.
function SceneryModel.build(kind: string)
	if PlaceModel.ART[kind] then
		return PlaceModel.build(kind)
	end
	local kit = ModelKit.new(kind)
	BUILDERS[kind](kit)
	return kit
end

return table.freeze(SceneryModel)
