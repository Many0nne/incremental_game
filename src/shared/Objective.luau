-- La consigne en bas de l'écran : quatre gestes appris, une fois chacun dans la vie du joueur (peindre, verser, acheter, voir le kiosque), puis rien. Elle ne
-- donne pas d'ordre : ni but de la page, ni rappel, ni quête. Tout cela a été refusé par le bêta-testeur (#69) ; une quête s'explique dans son dialogue.
local Objective = {}

-- Une consigne ne s'affiche que si elle tient ce temps-là (traverser une bordure n'en montre aucune), et reste au moins `LEAST`
local STEADY, LEAST = 0.5, 2

-- Le geste, dit avec la commande de l'appareil
local HOLD = {
	mouse = "Hold click (or F) to paint!",
	pad = "Hold R2 to paint!",
	touch = "Hold PAINT to paint!",
}

-- Cette méthode permet de choisir la consigne et la destination du chemin de points lorsque l'état du joueur change.
-- Destination : "skull" (premier dessin), "pour" (cuve), la boutique du premier achat (`nextShop`, de Layout.SHOPS) ou "kiosk" ; nil le reste du temps.
-- `kioskPrice` : le moins cher de ce que vend le kiosque.
-- `device` : "mouse", "pad" ou "touch" ; `isLearning` : son premier dessin n'est pas encore fini ; `lesson` : ce qui reste à montrer
-- (server/Guide).
function Objective.pick(state): (string, string?)
	-- Accueil : le geste tout de suite, une flèche si le joueur ne peint toujours pas. Arrivé hors d'une page, il n'a rien à peindre : la
	-- flèche d'abord
	if state.isLearning and state.isNew and not state.onPage then
		return "Follow the arrow!", "skull"
	elseif state.isLearning then
		return HOLD[state.device], if state.isNew and state.help >= 1 then "skull" else nil
	end
	-- La page qui tourne et l'encre qui coule se voient : rien à lire, rien à faire
	if state.turning or (state.inPour and state.ink > 0) then
		return "", nil
	end
	if state.lesson == "pour" and state.ink >= state.capacity then
		return "Pour your ink!", "pour"
	end
	-- Le kiosque ne se montre que s'il peut y acheter quelque chose
	if state.lesson == "kiosk" then
		if state.coins >= state.kioskPrice then
			return "Get more crew at the kiosk!", "kiosk"
		end
		return "", nil
	end
	if state.lesson ~= "" and state.nextPrice and state.coins >= state.nextPrice then
		return `Get your {state.nextName}!`, state.nextShop
	end
	return "", nil
end

-- Cette méthode permet de préparer la mémoire de `settle` lorsque le client démarre.
function Objective.memory()
	return { text = "", goal = nil :: string?, since = 0, nextText = "", nextSince = 0 }
end

-- Cette méthode permet de lisser les consignes à chaque image : une nouvelle attend d'être stable et que la précédente ait eu le
-- temps d'être lue. Renvoie celle à montrer et sa destination.
function Objective.settle(memory, text: string, goal: string?, now: number): (string, string?)
	if text == memory.text then
		memory.nextText, memory.goal = text, goal
		return text, goal
	end
	if text ~= memory.nextText then
		memory.nextText, memory.nextSince = text, now
	end
	local isRead = memory.text == "" or now - memory.since >= LEAST
	if isRead and now - memory.nextSince >= STEADY then
		memory.text, memory.goal, memory.since = text, goal, now
	end
	return memory.text, memory.goal
end

-- Cette méthode permet de laisser partir la consigne tout de suite lorsque le joueur vient de faire ce qu'elle disait.
function Objective.done(memory)
	memory.since = -math.huge
end

return table.freeze(Objective)
