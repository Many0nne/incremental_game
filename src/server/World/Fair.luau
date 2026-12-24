-- Haunted Fair, la fête foraine hantée : sa terrasse à 16 studs, sa rampe, sa porte, la grande roue qui tourne, le chapiteau ouvert autour de sa
-- page, l'allée des fantômes entre deux rangées de stands, les guirlandes et le Prize Booth.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local ServerScriptService = game:GetService("ServerScriptService")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Fields = require(Shared:WaitForChild("Fields"))
local ModelKit = require(Shared:WaitForChild("ModelKit"))
local Motion = require(Shared:WaitForChild("Motion"))
local Paper = require(Shared:WaitForChild("Paper"))
local Here = ServerScriptService:WaitForChild("Server"):WaitForChild("World")
local Build = require(Here:WaitForChild("Build"))
local Scenes = require(Here:WaitForChild("Scenes"))

local Fair = {}

-- Palette de assets/art/vues/ambiance_fete.png
Fair.SOIL, Fair.PATH = Color3.fromRGB(61, 47, 112), Color3.fromRGB(85, 68, 143)
local BODY = Color3.fromRGB(44, 33, 86)
local ROCKS = { Color3.fromRGB(72, 54, 128), Color3.fromRGB(61, 47, 112), Color3.fromRGB(86, 66, 150) }
local RAMP = Color3.fromRGB(176, 146, 255)
local PURPLE, ORANGE = Color3.fromRGB(143, 91, 255), Color3.fromRGB(255, 138, 31)
local GOLD, CREAM = Color3.fromRGB(255, 214, 10), Color3.fromRGB(255, 233, 184)
local GREY, PINK = Color3.fromRGB(142, 151, 173), Color3.fromRGB(255, 97, 176)
-- Sol de la terrasse
local FLOOR = 16

-- Le chapiteau : son milieu, demi-largeurs de ses côtés (pans coupés aux quatre coins), et ses hauteurs au-dessus du sol. Le bord passe au-dessus de la
-- caméra du joueur, et la roue dépasse derrière lui quand on le regarde des ateliers. Relevé au nord (`north`) : la caméra de qui monte la rampe de la
-- colline est encore sous la toile. Sans toile à l'est : de la porte et de la page, on voit la roue à travers, comme au fond d'une scène
local TENT = {
	x = 322,
	z = 0,
	halfX = 55.5,
	halfZ = 57,
	cutX = 46,
	cutZ = 46,
	eave = 23.5,
	west = 28,
	north = 32,
	bend = 36.2,
	peak = 48,
}
-- Bandes de toile par grand côté, et taille de l'anneau où la pente se redresse
local STRIPES, RING = 6, 0.45
-- Côtés sans toile (face à la roue, pans coupés compris), et pan coupé sans rideau (près de la porte), dans l'ordre des coins de buildTent
local OPEN, NO_CURTAIN = { [2] = true, [3] = true, [4] = true }, 6

-- La grande roue, plus grande que son image conseillée (59) et sur une estrade : le chapiteau en cache le bas
local WHEEL = { width = 72, base = 7, turn = -78, gondola = 7.8 }

-- Poteaux des guirlandes : un seul rang, au nord de l'allée des fantômes. Au sud, ils passaient entre la caméra et le joueur. Plus hautes que l'oeil de
-- la caméra (16,5 studs), ampoules comprises : plus basses, elles lui passent devant
local POLES = { z = 72.4, count = 5, tall = 25, first = 284, step = 24 }

-- Au-delà de tant de studs, une guirlande n'est plus qu'un fil : elle ne se dessine pas
local GLOW = 190

-- Stands : { image, x, z, turn, couleur du comptoir }. Au nord de l'allée, un sur deux regarde le chapiteau. Au sud, à 18 studs de la page : la caméra du
-- joueur, même au bord, passe par-dessus (World.spec)
local STANDS = {
	{ "stand_boites", 296, 71, 180, ORANGE },
	{ "stand_canards", 320, 71, 0, GREY },
	{ "stand_barbe", 344, 71, 180, PINK },
	{ "stand_boites", 368, 71, 0, ORANGE },
	{ "stand_barbe", 320, 133, 180, PINK },
	{ "stand_boites", 344, 133, 180, ORANGE },
	{ "stand_canards", 368, 133, 180, GREY },
	{ "stand_barbe", 392, 133, 180, PINK },
}

