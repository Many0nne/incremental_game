-- Avancement des quêtes d'un joueur : une suite par personnage, dans l'ordre de QuestList, et autant de quêtes acceptées à la fois qu'il y a de
-- personnages. Chacune est proposée, acceptée, remplie, puis rendue à la main (Sim:talk), sans toucher aux autres. Rien ne se compte avant
-- l'accord ; un même événement peut en faire avancer plusieurs. Le moteur ne connaît aucune quête en particulier, seulement leurs quatre formes
-- de but. Règles pures, sans service Roblox.
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local QuestBook = require(Shared:WaitForChild("QuestBook"))
local QuestList = require(Shared:WaitForChild("QuestList"))

local Quests = {}

-- Dessins demandés au plus à la fois : pour vingt huîtres, la page entière n'aurait plus montré qu'elles
local MOST_WANTED = 4

-- Cette méthode permet de commencer les quêtes lorsqu'un joueur arrive ; `list` remplace QuestList dans les tests.
function Quests.new(list)
	return {
		list = list or QuestList,
		done = {},
		-- [id] = { quest, count, isReady } : celles qu'il a acceptées et pas encore rendues ; `count` : cases cochées
		active = {},
		-- Zones ouvertes au joueur (Zones), pour ne rien proposer derrière une porte fermée ; nil : toutes
		zones = nil :: any,
		-- Vrai quand `describe` doit refaire son résumé
		isChanged = true,
	}
end

-- Cette méthode permet de connaître le nombre de cases à cocher d'une quête.
function Quests.target(quest): number
	return quest.goal.count or 1
end

-- Cette méthode permet de trouver une quête de ce joueur par son nom ; nil si elle n'existe pas, ou si le joueur n'est pas là.
function Quests.find(state, id: string): any
	for _, quest in if state then state.list else {} do
		if quest.id == id then
			return quest
		end
	end
	return nil
end

-- Cette méthode permet de trouver la quête du moment d'un personnage : la première qu'on ne lui a jamais rendue ; nil s'il n'a plus rien à
-- demander. Renvoie aussi son avancement, si elle est acceptée.
function Quests.current(state, npc: string): (any, any)
	for _, quest in state.list do
		if quest.npc == npc and not state.done[quest.id] then
			return quest, state.active[quest.id]
		end
	end
	return nil, nil
end

-- Cette méthode permet de savoir si un personnage attend avant de proposer sa quête : ce qu'elle demande (`zone`) est derrière une porte fermée.
function Quests.isWaiting(state, quest): boolean
	local isClosed = quest.zone ~= nil and state.zones ~= nil and not state.zones[quest.zone]
	return isClosed and state.active[quest.id] == nil and not state.done[quest.id]
end

-- Cette méthode permet de cocher des cases ; une fois toutes cochées, plus rien ne les décoche.
local function setCount(state, entry, count: number)
	if entry.isReady then
		return
	end
	local target = Quests.target(entry.quest)
	local checked = math.clamp(count, 0, target)
	if checked ~= entry.count then
		entry.count, state.isChanged = checked, true
	end
	if checked >= target then
		entry.isReady, state.isChanged = true, true
	end
end

-- Cette méthode permet de savoir si un événement a toutes les valeurs que la quête demande.
local function matches(event, where): boolean
	for name, value in where or {} do
		if event[name] ~= value then
			return false
		end
	end
	return true
end

-- Cette méthode permet de faire avancer toutes les quêtes acceptées que concerne ce qu'annonce la partie.
function Quests.notify(state, event)
	-- Une porte s'ouvre : quelqu'un a peut-être une quête à proposer
	state.isChanged = state.isChanged or event.type == "zone"
	for _, entry in state.active do
		local goal = entry.quest.goal
		if goal.on and goal.on == event.type and matches(event, goal.where) then
			setCount(state, entry, entry.count + 1)
		end
		-- "field" : il change de page à farmer
		if goal.samePage and (event.type == "turn" or event.type == "field") then
			setCount(state, entry, 0)
		end
	end
end

