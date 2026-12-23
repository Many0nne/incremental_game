-- Avancement des quêtes d'un joueur : une seule à la fois, dans l'ordre de QuestList. Le moteur ne connaît aucune quête en
-- particulier, seulement leurs trois formes de but. Règles pures, sans service Roblox.
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Balance = require(Shared:WaitForChild("Balance"))
local Layout = require(Shared:WaitForChild("Layout"))
local QuestList = require(Shared:WaitForChild("QuestList"))
local Story = require(Shared:WaitForChild("Story"))

local Quests = {}

-- Cette méthode permet de passer à la première quête qui n'a jamais été rendue ; plus aucune : `quest` vaut nil.
local function advance(state)
	state.quest, state.count, state.isReady, state.isOpen = nil, 0, false, false
	for _, quest in state.list do
		if not state.done[quest.id] then
			state.quest = quest
			return
		end
	end
end

-- Cette méthode permet d'ouvrir la quête en cours lorsque le joueur a tourné assez de pages ; déjà commencée, elle le reste.
local function open(state, pages: number)
	local quest = state.quest
	state.isOpen = quest ~= nil and (state.isOpen or state.count > 0 or pages >= (quest.opensAt or 0))
end

-- Cette méthode permet de commencer les quêtes lorsqu'un joueur arrive ; `list` remplace QuestList dans les tests.
function Quests.new(list)
	-- `isOpen` : le personnage la demande (`opensAt`) ; `count` : cases cochées ; `isReady` : à rendre au personnage ; `restUntil` : pause avant de pouvoir rendre la suivante
	local state = {
		list = list or QuestList,
		done = {},
		quest = nil,
		isOpen = false,
		count = 0,
		isReady = false,
		restUntil = 0,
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
	if not goal or not goal.on or not state.isOpen then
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
-- dessins qui manquent encore (nil, 0 s'il n'en faut aucun).
function Quests.wanted(state): ({ string }?, number)
	local quest = state.quest
	if not quest or not quest.needs or state.isReady or not state.isOpen then
		return nil, 0
	end
	return quest.needs, Quests.target(quest) - state.count
end

-- Cette méthode permet de vérifier la quête en cours, puis de la rendre lorsque le joueur passe près du personnage ; rien tant qu'elle n'est pas ouverte.
-- Renvoie la quête rendue, sinon nil. Une demande déjà remplie se valide toute seule, après une courte pause.
function Quests.step(state, player, now: number)
	local quest = state.quest
	if not quest then
		return nil
	end
	open(state, player.pagesTurned)
	if not state.isOpen then
		return nil
	end
	if not quest.goal.on then
		setCount(state, measure(quest.goal, player))
	end
	local npc = Story.place(quest.npc, quest.id)
	if not state.isReady or now < state.restUntil or not Layout.inside(npc.desk or npc, player.x, player.z) then
		return nil
	end
	state.done[quest.id] = true
	state.restUntil = now + Balance.quests.pauseSeconds
	advance(state)
	open(state, player.pagesTurned)
	return quest
end

-- Cette méthode permet de rendre à un joueur les quêtes de sa sauvegarde : `saved[id]` = { done, count } ; `pages` : celles qu'il
-- a tournées.
function Quests.restore(state, saved, pages: number?)
	for id, entry in saved do
		state.done[id] = entry.done or nil
	end
	advance(state)
	local quest = state.quest
	local entry = quest and saved[quest.id]
	if entry then
		-- La page repart à neuf : ce qui devait se faire sur une même page aussi, sauf si c'était déjà gagné
		local isLost = quest.goal.samePage and entry.count < Quests.target(quest)
		setCount(state, if isLost then 0 else entry.count)
	end
	open(state, pages or 0)
end

return table.freeze(Quests)
