-- Les étagères des boutiques : où se pose chaque article, et où la caméra se place pour le regarder. Tout est donné dans le repère du bâtiment
-- (Layout.SHOPS) : son milieu au sol, +Z vers la rue, +X à droite quand on regarde la rue. Calcul pur, testé hors Roblox.
-- Une famille est toujours au même endroit : pinceaux et vitesse à gauche en entrant, bocaux au fond, chaussures à droite.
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
	-- Dessus des planches : au-dessus du comptoir de l'Art Shop (3,4), à hauteur d'yeux
	TOP = 4.1,
	THICK = 0.4,
	-- L'étal du kiosque, dehors
	STALL = { x = 5.7, z = 7.2, wide = 15.4, deep = 2.6, top = 2.7 },
	-- On regarde encore l'étagère jusqu'à tant de studs du bord de `counter` : le serveur, lui, accepte jusqu'au bord
	LEAVE = 1.5,
	-- Planches des salles : milieu, largeur (X), profondeur (Z)
	BOARDS = {
		{ x = 0, z = -8.8, wide = 16.4, deep = 2.4 },
		{ x = -10.3, z = -2.4, wide = 3.4, deep = 10 },
		{ x = 10.3, z = -2.2, wide = 3.4, deep = 6 },
	},
}

-- Milieu de chaque bocal sur la planche du fond, par palier : deux ou trois par boutique
local POT_X = { [2] = -5.6, [3] = -1.5, [4] = 4, [5] = -3.7, [6] = 3.7, [7] = -3.8, [8] = 3.8 }
-- Un pinceau debout, manche dans son pied : le dernier est un rouleau, bien plus large
local BRUSHES = { [2] = { wide = 2.6, tall = 6.2 }, [3] = { wide = 5.8, tall = 6.3 } }
-- Part de la hauteur, puis de la largeur de l'écran que prend l'article regardé : ses voisins dépassent, la fiche tient à droite
local SHARE = { tall = 0.44, wide = 0.38 }
-- Distances de la caméra : jamais dans l'article, jamais dans le mur d'en face
local NEAR, FAR = 5, 8.5
-- Le distributeur, grand et dehors, se regarde de plus loin
local BALL = { tall = 0.62, far = 24 }

-- Cette méthode permet de situer un bâtiment dans le monde : son milieu au sol, façade vers +Z.
function Shelves.frame(shop: string): CFrame
	local place = Layout.SHOPS[shop]
	return CFrame.new(place.x, Layout.floorAt(place.x, place.z), place.z) * CFrame.Angles(0, math.rad(place.turn), 0)
end

-- Cette méthode permet de connaître la place d'un article dans sa boutique ; `kind`, `tier` : voir Upgrades.shelf.
function Shelves.place(shop: string, kind: string, tier: number): Place
	if kind == "ball" then
		-- Le distributeur a déjà sa place dans le monde (Layout.DISPENSER), façade au nord : on la ramène dans le repère du kiosque
		local spot = Shelves.frame(shop):Inverse() * CFrame.new(Layout.DISPENSER.x, 0, Layout.DISPENSER.z)
		return { x = spot.X, y = 0, z = spot.Z, turn = 180 - Layout.SHOPS[shop].turn, wide = 11, tall = 13.2 }
	elseif kind == "scribble" then
		-- Quatre places : les trois gribouillis offerts avec leur case, puis la case vide, quel que soit son rang
		local rank = math.min(tier, 5) - 2
		return { x = rank * 3.8, y = Shelves.STALL.top, z = Shelves.STALL.z, turn = 0, wide = 3.4, tall = 3.4 }
	elseif kind == "pot" then
		local _, wide, tall = PotModel.back(tier)
		return { x = POT_X[tier], y = Shelves.TOP, z = -9.85, turn = 0, wide = wide + 0.2, tall = tall + 0.8 }
	elseif kind == "brush" then
		local size = BRUSHES[tier]
		return { x = -9.3, y = Shelves.TOP, z = -4.3, turn = 50, wide = size.wide, tall = size.tall }
	elseif kind == "notch" then
		return { x = -9.9, y = Shelves.TOP, z = 0.7, turn = 50, wide = 3.2, tall = 3.9 }
	end
	return { x = 10, y = Shelves.TOP, z = -2.2, turn = -50, wide = 3.5, tall = 2.9 }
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

-- Cette méthode permet de choisir l'article qu'on voit d'abord : le premier à vendre, bocal avant pinceau ; sinon le premier de l'étagère.
function Shelves.first(list: { any }): number
	for _, kind in { "pot", "brush", "notch", "shoes", "ball" } do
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
