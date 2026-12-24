-- Ce que le jeu a déjà montré du doigt : la flèche au sol ne sert que trois fois dans la vie d'un joueur, au premier versement, au premier achat,
-- puis pour découvrir le kiosque. Règles pures ; `state.hasPoured` et `state.seenKiosk` viennent de la sauvegarde (SaveFormat).
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Upgrades = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("Upgrades"))

local Guide = {}

-- Cette méthode permet de savoir si un joueur a déjà acheté quelque chose : cela se lit dans ce qu'il possède.
function Guide.hasBought(state): boolean
	for kind, field in Upgrades.FIELDS do
		if state.wallet[field] > Upgrades.START[kind] then
			return true
		end
	end
	return state.collection.bought > 0
end

-- Cette méthode permet de savoir si un joueur a déjà versé son encre, dans cette partie ou une autre. Qui a acheté sait le faire.
function Guide.hasPoured(state): boolean
	return state.hasPoured == true or state.stats.firstReturnAt ~= nil or Guide.hasBought(state)
end

-- Cette méthode permet de savoir si un joueur connaît le kiosque : il l'a ouvert, ou il y a déjà acheté une case ou une boulette.
function Guide.knowsKiosk(state): boolean
	return state.seenKiosk == true
		or state.wallet[Upgrades.FIELDS.scribble] > Upgrades.START.scribble
		or state.collection.bought > 0
end

-- Cette méthode permet de connaître la prochaine chose à montrer : "pour" (verser), "buy" (acheter), "kiosk" (le découvrir), ou "" (plus jamais rien).
function Guide.lesson(state): string
	if Guide.hasBought(state) then
		return if Guide.knowsKiosk(state) then "" else "kiosk"
	end
	return if Guide.hasPoured(state) then "buy" else "pour"
end

return table.freeze(Guide)
