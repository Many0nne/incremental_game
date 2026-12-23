-- Parler aux personnages dans les tests : par la vraie porte du serveur (Sim:talk), depuis la place du personnage. Sans `npc`, celui que le test
-- a noté dans `player.asker`.
local Talk = {}

-- Cette méthode permet de lire où en est la quête du moment d'un personnage : { quest, id, count, isAccepted, isReady } ; `quest` et `id` sont nil
-- quand il n'a plus rien à demander.
function Talk.of(player, npc: string?)
	for _, quest in player.quests.list do
		if quest.npc == (npc or player.asker) and not player.quests.done[quest.id] then
			local entry = player.quests.active[quest.id]
			return {
				quest = quest,
				id = quest.id,
				count = if entry then entry.count else 0,
				isAccepted = entry ~= nil,
				isReady = entry ~= nil and entry.isReady,
			}
		end
	end
	return { count = 0, isAccepted = false, isReady = false }
end

-- Cette méthode permet de donner une réponse au personnage, puis de remettre le joueur où il était ; renvoie celle du serveur.
function Talk.say(sim, player, Story, action: string, npc: string?): boolean
	local quest = Talk.of(player, npc).quest
	if not quest then
		return false
	end
	local book = {}
	for id in player.quests.done do
		book[id] = { state = "done", count = 0 }
	end
	local x, z = player.x, player.z
	local spot = Story.place(quest.npc, book)
	player.x, player.z = spot.x, spot.z
	-- Le temps de lire sa réponse : jamais deux dans le même instant (Sim:talk)
	player.nextTalkAt = 0
	local ok = sim:talk(player.id, action, quest.id)
	player.x, player.z = x, z
	return ok
end

-- Cette méthode permet de passer voir un personnage : il reprend sa quête si elle est prête, puis le joueur accepte la suivante s'il en a une.
-- Déjà remplie, celle-ci attend d'être rendue à son tour.
function Talk.visit(sim, player, Story, npc: string?)
	Talk.say(sim, player, Story, "finish", npc)
	Talk.say(sim, player, Story, "accept", npc)
end

return Talk
