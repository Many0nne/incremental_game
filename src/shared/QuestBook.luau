-- Le carnet de quêtes d'un joueur, tel que le serveur le publie (attribut `Quests`) et que le client le relit : où en est chaque quête connue.
-- Chaque personnage a sa propre suite (QuestList) ; on peut en mener autant qu'on veut à la fois. C'est tout ce qu'il faut à l'onglet des quêtes :
-- `QuestBook.accepted` donne ce qu'il doit lister, dans l'ordre.
--
-- Un carnet : [id] = { state, count }. `state` : "offer" (son personnage la propose), "going" (acceptée), "ready" (à rendre), "done", ou "wait" (elle attend l'ouverture de sa zone). Une quête
-- absente n'est pas encore proposée. `count` : cases cochées.
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local QuestList = require(Shared:WaitForChild("QuestList"))

export type Entry = { state: string, count: number }
export type Book = { [string]: Entry }

local QuestBook = {}

local STATES = { offer = true, going = true, ready = true, done = true, wait = true }

-- Cette méthode permet d'écrire un carnet en un seul texte, « sketRamp=done;sketSkates=going:2 », dans l'ordre de `list` (QuestList sinon).
function QuestBook.write(book: Book, list): string
	local words = {}
	for _, quest in list or QuestList do
		local entry = book[quest.id]
		if entry then
			local count = if entry.count > 0 and entry.state ~= "done" then `:{entry.count}` else ""
			table.insert(words, `{quest.id}={entry.state}{count}`)
		end
	end
	return table.concat(words, ";")
end

-- Cette méthode permet de relire ce texte chez le client ; nil (sauvegarde pas encore là) ou abîmé : ce qui se lit, sans erreur.
function QuestBook.read(text: string?): Book
	local book: Book = {}
	for id, state, count in string.gmatch(text or "", "(%w+)=(%a+):?(%d*)") do
		if STATES[state] then
			book[id] = { state = state, count = tonumber(count) or 0 }
		end
	end
	return book
end

-- Cette méthode permet de lister les quêtes acceptées, pour l'onglet : celles à rendre d'abord, puis dans l'ordre de QuestList. Chacune :
-- { quest, count, target, isReady }.
function QuestBook.accepted(book: Book)
	local ready, going = {}, {}
	for _, quest in QuestList do
		local entry = book[quest.id]
		if entry and (entry.state == "going" or entry.state == "ready") then
			local isReady = entry.state == "ready"
			local target = quest.goal.count or 1
			table.insert(
				if isReady then ready else going,
				{ quest = quest, count = if isReady then target else entry.count, target = target, isReady = isReady }
			)
		end
	end
	return table.move(going, 1, #going, #ready + 1, ready)
end

return table.freeze(QuestBook)
