-- Outils des trois zones hautes (Docks, Fair, Hill), en plus de ceux de Build : repère qui se tourne vers le joueur, collines d'horizon, boutique
-- où l'on entre, toile tendue en triangles. Mode d'emploi : docs/design/carte.md.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local ServerScriptService = game:GetService("ServerScriptService")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Art = require(Shared:WaitForChild("Art"))
local Layout = require(Shared:WaitForChild("Layout"))
local ModelKit = require(Shared:WaitForChild("ModelKit"))
local Build = require(ServerScriptService:WaitForChild("Server"):WaitForChild("World"):WaitForChild("Build"))

local Scenes = {}

-- Boutique : largeur de sa devanture, intérieur, hauteurs du mur de façade et des trois autres
local FRONT, WIDE, DEEP, FRONT_TALL, WALL_TALL = 27.6, 24, 20, 13.4, 11
local THICK = 0.6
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

-- Cette méthode permet de bâtir une boutique de Layout.SHOPS où l'on entre à pied : quatre murs pleins, sans toit pour la caméra, 24 × 20 studs vides
-- à meubler ; ses présentoirs viennent de World/init. `look` : { image, wall, floor, name, ink, back? : de combien elle recule, door = { gauche, haut, droite } et text = { x, y, l, h } en pixels }.
function Scenes.shop(stage, id: string, look)
	local shop = (Layout.SHOPS :: any)[id]
	local kit = Build.object(stage, "Shop_" .. id)
	local at = Build.place(shop.x, shop.z, shop.turn) * CFrame.new(0, 0, -(look.back or 0))
	local pixels, box = Art.size(look.image), Art.box(look.image)
	local stud = FRONT / pixels.X
	local foot = (box.y + box.height) * pixels.Y
	local half, front = WIDE / 2 + THICK, DEEP / 2
	-- Cette méthode permet de dresser un mur plein, donné par son milieu et sa taille dans le repère de la boutique.
	local function wall(x: number, y: number, z: number, sizeX: number, sizeY: number, sizeZ: number, line: boolean?)
		kit:add({
			shape = "box",
			size = Vector3.new(sizeX, sizeY, sizeZ),
			at = at * CFrame.new(x, y, z),
			color = look.wall,
			outline = if line then Build.THIN else nil,
			name = "Wall",
			collide = true,
		})
	end
	wall(0, WALL_TALL / 2, -front - THICK / 2, half * 2, WALL_TALL, THICK, true)
	for _, side in { -1, 1 } do
		wall(side * (half - THICK / 2), WALL_TALL / 2, 0, THICK, WALL_TALL, DEEP, true)
	end
	-- La façade, percée de sa porte ; l'image se colle devant
	local left, right = (look.door[1] - pixels.X / 2) * stud, (look.door[3] - pixels.X / 2) * stud
	local tall = (foot - look.door[2]) * stud
	local edge = half - 0.7
	wall((-edge + left) / 2, FRONT_TALL / 2, front, left + edge, FRONT_TALL, THICK)
	wall((right + edge) / 2, FRONT_TALL / 2, front, edge - right, FRONT_TALL, THICK)
	wall((left + right) / 2, (tall + FRONT_TALL) / 2, front, right - left, FRONT_TALL - tall, THICK)
	Build.card(kit, { image = look.image, at = at * CFrame.new(0, 0, front + 0.45), width = FRONT, fixed = true })
	-- Le nom, dans l'enseigne vierge
	local text = look.text
	local sign = kit:add({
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
end

return table.freeze(Scenes)
