-- Les étagères des boutiques : où se pose chaque article, et où la caméra se place pour le regarder. Tout est donné dans le repère du bâtiment
-- (Layout.SHOPS) : son milieu au sol, +Z vers la rue, +X à droite quand on regarde la rue. Calcul pur, testé hors Roblox.
-- Pinceaux et vitesse à gauche en entrant, bocaux au fond, chaussures à droite ; seul l'article vedette d'une zone haute quitte son côté (STARS).
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Layout = require(Shared:WaitForChild("Layout"))
local PotModel = require(Shared:WaitForChild("Models"):WaitForChild("PotModel"))

export type Place = {
	x: number,
	-- Hauteur de ce qui le porte
	y: number,
	z: number,
	-- Ce qu'il regarde, en degrés dans le repère du bâtiment
	turn: number,
	-- Sa taille, pour le cadrage
	wide: number,
	tall: number,
}

local Shelves = {
	-- Intérieur d'une boutique où l'on entre : demi-largeur, demi-profondeur, hauteur sous plafond
	ROOM = { halfX = 12, halfZ = 10, tall = 11 },
	THICK = 0.4,
	-- L'étal du kiosque, dehors
	STALL = { x = 5.7, z = 7.2, wide = 15.4, deep = 2.6, top = 2.7 },
	-- On regarde encore l'étagère jusqu'à tant de studs du bord de `counter` : le serveur, lui, accepte jusqu'au bord
	LEAVE = 1.5,
	-- Les bocaux exposés sont plus gros que ceux qu'on porte : on les reconnaît de la rue
	POT_SCALE = 1.25,
	-- Planches de chaque salle, celle du fond d'abord : milieu, dessus, largeur (X), profondeur (Z). À l'Art Shop, le fond passe au-dessus du
	-- comptoir (3,4), et les côtés sont plus bas, sous l'auvent. Au Prize Booth et au Fossil Shop, on ne voit de la rue que ce qui est
	-- dans l'axe de la porte : celle du fond, basse, va d'un mur à l'autre, avec l'article vedette au milieu
	BOARDS = {
		art = {
			{ x = 0, z = -8.5, top = 4.1, wide = 21, deep = 3 },
			{ x = -10.3, z = -2, top = 3, wide = 3.4, deep = 9.6 },
			{ x = 10.3, z = -2.2, top = 3, wide = 3.4, deep = 6 },
		},
		prize = {
			{ x = 0, z = -8.5, top = 2.2, wide = 23.6, deep = 3 },
			{ x = -10.3, z = -2.2, top = 2.2, wide = 3.4, deep = 6 },
			{ x = 10.3, z = -2.2, top = 2.2, wide = 3.4, deep = 6 },
		},
		fossil = {
			{ x = 0, z = -8.5, top = 2.2, wide = 23.6, deep = 3 },
			{ x = 10.3, z = -2.2, top = 2.2, wide = 3.4, deep = 6 },
		},
		wreck = {
			{ x = 0, z = -8.5, top = 2.2, wide = 23.6, deep = 3 },
			{ x = -10.3, z = -2.2, top = 2.2, wide = 3.4, deep = 6 },
		},
		-- Dans le château du ciel, en plein air : un seul comptoir, devant l'étal
		cloud = { { x = 0, z = 1.6, top = 2.2, wide = 21.4, deep = 2.6 } },
	},
	-- Famille de l'article vedette, au milieu du fond, face à la porte
	STARS = { prize = "brush", fossil = "shoes", wreck = "brush", cloud = "brush" },
	-- Panneau contre le mur du fond, derrière la vedette, quand sa couleur se perdrait dans celle du mur : largeur, bas et haut
	PANELS = { prize = { wide = 7, low = 2.2, high = 9.9, color = Color3.fromRGB(70, 38, 120) } },
}

-- Milieu de chaque bocal sur la planche du fond, par palier : quatre à l'Art Shop, un ou deux ailleurs
local POT_X =
	{ [2] = -9, [3] = -5.4, [4] = 0, [5] = 6.8, [6] = 7.1, [7] = -7.1, [8] = -7.1, [9] = 6.6, [10] = -6.9, [11] = 6.9 }
