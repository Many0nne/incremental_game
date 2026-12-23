-- Joueur simulé : va de dessin en dessin, en commence un, le laisse à sa troupe dès qu'elle peut le finir, puis passe au
-- suivant ; un tiers du temps il avance le grand dessin. Il rentre pots pleins, ou après 1 min 30 de peinture dès que son
-- encre suffit au prochain achat (l'encart de l'interface le lui dit), et achète le moins cher. Après sa première page, il
-- fait les quêtes dès qu'il le peut : il va les accepter, les fait, revient les rendre, et lit ce qu'on lui dit (`READ_SECONDS`). Il
-- ouvre aussitôt les boulettes qu'elles offrent.
-- Sert aux tests de rythme et à `lune run tools/pace.luau`. Il joue sans temps mort : un débutant est plus lent.
local Bot = {}

local WALK_SPEED = 20
-- Lieux des quêtes : elles commencent après cette page (premiere-heure.md, simulation du document)
local QUESTS_FROM_PAGE = 1
-- Collection (`collect`), comme dans la simulation du document : part des pièces mise de côté pour les boulettes à partir de
-- cette quête, et secondes pour en ouvrir une
local TREAT, TREAT_QUEST, OPEN_SECONDS = 0.25, "sketPages", 4
-- Secondes pour lire une réplique et appuyer : une douzaine de mots, un enfant en lit deux à trois par seconde
local READ_SECONDS = 4
-- Secondes pour remarquer ce qui tombe au sol, et studs jusqu'où il se détourne pour le prendre
local NOTICE, DETOUR = 0.8, 30

