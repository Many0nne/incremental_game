-- Phrase d'objectif affichée sous les jauges : une seule consigne à la fois, déduite de l'état du joueur.
local Objective = {}

-- Cette méthode permet de choisir la consigne et la destination du chemin de points lorsque l'état du joueur change.
-- Destination : "pour" (cuve), "pot" / "brush" / "scribble" (présentoir), ou nil (aucun chemin).
function Objective.pick(state): (string, string?)
	if state.inPour and state.ink > 0 then
		return "Pouring...", nil
	end
	if state.nextPrice and state.coins >= state.nextPrice and (state.inWorkshop or not state.hasBought) then
		return `Get your {state.nextName}!`, state.nextKind
	end
	if state.ink >= state.capacity then
		return "Jars full! Follow the dots", "pour"
	end
	if state.inWorkshop then
		if state.ink > 0 then
			return "Stand by the vat to pour your ink", "pour"
		end
		return "Hop on the bookmark to fly back", nil
	end
	if state.pops < 4 then
		return "Paint the flowers!", nil
	end
	if state.doubles < 4 then
		return "Keep moving! Blot finishes glowing flowers for x2 ink", nil
	end
	if state.bubbles > 0 and state.bubblesTaken < 2 then
		return "Grab the bubble!", nil
	end
	return "", nil
end

return table.freeze(Objective)
