-- Banc d'essai : met un joueur dans l'état voulu pendant une partie Studio (pièces, cases, gribouillis, prochains tirages).
-- Le code du jeu ne connaît que ses propres modules : une sonde lancée par le MCP ne peut pas atteindre la partie en cours.
-- Copier donc ce fichier en `src/server/Bench.server.luau` le temps de l'essai, et l'y supprimer ensuite (jamais versionné là).
-- Puis, côté Server : `game:GetService("ServerStorage").Bench:Invoke({ coins = 5000 })`. Champs, tous facultatifs :
--   coins, ink, slots, pity, bought ; brush, notch, pot, shoes, glider, tail : paliers de l'équipement ; copies = { krok = 2 } ; team = "blot,krok,," ; gifts = { "feutre" } ; pages ;
--   colored = true : tout le décor colorié, ou la liste de ce qui l'est, { "bridge" } ; turn = true : la page se tourne ; slices : parts de pizza sur le comptoir du camion ;
--   ready = 3 : les trois dessins les plus proches devant le joueur, presque finis par lui : la troupe accourt et fait ses coups ;
--   touched = 5 : les cinq dessins les plus proches devant lui, à moitié peints par lui (pour Boucan) ;
--   first = true : la page d'un nouveau joueur, où le crayon trace d'abord un crâne devant son atelier ;
--   big = "dragon" : page neuve avec ce grand dessin ; zones = 9 : tant de ses zones finies par le joueur, dans l'ordre ;
--   calm = true : page neuve, sans boombox ni bombe, ni pluie en cours, pour filmer un coup seul ; twins = "skull" : ce dessin sur trois
--   feuilles devant lui (pour Mine) ;
--   fill = "spray" : tous les petits dessins de la page deviennent des bombes (ou un autre petit genre), pour voir si l'une en entraîne une autre ;
--   strike = "krok" (ou "krok,volt") : chacun court finir un dessin touché, devant le joueur, et fait son coup ;
--   moves = false : plus aucun coup, jusqu'à `moves = true` (pour comparer avec et sans) ;
--   monster = true (ou 2) : le premier monstre de la page (ou le deuxième) surgit tout de suite près du joueur ; false : tous repartent et ne
--   reviennent plus ; monsterHealth = 3 : la vie qui reste à ceux qui sont là ; monsterFree = true : ils viennent même sans premier achat ;
--   lair = { 9, -8 } : le premier monstre surgit là, et non près du joueur (à 16 studs de lui au moins) ; rest = true : la troupe ne peint plus d'elle-même, sauf
--   ce que peint son joueur (pour filmer un tic) ;
--   bare = true : aucun griffonnage ne vient sur le grand dessin de cette page ;
--   post = { grumpf = 5 } : ce gribouillis va peindre cette zone du grand dessin, et n'en part qu'une fois finie ;
--   species = "crab" : tous les monstres de la page deviennent de cette espèce (les pages des autres zones n'existent pas encore), level = 4 : leur niveau ;
--   strikeNow = true : les monstres présents frappent de nouveau sans attendre, et le joueur n'est plus protégé entre deux coups (essais d'esquive) ;
--   open = true : toutes les zones sont ouvertes ;
--   health = 20 : sa vie ; hit = 25 : un coup lui en enlève autant ; ko = true : il tombe tout de suite ; loot = "sharpener" : cette espèce éclate en jetons à trois pas de lui ;
--   clips = 20 : ses trombones ; garnish = true : les trente cachettes garnies, ou la liste de celles qui le sont, { "nestBack" } ; sheets = 1 : papiers calques ;
--   items = { sign = 3, stencil = 3, mustache = 3 } : sa poche ; trace = { "blot", 38 } : calque collé, et son compte ; order = "riddle:nestBack" (ou
--   "quay") : la commande que Smudge propose, sa première quête rendue ;
--   city = { castle = { 1, 75000 } } : étages finis d'un bâtiment de la cité du ciel, et encre versée dans le suivant ;
--   grumble = 21 : secondes à jouer dans la cité avant que Big Grumble ne se pose, annonce de 20 s comprise ;
--   log = true : renvoie combien de coups chacun a faits ;
--   quest = "sketPages" : quête en cours, les précédentes rendues, `count` ses cases cochées, `accepted = false` : pas encore acceptée ; posters = { "dragon" } : affiches du mur ;
--   rolls = { 0.995, 0 } : tirages imposés aux prochaines boulettes (rareté, puis rang dans la rareté).
local RunService = game:GetService("RunService")
local ServerStorage = game:GetService("ServerStorage")

if not RunService:IsStudio() then
	return
end

