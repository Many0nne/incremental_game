-- Une conversation avec un personnage : ce qu'il dit selon l'avancée du joueur, et comment elle s'enchaîne. Calcul pur : DialogueView
-- l'affiche, et le serveur seul (Sim:talk) accepte ou rend une quête ; ici, on attend sa réponse avant de passer à la suite.
--
-- `view`, l'avancée du joueur telle que publiée par le serveur : `id` de la quête en cours ("" : aucune), `isOpen`, `isAccepted`, `isReady`,
-- `pages` tournées.
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Balance = require(Shared:WaitForChild("Balance"))
local Chatter = require(Shared:WaitForChild("Chatter")) :: any
local Story = require(Shared:WaitForChild("Story"))

local Dialogue = {}

-- Lettres écrites par seconde
local SPEED = 75
-- Le serveur a répondu depuis ce temps : tous ses attributs sont arrivés. Et sans réponse, on se quitte
local SETTLE, PATIENCE = 0.1, 2
-- Ce qui s'enchaîne sans que le joueur ait à reparler ; le reste se dit une fois par visite
local CHAINED = { offer = true, thanks = true }

-- Cette méthode permet de dire ce qu'il reste à finir avant qu'une quête ne s'ouvre (`opensAt`), pour `pages` tournées : en grands dessins, que
-- le joueur voit, et non en numéro de page.
function Dialogue.left(quest, pages: number): string
	local count = math.max((quest.opensAt or 0) - pages, 1)
	return `{count} more giant drawing{if count > 1 then "s" else ""}`
end

-- Cette méthode permet de mettre dans une réplique les nombres du jeu à la place des accolades : `{count}` cases, `{coins}` pièces,
-- `{ink}` et `{pages}` ce que coûte le décor demandé, `{left}` ce qu'il reste à finir avant qu'elle ne s'ouvre, `{seconds}` la durée d'une boombox ; `turned` :
-- pages tournées par le joueur.
function Dialogue.fill(quest, line: string, turned: number?): string
	local cost = Balance.scenery[quest.goal.scenery or ""] or {}
	local values = {
		count = quest.goal.count or 1,
		coins = (Balance.quests.coins[quest.id] or 0) * Balance.testCoinMultiplier,
		ink = cost.ink,
		pages = cost.pages,
		left = Dialogue.left(quest, turned or 0),
		seconds = Balance.beat.seconds,
	}
	return (string.gsub(line, "{(%a+)}", function(name)
		return tostring(values[name])
	end))
end

-- Cette méthode permet de choisir le signe au-dessus d'un personnage : "offer" (« ! », une quête à donner), "ready" (« ? », une quête à
-- rendre) ou nil. Quête acceptée et en cours : strictement rien.
function Dialogue.sign(npc: string, view): string?
	local quest = Story.find(view.id)
	if not quest or quest.npc ~= npc or not view.isOpen then
		return nil
	elseif not view.isAccepted then
		return "offer"
	end
	return if view.isReady then "ready" else nil
end

-- Cette méthode permet de savoir de quoi un personnage va parler : "offer", "thanks", "remind" (la quête est en cours), "wait" (pas encore
-- ouverte) ou "chat" (rien à demander).
function Dialogue.subject(npc: string, view): string
	local quest = Story.find(view.id)
	if not quest or quest.npc ~= npc then
		return "chat"
	elseif not view.isOpen then
		return "wait"
	elseif not view.isAccepted then
		return "offer"
	end
	return if view.isReady then "thanks" else "remind"
end

-- Cette méthode permet de lui faire commencer un sujet : ses répliques, le bouton de la dernière, et l'ordre à donner au serveur.
-- Un merci rend la quête aussitôt : partir au milieu ne perd rien.
local function begin(talk, subject: string, view)
	local quest = Story.find(view.id)
	talk.subject, talk.questId, talk.at, talk.typed, talk.waiting = subject, view.id, 1, 0, nil
	talk.button = nil
	if subject == "chat" then
		local _, pose = Story.progress(talk.npc, view.id)
		local own = Chatter[talk.npc]
		local list = own[pose or "start"] or own.start
		talk.lines = { list[(talk.visit - 1) % #list + 1] }
		return
	end
	local said = (quest :: any)[subject]
	talk.lines = {}
	for index, line in if type(said) == "table" then said else { said } do
		talk.lines[index] = Dialogue.fill(quest, line, view.pages)
	end
	if subject == "offer" then
		talk.button = (quest :: any).deal
	elseif subject == "thanks" then
		talk.order = "finish"
	end
end

-- Cette méthode permet de commencer une conversation ; `visit` : combien de fois on lui a parlé, celle-ci comprise. Champs à lire :
-- `lines`, `at` (la réplique dite), `typed` (lettres écrites), `button` (celui de la dernière réplique), `isOver`.
function Dialogue.open(npc: string, view, visit: number)
	local talk: any = { npc = npc, visit = visit, isOver = false }
	begin(talk, Dialogue.subject(npc, view), view)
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
local function conclude(talk, view)
	local subject = Dialogue.subject(talk.npc, view)
	if CHAINED[subject] and not (subject == talk.subject and view.id == talk.questId) then
		begin(talk, subject, view)
	else
		talk.isOver = true
	end
end

-- Cette méthode permet de répondre à un appui : il complète la réplique, puis passe à la suivante ; sur la dernière, il accepte la
-- quête ou termine.
function Dialogue.press(talk, view)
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
		conclude(talk, view)
	end
end

-- Cette méthode permet de faire avancer la conversation à chaque image : le texte s'écrit, et la réponse du serveur ouvre la suite. Renvoie
-- l'ordre à lui envoyer ("accept" ou "finish") et la quête concernée, une seule fois ; sinon nil.
function Dialogue.step(talk, dt: number, view): (string?, string?)
	talk.typed += dt * SPEED
	local waiting = talk.waiting
	if waiting then
		waiting.since += dt
		local hasAnswer = view.id ~= talk.questId or (talk.subject == "offer" and view.isAccepted)
		waiting.heard += if hasAnswer then dt else 0
		if waiting.heard >= SETTLE then
			talk.waiting = nil
			conclude(talk, view)
		elseif waiting.since >= PATIENCE then
			talk.isOver = true
		end
	end
	local order = talk.order
	talk.order = nil
	return order, if order then talk.questId else nil
end

return table.freeze(Dialogue)
