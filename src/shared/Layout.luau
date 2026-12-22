-- Plan de la carte, partagé par la simulation, le décor et le client : le champ est centré sur l'origine, l'atelier au sud.
local Layout = {
	GROUND_Y = 0,
	-- Dessus de la feuille du champ
	FIELD_Y = 0.4,
	SPAWN = { x = 0, z = 34 },

	WORKSHOP = { x = 0, z = 88, radius = 30 },
	POUR = { x = 0, z = 87, radius = 8 },
	VAT = { x = 0, z = 106 },
	BOOKMARK = { x = 21, z = 74, radius = 4 },
	STANDS = {
		pot = { x = -21, z = 77 },
		brush = { x = -21, z = 95 },
		notch = { x = -12.5, z = 107 },
		scribble = { x = 21, z = 95 },
	},
}

-- Cette méthode permet de savoir si un point est dans un disque du plan lorsque le joueur se déplace.
function Layout.inside(zone: { x: number, z: number, radius: number }, x: number, z: number): boolean
	local dx, dz = x - zone.x, z - zone.z
	return dx * dx + dz * dz <= zone.radius * zone.radius
end

-- Cette méthode permet de placer le n-ième gribouillis autour de son joueur lorsqu'il le suit,
-- au même endroit pour la simulation et pour l'affichage.
function Layout.followOffset(index: number): (number, number)
	local angle = math.rad(90 + (index - 1) * 120)
	return math.cos(angle) * 5.5, math.sin(angle) * 5.5
end

return table.freeze(Layout)