local Species = require(game:GetService("ReplicatedStorage").Shared.Species) :: any
local Zones = require(game:GetService("ReplicatedStorage").Shared.Zones) :: any
local Clips = require(game:GetService("ReplicatedStorage").Shared.Clips) :: any
local Layout = require(game:GetService("ReplicatedStorage").Shared.Layout) :: any
local Orders = require(game:GetService("ReplicatedStorage").Shared.Orders) :: any
local Server = script.Parent :: any
local Collection = require(Server:WaitForChild("Collection")) :: any
local Drops = require(Server:WaitForChild("Drops")) :: any
local Health = require(Server:WaitForChild("Health")) :: any
local Monsters = require(Server:WaitForChild("Monsters")) :: any
local Moves = require(Server:WaitForChild("Moves")) :: any
local Quests = require(Server:WaitForChild("Quests")) :: any
local Sim = require(Server:WaitForChild("Sim")) :: any
local Stride = require(Server:WaitForChild("Stride")) :: any

local sim: any = nil
local rolls: { number } = {}
local allMoves = table.clone(Moves.LIST)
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
	wallet.BrushTier = order.brush or wallet.BrushTier
	wallet.BrushNotch = order.notch or wallet.BrushNotch
	wallet.PotTier = order.pot or wallet.PotTier
	wallet.ShoeTier = order.shoes or wallet.ShoeTier
	wallet.GliderTier = order.glider or wallet.GliderTier
	wallet.TailTier = order.tail or wallet.TailTier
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
		-- Le reste de la liste s'efface aussi des quêtes en cours : seule celle-ci continue
		table.clear(player.quests.active)
		Quests.restore(player.quests, { [order.quest] = { count = order.count or 0, accepted = order.accepted } })
	end
	for _, big in order.posters or {} do
		player.posters[big] = true
	end
	player.slices = order.slices or player.slices
	rolls = order.rolls or rolls
	sim:syncTroop(player)
	if order.moves ~= nil then
		table.clear(Moves.LIST)
		for id, move in if order.moves then allMoves else {} do
			Moves.LIST[id] = move
		end
	end
	if order.ready then
		player.welcome = nil
		local found = {}
		for _, item in player.page.items do
			local distance = math.sqrt((item.x - player.x) ^ 2 + (item.z - player.z) ^ 2)
			-- Assez loin pour que son propre pinceau ne les finisse pas
			if item.state == "alive" and item.painted == 0 and item.z < player.z - 4 and distance > item.radius + 9 then
				table.insert(found, { item = item, distance = distance })
			end
		end
		table.sort(found, function(a, b)
			return a.distance < b.distance
		end)
		for index = 1, math.min(order.ready, #found) do
			local item = found[index].item
			sim:paint(player, item.index, item.work - 2, "brush")
		end
	end
	if order.first then
		player.page:layout(sim.now, player.x, player.z, Layout.welcomeAt(player.workshop))
	end
	if order.big then
		player.page.big = order.big
		player.page:layout(sim.now, player.x, player.z)
	end
	for _, item in if order.zones then player.page.items else {} do
		if item.zone and item.zone <= order.zones and item.state == "alive" then
			sim:paint(player, item.index, item.work - item.painted, "brush")
		end
	end
	if order.calm then
		table.clear(player.rains)
		player.beatStacks, player.welcome = 0, nil
		player.page:layout(sim.now, player.x, player.z)
		for index = 1, player.page.slots do
			local item = player.page.items[index]
			item.kind = if item.kind == "spray" then "banana" elseif item.kind == "boombox" then "cat" else item.kind
		end
	end
	for index = 1, if order.fill then player.page.slots else 0 do
		local item = player.page.items[index]
		if item.class == "small" and item.state == "alive" then
			item.kind = order.fill
			player.page.changed[index] = true
		end
	end
	-- Dessins ordinaires devant le joueur, du plus proche au plus lointain, assez loin pour que son pinceau ne les finisse pas
	local ahead = {}
	for index = 1, player.page.slots do
		local item = player.page.items[index]
		local distance = math.sqrt((item.x - player.x) ^ 2 + (item.z - player.z) ^ 2)
		if item.state == "alive" and item.z < player.z - 6 and distance > item.radius + 7 and distance < 46 then
			if item.kind ~= "spray" and item.kind ~= "boombox" then
				table.insert(ahead, { item = item, distance = distance })
			end
		end
	end
	table.sort(ahead, function(a, b)
		return a.distance < b.distance
	end)
	local twins = 0
	for _, entry in (if order.twins then ahead else {}) :: { any } do
		if entry.item.class == "small" and twins < 3 then
			twins += 1
			entry.item.kind = order.twins
			player.page.changed[entry.item.index] = true
		end
	end
	for index = 1, math.min(order.touched or 0, #ahead) do
		local item = ahead[index].item
		sim:paint(player, item.index, math.floor((item.work - item.painted) / 2), "brush")
	end
	for turn, id in (if order.strike then string.split(order.strike, ",") else {}) :: { string } do
		player.welcome = nil
		for _, scribble in player.scribbles do
			local found = ahead[turn]
			if scribble.id == id and found then
				local item = found.item
				sim:paint(player, item.index, item.work - item.painted - 1, "brush")
				Stride.claim(scribble, item, true)
			end
		end
	end
	if order.monsterFree then
		player.welcome, wallet.PotTier = nil, math.max(wallet.PotTier, 2)
	end
	if order.species then
		local species = Species.BY_ID[order.species]
		for _, monster in Monsters.of(player.page) do
			monster.species, monster.radius, monster.level = species, species.radius, order.level or species.level
			monster.most = Species.health(species, monster.level)
			-- Une moustache collée partirait avec l'ancienne espèce
			monster.angry = nil
			monster.state, monster.lostAt, monster.readyAt = "absent", nil, math.huge
		end
	end
	if order.monster ~= nil then
		for id, monster in Monsters.of(player.page) do
			if not order.monster then
				monster.readyAt = math.huge
				if monster.state ~= "absent" then
					monster.lostAt = -math.huge
				end
			elseif id == (if order.monster == true then 1 else order.monster) then
				-- Son repaire est là où est le joueur : il surgit donc à côté de lui, au prochain pas
				local lair = order.lair or { player.x, player.z }
				monster.homeX, monster.homeZ, monster.readyAt = lair[1], lair[2], 0
				player.movedAt = sim.now
			end
		end
	end
	for _, monster in Monsters.awake(player.page) do
		monster.health = order.monsterHealth or monster.health
	end
	for _, scribble in if order.rest then player.scribbles else {} do
		Stride.release(scribble)
		scribble.mode, scribble.wait = "done", math.huge
	end
	if order.bare then
		player.page.doodleAt = math.huge
	end
	for id, zone in order.post or {} do
		for _, scribble in player.scribbles do
			for _, item in if scribble.id == id then player.page.items else {} do
				if item.zone == zone and item.state == "alive" then
					Stride.claim(scribble, item, true)
				end
			end
		end
	end
	if order.strikeNow then
		player.safeUntil = 0
		for _, monster in Monsters.awake(player.page) do
			monster.strikeAt = 0
		end
	end
	for _, zone in if order.open then Zones.LIST else {} do
		player.zones[zone.id] = true
	end
	local clips = player.clips
	clips.count, clips.sheets = order.clips or clips.count, order.sheets or clips.sheets
	if order.garnish then
		table.clear(clips.spots)
		for _, spot in Clips.SPOTS do
			if order.garnish == true or table.find(order.garnish, spot.id) then
				clips.spots[spot.id] = 0
			end
		end
	end
	for id, count in order.items or {} do
		player.pocket.items[id] = count
	end
	if order.trace then
		local id = order.trace[1]
		clips.trace = { id = id, count = order.trace[2], target = Clips.workOf(id) }
	end
	if order.order then
		local id, spot = string.match(order.order, "^(%a+):?(%a*)$")
		local target = 1
		for _, entry in Orders.LIST do
			target = if entry.id == id then entry.counts[1] else target
		end
		player.quests.done.smudgeClips, player.quests.isChanged = true, true
		clips.orders.active[Orders.ID] = nil
		clips.offer = Orders.make(id, target, if spot ~= "" then spot else nil, clips.turn)
	end
	clips.isChanged = true
	if order.loot then
		local species = Species.BY_ID[order.loot]
		Drops.loot(sim, player, { species = species, level = species.level, x = player.x + 12, z = player.z })
	end
	if order.health then
		-- Comme s'il venait d'être touché : elle ne remonte pas tout de suite
		player.health, player.hurtAt = order.health, sim.now
	end
	if order.hit or order.ko then
		Health.hurt(sim, player, if order.ko then math.huge else order.hit)
	end
	for id, building in order.city or {} do
		player.city[id] = { floors = building[1], spent = building[2] or 0 }
	end
	if order.grumble then
		player.grumble.wait = order.grumble
	end
	if order.log then
		local lines = {}
		for id, count in player.stats.moves do
			table.insert(lines, `{id} {count}`)
		end
		return table.concat(lines, ", ")
	end
	return `{wallet.Coins} pièces, {wallet.Slots} cases, équipe {table.concat(collection.team, ",")}`
end
bench.Parent = ServerStorage
