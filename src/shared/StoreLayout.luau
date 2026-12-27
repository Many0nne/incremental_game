-- Où se rangent les articles de la boutique en Robux (client/StoreView) : le pack en bannière, puis deux colonnes, ou une seule sur un écran étroit. Calcul pur,
-- testé hors Roblox, en unités de l'interface.
local HudLayout = require(game:GetService("ReplicatedStorage"):WaitForChild("Shared"):WaitForChild("HudLayout"))

local StoreLayout = {
	-- Marge intérieure, hauteur du titre, écart entre deux articles ; largeur d'un article au plus
	PAD = 14,
	HEAD = 50,
	GAP = 8,
	WIDE = 430,
	-- Hauteur d'un article, et la plus petite où sa phrase et son bouton ne se touchent pas : entre les deux, les cartes se serrent pour tenir sans défiler
	TALL = 98,
	LEAST = 94,
	-- Place de la barre de défilement, et marge gardée avec les bords de l'écran
	BAR = 12,
	EDGE = 8,
}

-- Cette méthode permet de ranger `count` articles dans un écran de `width` × `height` unités, à l'échelle `scale` ; `hasBanner` : le premier prend toute la
-- largeur. Renvoie `wide` et `tall` du panneau, `shown` (hauteur visible de la liste), `list` (hauteur entière) et `places` : { x, y, wide, tall } de chacun.
function StoreLayout.fit(count: number, hasBanner: boolean, width: number, height: number, scale: number)
	local pad, gap = StoreLayout.PAD, StoreLayout.GAP
	local room = width - 2 * StoreLayout.EDGE - 2 * pad - StoreLayout.BAR
	local columns = if room >= 2 * StoreLayout.WIDE * 0.84 + gap then 2 else 1
	local wide = math.min((room - (columns - 1) * gap) / columns, StoreLayout.WIDE)
	local space = height - 2 * StoreLayout.EDGE - StoreLayout.HEAD - pad
	local rows = if hasBanner then 1 + math.ceil((count - 1) / columns) else math.ceil(count / columns)
	-- Tout l'article se touche : jamais moins haut qu'un pouce
	local least = HudLayout.thumb(StoreLayout.LEAST, scale)
	local tall = math.clamp((space - (rows - 1) * gap) / rows, least, math.max(least, StoreLayout.TALL))
	local places, y, column = {}, 0, 0
	for index = 1, count do
		if index == 1 and hasBanner then
			places[index] = { x = 0, y = 0, wide = columns * wide + (columns - 1) * gap, tall = tall }
			y = tall + gap
		else
			places[index] = { x = column * (wide + gap), y = y, wide = wide, tall = tall }
			column += 1
			if column == columns then
				column, y = 0, y + tall + gap
			end
		end
	end
	local last = places[count]
	local list = if last then last.y + last.tall else 0
	local shown = math.min(list, space)
	return {
		wide = columns * wide + (columns - 1) * gap + 2 * pad + StoreLayout.BAR,
		tall = StoreLayout.HEAD + shown + pad,
		shown = shown,
		list = list,
		places = places,
	}
end

return table.freeze(StoreLayout)
