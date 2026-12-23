-- Plan du terrain vague, partagé par la simulation, le décor et le client : la page de carnet est centrée sur l'origine,
-- l'atelier au sud, la rivière et son pont au nord, derrière la spirale.
local Layout = {
	GROUND_Y = 0,
	-- Demi-dimensions de la page, et hauteur de son dessus
	PAGE = { halfX = 70, halfZ = 54 },
	PAGE_Y = 0.4,
	-- Côté d'un motif du papier, en studs : 16 lignes de cahier par motif
	PAGE_TILE = 48,
	-- Place du grand dessin sur la page
	BIG = { x = 0, z = -20 },
	SPAWN = { x = 0, z = 46 },
	-- Premier dessin d'un nouveau joueur, droit devant lui : hors de portée de pinceau tant qu'il n'a pas marché, et assez loin
	-- pour dépasser au-dessus de sa tête à l'écran
	WELCOME = { x = 0, z = 26 },

	WORKSHOP = { x = 0, z = 96, radius = 30 },
	POUR = { x = 0, z = 95, radius = 8 },
	VAT = { x = 0, z = 114 },
	BOOKMARK = { x = 21, z = 82, radius = 4 },
	STANDS = {
		pot = { x = -21, z = 85 },
		brush = { x = -21, z = 103 },
		notch = { x = -12.5, z = 115 },
		scribble = { x = 21, z = 103 },
	},

	-- Distributeur de boulettes, à droite de la cuve ; `z` : sa façade, tournée vers la page
	DISPENSER = { x = 12.5, z = 113 },

	-- Personnages à compléter : `radius` est la distance à laquelle on leur rend une quête ; `places` : là où une allure
	-- (QuestList, `pose`) les emmène, sur sa rampe pour Sket
	CHARACTERS = {
		sket = { x = 30, z = -71, radius = 12, places = { skating = { x = 48, z = -70, radius = 14 } } },
	},
	-- Le mur des grands dessins, entre la page et la rivière, à gauche du chemin du pont
	WALL = { x = -18.5, z = -66, slots = 3 },

	-- Rivière d'est en ouest ; seul le pont la franchit
	RIVER = { z = -96, halfWidth = 7 },
	EDGE = { minX = -150, maxX = 150, minZ = -172, maxZ = 146 },

	-- Décor à colorier : `radius` est la distance à laquelle le pinceau le touche, `turn` son orientation en degrés
	SCENERY = {
		{ id = "ramp1", kind = "ramp", x = 48, z = -74, radius = 10, turn = 0, scale = 1 },
		{ id = "ramp2", kind = "ramp", x = 98, z = -18, radius = 11, turn = -60, scale = 1.1 },
		{ id = "ramp3", kind = "ramp", x = -100, z = 10, radius = 13, turn = 65, scale = 1.35 },
		{ id = "bus", kind = "bus", x = -54, z = -74, radius = 12, turn = 14, scale = 1 },
		{ id = "bridge", kind = "bridge", x = 8, z = -96, radius = 12, turn = 0, scale = 1 },
	},
}

-- Cette méthode permet de savoir si un point est dans un disque du plan lorsque le joueur se déplace.
function Layout.inside(zone: { x: number, z: number, radius: number }, x: number, z: number): boolean
	local dx, dz = x - zone.x, z - zone.z
	return dx * dx + dz * dz <= zone.radius * zone.radius
end

-- Cette méthode permet de savoir si un point est sur la page, à une marge près, lorsque le joueur ou sa pointe bouge.
function Layout.onPage(x: number, z: number, margin: number?): boolean
	local extra = margin or 0
	return math.abs(x) <= Layout.PAGE.halfX + extra and math.abs(z) <= Layout.PAGE.halfZ + extra
end

-- Cette méthode permet de connaître la hauteur du sol sous un point lorsqu'on y pose une ombre ou un gribouillis.
function Layout.groundAt(x: number, z: number): number
	return if Layout.onPage(x, z, 0) then Layout.PAGE_Y else Layout.GROUND_Y + 0.1
end

-- Cette méthode permet de trouver l'élément de décor que touche un pinceau dont la pointe est en (x, z) ; renvoie son numéro.
function Layout.sceneryAt(x: number, z: number, reach: number): number?
	local best, bestDistance = nil, reach
	for index, spot in Layout.SCENERY do
		local distance = math.sqrt((x - spot.x) ^ 2 + (z - spot.z) ^ 2) - spot.radius
		if distance <= bestDistance then
			best, bestDistance = index, distance
		end
	end
	return best
end

-- Cette méthode permet de placer le n-ième gribouillis autour de son joueur lorsqu'il le suit, au même endroit pour la
-- simulation et pour l'affichage : quatre tout près, puis des cercles de plus en plus larges de 8 et de 16.
function Layout.followOffset(index: number): (number, number)
	local count, radius, start = 4, 6.5, 45
	while index > count do
		index -= count
		count, radius, start = count * 2, radius + 4, start / 2
	end
	local angle = math.rad(start + (index - 1) * 360 / count)
	return math.cos(angle) * radius, math.sin(angle) * radius
end

-- Cette méthode permet de placer le n-ième gribouillis au bord d'un dessin lorsqu'il le peint : la troupe l'entoure
-- au lieu de s'empiler.
function Layout.workOffset(index: number, radius: number): (number, number)
	local angle = math.rad(20 + (index - 1) * 105)
	return math.cos(angle) * radius * 0.75, math.sin(angle) * radius * 0.75
end

return table.freeze(Layout)
