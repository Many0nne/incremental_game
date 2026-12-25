-- Une conversation avec un personnage : ce qu'il dit selon l'avancée du joueur, et comment elle s'enchaîne. Calcul pur : DialogueView
-- l'affiche, et le serveur seul (Sim:talk) accepte ou rend une quête ; ici, on attend sa réponse avant de passer à la suite.
--
-- `book` : le carnet de quêtes du joueur tel que publié par le serveur (QuestBook).
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Balance = require(Shared:WaitForChild("Balance"))
local Chatter = require(Shared:WaitForChild("Chatter")) :: any
local Format = require(Shared:WaitForChild("Format"))
local Story = require(Shared:WaitForChild("Story"))

local Dialogue = {}

-- Lettres écrites par seconde
local SPEED = 75
-- Le serveur a répondu depuis ce temps : tous ses attributs sont arrivés. Et sans réponse, on se quitte
local SETTLE, PATIENCE = 0.1, 2
-- Ce qui s'enchaîne sans que le joueur ait à reparler ; le reste se dit une fois par visite
local CHAINED = { offer = true, thanks = true }

-- Cette méthode permet de mettre dans une réplique les nombres du jeu à la place des accolades : `{count}` cases, `{coins}` pièces,
-- `{ink}` ce que coûte le décor, ou le premier étage du bâtiment demandé, `{seconds}` la durée d'une boombox.
function Dialogue.fill(quest, line: string): string
	local building = Balance.city.buildings[quest.goal.city or ""]
	local cost = Balance.scenery[quest.goal.scenery or ""] or building and building.floors[1] or {}
	local values = {
		count = quest.goal.count or 1,
		coins = Format.number((Balance.quests.coins[quest.id] or 0) * Balance.testCoinMultiplier),
		ink = cost.ink and Format.number(cost.ink),
		seconds = Balance.beat.seconds,
	}
	return (string.gsub(line, "{(%a+)}", function(name)
		return tostring(values[name])
	end))
end

-- Cette méthode permet de choisir le signe au-dessus d'un personnage : "offer" (« ! », une quête à donner), "ready" (« ? », une quête à
-- rendre) ou nil. Quête acceptée et en cours : strictement rien.
function Dialogue.sign(npc: string, book): string?
	local quest, state = Story.current(npc, book)
	-- Une commande est toujours là à prendre : elle n'appelle pas
	local isCalling = state == "ready" or (state == "offer" and not quest.isOrder)
	return if isCalling then state else nil
end

-- Cette méthode permet de lister ce qu'on peut faire d'autre en parlant à un personnage : "shop" (Smudge ouvre son manteau), "drop" (renoncer à la commande
-- dont il parle).
function Dialogue.extras(talk, book): { [string]: boolean }
	local order = book.order
	return {
		shop = talk.npc == "smudge",
		drop = order ~= nil and order.state == "going" and talk.subject == "remind" and talk.questId == "order",
	}
end

-- Ce dont on parle selon où en est sa quête
local SUBJECTS = { offer = "offer", going = "remind", ready = "thanks", wait = "wait" }

-- Cette méthode permet de savoir de quoi un personnage va parler : "offer", "thanks", "remind" (la quête est en cours), "wait" (pas maintenant : Smudge
-- boude, ou la zone de la quête est fermée) ou "chat" (rien à demander). Renvoie aussi la quête en question.
function Dialogue.subject(npc: string, book): (string, any)
	local quest, state = Story.current(npc, book)
	return if quest then SUBJECTS[state :: string] else "chat", quest
end

-- Cette méthode permet de lui faire commencer un sujet : ses répliques, le bouton de la dernière, et l'ordre à donner au serveur.
-- Un merci rend la quête aussitôt : partir au milieu ne perd rien.
local function begin(talk, subject: string, quest, book)
	talk.subject, talk.questId, talk.at, talk.typed, talk.waiting = subject, quest and quest.id or "", 1, 0, nil
	talk.button = nil
	if subject == "chat" then
		local _, pose = Story.progress(talk.npc, book)
		local own = Chatter[talk.npc]
		local list = own[pose or "start"] or own.start
		talk.lines = { list[(talk.visit - 1) % #list + 1] }
		return
	end
	local said = (quest :: any)[subject]
	talk.lines = {}
	for index, line in if type(said) == "table" then said else { said } do
		talk.lines[index] = Dialogue.fill(quest, line)
	end
	if subject == "offer" then
		talk.button = (quest :: any).deal
	elseif subject == "thanks" then
		talk.order = "finish"
	end
end

-- Cette méthode permet de commencer une conversation ; `visit` : combien de fois on lui a parlé, celle-ci comprise. Champs à lire :
-- `lines`, `at` (la réplique dite), `typed` (lettres écrites), `button` (celui de la dernière réplique), `isOver`.
function Dialogue.open(npc: string, book, visit: number)
	local talk: any = { npc = npc, visit = visit, isOver = false }
	local subject, quest = Dialogue.subject(npc, book)
	begin(talk, subject, quest, book)
	return talk
end

-- Cette méthode permet de savoir si la réplique dite est écrite en entier.
function Dialogue.isWritten(talk): boolean
	return talk.typed >= utf8.len(talk.lines[talk.at]) :: number
end

-- Cette méthode permet de savoir s'il faut montrer le bouton : la dernière réplique d'une proposition, écrite en entier.
function Dialogue.canAccept(talk): boolean
	return talk.button ~= nil and talk.at == #talk.lines and Dialogue.isWritten(talk)
end

-- Cette méthode permet de poursuivre une fois un sujet épuisé : une quête à rendre ou à proposer s'enchaîne, sinon on se quitte.
local function conclude(talk, book)
	local subject, quest = Dialogue.subject(talk.npc, book)
	if CHAINED[subject] and not (subject == talk.subject and quest.id == talk.questId) then
		begin(talk, subject, quest, book)
	else
		talk.isOver = true
	end
end

-- Cette méthode permet de répondre à un appui : il complète la réplique, puis passe à la suivante ; sur la dernière, il accepte la
-- quête ou termine.
function Dialogue.press(talk, book)
	if talk.isOver or talk.waiting then
		return
	elseif not Dialogue.isWritten(talk) then
		talk.typed = math.huge
	elseif talk.at < #talk.lines then
		talk.at, talk.typed = talk.at + 1, 0
	elseif talk.subject == "offer" then
		talk.order, talk.waiting = "accept", { since = 0, heard = 0 }
	elseif talk.subject == "thanks" then
		talk.waiting = { since = 0, heard = 0 }
	else
		conclude(talk, book)
	end
end

-- Cette méthode permet de faire avancer la conversation à chaque image : le texte s'écrit, et la réponse du serveur ouvre la suite. Renvoie
-- l'ordre à lui envoyer ("accept" ou "finish") et la quête concernée, une seule fois ; sinon nil.
function Dialogue.step(talk, dt: number, book): (string?, string?)
	talk.typed += dt * SPEED
	local waiting = talk.waiting
	if waiting then
		waiting.since += dt
		-- La quête proposée n'est plus à proposer, ou celle qu'on rend est rendue
		local entry = book[talk.questId]
		local hasAnswer = entry ~= nil and entry.state ~= (if talk.subject == "offer" then "offer" else "ready")
		waiting.heard += if hasAnswer then dt else 0
		if waiting.heard >= SETTLE then
			talk.waiting = nil
			conclude(talk, book)
		elseif waiting.since >= PATIENCE then
			talk.isOver = true
		end
	end
	local order = talk.order
	talk.order = nil
	return order, if order then talk.questId else nil
end

return table.freeze(Dialogue)
