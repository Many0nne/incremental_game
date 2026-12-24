-- Outils des trois zones hautes (Docks, Fair, Hill), en plus de ceux de Build : repère qui se tourne vers le joueur, collines d'horizon, boutique
-- où l'on entre, toile tendue en triangles. Mode d'emploi : docs/design/carte.md.
local CollectionService = game:GetService("CollectionService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local ServerScriptService = game:GetService("ServerScriptService")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Art = require(Shared:WaitForChild("Art"))
local Layout = require(Shared:WaitForChild("Layout"))
local ModelKit = require(Shared:WaitForChild("ModelKit"))
local Roofs = require(Shared:WaitForChild("Roofs"))
local Build = require(ServerScriptService:WaitForChild("Server"):WaitForChild("World"):WaitForChild("Build"))

local Scenes = {}

-- Boutique : largeur de sa devanture, intérieur, hauteurs du mur de façade et des trois autres
local FRONT, WIDE, DEEP, FRONT_TALL, WALL_TALL = 27.6, 24, 20, 13.4, 11
local THICK = 0.6
-- Épaisseur d'un toit
local ROOF = 0.7
-- L'enseigne se lit jusqu'à tant de studs
local READ = 260

-- Cette méthode permet de retrouver un grand repère de Layout.LANDMARKS par son nom.
function Scenes.mark(id: string)
	for _, mark in Layout.LANDMARKS do
		if mark.id == id then
			return mark
		end
	end
	error("repère inconnu : " .. id)
end

-- Cette méthode permet de poser un grand repère d'une seule image, qui se tourne vers le joueur : de profil, une image fixe ne serait qu'un trait.
-- `turn` : ce qu'il regarde au repos ; `width` : sa largeur.
function Scenes.landmark(stage, id: string, turn: number, image: string, width: number): CFrame
	local mark = Scenes.mark(id)
	local at = Build.place(mark.x, mark.z, turn)
	Build.card(stage.ground, { image = image, at = at, width = width })
	stage.ground:add({
		shape = "tube",
		size = Vector3.new(16, mark.radius * 2, mark.radius * 2),
		at = at * CFrame.new(0, 8, 0) * ModelKit.UPRIGHT,
		color = ModelKit.INK,
		transparency = 1,
		name = "Collider",
		collide = true,
	})
	return at
end

-- Cette méthode permet de fermer la vue par des collines rondes, hors du monde. `rows` : { x, z, largeur, hauteur au-dessus de zéro, profondeur }.
-- Assez loin pour que la caméra n'y entre jamais : 62 studs au moins du bord où l'on marche.
function Scenes.hills(stage, colors: { Color3 }, rows)
	for index, row in rows do
		stage.ground:add({
			shape = "ball",
			size = Vector3.new(row[3], row[4] * 2, row[5]),
			at = CFrame.new(row[1], 0, row[2]),
			color = colors[(index - 1) % #colors + 1],
			outline = 0.7,
			name = "Horizon",
		})
	end
end

-- Cette méthode permet de donner sa couleur au terrain hors du monde, d'un coin à l'autre : sans elle, le sol clair de la ville se voit derrière la zone.
function Scenes.plain(stage, x1: number, x2: number, z1: number, z2: number, color: Color3)
	stage.ground:add({
		shape = "box",
		size = Vector3.new(x2 - x1, 0.3, z2 - z1),
		at = CFrame.new((x1 + x2) / 2, 0, (z1 + z2) / 2),
		color = color,
		name = "Plain",
	})
end

-- Cette méthode permet de tendre un triangle de toile entre trois points : deux cales dos à dos, car Roblox n'a pas de triangle. Pleine et visible :
-- la caméra s'arrête dessous au lieu de la traverser.
function Scenes.triangle(kit, a: Vector3, b: Vector3, c: Vector3, thick: number, color: Color3, name: string)
	local ab, ac, bc = b - a, c - a, c - b
	local abLong, acLong, bcLong = ab:Dot(ab), ac:Dot(ac), bc:Dot(bc)
	-- Le plus long côté devient la base, de b à c
	if abLong > acLong and abLong > bcLong then
		c, a = a, c
	elseif acLong > bcLong and acLong > abLong then
		a, b = b, a
	end
	ab, ac, bc = b - a, c - a, c - b
	local right = ac:Cross(ab).Unit
	local up = bc:Cross(right).Unit
	local back = bc.Unit
	local tall = math.abs(ab:Dot(up))
	for _, half in { { (a + b) / 2, right, back, ab }, { (a + c) / 2, -right, -back, ac } } do
		kit:add({
			shape = "wedge",
			size = Vector3.new(thick, tall, math.abs((half[4] :: Vector3):Dot(back))),
			at = CFrame.fromMatrix(half[1] :: Vector3, half[2] :: Vector3, up, half[3] :: Vector3),
			color = color,
			name = name,
			collide = true,
		})
	end
end

-- Cette méthode permet de donner le profil d'un toit à deux pentes : `back`, `front` : { distance du milieu, hauteur } de ses bords ; `ridge` : le faîte ;
-- `rows` : rangs par pente.
function Scenes.gable(back: { number }, ridge: { number }, front: { number }, rows: number): { { number } }
	local profile = {}
	for _, side in { { back, ridge }, { ridge, front } } do
		for row = 0, rows - 1 do
			local from, to, part = side[1], side[2], row / rows
			table.insert(profile, { from[1] + (to[1] - from[1]) * part, from[2] + (to[2] - from[2]) * part })
		end
	end
	table.insert(profile, front)
	return profile
end

-- Cette méthode permet de couvrir une boutique d'un toit que client/RoofView efface pour qui entre : tout ce qu'on ajoute au paquet rendu s'efface
-- avec lui. Rien n'y est solide, sauf les murs de façade de Scenes.shop. `at` : le repère de la boutique, +Z vers la rue.
-- `look` : { profile = { { distance, hauteur } } du dessous du toit, d'un bord à l'autre, across = "z" (faîte le long de la façade) ou "x" (faîte vers la rue), from, to : où il commence et finit sur l'autre axe, colors, bands? : rayures
-- le long du faîte (sinon une couleur par rang), wall : couleur des pignons, walls = { de, à } : leur largeur en travers,
-- ends = { de, à, haut du mur } : leurs places le long du faîte, un rien en avant des murs pour couvrir leur trait }.
function Scenes.roof(kit, id: string, at: CFrame, look)
	local roof = ModelKit.new(kit.model.Name .. "Roof")
	roof.model:SetAttribute(Roofs.SHOP, id)
	-- Repère du toit : X en travers des pentes, Z le long du faîte
	local isAcross = look.across == "z"
	local frame = at * (if isAcross then CFrame.Angles(0, -math.pi / 2, 0) else CFrame.new())
	-- Le long du faîte, tourné, le sens s'inverse
	local from, to = if isAcross then -look.to else look.from, if isAcross then -look.from else look.to
	local long, middle = to - from, (from + to) / 2
	local low, high = look.walls[1], look.walls[2]
	for index = 1, #look.profile - 1 do
		local a, b = look.profile[index], look.profile[index + 1]
		local run, rise = b[1] - a[1], b[2] - a[2]
		local slope = frame
			* CFrame.new((a[1] + b[1]) / 2, (a[2] + b[2]) / 2, middle)
			* CFrame.Angles(0, 0, math.atan2(rise, run))
			* CFrame.new(0, ROOF / 2, 0)
		local size = Vector3.new(math.sqrt(run * run + rise * rise), ROOF, long)
		local bands = look.bands or 1
		for band = 1, bands do
			roof:add({
				shape = "box",
				size = Vector3.new(size.X, ROOF, long / bands),
				at = slope * CFrame.new(0, 0, (band - (bands + 1) / 2) * long / bands),
				color = look.colors[(if look.bands then band else index) % #look.colors + 1],
				name = "Slope",
			})
		end
		roof:edge("box", size, slope, Build.THIN)
		-- Les pignons, du haut du mur jusqu'au toit : du plein, et une cale sous la pente
		local left, right = math.max(a[1], low), math.min(b[1], high)
		if right - left < 0.05 then
			continue
		end
		local leftY, rightY = a[2] + rise * (left - a[1]) / run, a[2] + rise * (right - a[1]) / run
		local base, foot, tip = look.ends[3], math.min(leftY, rightY), math.max(leftY, rightY)
		for _, place in { look.ends[1], look.ends[2] } do
			local along = if isAcross then -place else place
			if foot - base > 0.02 then
				roof:add({
					shape = "box",
					size = Vector3.new(right - left, foot - base, THICK),
					at = frame * CFrame.new((left + right) / 2, (base + foot) / 2, along),
					color = look.wall,
					name = "Gable",
				})
			end
			if tip - foot > 0.02 then
				roof:add({
					shape = "wedge",
					size = Vector3.new(THICK, tip - foot, right - left),
					at = frame
						* CFrame.new((left + right) / 2, (tip + foot) / 2, along)
						* CFrame.Angles(0, if rightY > leftY then math.pi / 2 else -math.pi / 2, 0),
					color = look.wall,
					name = "Gable",
				})
			end
		end
	end
	CollectionService:AddTag(roof.model, Roofs.TAG)
	roof.model.Parent = kit.model
	return roof
end

-- Cette méthode permet de bâtir une boutique de Layout.SHOPS où l'on entre à pied : quatre murs pleins, un toit et une façade qui s'effacent pour qui entre
-- (`look.roof`, voir Scenes.roof), 24 × 20 studs vides à meubler ; ses étagères viennent du client (ShelfView). Il lui faut aussi sa boîte dans Roofs.BOX.
-- `look` : { image, wall, floor, name, ink, door = { gauche, haut, droite } et text = { x, y, l, h } en pixels, roof }. Renvoie le paquet de ce qui s'efface et le repère, pour y ajouter les détails du lieu.
function Scenes.shop(stage, id: string, look)
	local shop = (Layout.SHOPS :: any)[id]
	local kit = Build.object(stage, "Shop_" .. id)
	local at = Build.place(shop.x, shop.z, shop.turn)
	local pixels, box = Art.size(look.image), Art.box(look.image)
	local stud = FRONT / pixels.X
	local foot = (box.y + box.height) * pixels.Y
	local half, front = WIDE / 2 + THICK, DEEP / 2
	-- Ce qui s'efface pour qui entre : le toit, puis la façade, son image et son enseigne
	local roof = Scenes.roof(kit, id, at, look.roof)
	-- Cette méthode permet de dresser un mur plein, donné par son milieu et sa taille dans le repère de la boutique.
	local function wall(
		into,
		x: number,
		y: number,
		z: number,
		sizeX: number,
		sizeY: number,
		sizeZ: number,
		line: boolean?
	)
		into:add({
			shape = "box",
			size = Vector3.new(sizeX, sizeY, sizeZ),
			at = at * CFrame.new(x, y, z),
			color = look.wall,
			outline = if line then Build.THIN else nil,
			name = "Wall",
			collide = true,
		})
	end
	wall(kit, 0, WALL_TALL / 2, -front - THICK / 2, half * 2, WALL_TALL, THICK, true)
	for _, side in { -1, 1 } do
		wall(kit, side * (half - THICK / 2), WALL_TALL / 2, 0, THICK, WALL_TALL, DEEP, true)
	end
	-- La façade, percée de sa porte ; l'image se colle devant. Effacés, ces murs arrêtent toujours le joueur
	local left, right = (look.door[1] - pixels.X / 2) * stud, (look.door[3] - pixels.X / 2) * stud
	local tall = (foot - look.door[2]) * stud
	local edge = half - 0.7
	wall(roof, (-edge + left) / 2, FRONT_TALL / 2, front, left + edge, FRONT_TALL, THICK)
	wall(roof, (right + edge) / 2, FRONT_TALL / 2, front, edge - right, FRONT_TALL, THICK)
	wall(roof, (left + right) / 2, (tall + FRONT_TALL) / 2, front, right - left, FRONT_TALL - tall, THICK)
	Build.card(roof, { image = look.image, at = at * CFrame.new(0, 0, front + 0.45), width = FRONT, fixed = true })
	-- Le nom, dans l'enseigne vierge
	local text = look.text
	local sign = roof:add({
		shape = "box",
		size = Vector3.new(text[3] * stud * 0.9, text[4] * stud * 0.8, 0.05),
		at = at * CFrame.new(
			(text[1] + text[3] / 2 - pixels.X / 2) * stud,
			(foot - text[2] - text[4] / 2) * stud,
			front + 0.55
		),
		color = ModelKit.PAPER,
		transparency = 1,
		name = "Sign",
	})
	local gui = Build.write(sign, Enum.NormalId.Back, look.name, look.ink).Parent :: SurfaceGui
	gui.MaxDistance = READ
	kit:add({
		shape = "box",
		size = Vector3.new(WIDE, 0.1, DEEP),
		at = at * CFrame.new(0, 0.05, 0),
		color = look.floor,
		name = "Floor",
	})
	return roof, at
end

return table.freeze(Scenes)
