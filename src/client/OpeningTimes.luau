-- Minutage de l'ouverture d'une boulette, en secondes : trois coups de pinceau, le gribouillis saute, retombe, fait son tic.
-- Calculs purs. Le résultat est déjà enregistré par le serveur : passer l'animation ne change rien.
local OpeningTimes = {
	-- Au 2e coup, le bord prend la couleur de la rareté ; au 3e, elle se déplie
	HITS = { 0.42, 0.88, 1.36 },
	LEAP = 1.56,
	LAND = 1.9,
	CLOSE = 2.95,
	-- Un appui trop tôt est celui qui vient de l'acheter ; deux appuis de suite n'en font qu'un
	DEAF = 0.25,
}

-- Cette méthode permet de compter les coups déjà donnés à l'instant `t`.
function OpeningTimes.hits(t: number): number
	local count = 0
	for _, at in OpeningTimes.HITS do
		count += if t >= at then 1 else 0
	end
	return count
end

-- Cette méthode permet de passer l'ouverture lorsque le joueur appuie : le gribouillis se montre aussitôt, un second appui ferme.
-- `since` : secondes depuis le début ou l'appui précédent. Renvoie le nouvel instant.
function OpeningTimes.press(t: number, since: number): number
	if since < OpeningTimes.DEAF then
		return t
	end
	return if t < OpeningTimes.LAND then OpeningTimes.LAND else OpeningTimes.CLOSE
end

return table.freeze(OpeningTimes)
