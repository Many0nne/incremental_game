-- Où se rangent les jauges : dans la partie libre du bandeau de Roblox, sur une seule ligne, pour laisser le jeu visible dessous.
-- Calcul pur, testé hors Roblox. Tailles en « unités » de l'interface, multipliées par une échelle ; résultats en pixels.
local HudLayout = {
	-- Hauteur d'une jauge, et trait au feutre qui en dépasse de chaque côté
	HEIGHT = 54,
	EDGE = 4,
	-- Barre d'inventaire de Roblox, en bas au milieu : hauteur relevée, bord de l'écran compris, en pixels (la même sur tous les appareils)
	INVENTORY = 70,
}

-- Dans l'ordre de l'écran : la page à gauche, l'encre et les pièces au milieu, le prochain achat à droite
local ORDER = { "page", "ink", "coins", "next" }
local LEAST = { page = 172, ink = 206, coins = 134, next = 186 }
local BEST = { page = 222, ink = 340, coins = 190, next = 236 }
local GAP = 16
-- Le bandeau laisse assez de hauteur pour une ligne un peu plus grosse que le reste de l'interface
local BOOST = 1.15
-- Sous cette échelle, on ne lit plus rien : la ligne descend sous le bandeau (téléphone tenu debout)
local SMALLEST = 0.45

-- Cette méthode permet de mesurer une ligne de jauges, écarts et traits compris, en unités.
local function total(widths): number
	local sum = GAP * (#ORDER - 1) + HudLayout.EDGE * 2
	for _, name in ORDER do
		sum += widths[name]
	end
	return sum
end

-- Cette méthode permet de ranger les jauges lorsque l'écran change. `free` : place libre du bandeau en pixels { x, width, height } ;
-- `screen` : largeur de l'écran ; `scale` : échelle du reste de l'interface. Renvoie l'échelle, `isBelow` (la ligne passe sous le
-- bandeau), et pour chaque jauge { x, width } en pixels depuis le bord gauche de la place libre (de l'écran si `isBelow`).
function HudLayout.band(free, screen: number, scale: number)
	local least, best = total(LEAST), total(BEST)
	local left, room = free.x, free.width
	local size = math.min(scale * BOOST, (free.height - 2) / (HudLayout.HEIGHT + HudLayout.EDGE * 2), room / least)
	local isBelow = size < SMALLEST
	if isBelow then
		left, room = 0, screen
		size = math.min(scale * BOOST, room / least)
	end
	-- Entre le plus serré et le plus à l'aise, toutes les jauges s'élargissent ensemble
	local ease = math.clamp((room / size - least) / (best - least), 0, 1)
	local widths = {}
	for _, name in ORDER do
		widths[name] = (LEAST[name] + (BEST[name] - LEAST[name]) * ease) * size
	end
	local gap, edge = GAP * size, HudLayout.EDGE * size
	local middle = widths.ink + gap + widths.coins
	local from, to = edge + widths.page + gap, room - edge - widths.next - gap - middle
	-- Au milieu de l'écran si la place le permet, sinon au plus près
	local ink = math.max(math.min(screen / 2 - left - middle / 2, to), from)
	return {
		scale = size,
		isBelow = isBelow,
		page = { x = edge, width = widths.page },
		ink = { x = ink, width = widths.ink },
		coins = { x = ink + widths.ink + gap, width = widths.coins },
		next = { x = room - edge - widths.next, width = widths.next },
	}
end

-- Cette méthode permet de poser la consigne juste au-dessus de la barre d'inventaire : distance au bas de l'écran, en unités.
function HudLayout.aboveInventory(scale: number): number
	return HudLayout.INVENTORY / scale + 12
end

return table.freeze(HudLayout)
