-- Minutage de l'ouverture d'une boulette, en secondes : trois coups de pinceau, le gribouillis saute, retombe, fait son tic.
-- C'est le joueur qui frappe : un appui avance l'ouverture jusqu'au coup suivant. Sans appui, les coups partent à leur heure.
-- Calculs purs. Le résultat est déjà enregistré par le serveur : aller plus vite ne change rien.
local OpeningTimes = {
	-- Au 2e coup, le bord prend la couleur de la rareté ; au 3e, elle se déplie
	HITS = { 0.42, 0.88, 1.36 },
	LEAP = 1.56,
	LAND = 1.9,
	-- Temps du résultat à l'écran : un doublon ordinaire, puis ce qui compte (voir `matters`)
	STAY = 1.05,
	LONG_STAY = 2,
	-- Un double appui sur l'achat n'est pas un coup ; un même appui n'en donne pas deux
	FALL = 0.12,
	TAP = 0.08,
	-- Le résultat se voit au moins ce temps-là, même par qui appuie sans s'arrêter
	SEEN = 0.45,
}

-- Cette méthode permet de compter les coups déjà donnés à l'instant `t`.
function OpeningTimes.hits(t: number): number
	local count = 0
	for _, at in OpeningTimes.HITS do
		count += if t >= at then 1 else 0
	end
	return count
end

-- Cette méthode permet de savoir si un résultat mérite qu'on s'y arrête : un nouveau, une étoile gagnée, ou une rareté de rang
-- 3 (aquarelle) et plus.
function OpeningTimes.matters(isNew: boolean, hasStar: boolean, rank: number): boolean
	return isNew or hasStar or rank >= 3
end

-- Cette méthode permet de connaître l'instant où l'écran se ferme de lui-même.
function OpeningTimes.close(isBig: boolean): number
	return OpeningTimes.LAND + (if isBig then OpeningTimes.LONG_STAY else OpeningTimes.STAY)
end

-- Cette méthode permet d'avancer l'ouverture lorsque le joueur appuie à l'instant `t` : jusqu'au coup suivant, puis au résultat,
-- puis à la fermeture (`close`). Renvoie le nouvel instant ; inchangé si l'appui ne compte pas.
function OpeningTimes.press(t: number, close: number): number
	local count = OpeningTimes.hits(t)
	local last = OpeningTimes.HITS[count]
	if t < OpeningTimes.FALL or (last and t - last < OpeningTimes.TAP) then
		return t
	elseif count < #OpeningTimes.HITS then
		return OpeningTimes.HITS[count + 1]
	elseif t < OpeningTimes.LAND then
		return OpeningTimes.LAND
	end
	return if t - OpeningTimes.LAND < OpeningTimes.SEEN then t else close
end

return table.freeze(OpeningTimes)