-- Arbres morts, sur les bords : { x, z, largeur }. Aucun au sud de Zaza : il la cachait à qui venait lui parler
local TREES = {
	{ 311, 149, 13 },
	{ 263, 147, 15 },
	{ 258, -50, 14 },
	{ 392, -50, 16 },
	{ 430, -46, 13 },
	{ 432, 88, 15 },
	{ 424, 128, 13 },
	{ 332, 143, 14 },
	{ 358, 146, 17 },
	{ 388, 142, 13 },
}

-- Cette méthode permet de tendre le chapiteau autour de sa page : huit mâts, un toit rayé en deux pentes, une frise à lampions, et quatre rideaux aux
-- coins. Tout le reste est ouvert : on entre et on sort par quatre côtés.
local function buildTent(stage)
	local kit = Build.object(stage, "BigTop")
	kit.model.ModelStreamingMode = Enum.ModelStreamingMode.Persistent
	local t = TENT
	-- Les huit coins, dans le sens des aiguilles d'une montre vus de dessus
	local corners = {
		{ -t.cutX, -t.halfZ, t.north },
		{ t.cutX, -t.halfZ, t.north },
		{ t.halfX, -t.cutZ, t.north },
		{ t.halfX, t.cutZ, t.eave },
		{ t.cutX, t.halfZ, t.eave },
		{ -t.cutX, t.halfZ, t.eave },
		{ -t.halfX, t.cutZ, t.west },
		{ -t.halfX, -t.cutZ, t.north },
	}
	-- Cette méthode permet de situer un point du chapiteau : sa place au sol, part de la distance au milieu, hauteur.
	local function point(x: number, z: number, part: number, y: number): Vector3
		return Vector3.new(t.x + x * part, FLOOR + y, t.z + z * part)
	end
	local peak = point(0, 0, 0, t.peak)
	local color = 0
	for side = 1, 8 do
		local from, to = corners[side], corners[side % 8 + 1]
		local count = if side % 2 == 1 then STRIPES else 1
		for stripe = 1, count do
			local a, b = (stripe - 1) / count, stripe / count
			local ax, az = from[1] + (to[1] - from[1]) * a, from[2] + (to[2] - from[2]) * a
			local bx, bz = from[1] + (to[1] - from[1]) * b, from[2] + (to[2] - from[2]) * b
			color += 1
			if OPEN[side] then
				continue
			end
			local tint = if color % 2 == 0 then PURPLE else CREAM
			local low1 = point(ax, az, 1, from[3] + (to[3] - from[3]) * a)
			local low2 = point(bx, bz, 1, from[3] + (to[3] - from[3]) * b)
			local mid1, mid2 = point(ax, az, RING, t.bend), point(bx, bz, RING, t.bend)
			Scenes.triangle(kit, low1, low2, mid2, 0.4, tint, "Canvas")
			Scenes.triangle(kit, low1, mid2, mid1, 0.4, tint, "Canvas")
			Scenes.triangle(kit, mid1, mid2, peak, 0.4, tint, "Canvas")
		end
		-- La frise du bord et ses lampions
		local start, finish = point(from[1], from[2], 1, from[3] - 0.6), point(to[1], to[2], 1, to[3] - 0.6)
		local length = (finish - start).Magnitude
		local right = (finish - start).Unit
		local back = right:Cross(Vector3.yAxis).Unit
		local at = CFrame.fromMatrix((start + finish) / 2, right, back:Cross(right), back)
		kit:add({
			shape = "box",
			size = Vector3.new(length + 0.8, 3, 0.9),
			at = at,
			color = ORANGE,
			outline = Build.LINE,
			name = "Frieze",
		})
		local lamps = math.max(math.round(length / 11), 1)
		for lamp = 1, lamps do
			kit:add({
				-- Un losange : un cylindre cerné pèse quatorze fois plus, et il y en a des dizaines
				shape = "box",
				size = Vector3.new(1.4, 1.4, 1.5),
				at = at * CFrame.new(((lamp - 0.5) / lamps - 0.5) * length, -0.6, 0) * CFrame.Angles(0, 0, math.pi / 4),
				color = GOLD,
				outline = Build.THIN,
				name = "Lamp",
			})
		end
		if count == 1 and side ~= NO_CURTAIN then
			-- Un pan coupé : le rideau rayé, du sol à la frise
			for strip = 1, 3 do
				kit:add({
					shape = "box",
					size = Vector3.new(length / 3, from[3] - 1, 0.6),
					at = at * CFrame.new((strip - 2) * length / 3, -(from[3] - 1) / 2 + 0.1, 0),
					color = if strip == 2 then CREAM else PURPLE,
					name = "Curtain",
					collide = true,
				})
			end
		end
		-- Le mât, au coin
		kit:add({
			shape = "box",
			size = Vector3.new(1.4, from[3], 1.4),
			at = CFrame.new(point(from[1], from[2], 1, from[3] / 2)),
			color = GREY,
			outline = Build.THIN,
			name = "Mast",
		})
	end
	-- La hampe et son fanion
	kit:add({
		shape = "tube",
		size = Vector3.new(9, 0.9, 0.9),
		at = CFrame.new(peak + Vector3.new(0, 4, 0)) * ModelKit.UPRIGHT,
		color = GREY,
		outline = Build.THIN,
		name = "Flagpole",
	})
	kit:add({
		shape = "box",
		size = Vector3.new(6, 3.4, 0.3),
		at = CFrame.new(peak + Vector3.new(3.2, 6.6, 0)),
		color = ORANGE,
		outline = Build.THIN,
		name = "Flag",
	})
