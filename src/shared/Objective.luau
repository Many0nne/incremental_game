-- La consigne en bas de l'écran : une seule à la fois, déduite de l'état du joueur. Elle apprend un geste la première fois, ou répond à un
-- blocage ; elle ne répète jamais le quotidien (pots pleins, quête à rendre, boulette offerte : les jauges et les boutons le montrent).
local Objective = {}

-- Une consigne ne s'affiche que si elle tient ce temps-là (traverser une bordure n'en montre aucune), et reste au moins `LEAST`
local STEADY, LEAST = 0.5, 2

-- Le geste et le rangement, dits avec la commande de l'appareil
local HOLD = {
	mouse = "Hold click (or F) to paint!",
	pad = "Hold R2 to paint!",
	touch = "Hold PAINT to paint!",
}
local GRAB = {
	mouse = "Press 1 to grab your brush!",
	pad = "Press R1 to grab your brush!",
	touch = "Tap your brush to grab it!",
}

-- Cette méthode permet de choisir la consigne et la destination du chemin de points lorsque l'état du joueur change.
-- Destination : "skull" (premier dessin), puis, une fois chacune dans la vie du joueur, "pour" (cuve) et le présentoir du premier achat
-- ("pot", "brush", "notch", "scribble") ; nil le reste du temps.
-- `bigless` : la page où il est n'a pas de grand dessin, rien à y finir.
-- `device` : "mouse", "pad" ou "touch" ; `isLearning` : son premier dessin n'est pas encore fini ; `wantsBrush` : il vient d'essayer de peindre
-- sans son pinceau ; `lesson` : ce qui reste à montrer (server/Guide).
-- `crew` : { name, isOwned }, le gribouillis dont la couleur manque à la quête, `missed` : un dessin demandé vient de finir sans compter.
function Objective.pick(state): (string, string?)
	if state.wantsBrush then
		return GRAB[state.device], nil
	end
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
	-- Une gomme mange sous ses yeux, et il n'a encore jamais essayé de la peindre
	if state.gumIgnored and state.onPage then
		return "Paint the eraser!", nil
	end
	if state.lesson == "pour" and state.ink >= state.capacity then
		return "Pour your ink!", "pour"
	end
	if state.lesson ~= "" and state.nextPrice and state.coins >= state.nextPrice then
		return `Get your {state.nextName}!`, state.nextKind
	end
	-- Devant celui qui le demande, sa bulle montre déjà le pont
	if state.bridgeReady and not (state.nearAsker and state.wantsBridge) then
		return "The bridge is ready: paint it!", nil
	end
	-- Dit au moment où il se demande pourquoi rien ne se coche, puis là où il peut y remédier
	if state.crew and (state.missed or state.inWorkshop) then
		return if state.crew.isOwned
			then `Only reds count: put {state.crew.name} in your crew!`
			else `Only reds count: get {state.crew.name}!`,
			nil
	end
	-- La suite ne se fait que sur la page. Après deux dessins, il vient de comprendre le geste : rien à lire
	if not state.onPage or state.nearAsker or state.pops < 2 then
		return "", nil
	end
	if state.doubles < 3 then
		return "Keep moving! Blot finishes for x2", nil
	end
	-- Dès qu'il s'y est mis, il a compris où va la page
	if state.pages < 1 and state.zones < 2 and not state.bigless then
		return `Finish {state.big or "the big drawing"}!`, nil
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
