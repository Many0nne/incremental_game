-- Banc d'essai : met un joueur dans l'état voulu pendant une partie Studio (pièces, cases, gribouillis, prochains tirages).
-- Le code du jeu ne connaît que ses propres modules : une sonde lancée par le MCP ne peut pas atteindre la partie en cours.
-- Copier donc ce fichier en `src/server/Bench.server.luau` le temps de l'essai, et l'y supprimer ensuite (jamais versionné là).
-- Puis, côté Server : `game:GetService("ServerStorage").Bench:Invoke({ coins = 5000 })`. Champs, tous facultatifs :
--   coins, ink, slots, pity, bought ; copies = { krok = 2 } ; team = "blot,krok,," ; gifts = { "feutre" } ; pages ;
--   colored = true : tout le décor colorié, ou la liste de ce qui l'est, { "bridge" } ; turn = true : la page se tourne ; slices : parts de pizza sur le comptoir du camion ;
--   quest = "sketPages" : quête en cours, les précédentes rendues ; posters = { "dragon" } : affiches du mur ;
--   rolls = { 0.995, 0 } : tirages imposés aux prochaines boulettes (rareté, puis rang dans la rareté).
local RunService = game:GetService("RunService")
local ServerStorage = game:GetService("ServerStorage")

if not RunService:IsStudio() then
	return
end

local Server = script.Parent :: any
local Collection = require(Server:WaitForChild("Collection")) :: any
local Quests = require(Server:WaitForChild("Quests")) :: any
local Sim = require(Server:WaitForChild("Sim")) :: any

local sim: any = nil
local rolls: { number } = {}
local step = Sim.step
-- La partie se livre à son premier pas
function Sim.step(self, dt: number)
	if not sim then
		sim = self
		local random = self.random
		self.random = function(): number
			-- Seules les boulettes suivent les tirages imposés
			if #rolls > 0 and string.find(debug.info(2, "s"), "Collection", 1, true) then
				return table.remove(rolls, 1) :: number
			end
			return random()
		end
	end
	return step(self, dt)
end

local bench = Instance.new("BindableFunction")
bench.Name = "Bench"
bench.OnInvoke = function(order: any): string
	local _, player = next(if sim then sim.players else {})
	if not player then
		return "pas encore de joueur"
	end
	local wallet, collection = player.wallet, player.collection
	wallet.Coins = order.coins or wallet.Coins
	wallet.Ink = order.ink or wallet.Ink
	wallet.Slots = order.slots or wallet.Slots
	player.pagesTurned = order.pages or player.pagesTurned
	collection.pity = order.pity or collection.pity
	collection.bought = order.bought or collection.bought
	for id, copies in order.copies or {} do
		collection.copies[id] = if copies > 0 then copies else nil
	end
	if order.team then
		collection.team = string.split(order.team, ",")
	end
	for _, rarity in order.gifts or {} do
		Collection.give(collection, rarity)
	end
	for _, item in if order.colored then player.scenery else {} do
		if order.colored == true or table.find(order.colored, item.id) then
			item.fill, item.spent, item.changed = 1, 0, true
		end
	end
	if order.turn then
		sim:turnPage(player)
	end
	if order.quest then
		local done = player.quests.done
		table.clear(done)
		for _, quest in player.quests.list do
			if quest.id == order.quest then
				break
			end
			done[quest.id] = true
		end
		Quests.restore(player.quests, {})
	end
	for _, big in order.posters or {} do
		player.posters[big] = true
	end
	player.slices = order.slices or player.slices
	rolls = order.rolls or rolls
	sim:syncTroop(player)
	return `{wallet.Coins} pièces, {wallet.Slots} cases, équipe {table.concat(collection.team, ",")}`
end
bench.Parent = ServerStorage
