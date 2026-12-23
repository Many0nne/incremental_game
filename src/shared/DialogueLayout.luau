-- Où se met la boîte de dialogue, et de quelle taille : en bas de l'écran, sans couvrir celui qui parle ni prendre la place des pouces.
-- Calcul pur, testé hors Roblox. Pixels, sauf mention contraire.
local DialogueLayout = {
	-- Boîte et portrait, en unités de l'interface
	TALL = 150,
	PORTRAIT = 128,
	-- Ce qui dépasse au-dessus de la boîte : le portrait, le nom et le bouton
	OVER = 44,
}

local WIDE = 740
-- Texte lisible sur un téléphone : l'échelle ne descend pas plus bas (26 unités font alors 17 pixels)
local LEAST, MOST = 0.66, 1.25
local MARGIN = 12
-- Plus petit bouton qu'un pouce d'enfant touche à coup sûr, en pixels
local THUMB = 46
-- Au doigt, part de l'écran qu'elle prend au plus en largeur : le manche est à gauche, le saut à droite
local TOUCH_SHARE = 0.52
-- Part de lui que la boîte peut mordre avant de changer de côté
local BITE = 0.2

-- Cette méthode permet de dimensionner la boîte lorsque l'écran change. Renvoie `scale`, `width` et `tall` (en pixels, `tall` avec ce qui
-- dépasse) et `margin`.
function DialogueLayout.fit(screenX: number, screenY: number, isTouch: boolean)
	local scale = math.clamp(math.min(screenY / 720, screenX / 1060), LEAST, MOST)
	local isWide = screenX > screenY
	local room = if isTouch and isWide then screenX * TOUCH_SHARE else screenX - MARGIN * 2
	return {
		scale = scale,
		width = math.min(WIDE * scale, room),
		tall = (DialogueLayout.TALL + DialogueLayout.OVER) * scale,
		margin = MARGIN,
	}
end

-- Cette méthode permet de donner à un bouton prévu à `units` au moins la taille d'un pouce, une fois à l'échelle de l'écran.
function DialogueLayout.thumb(units: number, scale: number): number
	return math.max(units, THUMB / scale)
end

-- Cette méthode permet de choisir le côté de la boîte : en bas, sauf si elle y couvre celui qui parle (`body` : left, right, top, bottom)
-- et que le haut est libre, sous les jauges (`roof`). `isTop` : où elle est ; elle ne redescend que si le bas est bien dégagé.
function DialogueLayout.isTop(isTop: boolean, body, fit, screenX: number, screenY: number, roof: number): boolean
	local left, right = (screenX - fit.width) / 2, (screenX + fit.width) / 2
	if body.right < left or body.left > right then
		return false
	end
	local floor = screenY - fit.margin - fit.tall
	if isTop then
		return body.bottom > floor - 12
	end
	local hidden = body.bottom - math.max(body.top, floor)
	local isFree = body.top > roof + fit.margin + fit.tall
	return isFree and hidden > (body.bottom - body.top) * BITE
end

return table.freeze(DialogueLayout)
