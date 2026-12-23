-- Avancement des quêtes d'un joueur : une seule à la fois, dans l'ordre de QuestList, proposée puis acceptée, remplie, et rendue à la
-- main (Sim:talk). Rien ne se compte avant l'accord. Le moteur ne connaît aucune quête en
-- particulier, seulement leurs trois formes de but. Règles pures, sans service Roblox.
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local QuestList = require(Shared:WaitForChild("QuestList"))

local Quests = {}

-- Cette méthode permet de passer à la première quête qui n'a jamais été rendue ; plus aucune : `quest` vaut nil.
local function advance(state)
	state.quest, state.count, state.isReady, state.isOpen, state.isAccepted = nil, 0, false, false, false
	for _, quest in state.list do
		if not state.done[quest.id] then
			state.quest = quest
			return
		end
	end
end

-- Cette méthode permet d'ouvrir la quête en cours lorsque le joueur a tourné assez de pages ; déjà acceptée, elle le reste.
local function open(state, pages: number)
	local quest = state.quest
	state.isOpen = quest ~= nil and (state.isOpen or state.isAccepted or pages >= (quest.opensAt or 0))
end

-- Cette méthode permet de commencer les quêtes lorsqu'un joueur arrive ; `list` remplace QuestList dans les tests.
function Quests.new(list)
	-- `isOpen` : le personnage la propose (`opensAt`) ; `isAccepted` : le joueur a dit oui ; `count` : cases cochées ; `isReady` : à rendre
	local state = {
		list = list or QuestList,
		done = {},
		quest = nil,
		isOpen = false,
		isAccepted = false,
		count = 0,
		isReady = false,
	}
	advance(state)
	open(state, 0)
	return state
end

-- Cette méthode permet de connaître le nombre de cases à cocher d'une quête.
function Quests.target(quest): number
	return quest.goal.count or 1
end

-- Cette méthode permet de cocher des cases ; une fois toutes cochées, plus rien ne les décoche.
local function setCount(state, count: number)
	if not state.isReady then
		local target = Quests.target(state.quest)
		state.count = math.clamp(count, 0, target)
		state.isReady = state.count >= target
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

-- Cette méthode permet de faire avancer la quête en cours lorsque la partie annonce quelque chose qui concerne le joueur.
function Quests.notify(state, event)
	local goal = state.quest and state.quest.goal
	if not goal or not goal.on or not state.isAccepted then
		return
	end
	if goal.on == event.type and matches(event, goal.where) then
		setCount(state, state.count + 1)
	end
	-- "field" : il change de page à farmer
	if goal.samePage and (event.type == "turn" or event.type == "field") then
		setCount(state, 0)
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
	return player[goal.stat]
end

-- Cette méthode permet de savoir ce que la page doit contenir pour la quête en cours : genres demandés et nombre de
-- dessins qui manquent encore (nil, 0 s'il n'en faut aucun, ou tant qu'elle n'est pas acceptée).
function Quests.wanted(state): ({ string }?, number)
	local quest = state.quest
	if not quest or not quest.needs or state.isReady or not state.isAccepted then
		return nil, 0
	end
	return quest.needs, Quests.target(quest) - state.count
end

-- Cette méthode permet de relever où en est la quête en cours à chaque pas : ouverte, puis, une fois acceptée, ce qui se mesure.
function Quests.step(state, player)
	local quest = state.quest
	if not quest then
		return
	end
	open(state, player.pagesTurned)
	if state.isAccepted and not quest.goal.on then
		setCount(state, measure(quest.goal, player))
	end
end

-- Cette méthode permet d'accepter la quête en cours lorsqu'elle est proposée ; déjà remplie, elle est aussitôt prête à rendre. Renvoie
-- faux s'il n'y a rien à accepter.
function Quests.accept(state, player): boolean
	if not state.quest or not state.isOpen or state.isAccepted then
		return false
	end
	state.isAccepted = true
	Quests.step(state, player)
	return true
end

-- Cette méthode permet de rendre la quête en cours lorsqu'elle est prête, et de passer à la suivante, que le joueur devra accepter.
-- Renvoie la quête rendue, sinon nil.
function Quests.finish(state, player)
	local quest = state.quest
	if not quest or not state.isAccepted or not state.isReady then
		return nil
	end
	state.done[quest.id] = true
	advance(state)
	open(state, player.pagesTurned)
	return quest
end

-- Cette méthode permet de rendre à un joueur les quêtes de sa sauvegarde : `saved[id]` = { done, count, accepted } ; `pages` : celles qu'il
-- a tournées. Sans `accepted`, elle date d'avant les dialogues : une quête qui y figure était commencée, donc acceptée.
function Quests.restore(state, saved, pages: number?)
	for id, entry in saved do
		state.done[id] = entry.done or nil
	end
	advance(state)
	local quest = state.quest
	local entry = quest and saved[quest.id]
	if entry and entry.accepted ~= false then
		state.isAccepted = true
		-- La page repart à neuf : ce qui devait se faire sur une même page aussi, sauf si c'était déjà gagné
		local isLost = quest.goal.samePage and entry.count < Quests.target(quest)
		setCount(state, if isLost then 0 else entry.count)
	end
	open(state, pages or 0)
end

return table.freeze(Quests)
