-- Le panneau des quêtes, côté calcul : ce qu'on écrit pour chaque quête acceptée, dans quel ordre, et la place que prend la liste.
-- Rien ici ne s'affiche tout seul : le panneau ne s'ouvre que si le joueur le demande (client/QuestPanel).
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Balance = require(Shared:WaitForChild("Balance"))
local Dialogue = require(Shared:WaitForChild("Dialogue"))
local Format = require(Shared:WaitForChild("Format"))
local Layout = require(Shared:WaitForChild("Layout"))

local QuestLog = {
	-- Une quête dans la liste : hauteur, écart avec la suivante, en unités de l'interface
	ROW = 96,
	GAP = 10,
	-- Image de ce qu'elle demande : 40 px sur un Galaxy A06, où l'interface est à l'échelle 0,58. Plus haute que la barre, elle la déborde
	ICON = 69,
	-- Titre du panneau, et marge en bas
	HEAD = 58,
	FOOT = 14,
}

-- Cette méthode permet d'écrire ce que rapporte une quête : des pièces, une boulette de papier, des trombones, un papier calque.
function QuestLog.reward(quest): string
	local coins, parts = Balance.quests.coins[quest.id] or quest.coins, {}
	if coins then
		table.insert(parts, `{Format.number(coins * Balance.testCoinMultiplier)} coins`)
	end
	if Balance.quests.boulettes[quest.id] then
		table.insert(parts, "1 paper ball")
	end
	if quest.clips then
		table.insert(parts, `{quest.clips} clips`)
	end
	if quest.sheets then
		table.insert(parts, `{quest.sheets} tracing paper`)
	end
	return table.concat(parts, " + ")
end

-- Cette méthode permet de choisir l'image d'une quête : ce qu'elle demande, en couleur pour se lire en petit ; faite, un monstre est assommé
-- et une boulette ouverte.
function QuestLog.icon(quest, isReady: boolean): string
	return if type(quest.icon) == "string" then quest.icon .. "_rempli" else quest.icon[if isReady then 2 else 1]
end

-- Cette méthode permet de décrire les quêtes acceptées pour la liste ; `quests` : { quest (entrée de QuestList), count, isReady }, dans
-- l'ordre où elles ont été prises. Celles à rendre passent en haut, les autres gardent leur ordre. Chaque ligne : `id`, `npc` (son nom),
-- `who` (sa clé), `words` (la phrase d'action sur une ligne, ou chez qui retourner), `count`, `target`, `part` (avancée de 0 à 1), `tally`
-- (« 1 / 3 »), `reward`, `icon` (son image), `isReady`.
function QuestLog.entries(quests)
	local rows = {}
	for order, item in quests do
		local quest = item.quest
		local target = quest.goal.count or 1
		local count = if item.isReady then target else math.clamp(item.count or 0, 0, target)
		local name = Layout.CHARACTERS[quest.npc].name
		table.insert(rows, {
			id = quest.id,
			order = order,
			who = quest.npc,
			npc = name,
			words = if item.isReady
				then `Done! Go back to {name}`
				else (string.gsub(Dialogue.fill(quest, quest.task), "\n", " ")),
			count = count,
			target = target,
			part = count / target,
			tally = `{count} / {target}`,
			reward = QuestLog.reward(quest),
			icon = QuestLog.icon(quest, item.isReady == true),
			isReady = item.isReady == true,
		})
	end
	table.sort(rows, function(a, b)
		if a.isReady ~= b.isReady then
			return a.isReady
		end
		return a.order < b.order
	end)
	return rows
end

-- Cette méthode permet de savoir s'il y a une quête à rendre : c'est tout ce que montre le bouton quand le panneau est fermé.
function QuestLog.hasReady(quests): boolean
	for _, item in quests do
		if item.isReady then
			return true
		end
	end
	return false
end

-- Cette méthode permet de mesurer le panneau pour `count` quêtes dans `room` unités de haut : hauteur du panneau, hauteur de la liste
-- affichée, hauteur de toute la liste, et s'il faut la faire défiler. Sans quête, il garde la place d'une ligne pour le dire.
function QuestLog.fit(count: number, room: number)
	local lines = math.max(count, 1)
	local list = lines * QuestLog.ROW + (lines - 1) * QuestLog.GAP
	local shown = math.min(list, math.max(room - QuestLog.HEAD - QuestLog.FOOT, QuestLog.ROW))
	return {
		height = QuestLog.HEAD + shown + QuestLog.FOOT,
		shown = shown,
		list = list,
		isScrolling = list > shown + 0.5,
	}
end

return table.freeze(QuestLog)