-- Cette méthode permet de jouer `minutes` minutes et de renvoyer les mesures de la partie ;
-- options : `idle` (reste immobile sans peindre), `seed`, `hesitation` (secondes perdues par trajet et achat), `maxed`
-- (tout l'équipement dès le départ, pots vidés sur place : compare des gains sans les trajets), `drain` (pots vidés sur
-- place seulement), `finisher` (finit tout lui-même, sans jamais compter sur sa troupe), `walkSpeed`, `lost` (part du temps
-- de peinture perdue : marche ratée, coup dans le vide), `onStep` (appelée après chaque pas : partie, joueur, activité, durée), `noQuests`, `troop` (cases dès le départ),
-- `noBus` (il ne verse jamais au bus), `noColors` (la couleur des dessins n'appelle personne), `collect` (achète aussi cases au-delà de la 4e et boulettes), `gifts`
-- (minutes où il reçoit une boulette offerte de plus, pour les quêtes qui n'existent pas encore), `decor` (noms des décors qu'il colorie, dans
-- l'ordre : une fois les quêtes rendues, un au plus entre deux achats, quand il allait rentrer et que son encre paie le suivant),
-- `loud` (peint du côté du mur d'enceintes tant qu'il y a de quoi), `given` (décors déjà coloriés, sans
-- rien payer : mesure ce que rend chacun), `gear` ({ brush, notch, pot, page, team } : équipement et équipe fixes, page toujours aussi dure, sans achat
-- ni quête, trajets compris : compare des gains), `monsters` (par défaut, il continue de peindre et va ramasser jetons et flaques ;
-- "ignore" : il ne ramasse que ce qu'il traverse ; "none" : aucun monstre), `big` (toujours ce grand dessin, pour les comparer ; "mix" : comme en jeu),
-- `fields` (d'autres pages que celles du jeu : il reste sur la première), `tune(loader)` (change des réglages avant la partie).
function Bot.play(loader, minutes: number, options)
	options = options or {}
	local Balance = loader:require("src/shared/Balance")
	local Characters = loader:require("src/shared/Characters")
	local Layout = loader:require("src/shared/Layout")
	local Upgrades = loader:require("src/shared/Upgrades")
	local Zones = loader:require("src/shared/Zones")
	local Story = loader:require("src/shared/Story")
	local Page = loader:require("src/server/Page")
	local Collection = loader:require("src/server/Collection")
	local Wallet = loader:require("src/server/Wallet")
	local Sim = loader:require("src/server/Sim")

	local SPEAKERS = Layout.SCENERY[Layout.SCENERY_INDEX.speakers]

	-- Générateur congruentiel : même graine, même partie
	local seed = options.seed or 1
	local function random(): number
		seed = (seed * 1103515245 + 12345) % 2147483648
		return seed / 2147483648
	end

	if options.monsters == "none" then
		-- Même la quête 5 les attend en vain
		table.clear(loader:require("src/shared/Species").PAGES)
	end
	if options.tune then
		options.tune(loader)
	end
	if options.noColors then
		Balance.scribble.colorPenalty = 0
	end
	local sim = Sim.new(random, options.fields)
	local player = sim:addPlayer(1)
	local wallet = player.wallet
	if options.fields then
		-- Une page à lui seul, où qu'elle soit dans le monde
		for _, zone in Zones.LIST do
			player.zones[zone.id] = true
		end
		player.x, player.z = options.fields[1].x, options.fields[1].z
	end
	if options.big and options.big ~= "mix" then
		Page.pickBig = function()
			return options.big
		end
		player.page.big = options.big
		player.page:layout(0, player.x, player.z)
	end
	local dt, nextStroke, waitUntil = 1 / 30, 0, options.hesitation or 0
	local gear = options.gear
	local hasQuests = not (options.maxed or options.idle or options.drain or options.noQuests or gear)
	if options.maxed or options.idle or gear then
		-- Ni l'un ni l'autre n'est un nouveau joueur
		player.welcome = nil
	else
		sim:arrive(1)
		-- Il regarde le crayon tracer le premier dessin
		waitUntil = math.max(waitUntil, Balance.welcome.drawSeconds + 0.1)
	end
	if options.maxed then
		wallet.PotTier, wallet.BrushTier, wallet.Slots = #Balance.pots, #Balance.brushes, #Upgrades.LISTS.scribble
		sim:syncTroop(player)
	end
	if gear then
		wallet.PotTier, wallet.BrushTier, wallet.BrushNotch, wallet.Slots = gear.pot, gear.brush, gear.notch, #gear.team
		for _, id in gear.team do
			player.collection.copies[id] = 1
		end
		player.collection.team = table.clone(gear.team)
		sim:syncTroop(player)
		player.page.number = gear.page
		player.page:layout(0, player.x, player.z)
	end
	for _, id in options.given or {} do
		player.scenery[Layout.SCENERY_INDEX[id]].fill = 1
	end
	if options.troop then
		wallet.Slots = options.troop
		sim:syncTroop(player)
	end
	local mode, heading, target, leaveAt, choices = "paint", -1, nil, 0, 0
	-- Cuve où il va verser : la plus proche. Une case achetée au kiosque se remplit au prochain passage chez soi
	local vat = "home"
	local paintingSince, startedAt = 0, 0
	-- Cette méthode permet de lire un palier du joueur simulé lorsqu'il consulte le catalogue.
	local function tierOf(name: string): number
		return wallet[Upgrades.FIELDS[name]]
	end
	local log = { purchases = {}, returns = 0, waits = 0, boulettes = {}, colored = {} }
	-- Décor qu'il va colorier, et rang du prochain qu'il veut
	local coloring: string?, nextDecor, boughtBefore = nil, 1, 0
	-- Pièces mises de côté pour les boulettes, et boulettes de `gifts` déjà reçues
	local purse, coinsBefore, gifted = 0, 0, 0
	-- Il finit de lire ce qu'on lui dit, ou d'ouvrir sa boulette, avant d'aller ramasser quoi que ce soit
	local readUntil = 0

	-- Cette méthode permet de compter les gribouillis trouvés, et de trouver le premier qui attend une case.
	local function album(): (number, string?)
		local count, waiting = 0, nil
		for _, character in Characters.LIST do
			if player.collection.copies[character.id] then
				count += 1
				if not waiting and not table.find(player.collection.team, character.id) then
					waiting = character.id
				end
			end
		end
		return count, waiting
	end

	-- Cette méthode permet de choisir le prochain achat, hors boulettes : le moins cher ; une case de plus seulement si
	-- quelqu'un attend de l'occuper.
	local function nextPurchase(): (string?, any)
		if gear then
			return nil, nil
		end
		local kind, item = Upgrades.cheapest(tierOf)
		if options.collect and wallet.Slots >= #Upgrades.LISTS.scribble and album() > wallet.Slots then
			local price = Upgrades.slotPrice(wallet.Slots + 1)
			if price and (not item or price < item.price) then
				return "slot", { name = `case {wallet.Slots + 1}`, price = price }
			end
		end
		return kind, item
	end

	-- Cette méthode permet de savoir si la réserve paie une boulette.
	local function canTreat(): boolean
		return options.collect and purse >= Upgrades.boulettePrice(player.collection.bought)
	end

	-- Cette méthode permet de mettre dans les cases vides ceux qui attendent, lorsqu'il est chez lui.
	local function fillTeam()
		for slot, id in player.collection.team do
			local _, waiting = album()
			if id == "" and waiting then
				sim:equip(1, slot, waiting)
			end
		end
	end

	-- Cette méthode permet d'ouvrir une boulette, achetée ou offerte, et de noter ce qui en sort.
	local function open(isGift: boolean)
		local count = album()
		if isGift then
			sim:openGift(1)
		else
			purse -= Upgrades.boulettePrice(player.collection.bought)
			sim:buyBoulette(1)
		end
		table.insert(log.boulettes, { at = sim.now, isNew = album() > count, isGift = isGift })
		waitUntil = sim.now + OPEN_SECONDS + (options.hesitation or 0)
		readUntil = waitUntil
	end

	-- Cette méthode permet d'avancer le joueur simulé vers un point ; renvoie vrai à l'arrivée, et sa direction.
	local function walk(x: number, z: number): (boolean, number, number)
		local dx, dz = x - player.x, z - player.z
		local length = math.sqrt(dx * dx + dz * dz)
		local stride = (options.walkSpeed or WALK_SPEED) * dt
		if length <= stride then
			player.x, player.z = x, z
			return true, 0, heading
		end
		player.x += dx / length * stride
		player.z += dz / length * stride
		return false, dx / length, dz / length
	end

	-- Cette méthode permet de trouver le jeton ou la flaque qu'il va ramasser : le plus proche de ceux qu'il a remarqués ; l'encre seulement
	-- s'il a de la place.
	local function litter()
		local best, bestDistance = nil, DETOUR
		for _, drop in if options.monsters == "ignore" then {} else player.drops do
			local lasts = if drop.kind == "spill" then Balance.monsters.spillSeconds else Balance.monsters.lootSeconds
			local isInk = drop.kind == "spill" or drop.kind == "ink"
			local isWanted = not isInk or wallet.Ink < Wallet.capacity(wallet)
			local distance = math.sqrt((drop.x - player.x) ^ 2 + (drop.z - player.z) ^ 2)
			if isWanted and drop.untilAt - sim.now <= lasts - NOTICE and distance < bestDistance then
				best, bestDistance = drop, distance
			end
		end
		return best
	end

	-- Cette méthode permet de choisir le dessin suivant : le plus proche que personne n'a commencé, sinon le plus proche ;
	-- une fois sur trois, une zone du grand dessin.
	local function choose()
		choices += 1
		local wantsBig = choices % 3 == 0
		local best, bestScore = nil, math.huge
		for _, item in player.page.items do
			if Page.isAlive(item) then
				local score = math.sqrt((item.x - player.x) ^ 2 + (item.z - player.z) ^ 2)
				if Page.isFresh(item, sim.now) then
					score += 40
				end
				if
					options.loud
					and (item.x - SPEAKERS.x) ^ 2 + (item.z - SPEAKERS.z) ^ 2 > Balance.perks.speakers.radius ^ 2
				then
					score += 60
				end
				if wantsBig and not item.zone then
					score += 1000
				elseif hasQuests and player.page.wantedKinds and table.find(player.page.wantedKinds, item.kind) then
					score -= 60
				end
				if score < bestScore then
					best, bestScore = item, score
				end
			end
		end
		return best
	end

	-- Cette méthode permet de savoir si la quête en cours mérite de quitter la page : "color" (son décor, l'encre est là),
	-- "visit" (elle est à accepter ou à rendre) ou nil.
	local function errand(): string?
		local quests = player.quests
		if not hasQuests or not quests.isOpen or player.pagesTurned < QUESTS_FROM_PAGE or player.page.turnAt then
			return nil
		elseif quests.isReady or not quests.isAccepted then
			return "visit"
		end
		local cost = Balance.scenery[quests.quest.goal.scenery or ""]
		if not cost then
			return nil
		end
		return if cost.ink and wallet.Ink >= cost.ink then "color" else nil
	end

	-- Cette méthode permet de savoir si le joueur a dans ses pots de quoi finir le prochain décor qu'il veut ; renvoie son nom.
	local function affordable(): string?
		local id = options.decor and options.decor[nextDecor]
		local state = id and player.scenery[Layout.SCENERY_INDEX[id]]
		-- Une quête pas encore ouverte n'occupe pas son encre
		local quest = hasQuests and player.quests.quest
		local isWaiting = quest and not player.quests.isOpen
		local isFree = (not quest or isWaiting) and #log.purchases > boughtBefore
		return if state and isFree and wallet.Ink >= Balance.scenery[id].ink - state.spent then id else nil
	end

	for _ = 1, minutes * 60 / dt do
		if options.idle then
			player.x, player.z = 0, 6
		elseif mode == "paint" and sim.now >= readUntil and litter() then
			local drop = litter()
			walk(drop.x, drop.z)
		elseif sim.now < waitUntil then
			-- hésitation simulée : le joueur regarde sans rien faire
		elseif mode == "paint" then
			-- Sa part faite, il laisse la troupe finir : assez pour qu'elle y arrive avant que la peinture sèche
			local share = if options.finisher then 1 else math.max(0.3, 0.8 - 0.15 * #player.scribbles)
			if target and (not Page.isAlive(target) or target.painted >= leaveAt) then
				target = nil
				local lost = options.lost or 0
				waitUntil = sim.now + (sim.now - startedAt) * lost / (1 - lost)
			end
			local leaving = errand()
			if leaving then
				mode, target = leaving, nil
				coloring = if leaving == "color" then player.quests.quest.goal.scenery else nil
			elseif not target and sim.now >= waitUntil then
				startedAt = sim.now
				target = choose()
				leaveAt = if target then target.painted + (target.work - target.painted) * share else 0
			end
			local dirX, dirZ = 0, heading
			if target then
				local arrived
				arrived, dirX, dirZ = walk(target.x, target.z + Balance.stroke.offset)
				if arrived then
					dirX, dirZ = 0, -1
				end
			end
			if sim.now >= nextStroke and sim.now >= waitUntil then
				nextStroke = sim.now + Upgrades.strokeInterval(wallet.BrushNotch)
				sim:stroke(1, player.x, player.z, dirX, dirZ)
			end
			local _, wanted = nextPurchase()
			local worth = wallet.Coins - purse + wallet.Ink * Balance.workshop.coinsPerInk * Balance.testCoinMultiplier
			local enough = (wanted and worth >= wanted.price or canTreat()) and sim.now - paintingSince > 90
			if mode == "paint" and (wallet.Ink >= Wallet.capacity(wallet) or enough) then
				coloring = affordable()
				mode = if coloring then "color" else "return"
				-- De quoi acheter : à l'atelier ; sinon, à la cuve la plus proche
				local mustShop = wanted and worth >= wanted.price or canTreat()
				local hasBus = player.scenery[Layout.SCENERY_INDEX.bus].fill >= 1 and not options.noBus
				vat = if mustShop then "home" else Layout.nearestVat(player.x, player.z, hasBus, player.workshop)
				target = nil
				waitUntil = sim.now + (options.hesitation or 0)
			end
		elseif mode == "color" then
			local index = Layout.SCENERY_INDEX[coloring :: string]
			local spot = Layout.SCENERY[index]
			if walk(spot.x, spot.z + spot.radius + Balance.stroke.offset) and sim.now >= nextStroke then
				nextStroke = sim.now + Upgrades.strokeInterval(wallet.BrushNotch)
				sim:stroke(1, player.x, player.z, 0, -1)
			end
			if player.quests.isReady then
				mode = "visit"
			elseif player.scenery[index].fill >= 1 then
				if options.decor and coloring == options.decor[nextDecor] then
					table.insert(log.colored, { id = coloring, at = sim.now })
					nextDecor, boughtBefore = nextDecor + 1, #log.purchases
				end
				-- Sinon, un décor de quête rendu sur place : celui qui le demandait est à deux pas
				mode = "paint"
				waitUntil = sim.now + (options.hesitation or 0)
			end
		elseif mode == "visit" then
			local quest = player.quests.quest
			local npc = quest and Story.place(quest.npc, quest.id)
			if not quest or not player.quests.isOpen or (player.quests.isAccepted and not player.quests.isReady) then
				mode = "paint"
				waitUntil = sim.now + (options.hesitation or 0)
			elseif not Story.canTalk(quest.npc, quest.id, player.x, player.z, -4) then
				-- Jusque devant lui, comme un joueur : l'invite apparaît un peu avant
				walk(npc.x, npc.z)
			else
				local isReady = player.quests.isReady
				sim:talk(1, if isReady then "finish" else "accept", quest.id)
				waitUntil = sim.now + READ_SECONDS * #(if isReady then quest.thanks else quest.offer)
				readUntil = waitUntil
			end
		elseif mode == "return" then
			local spot = if vat == "bus" then Layout.BUS_POUR else Layout.workshop(player.workshop)
			-- Le bord du disque suffit
			walk(spot.x, spot.z)
			if Layout.inside({ x = spot.x, z = spot.z, radius = spot.radius - 1 }, player.x, player.z) then
				mode = "pour"
				log.returns += 1
			end
		elseif mode == "pour" then
			if wallet.Ink == 0 then
				if vat == "home" then
					fillTeam()
				end
				-- On n'achète rien au bus : il repart aussitôt peindre
				mode = if vat == "bus" then "paint" else "shop"
				paintingSince = sim.now
			end
		elseif mode == "shop" then
			local kind, item = nextPurchase()
			if kind and wallet.Coins - purse >= item.price then
				local stand = Layout.STANDS[if kind == "slot" then "scribble" else kind]
				if walk(stand.x, stand.z) then
					if kind == "slot" then
						sim:buySlot(1)
					else
						sim:buy(1, kind)
					end
					table.insert(log.purchases, { name = item.name, kind = kind, at = sim.now })
					waitUntil = sim.now + (options.hesitation or 0)
				end
			elseif canTreat() then
				if walk(Layout.DISPENSER.x, Layout.DISPENSER.z - 4) then
					open(false)
				end
			elseif player.slices > 0 then
				-- Une pizza l'attend : il rentre à pied, en passant par le camion
				local truck = Layout.SCENERY[Layout.SCENERY_INDEX.truck]
				walk(truck.x, truck.z)
				if player.slices > 0 then
					paintingSince = sim.now
				end
			else
				-- Il retourne peindre : le dessin le plus proche est au bord de la page
				mode = "paint"
				paintingSince = sim.now
			end
		end
		if options.maxed or options.drain then
			wallet.Ink = 0
		end
		sim:step(dt)
		if gear and player.page.turnAt then
			player.page.number = gear.page - 1
		end
		if options.collect and player.quests.done[TREAT_QUEST] then
			purse += math.max(wallet.Coins - coinsBefore, 0) * TREAT
		end
		coinsBefore = wallet.Coins
		local giftAt = options.gifts and options.gifts[gifted + 1]
		if giftAt and sim.now >= giftAt * 60 and mode == "paint" then
			gifted += 1
			Collection.give(player.collection)
		end
		if #player.collection.gifts > 0 and mode == "paint" then
			open(true)
		end
		sim:drainEvents()
		player.page:drainChanges()
		if options.onStep then
			options.onStep(sim, player, mode, dt)
		end
	end

	local ink = player.stats.ink
	log.player = player
	log.found = album()
	log.stats = player.stats
	log.total = ink.brush + ink.scribble + ink.rain + ink.move
	-- Tout ce qu'il a gagné, en pièces, encre des pots comprise (sans achat : `gear`)
	log.income = wallet.Coins + wallet.Ink * Balance.workshop.coinsPerInk
	log.troopShare = (log.total - ink.brush) / math.max(log.total, 1)
	return log
end

return Bot