-- Cette méthode permet de lire où en est un but qui dépend de l'état du joueur, et non de ce qu'il vient de faire.
local function measure(goal, player): number
	if goal.scenery then
		for _, item in player.scenery do
			if item.id == goal.scenery then
				return if item.fill >= 1 then 1 else 0
			end
		end
		return 0
	end
	if goal.city then
		return player.city[goal.city].floors
	end
	return player[goal.stat]
end

-- Cette méthode permet de savoir ce que la page doit contenir pour les quêtes acceptées : une liste de { kinds, count }, les genres demandés
-- et le nombre de dessins qui manquent encore, MOST_WANTED au plus ; vide s'il n'en faut aucun.
function Quests.wanted(state): { { kinds: { string }, count: number } }
	local demands = {}
	for _, entry in state.active do
		if entry.quest.needs and not entry.isReady then
			local left = Quests.target(entry.quest) - entry.count
			table.insert(demands, { kinds = entry.quest.needs, count = math.min(left, MOST_WANTED) })
		end
	end
	return demands
end

-- Cette méthode permet de relever à chaque pas où en sont les quêtes acceptées dont le but se mesure.
function Quests.step(state, player)
	if state.zones ~= player.zones then
		state.zones, state.isChanged = player.zones, true
	end
	for _, entry in state.active do
		if not entry.quest.goal.on then
			setCount(state, entry, measure(entry.quest.goal, player))
		end
	end
end

-- Cette méthode permet d'accepter la quête du moment d'un personnage ; déjà remplie, elle est aussitôt prête à rendre. Renvoie faux s'il n'y a
-- rien à accepter.
function Quests.accept(state, npc: string, player): boolean
	local quest, entry = Quests.current(state, npc)
	if not quest or entry or Quests.isWaiting(state, quest) then
		return false
	end
	state.active[quest.id] = { quest = quest, count = 0, isReady = false }
	state.isChanged = true
	Quests.step(state, player)
	return true
end

-- Cette méthode permet de rendre la quête du moment d'un personnage lorsqu'elle est prête ; la suivante, le joueur devra l'accepter. Renvoie la
-- quête rendue, sinon nil.
function Quests.finish(state, npc: string): any
	local quest, entry = Quests.current(state, npc)
	if not entry or not entry.isReady then
		return nil
	end
	state.done[quest.id], state.active[quest.id] = true, nil
	state.isChanged = true
	return quest
end

-- Cette méthode permet de rendre à un joueur les quêtes de sa sauvegarde : `saved[id]` = { done, count, accepted }. Sans `accepted`, elle date
-- d'avant les dialogues : une quête qui y figure était commencée, donc acceptée.
function Quests.restore(state, saved)
	for id, entry in saved do
		state.done[id] = entry.done or nil
	end
	for _, quest in state.list do
		local entry = saved[quest.id]
		if entry and entry.accepted ~= false and Quests.current(state, quest.npc) == quest then
			local active = { quest = quest, count = 0, isReady = false }
			state.active[quest.id] = active
			-- La page repart à neuf : ce qui devait se faire sur une même page aussi, sauf si c'était déjà gagné
			local isLost = quest.goal.samePage and entry.count < Quests.target(quest)
			setCount(state, active, if isLost then 0 else entry.count)
		end
	end
	state.isChanged = true
end

-- Cette méthode permet de dresser le carnet du joueur (QuestBook) : ce qu'il a rendu, ce qu'il mène, ce qu'on lui propose ou qu'on lui proposera.
function Quests.book(state)
	local book, seen = {}, {}
	for _, quest in state.list do
		if state.done[quest.id] then
			book[quest.id] = { state = "done", count = 0 }
		elseif not seen[quest.npc] then
			seen[quest.npc] = true
			local entry = state.active[quest.id]
			book[quest.id] = {
				state = if Quests.isWaiting(state, quest)
					then "wait"
					elseif not entry then "offer"
					elseif entry.isReady then "ready"
					else "going",
				count = if entry then entry.count else 0,
			}
		end
	end
	return book
end

-- Cette méthode permet de résumer ce carnet en attribut ; refait seulement après un changement, car le serveur le demande à chaque image.
function Quests.describe(state): string
	if state.isChanged then
		state.isChanged = false
		state.summary = QuestBook.write(Quests.book(state), state.list)
	end
	return state.summary
end

return table.freeze(Quests)
