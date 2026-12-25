-- Ce que l'avancement des quêtes change au monde : allure et place d'un personnage, part de son coin en couleur. Déduit du seul carnet de quêtes
-- (`book`, voir QuestBook), pareil pour le serveur et le client.
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Layout = require(Shared:WaitForChild("Layout"))
local QuestList = require(Shared:WaitForChild("QuestList"))

-- On parle d'un peu plus loin que le rond d'un personnage : à l'écran, on est déjà devant lui
local REACH = 3

local Story = {
	-- En parlant, on peut s'éloigner de tant de studs de plus avant que la conversation ne se ferme ; le serveur en tolère davantage, il
	-- voit le joueur en retard
	LEAVE = 8,
	LAG = 20,
}

-- Cette méthode permet de lister toutes les quêtes, dans l'ordre où on les vit.
function Story.list()
	return QuestList
end

-- Cette méthode permet de trouver une quête par son nom ; nil si elle n'existe pas.
function Story.find(id: string)
	for _, quest in QuestList do
		if quest.id == id then
			return quest
		end
	end
	return nil
end

-- Cette méthode permet de trouver la quête du moment d'un personnage, et où elle en est (QuestBook, sauf "done") ; nil s'il n'a plus rien
-- à demander, ou si la sauvegarde n'est pas encore là.
function Story.current(npc: string, book): (any, string?)
	local asked, state = nil, nil
	for _, quest in QuestList do
		local entry = book[quest.id]
		if quest.npc == npc and entry and entry.state ~= "done" then
			asked, state = quest, entry.state
			break
		end
	end
	-- La commande de Smudge (Orders.join) passe après une quête à prendre ou à rendre, avant celle qui se fait en passant
	local order = book.order
	if order and order.quest.npc == npc and state ~= "offer" and state ~= "ready" then
		return order.quest, order.state
	end
	return asked, state
end

-- Cette méthode permet de savoir si un personnage est le tout premier à rencontrer, et que le joueur ne lui a encore rien accepté.
function Story.isFirstMeeting(npc: string, book): boolean
	local first = QuestList[1]
	local entry = book[first.id]
	return first.npc == npc and entry ~= nil and entry.state == "offer"
end

-- Cette méthode permet de compter les quêtes déjà rendues à un personnage, et de connaître l'allure qu'il y a gagnée.
function Story.progress(npc: string, book): (number, string?)
	local done, pose = 0, nil
	for _, quest in QuestList do
		local entry = book[quest.id]
		if quest.npc == npc and entry and entry.state == "done" then
			done += 1
			pose = quest.pose or pose
		end
	end
	return done, pose
end

-- Cette méthode permet de savoir où trouver un personnage : une allure peut le faire changer de place, un étage du château aussi. Pour Loopy, le carnet doit
-- porter la cité de son joueur : `book.city` (City.read) ; sans elle, elle est encore à l'arrivée.
function Story.place(npc: string, book): { x: number, z: number, radius: number }
	local home: any = Layout.CHARACTERS[npc]
	local upstairs = home.upstairs
	if upstairs and book.city and book.city.castle.floors >= upstairs.floor then
		return upstairs
	end
	local _, pose = Story.progress(npc, book)
	return pose and home.places and home.places[pose] or home
end

-- Cette méthode permet de savoir si un joueur en (x, z) est assez près d'un personnage pour lui parler : devant lui, ou à son comptoir
-- (`desk`) ; `margin` : tolérance en plus.
function Story.canTalk(npc: string, book, x: number, z: number, margin: number?): boolean
	for _, spot in { Story.place(npc, book), Layout.CHARACTERS[npc].desk } do
		if Layout.inside({ x = spot.x, z = spot.z, radius = spot.radius + REACH + (margin or 0) }, x, z) then
			return true
		end
	end
	return false
end

return table.freeze(Story)
