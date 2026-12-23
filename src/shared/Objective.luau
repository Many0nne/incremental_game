-- La consigne en bas de l'écran : une seule à la fois, déduite de l'état du joueur. Elle se tait dès que la bulle d'un personnage, une jauge
-- ou un bouton le dit déjà, et ne parle que de l'endroit où l'on est ou de celui où il faut aller.
local Objective = {}

-- Une consigne ne s'affiche que si elle tient ce temps-là (traverser une bordure n'en montre aucune), et reste au moins `LEAST`
local STEADY, LEAST = 0.5, 2
-- Part des pots qui vaut la peine d'être versée : la troupe peint aussi pendant qu'on est à l'atelier, et remet sans cesse un fond d'encre
local WORTH = 0.2

-- Cette méthode permet de choisir la consigne et la destination du chemin de points lorsque l'état du joueur change.
-- Destination : "pour" (cuve de l'atelier), "bus" (à colorier, ou sa cuve), "pot" / "brush" / "scribble" (présentoir), "big" (grand dessin), "skull" (premier dessin),
-- "dispenser" (distributeur), "quay" (le quai), un personnage, un élément du décor, ou nil.
-- `asker` : personnage de la quête en cours, `askerName` son nom, `nearAsker` : le joueur est devant lui.
-- `vat` : la cuve la plus proche (Layout.nearestVat), `worth` : ses pièces, encre des pots comprise.
-- `crew` : { name, isOwned }, le gribouillis dont la couleur manque à la quête, `missed` : un dessin demandé vient de finir sans compter.
function Objective.pick(state): (string, string?)
	-- Accueil sans texte : une flèche d'abord, une phrase seulement si le joueur ne peint toujours pas
	if state.isNew then
		return if state.help >= 3 and state.onPage then "Walk on the skull to paint it!" else "",
			if state.help >= 1 then "skull" else nil
	end
	local hasInk = state.ink >= math.max(state.capacity * WORTH, 1)
	-- La page qui tourne et l'encre qui coule se voient : rien à lire, rien à faire
	if state.turning or (state.inPour and hasInk) then
		return "", nil
	end
	-- Une gomme mange sous ses yeux, et il n'a encore jamais essayé de la peindre
	if state.gumIgnored and state.onPage then
		return "Paint the eraser!", nil
	end
	-- À l'atelier, on verse d'abord, puis on achète : une seule fois chacun. Mêmes mots que depuis la page
	if state.inWorkshop and hasInk then
		return "Pour your ink!", "pour"
	end
	if state.nextPrice and state.coins >= state.nextPrice and (state.inWorkshop or not state.hasBought) then
		return `Get your {state.nextName}!`, state.nextKind
	end
	-- Le pont ne coûte rien : dès qu'il est mérité, il passe devant le reste
	-- Devant celui qui demande, sa bulle montre déjà ce qu'il veut : il ne reste que le chemin
	if state.bridgeReady then
		return if state.nearAsker and state.wantsBridge then "" else "The bridge is ready: paint it!", "bridge"
	end
	if state.questReady then
		return if state.nearAsker then "" else `{state.askerName} has something for you!`, state.asker
	end
	if state.questColor then
		return if state.nearAsker then "" else state.wish or "", state.questColor
	end
	-- Dit au moment où il se demande pourquoi rien ne se coche, puis là où il peut y remédier
	if state.crew and (state.missed or state.inWorkshop) and state.ink < state.capacity then
		if state.crew.isOwned then
			return `Only reds count: put {state.crew.name} in your crew!`, if state.inWorkshop then nil else "pour"
		end
		return `Only reds count: get {state.crew.name}!`, "scribble"
	end
	-- Le pont vient de s'ouvrir : le chemin continue de l'autre côté, sans un mot
	if state.newQuay then
		return "", "quay"
	end
	if state.ink >= state.capacity then
		-- De quoi acheter : autant verser là où l'on achète
		local canBuy = state.nextPrice and (state.worth or 0) >= state.nextPrice
		return "Pour your ink!", if canBuy then "pour" else state.vat or "pour"
	end
	if (state.gifts or 0) > 0 then
		return "Open your paper ball!", nil
	end
	if state.inWorkshop then
		if state.recruit then
			return `Open your notebook: a slot for {state.recruit}!`, nil
		end
		-- Une seule fois : ensuite, il sait ce que fait la machine. Pour repartir, le bouton du bas suffit
		if state.canTryBall then
			return "Try a paper ball!", "dispenser"
		end
		return "", nil
	end
	-- La suite ne se fait que sur la page. Après deux dessins, il vient de comprendre le geste : rien à lire
	if not state.onPage or state.nearAsker or state.pops < 2 then
		return "", nil
	end
	if state.doubles < 3 then
		return "Keep moving! Blot finishes for x2", nil
	end
	if state.pages < 1 then
		return `Finish {state.big or "the big drawing"}!`, if state.zones < 2 then "big" else nil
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