end

-- Cette méthode permet de monter la grande roue : une estrade, le support, deux jantes et seize nacelles, que le client fait tourner.
local function buildWheel(stage)
	local kit = stage.ground
	local mark = Scenes.mark("wheel")
	local at = Build.place(mark.x, mark.z, WHEEL.turn)
	local scale = WHEEL.width / 1024
	kit:add({
		shape = "box",
		size = Vector3.new(52, WHEEL.base, 12),
		at = at * CFrame.new(0, WHEEL.base / 2, 0),
		color = ORANGE,
		outline = Build.LINE,
		name = "WheelBase",
		collide = true,
	})
	-- Le support : 724 pixels de large, son axe à 98 du haut, son pied à 671 (manifest.json)
	local support = 724 * scale
	local pivot = at * CFrame.new(0, WHEEL.base + (671 - 98) * scale, 0)
	kit:add({
		shape = "tube",
		size = Vector3.new(6.4, 4, 4),
		at = pivot * ModelKit.FORWARD,
		color = GREY,
		outline = Build.THIN,
		name = "Axle",
	})
	for _, back in { 0, math.pi } do
		local face = CFrame.Angles(0, back, 0)
		Build.card(kit, {
			image = "fete/roue_support",
			at = at * CFrame.new(0, WHEEL.base, 0) * face * CFrame.new(0, 0, 1.2),
			width = support,
			fixed = true,
		})
		local rim = Build.card(kit, {
			image = "fete/roue",
			at = pivot * face * CFrame.new(0, 0, 3.4),
			width = WHEEL.width,
			fixed = true,
			hangs = true,
		})
		Motion.mark(rim, "spin", pivot)
		for index = 1, 8 do
			-- Accrochées par le haut : 445 pixels du centre, une tous les 45 degrés (manifest.json)
			local angle = math.rad(22.5 + index * 45)
			local reach = 445 * scale
			local hook = pivot * CFrame.new(math.cos(angle) * reach, math.sin(angle) * reach, 0)
			local tall = WHEEL.gondola * 350 / 300
			local gondola = Build.card(kit, {
				image = "fete/nacelle",
				at = CFrame.new(hook.Position) * pivot.Rotation * face * CFrame.new(0, 25 / 350 * tall - tall / 2, 3.9),
				width = WHEEL.gondola,
				fixed = true,
				hangs = true,
			})
			-- Elle tourne autour de l'axe décalé de sa demi-hauteur : c'est son crochet qui suit la jante
			Motion.mark(gondola, "ride", pivot * CFrame.new(0, 25 / 350 * tall - tall / 2, 0))
		end
	end
	kit:add({
		shape = "tube",
		size = Vector3.new(16, 12, 12),
		at = at * CFrame.new(0, 8, 0) * ModelKit.UPRIGHT,
		color = ModelKit.INK,
		transparency = 1,
		name = "Collider",
		collide = true,
	})
end

-- Cette méthode permet de tendre une guirlande allumée d'un point à l'autre : elle brille d'elle-même, sans clignoter.
local function addGarland(kit, from: Vector3, to: Vector3)
	local length = (to - from).Magnitude
	local tall = length * 196 / 1024
	local right = (to - from).Unit
	local back = right:Cross(Vector3.yAxis).Unit
	local up = back:Cross(right).Unit
	local part = Paper.part("Garland", Vector3.new(length, tall, 0.05))
	-- Le fil arrive aux bords à 19 pixels du haut de l'image
	part.CFrame = CFrame.fromMatrix((from + to) / 2, right, up, back) * CFrame.new(0, -tall / 2 + tall * 0.1, 0)
	for _, face in { Enum.NormalId.Back, Enum.NormalId.Front } do
		local canvas = Paper.canvas(part, face, length, tall)
		canvas.Brightness = 1.5
		canvas.MaxDistance = GLOW
		Paper.image(canvas, "fete/guirlande", 1)
	end
	part.Parent = kit.model
