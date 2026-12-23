-- Combien de textes flottent à l'écran : au plus `MOST` grands mots à la fois, jamais deux fois le même en `AGAIN` secondes, et les
-- gains d'un même instant réunis en un seul chiffre. Calcul pur : Effects affiche ce qui reste.
local Words = {
	MOST = 2,
	AGAIN = 3,
	-- Durée d'un « même instant », depuis le premier gain du groupe
	TOGETHER = 0.4,
	-- Nombres à la fois, gains et petits comptes ensemble ; au-delà, un gain s'ajoute à celui qui est déjà là
	NUMBERS = 3,
}

-- Cette méthode permet de commencer une mémoire vide lorsque le client démarre.
function Words.new()
	return { untilAt = {}, saidAt = {} }
end

-- Cette méthode permet de savoir si un grand mot peut s'afficher à l'instant `now`, pour `seconds` ; `isForced` : il passe toujours
-- (page finie), mais il compte.
function Words.allow(memory, text: string, now: number, seconds: number, isForced: boolean?): boolean
	local shown = 0
	for index = #memory.untilAt, 1, -1 do
		if memory.untilAt[index] <= now then
			table.remove(memory.untilAt, index)
		else
			shown += 1
		end
	end
	local saidAt = memory.saidAt[text]
	if not isForced and (shown >= Words.MOST or saidAt and now - saidAt < Words.AGAIN) then
		return false
	end
	memory.saidAt[text] = now
	table.insert(memory.untilAt, now + seconds)
	return true
end

-- Cette méthode permet d'ajouter un gain au groupe en cours, ou d'en ouvrir un autre s'il est passé ; `times` : 1, 2 (peinture
-- fraîche) ou 7 (Radin) ; `isFull` : trop de nombres à l'écran, il s'ajoute à ce groupe même passé. Renvoie le groupe et s'il est nouveau.
function Words.gain(group, ink: number, times: number, now: number, isFull: boolean?): (any, boolean)
	if not group or now - group.from >= Words.TOGETHER and not isFull then
		return { from = now, ink = ink, times = times, most = times }, true
	end
	group.ink += ink
	group.most = math.max(group.most, times)
	-- Des gains simples et doubles mêlés : plus de « x2 », il serait faux
	if group.times ~= times then
		group.times = 1
	end
	return group, false
end

-- Cette méthode permet d'écrire un groupe de gains : « +20 », ou « x2  +40 » si tous sont doublés.
function Words.write(group): string
	return if group.times > 1 then `x{group.times}  +{group.ink}` else `+{group.ink}`
end

return table.freeze(Words)
