-- Où se rangent l'encre et les pièces : dans la partie libre du bandeau de Roblox, sur une seule ligne, pour laisser le jeu visible dessous.
-- Calcul pur, testé hors Roblox. Tailles en « unités » de l'interface, multipliées par une échelle ; résultats en pixels.
local HudLayout = {
	-- L'image de la traînée de pinceau (assets/art, interface/jauge_*) : largeur et hauteur, puis marge vide au-dessus et hauteur de la traînée elle-même
	INK_WIDE = 440,
	INK_TALL = 90,
	INK_TOP = 13,
	INK_BODY = 64,
	-- Plus petit bouton qu'un pouce d'enfant touche à coup sûr, en pixels : 44, et de quoi survivre aux arrondis
	THUMB = 46,
	-- Effets du joueur (client/BuffView), en unités : écart avec le bord droit, et avec le bandeau de Roblox
	BUFF_EDGE = 14,
	BUFF_TOP = 12,
	-- Barre d'objets (client/PocketView), en unités : côté d'une case, écart entre deux, et marge sous elles
	SLOT = 64,
	SLOT_GAP = 10,
	BAR_MARGIN = 12,
}

-- Côté d'un carré d'effet, écart entre deux, et part de la largeur de l'écran qu'une rangée prend au plus
local BUFF, BUFF_GAP, BUFF_SHARE = 62, 12, 0.5

-- La jauge garde ses proportions : seule sa largeur change. Les pièces : une image et jusqu'à sept chiffres
local LEAST = { ink = 290, coins = 124 }
local BEST = { ink = HudLayout.INK_WIDE, coins = 170 }
local GAP = 14
-- Le bandeau laisse assez de hauteur pour une ligne un peu plus grosse que le reste de l'interface
local BOOST = 1.15
-- Sous cette échelle, on ne lit plus rien : la ligne descend sous le bandeau (téléphone tenu debout)
local SMALLEST = 0.45

-- Cette méthode permet de ranger l'encre et les pièces lorsque l'écran change. `free` : place libre du bandeau en pixels { x, width, height } ;
-- `screen` : largeur de l'écran ; `scale` : échelle du reste de l'interface. Renvoie l'échelle, `isBelow` (la ligne passe sous le
-- bandeau), `top` (haut de l'image de la jauge, en pixels : sa marge vide peut dépasser en haut), et pour chacune { x, width } en pixels depuis
-- le bord gauche de la place libre (de l'écran si `isBelow`).
function HudLayout.band(free, screen: number, scale: number)
	local least, best = LEAST.ink + GAP + LEAST.coins, BEST.ink + GAP + BEST.coins
	local left, room = free.x, free.width
	local size = math.min(scale * BOOST, room / least)
	local isBelow = size < SMALLEST
	if isBelow then
		left, room = 0, screen
		size = math.min(scale * BOOST, room / least)
	else
		-- Sur un grand écran, la traînée ne grossit plus : elle dépasse du bandeau de 14 px au plus, l'horizon reste libre
		size = math.min(size, (free.height + 14) / HudLayout.INK_BODY)
	end
	-- Entre le plus serré et le plus à l'aise, les deux s'élargissent ensemble
	local ease = math.clamp((room / size - least) / (best - least), 0, 1)
	local ink = (LEAST.ink + (BEST.ink - LEAST.ink) * ease) * size
	local coins = (LEAST.coins + (BEST.coins - LEAST.coins) * ease) * size
	local gap = GAP * size
	local line = ink + gap + coins
	-- Au milieu de l'écran si la place le permet, sinon au plus près
	local x = math.clamp(screen / 2 - left - line / 2, 0, math.max(room - line, 0))
	-- La traînée se centre dans le bandeau ; trop haute pour lui, elle part de son bord haut et déborde en bas
	local tall = ink * HudLayout.INK_TALL / HudLayout.INK_WIDE
	local margin = tall * HudLayout.INK_TOP / HudLayout.INK_TALL
	local top = if isBelow then 4 - margin else math.max((free.height - tall) / 2, 2 - margin)
	return {
		scale = size,
		isBelow = isBelow,
		top = top,
		tall = tall,
		ink = { x = x, width = ink },
		coins = { x = x + ink + gap, width = coins },
	}
end

-- Cette méthode permet de donner à un bouton prévu à `units` au moins la taille d'un pouce, une fois à l'échelle de l'écran.
function HudLayout.thumb(units: number, scale: number): number
	return math.max(units, HudLayout.THUMB / scale)
end

-- Cette méthode permet de ranger la barre de `count` objets au milieu du bas de l'écran ; `scale` : échelle de l'interface. Renvoie `side` (côté
-- d'une case), `wide` (largeur de la barre) et `top` (distance de son haut au bas de l'écran), en unités.
function HudLayout.bar(count: number, scale: number)
	local side = HudLayout.thumb(HudLayout.SLOT, scale)
	return {
		side = side,
		wide = math.max(count * (side + HudLayout.SLOT_GAP) - HudLayout.SLOT_GAP, 0),
		top = HudLayout.BAR_MARGIN + side,
	}
end

-- Cette méthode permet de ranger `count` carrés d'effets en haut à droite, sous le bandeau : du bord vers le milieu, puis sur une autre rangée. `width` :
-- largeur de l'interface en unités, `scale` : son échelle. Renvoie `side`, `tall` (hauteur des rangées) et `places` : { x, y } du coin haut droit de
-- chacun, depuis celui de la rangée, `x` vers la gauche.
function HudLayout.buffs(count: number, width: number, scale: number)
	local side = HudLayout.thumb(BUFF, scale)
	local columns = math.max(math.floor((width * BUFF_SHARE + BUFF_GAP) / (side + BUFF_GAP)), 1)
	local places = {}
	for index = 0, count - 1 do
		places[index + 1] = {
			x = index % columns * (side + BUFF_GAP),
			y = index // columns * (side + BUFF_GAP),
		}
	end
	local rows = math.ceil(count / columns)
	return { side = side, places = places, tall = math.max(rows * (side + BUFF_GAP) - BUFF_GAP, 0) }
end

return table.freeze(HudLayout)
