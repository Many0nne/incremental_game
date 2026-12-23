-- Dessins finis par un même coup : ils se lèvent en vague, du plus proche au plus lointain, au lieu de recouvrir la page tous ensemble (Volt en
-- finit 17). Calcul pur : init.client les fait se lever.
local Wave = {
	-- Les premiers, en grand ; les suivants, plus petits et plus brefs
	NEAR = 6,
	FAR_SIZE = 0.7,
	FAR_STAND = 0.3,
	-- Temps entre deux dessins, et durée d'un « même coup » depuis son premier dessin (secondes)
	STEP = 0.05,
	TOGETHER = 0.1,
}

-- Cette méthode permet de commencer une vague vide lorsque le client démarre.
function Wave.new()
	return { from = -math.huge, rank = 0 }
end

-- Cette méthode permet de donner son rang à un dessin qu'un coup vient de finir : 1 pour le premier, puis 2, 3… tant que c'est le même coup.
function Wave.join(wave, now: number): number
	if now - wave.from > Wave.TOGETHER then
		wave.from, wave.rank = now, 0
	end
	wave.rank += 1
	return wave.rank
end

-- Cette méthode permet de savoir comment un dessin se lève selon son rang ; `stand` : le temps qu'il passe debout s'il est parmi les premiers.
function Wave.place(rank: number, stand: number): { delay: number, size: number, hold: number }
	local isNear = rank <= Wave.NEAR
	return {
		delay = (rank - 1) * Wave.STEP,
		size = if isNear then 1 else Wave.FAR_SIZE,
		hold = if isNear then stand else math.min(stand, Wave.FAR_STAND),
	}
end

return table.freeze(Wave)
