-- La troupe verse avec son joueur : qui lance sa goutte vers la cuve, à chaque battement du versement. Chacun lance à son tour, toujours au même rythme :
-- plus ils sont, plus il en vole, et plus vite les pots se vident (Balance.workshop.pourHelp). Au plus une goutte par battement, là où le joueur en a deux.
-- Calcul pur, testé hors Roblox.
local CrewPour = {
	-- Battements entre deux gouttes d'un même gribouillis ; une troupe plus grande que cela se partage les mêmes
	CYCLE = 13,
}

-- Cette méthode permet de savoir lequel des `count` gribouillis présents lance sa goutte au battement `beat` ; nil : personne cette fois.
function CrewPour.thrower(beat: number, count: number): number?
	local rank = beat % math.max(CrewPour.CYCLE, count) + 1
	return if rank <= count then rank else nil
end

return table.freeze(CrewPour)