end

-- Cette méthode permet de planter les poteaux et d'y tendre les guirlandes : le long des stands, et en zigzag jusqu'au chapiteau.
local function buildLights(stage)
	local top = FLOOR + POLES.tall
	-- Cette méthode permet de situer le haut du poteau numéro `index`.
	local function hook(index: number): Vector3
		return Vector3.new(POLES.first + (index - 1) * POLES.step, top, POLES.z)
	end
	for index = 1, POLES.count do
		local kit = Build.object(stage, "Lights")
		local at = hook(index)
		kit:add({
			shape = "box",
			size = Vector3.new(0.7, POLES.tall + 0.6, 0.7),
			at = CFrame.new(at.X, FLOOR + (POLES.tall + 0.6) / 2, at.Z),
			color = GREY,
			outline = Build.THIN,
			name = "Pole",
		})
		if index < POLES.count then
			local eave = Vector3.new(at.X + POLES.step / 2, FLOOR + TENT.eave + 1, TENT.z + TENT.halfZ + 0.8)
			addGarland(kit, at, hook(index + 1))
			addGarland(kit, at, eave)
			addGarland(kit, eave, hook(index + 1))
		end
	end
end

-- Cette méthode permet de monter un stand : l'image devant, un vrai comptoir et deux montants derrière. Ouvert dans son dos : une caméra placée
-- derrière lui voit encore le joueur.
local function buildStand(stage, row)
	local kit = Build.object(stage, "Stand")
	local at = Build.place(row[2], row[3], row[4])
	Build.card(kit, { image = "fete/" .. row[1], at = at * CFrame.new(0, 0, 2), width = 12, fixed = true })
	kit:add({
		shape = "box",
		size = Vector3.new(10, 4, 3.6),
		at = at * CFrame.new(0, 2, 0),
		color = row[5],
		outline = Build.THIN,
		name = "Counter",
		collide = true,
	})
	for _, side in { -1, 1 } do
		kit:add({
			shape = "box",
			size = Vector3.new(0.6, 9.4, 0.6),
			at = at * CFrame.new(side * 4.6, 4.7, -1.2),
			color = GREY,
			outline = 0.12,
			name = "Post",
		})
	end
	-- L'auvent, mince : une caméra derrière le stand passe entre lui et le comptoir
	kit:add({
		shape = "box",
		size = Vector3.new(10.6, 0.6, 3.8),
		at = at * CFrame.new(0, 9.6, -0.1) * CFrame.Angles(math.rad(6), 0, 0),
		color = row[5],
		outline = Build.THIN,
		name = "Awning",
	})
end

-- Cette méthode permet de clore le fond de la fête, au sud et à l'est, d'une palissade de toile sombre.
local function buildPalisade(stage)
	local kit = Build.object(stage, "Palisade")
	local tall, wide = 7, 13
	-- Cette méthode permet de dresser les pans d'un côté, de (x1, z1) à (x2, z2).
	local function run(x1: number, z1: number, x2: number, z2: number)
		local dx, dz = x2 - x1, z2 - z1
		local length = math.sqrt(dx * dx + dz * dz)
		local count = math.round(length / wide)
		for index = 1, count do
			local part = (index - 0.5) / count
			local high = tall + (if index % 2 == 0 then 0.8 else 0)
			kit:add({
				shape = "box",
				size = Vector3.new(length / count, high, 0.5),
				at = CFrame.new(x1 + dx * part, FLOOR + high / 2, z1 + dz * part)
					* CFrame.Angles(0, math.atan2(-dz, dx), 0),
				color = if index % 2 == 0 then Color3.fromRGB(104, 78, 176) else Color3.fromRGB(78, 58, 140),
				outline = Build.THIN,
				name = "Panel",
			})
		end
	end
	run(251, 154.2, 439, 154.2)
	run(439.2, 153, 439.2, -58)
end

