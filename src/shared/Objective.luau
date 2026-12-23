-- Phrase d'objectif affichée sous les jauges : une seule consigne à la fois, déduite de l'état du joueur.
local Objective = {}

-- Cette méthode permet de choisir la consigne et la destination du chemin de points lorsque l'état du joueur change.
-- Destination : "pour" (cuve), "pot" / "brush" / "scribble" (présentoir), "big" (grand dessin), un élément du décor, ou nil.
function Objective.pick(state): (string, string?)
	if state.turning then
		return "The page is turning!", nil
	end
	if state.inPour and state.ink > 0 then
		return "Pouring...", nil
	end
	if state.nextPrice and state.coins >= state.nextPrice and (state.inWorkshop or not state.hasBought) then
		return `Get your {state.nextName}!`, state.nextKind
	end
	-- Le pont ne coûte rien : dès qu'il est mérité, il passe devant le reste
	if state.bridgeReady then
		return "The bridge is ready: paint it!", "bridge"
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
	if state.pops < 2 then
		return "Paint the drawings!", nil
	end
	if state.doubles < 3 then
		return "Keep moving! Blot finishes glowing drawings for x2 ink", nil
	end
	if state.pages < 1 then
		return `Finish {state.big or "the big drawing"} to turn the page!`, if state.zones < 2 then "big" else nil
	end
	if state.colored < 1 and state.canColor then
		return "Color the world! The half-pipe wants your ink", state.canColor
	end
	return "", nil
end

return table.freeze(Objective)