-- Largeur et hauteur d'une paire de chaussures ; la vedette est plus grosse, pour se voir de la rue
local SHOE, SHOE_STAR = { wide = 3.5, tall = 2.9 }, { wide = 5.6, tall = 4.7 }
-- Un pinceau debout, manche dans son pied : le troisième est un rouleau, bien plus large ; le quatrième un aérographe, godet sur le côté
local BRUSHES = {
	[2] = { wide = 2.6, tall = 6.6 },
	[3] = { wide = 5.8, tall = 6.6 },
	[4] = { wide = 3.4, tall = 6.6 },
	[5] = { wide = 6, tall = 6.6 },
}
-- Part de la hauteur, puis de la largeur de l'écran que prend l'article regardé : ses voisins dépassent, la fiche tient à droite
-- Le planeur debout, nez en l'air, et la queue couchée, de profil
local GLIDER, TAIL = { wide = 5.3, tall = 4 }, { wide = 5, tall = 3.1 }
local SHARE = { tall = 0.44, wide = 0.38 }
-- Distances de la caméra : jamais dans l'article, jamais dans le mur d'en face
local NEAR, FAR = 5, 10.5
-- Le distributeur, grand et dehors, se regarde de plus loin
local BALL = { tall = 0.62, far = 24 }

-- Cette méthode permet de situer un bâtiment dans le monde : son milieu au sol, façade vers +Z.
function Shelves.frame(shop: string): CFrame
	local place = Layout.SHOPS[shop]
	return CFrame.new(place.x, Layout.floorAt(place.x, place.z), place.z) * CFrame.Angles(0, math.rad(place.turn), 0)
end

-- Cette méthode permet de connaître la place d'un article dans sa boutique ; `kind`, `tier` : voir Upgrades.shelf.
function Shelves.place(shop: string, kind: string, tier: number): Place
	local boards = (Shelves.BOARDS :: any)[shop]
	if kind == "ball" then
		-- Le distributeur a déjà sa place dans le monde (Layout.DISPENSER), sa façade aussi : on les ramène dans le repère du kiosque
		local spot = Shelves.frame(shop):Inverse() * CFrame.new(Layout.DISPENSER.x, 0, Layout.DISPENSER.z)
		return {
			x = spot.X,
			y = 0,
			z = spot.Z,
			turn = Layout.DISPENSER.turn - Layout.SHOPS[shop].turn,
			wide = 11,
			tall = 13.2,
		}
	elseif kind == "scribble" then
		-- Quatre places : les trois gribouillis offerts avec leur case, puis la case vide, quel que soit son rang
		local rank = math.min(tier, 5) - 2
		return { x = rank * 3.8, y = Shelves.STALL.top, z = Shelves.STALL.z, turn = 0, wide = 3.4, tall = 3.4 }
	elseif kind == "pot" then
		local _, wide, tall = PotModel.back(tier)
		local scale = Shelves.POT_SCALE
		return {
			x = POT_X[tier],
			y = boards[1].top,
			-- Leur dos contre le mur du fond ; à la Cloud Shop, contre l'étal
			z = boards[1].z - 1.4,
			turn = 0,
			wide = (wide + 0.2) * scale,
			tall = (tall + 0.8) * scale,
		}
	elseif kind == "brush" then
		local size = BRUSHES[tier]
		if Shelves.STARS[shop] == kind then
			return { x = 0, y = boards[1].top, z = boards[1].z - 0.2, turn = 0, wide = size.wide, tall = size.tall }
		end
		return { x = -9.3, y = boards[2].top, z = -4, turn = 50, wide = size.wide, tall = size.tall }
	elseif kind == "notch" then
		-- Seul sur sa planche dans les zones hautes, près du pinceau à l'Art Shop
		return {
			x = -9.9,
			y = boards[2].top,
			z = if shop == "art" then 0.9 else -2.2,
			turn = 50,
			wide = 3.2,
			tall = 3.9,
		}
	end
	if kind == "glider" then
		return { x = 6.6, y = boards[1].top, z = -8.7, turn = 0, wide = GLIDER.wide, tall = GLIDER.tall }
	elseif kind == "tail" then
		return { x = 9.8, y = boards[2].top, z = -2.2, turn = -50, wide = TAIL.wide, tall = TAIL.tall }
	elseif Shelves.STARS[shop] == kind then
		return { x = 0, y = boards[1].top, z = -8.9, turn = 0, wide = SHOE_STAR.wide, tall = SHOE_STAR.tall }
	end
	return { x = 10, y = boards[2].top, z = -2.2, turn = -50, wide = SHOE.wide, tall = SHOE.tall }