-- Cette méthode permet de bâtir la zone lorsque le serveur démarre ; `terraces` : celles de Layout, par leur nom.
function Fair.build(stage, terraces)
	local kit = stage.ground
	Build.terrace(kit, terraces.fair, 0, Fair.SOIL, BODY)
	Build.ramp(kit, terraces.fairRamp, 0, RAMP, BODY, GOLD)
	-- Face à la ville, depuis le nord : elle s'ouvre pour l'échelle à colorier et pour la rampe
	Build.cliff(kit, { 250, -60 }, { 250, 155 }, -90, 0, 16, ROCKS, { { 43, 53 }, { 109, 131 } }, 5)
	Build.cliff(kit, { 250, -60 }, { 440, -60 }, 180, 0, 16, ROCKS, { { 57, 83 } }, 6)
	Build.gate(stage)

	-- Les allées, plus claires : de la porte aux stands, au Prize Booth, et à la roue
	local ghosts = Fields.find("ghosts") :: Fields.Field
	Build.slab(kit, 251, 436, 58.5, 67.5, Build.LAYER.walk, Fair.PATH)
	Build.slab(kit, 254, 273, 67.5, 129, Build.LAYER.walk, Fair.PATH)
	Build.slab(kit, 273, 410, ghosts.z + ghosts.halfZ + 1, 129, Build.LAYER.walk, Fair.PATH)
	-- Jusqu'au pied des stands du sud, à côté du Prize Booth
	Build.slab(kit, 308, 410, 129, 136, Build.LAYER.walk, Fair.PATH)
	Build.slab(kit, 380, 436, -40, 58.5, Build.LAYER.walk, Fair.PATH)

	buildWheel(stage)
	buildTent(stage)
	buildLights(stage)
	for _, row in STANDS do
		buildStand(stage, row)
	end
	local roof, at = Scenes.shop(stage, "prize", {
		image = "fete/prizebooth_devanture",
		wall = ORANGE,
		floor = Fair.PATH,
		name = "PRIZE BOOTH",
		ink = ModelKit.INK,
		door = { 395, 496, 629 },
		text = { 221, 112, 581, 131 },
		-- Un toit de chapiteau : les rayures de l'auvent dessiné montent jusqu'au faîte
		roof = {
			across = "z",
			profile = Scenes.gable({ -11.6, 11 }, { 0, 18 }, { 10.1, 13.6 }, 1),
			from = -13.2,
			to = 13.2,
			colors = { ModelKit.PAPER, Color3.fromRGB(143, 91, 255) },
			bands = 9,
			wall = ORANGE,
			walls = { -10.6, 10.1 },
			ends = { -12.55, 12.55, 11 },
		},
	})
	-- Le faîte, et un fanion à chaque bout
	roof:add({
		shape = "box",
		size = Vector3.new(26.8, 0.9, 1.3),
		at = at * CFrame.new(0, 18.7, 0),
		color = ModelKit.GOLD,
		outline = Build.THIN,
		name = "Ridge",
	})
	for _, side in { -1, 1 } do
		roof:add({
			shape = "box",
			size = Vector3.new(0.35, 4, 0.35),
			at = at * CFrame.new(side * 11.4, 21, 0),
			color = ModelKit.INK,
			name = "Pole",
		})
		roof:add({
			shape = "wedge",
			size = Vector3.new(0.2, 1.7, 2.6),
			at = at * CFrame.new(side * 11.4 - 1.4, 22.1, 0) * CFrame.Angles(0, math.pi / 2, 0),
			color = ORANGE,
			name = "Pennant",
		})
	end
	buildPalisade(stage)
	for _, row in TREES do
		Build.cards(stage, { { image = "fete/arbre_mort", x = row[1], z = row[2], width = row[3], solid = 1.2 } })
	end
	-- Le bord qui donne sur la ville : ouvert à la porte et en haut de l'échelle
	for _, run in { { -58, -17 }, { -7, 45 }, { 75, 153 } } do
		Build.fence(stage, 252, run[1], 252, run[2], RAMP)
	end
	-- La lune, au bout de l'allée, pendue à ses ficelles comme un décor de théâtre
	Build.card(kit, {
		image = "fete/lune",
		at = CFrame.new(486, FLOOR + 74, 66) * CFrame.Angles(0, math.rad(-90), 0),
		width = 42,
		hangs = true,
	})
	Scenes.plain(stage, 440, 785, -62, 510, BODY)
	Scenes.plain(stage, 250, 440, 155, 510, BODY)
	Scenes.hills(stage, { Color3.fromRGB(52, 40, 98), Color3.fromRGB(66, 50, 120) }, {
		{ 585, -10, 130, 46, 190 },
		{ 600, 130, 150, 58, 170 },
		{ 430, 290, 210, 44, 130 },
		{ 270, 310, 170, 34, 130 },
	})
end

return Fair
