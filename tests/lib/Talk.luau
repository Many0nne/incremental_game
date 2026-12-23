-- Parler aux personnages dans les tests : par la vraie porte du serveur (Sim:talk), depuis la place du personnage.
local Talk = {}

-- Cette méthode permet de donner une réponse au personnage de la quête en cours, puis de remettre le joueur où il était ; renvoie celle
-- du serveur.
function Talk.say(sim, player, Story, action: string): boolean
	local quest = player.quests.quest
	if not quest then
		return false
	end
	local x, z = player.x, player.z
	local spot = Story.place(quest.npc, quest.id)
	player.x, player.z = spot.x, spot.z
	local ok = sim:talk(player.id, action, quest.id)
	player.x, player.z = x, z
	return ok
end

-- Cette méthode permet de passer voir celui qui demande : il reprend la quête si elle est prête, puis le joueur accepte la suivante si on
-- la lui propose, qui que ce soit. Déjà remplie, celle-ci attend d'être rendue à son tour.
function Talk.visit(sim, player, Story)
	Talk.say(sim, player, Story, "finish")
	Talk.say(sim, player, Story, "accept")
end

return Talk
