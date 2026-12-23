-- Décor à colorier d'un joueur : chaque silhouette boit l'encre de ses pots, ou se gagne par une quête.
-- Une fois coloriée, elle le reste. Règles pures, sans service Roblox.
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Balance = require(Shared:WaitForChild("Balance"))
local Layout = require(Shared:WaitForChild("Layout"))

local Scenery = {}

-- Cette méthode permet de créer le décor en papier lorsqu'un joueur arrive : `fill` va de 0 (silhouette) à 1 (colorié).
function Scenery.new()
	local list = {}
	for index, spot in Layout.SCENERY do
		list[index] = { id = spot.id, fill = 0, spent = 0, changed = true }
	end
	return list
end

-- Cette méthode permet de donner un coup de pinceau à une silhouette. Renvoie "paint" (la couleur monte), "finish" (elle
-- vient d'être finie), "done" (déjà finie), "dry" (pots vides) ou "quest" (elle se gagne).
function Scenery.paint(list, index: number, wallet): string
	local state = list[index]
	local cost = Balance.scenery[state.id]
	if state.fill >= 1 then
		return "done"
	elseif cost.quest then
		return "quest"
	end
	local sip = math.min(math.ceil(cost.ink / Balance.sceneryStrokes), cost.ink - state.spent, wallet.Ink)
	if sip <= 0 then
		return "dry"
	end
	wallet.Ink -= sip
	state.spent += sip
	state.fill = state.spent / cost.ink
	state.changed = true
	return if state.fill >= 1 then "finish" else "paint"
end

-- Cette méthode permet de colorier d'un coup ce que gagne la quête `questId` lorsqu'elle est rendue.
function Scenery.reward(list, questId: string)
	for _, state in list do
		if Balance.scenery[state.id].quest == questId then
			state.fill, state.changed = 1, true
		end
	end
end

-- Cette méthode permet de récupérer les silhouettes modifiées lorsque le serveur les envoie : { numéro, remplissage }.
-- `all` les renvoie toutes, pour un client qui vient de charger.
function Scenery.drain(list, all: boolean?)
	local changes = {}
	for index, state in list do
		if all or state.changed then
			table.insert(changes, { index, state.fill })
		end
		state.changed = false
	end
	return changes
end

return table.freeze(Scenery)