end

-- Cette méthode permet de situer le pied d'un article dans le monde, tourné vers qui le regarde (+Z).
function Shelves.stand(shop: string, kind: string, tier: number): CFrame
	local place = Shelves.place(shop, kind, tier)
	return Shelves.frame(shop) * CFrame.new(place.x, place.y, place.z) * CFrame.Angles(0, math.rad(place.turn), 0)
end

-- Cette méthode permet de placer la caméra devant un article ; `fov` : champ de vision vertical en degrés, `aspect` : largeur de l'écran sur sa
-- hauteur. L'article est un peu au-dessus du milieu : les boutons sont en bas.
function Shelves.view(shop: string, kind: string, tier: number, fov: number, aspect: number): CFrame
	local place, stand = Shelves.place(shop, kind, tier), Shelves.stand(shop, kind, tier)
	local isBall = kind == "ball"
	local slope = 2 * math.tan(math.rad(fov) / 2)
	local distance = math.clamp(
		math.max(
			place.tall / (slope * (if isBall then BALL.tall else SHARE.tall)),
			place.wide / (slope * aspect * SHARE.wide)
		),
		NEAR,
		if isBall then BALL.far else FAR
	)
	local middle = stand * CFrame.new(0, place.tall / 2, 0)
	local eye = (middle * CFrame.new(0, distance * 0.12, distance)).Position
	return CFrame.lookAt(eye, middle.Position - Vector3.new(0, distance * slope * 0.06, 0))
end

-- Cette méthode permet de ranger les articles dans l'ordre où la caméra glisse : de gauche à droite le long des murs, le distributeur d'abord.
function Shelves.sort(shop: string, shelf: { any }): { any }
	local list = table.clone(shelf)
	-- Cette méthode permet de situer un article le long des murs : le tour de la salle, vu de son milieu.
	local function rank(article): number
		if article.kind == "ball" then
			return -math.huge
		end
		local place = Shelves.place(shop, article.kind, article.tier)
		return if shop == "kiosk" then place.x else math.atan2(place.x, -place.z)
	end
	table.sort(list, function(a, b)
		return rank(a) < rank(b)
	end)
	return list
end

-- Cette méthode permet de choisir l'article qu'on voit d'abord : le premier à vendre, ceux que seul le Fossil Shop vend, puis bocal avant pinceau ; sinon le premier de l'étagère. `budget`,
-- pendant la leçon du kiosque : ses pièces, et l'on montre ce qu'il peut payer, la case avant la boulette.
function Shelves.first(list: { any }, budget: number?): number
	if budget then
		for _, kind in { "scribble", "ball" } do
			for index, article in list do
				if article.kind == kind and article.state == "next" and article.price <= budget then
					return index
				end
			end
		end
	end
	for _, kind in { "glider", "tail", "pot", "brush", "notch", "shoes", "ball" } do
		for index, article in list do
			if article.kind == kind and article.state == "next" then
				return index
			end
		end
	end
	return 1
end

-- Cette méthode permet de savoir si un joueur est encore devant l'étagère qu'il regarde ; `margin` : de combien il peut dépasser.
function Shelves.isNear(shop: string, x: number, z: number, margin: number?): boolean
	local counter = Layout.SHOPS[shop].counter
	return Layout.inside({ x = counter.x, z = counter.z, radius = counter.radius - (margin or 0) }, x, z)
end

return table.freeze(Shelves)
