-- Joueur simulé : va de dessin en dessin, en commence un, le laisse à sa troupe dès qu'elle peut le finir, puis passe au
-- suivant ; un tiers du temps il avance le grand dessin. Il rentre pots pleins, ou après 1 min 30 de peinture dès que son
-- encre suffit au prochain achat, et achète le moins cher de ce que vendent les zones ouvertes, dans une seule boutique par retour. Puis il choisit une page (`ROUNDS`) et
-- s'y rend par les vrais passages : pont, rampes, escalier, et les lance-pierres à l'aller ; il rentre à pied. Après sa première page, il fait les quêtes de ceux qu'il croise : il va les
-- accepter, les fait, revient les rendre, et lit ce qu'on lui dit (`READ_SECONDS`). Il ouvre aussitôt les boulettes qu'elles offrent.
-- Sert aux tests de rythme et à `lune run tools/pace.luau`. Il joue sans temps mort : un débutant est plus lent.
local Bot = {}

-- Pages où il va, tour à tour, selon la plus haute zone ouverte : surtout les plus riches, et un détour par le bas de temps en temps
local ROUNDS = {
	downtown = { "first", "first", "skatepark", "first", "alley" },
	docks = { "quay", "deck", "first", "quay", "skatepark" },
	fair = { "bigtop", "ghosts", "bigtop", "deck", "ghosts", "first" },
	hill = { "hill", "nest", "hill", "bigtop", "nest", "first" },
	deep = { "tongue", "reef", "tongue", "hill", "reef", "first" },
}
-- Les lieux se suivent en ligne ; entre deux voisins, le passage : { son bout du côté du premier, son bout du côté du second }
local LINE = { "deck", "docks", "downtown", "fair", "hill", "nest" }
-- Le fond de la mer est à part, au bout d'une impasse qui part des quais : sous la vanne, puis la rampe
local DEEP, DOCKS = 7, 2
local SLUICEWAY = { { 8, -176 }, { 8, -188 }, { 8, -242 } }
local PASSAGES = {
	{ { 74, -153 }, { 65, -153 }, { 65, -107 } },
	{ { 8, -106 }, { 8, -86 } },
	{ { 188, 60 }, { 252, 60 } },
	{ { 320, -58 }, { 320, -132 } },
	{ { 268, -150 }, { 234, -150 } },
}
-- Avec le planeur, il rentre de la colline en volant : le bord d'où il saute, du nid puis de la prairie ; il se replie à tant de studs de sa cuve
local RIMS = { [6] = { 200, -146 }, [5] = { 240, -134 } }
local FOLD = 7
-- Lieux des quêtes : elles commencent après cette page (premiere-heure.md, simulation du document)
local QUESTS_FROM_PAGE = 1
-- Collection (`collect`), comme dans la simulation du document : part des pièces mise de côté pour les boulettes à partir de
-- cette quête (sans quêtes : après autant de pages qu'elle en demande), et secondes pour en ouvrir une
local TREAT, TREAT_QUEST, TREAT_PAGES, OPEN_SECONDS = 0.25, "sketPages", 2, 4
-- Secondes pour lire une réplique et appuyer : une douzaine de mots, un enfant en lit deux à trois par seconde
local READ_SECONDS = 4
-- Studs dont il se détourne, d'un lieu à l'autre, pour vérifier une cachette qu'il connaît (`explores`) : une sur deux
local HUNT = 90
-- Secondes pour remarquer ce qui tombe au sol, et studs jusqu'où il se détourne pour le prendre ; sa flaque après un KO, il va la chercher où qu'elle soit
local NOTICE, DETOUR = 0.8, 30
-- Secondes qu'un enfant met à réagir à un coup annoncé
local REACT = 0.4

-- Cette méthode permet de jouer `minutes` minutes et de renvoyer les mesures de la partie ;
-- options : `idle` (reste immobile sans peindre), `seed`, `hesitation` (secondes perdues par trajet et achat), `maxed`
-- (tout l'équipement dès le départ, pots vidés sur place : compare des gains sans les trajets), `drain` (pots vidés sur
-- place seulement), `finisher` (finit tout lui-même, sans jamais compter sur sa troupe), `walkSpeed`, `lost` (part du temps
-- de peinture perdue : marche ratée, coup dans le vide), `onStep` (appelée après chaque pas : partie, joueur, activité, durée), `noQuests`, `troop` (cases dès le départ),
-- `noBus` (il ne verse jamais au bus), `noColors` (la couleur des dessins n'appelle personne), `collect` (achète aussi cases au-delà de la 4e et boulettes), `gifts`
-- (minutes où il reçoit une boulette offerte de plus, pour les quêtes qui n'existent pas encore), `treat` (part de ses pièces gardée pour les
-- boulettes, TREAT par défaut), `decor` (noms des décors qu'il colorie, dans
-- l'ordre : une fois les quêtes rendues, un au plus entre deux achats, quand il allait rentrer et que son encre paie le suivant),
-- `loud` (peint du côté du mur d'enceintes tant qu'il y a de quoi), `given` (décors déjà coloriés, sans
-- rien payer : mesure ce que rend chacun), `gear` ({ brush, notch, pot, page, team, tail } : équipement et équipe fixes, page toujours aussi dure, sans achat
-- ni quête, trajets compris : compare des gains), `monsters` (par défaut, il continue de peindre et va ramasser jetons et flaques ;
-- "ignore" : il ne ramasse que ce qu'il traverse ; "none" : aucun monstre), `dodge` (part des coups annoncés dont il s'écarte ; la moitié par
-- défaut), `big` (toujours ce grand dessin, pour les comparer ; "mix" : comme en jeu),
-- `stand` (avec `gear`, toutes portes ouvertes : il ne peint que cette page, et rentre verser par les vrais passages), `fields` (ces pages seulement : il reste sur la première, et y revient si la baleine l'en chasse), `tune(loader)` (change des réglages avant la partie), `stays` (il ne
-- quitte jamais la première page du jeu), `explores` (il cherche les trombones, voit Smudge, fait ses commandes et les quêtes d'ExploreQuests, sauf celle de
-- la rampe des quais : il ne saute pas ; sinon, il ignore tout cela), `bias(dessin)` (studs de détour en plus ou en moins pour ce dessin : tools/pocket),
-- `seeks` (genre de dessin qu'il cherche avant tout ; il le finit lui-même, sauf `shares` : il en commence plusieurs, la troupe finit), `rests` ({ every, lasts } : sur
-- la page, il lâche tout pendant `lasts` secondes toutes les `every` ; `onStep` reçoit alors l'activité "rest"), `city` ({ [bâtiment] = étages déjà
-- finis }, dans la cité du ciel), `tour` (il vit dans la cité et y fait sa tournée : tests/lib/Tour ; activité "tour"), `climbs` (partie entière : la porte de
-- la cité ouverte, il peint le haricot, monte, fait la même tournée avec les quêtes de Loopy et la Cloud Shop, et redescend faire ses achats en ville ; activités
-- "bean" et "climb"), `hunts` (un mini-boss est là : il lâche ses dessins et le frappe au
-- pinceau, de plus loin que ses coups ; un coup de pinceau sur `lost` rate). Mesures ajoutées : `log.walked` ([minute] = part du temps à marcher d'un lieu à l'autre), `log.fields`
-- ([page] = secondes à y peindre), `log.zones` ([zone] = instant de son ouverture), `log.city` (étages finis, haricot compris : { id, floor, at }).
function Bot.play(loader, minutes: number, options)
	options = options or {}
	local Balance = loader:require("src/shared/Balance")
	local Characters = loader:require("src/shared/Characters")
	local Clips = loader:require("src/shared/Clips")
	local Rules = loader:require("src/server/Clips")
	local Sling = loader:require("src/shared/Sling")
	local Fields = loader:require("src/shared/Fields")
	local Layout = loader:require("src/shared/Layout")
	local Upgrades = loader:require("src/shared/Upgrades")
	local Zones = loader:require("src/shared/Zones")
	local Story = loader:require("src/shared/Story")
	local Page = loader:require("src/server/Page")
	local Health = loader:require("src/server/Health")
	local Collection = loader:require("src/server/Collection")
	local Quests = loader:require("src/server/Quests")
	local Wallet = loader:require("src/server/Wallet")
	local Sim = loader:require("src/server/Sim")
	local City = loader:require("src/shared/City")
	local Sky = loader:require("src/shared/Sky")

	local SPEAKERS = Layout.SCENERY[Layout.SCENERY_INDEX.speakers]

	-- Générateur congruentiel : même graine, même partie
	local seed = options.seed or 1
	local function random(): number
		seed = (seed * 1103515245 + 12345) % 2147483648
		return seed / 2147483648
	end

	-- Ses esquives ont leur propre hasard : elles ne changent pas le reste de la partie
	local dodgeSeed = seed * 31 + 7
	-- Cette méthode permet de décider si le joueur voit venir un coup annoncé.
	local function willDodge(): boolean
		dodgeSeed = (dodgeSeed * 1103515245 + 12345) % 2147483648
		return dodgeSeed / 2147483648 < (options.dodge or 0.5)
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
		wallet.TailTier = gear.tail or 0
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
	if options.city then
		for id, floors in options.city do
			player.city[id] = { floors = floors, spent = 0 }
		end
		loader:require("src/server/City").sync(player)
		sim:syncTroop(player)
	end
	if options.troop then
		wallet.Slots = options.troop
		sim:syncTroop(player)
	end
	local mode, heading, target, leaveAt, choices = "paint", -1, nil, 0, 0
	local stand = options.stand
	local roams = (hasQuests or stand ~= nil) and not options.stays and not options.fields
	-- Page où il va peindre, et rang de son prochain choix ; boutique de ce retour-ci ; passages qui restent à prendre, et fin d'un vol
	local bound, round, tripShop = "first", 0, nil
	local route: any, flyUntil = nil, 0
	-- Zones où il a déjà mis les pieds : il connaît alors leur lance-pierres
	local visited = { downtown = true }
	if stand then
		for _, zone in Zones.LIST do
			player.zones[zone.id], visited[zone.id] = true, true
		end
		bound = stand
	end
	-- Personnage qu'il va voir
	local host: string? = nil
	-- Cuve où il va verser : la plus proche. Une case achetée au kiosque se remplit au prochain passage chez soi
	local vat = "home"
	local paintingSince, startedAt = 0, 0
	-- Cette méthode permet de lire un palier du joueur simulé lorsqu'il consulte le catalogue.
	local function tierOf(name: string): number
		return wallet[Upgrades.FIELDS[name]]
	end
	local log = {
		purchases = {},
		returns = 0,
		waits = 0,
		boulettes = {},
		colored = {},
		walked = {},
		fields = {},
		zones = {},
		city = {},
	}
	-- Sa tournée dans la cité du ciel, et la même tant qu'il est en ville, une fois monté (`climbs`)
	local tour: any, sky: any = nil, nil
	-- Boutique de la cité : il n'y va que par sa tournée
	local CLOUD = "cloud"
	-- Décor qu'il va colorier, et rang du prochain qu'il veut
	local coloring: string?, nextDecor, boughtBefore = nil, 1, 0
	-- Pièces mises de côté pour les boulettes, et boulettes de `gifts` déjà reçues
	local purse, coinsBefore, gifted = 0, 0, 0
	-- Il finit de lire ce qu'on lui dit, ou d'ouvrir sa boulette, avant d'aller ramasser quoi que ce soit
	local readUntil = 0
	-- Pauses de `rests` : fin de celle en cours, et début de la prochaine
	local restUntil, nextRest = 0, if options.rests then options.rests.every else math.huge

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
		local kind, item = Upgrades.cheapest(tierOf, function(shop)
			return shop ~= CLOUD and Zones.canShop(player.zones, shop) and (tripShop == nil or tripShop == shop)
		end)
		local canKiosk = tripShop == nil or tripShop == Upgrades.KIOSK
		if options.collect and canKiosk and wallet.Slots >= #Upgrades.LISTS.scribble and album() > wallet.Slots then
			local price = Upgrades.slotPrice(wallet.Slots + 1)
			if price and (not item or price < item.price) then
				return "slot", { name = `case {wallet.Slots + 1}`, price = price, shop = Upgrades.KIOSK }
			end
		end
		return kind, item
	end

	-- Cette méthode permet de trouver le prochain article de la Cloud Shop, le moins cher ; nil tant que l'étage qui la porte n'est pas peint.
	local function nextCloud(): (string?, any)
		if not sky or player.city.castle.floors < 3 then
			return nil, nil
		end
		return Upgrades.cheapest(tierOf, function(shop)
			return shop == CLOUD
		end)
	end

	-- Cette méthode permet de savoir s'il reste autre chose que des boulettes à acheter, dans toutes les boutiques ouvertes.
	local function hasOther(): boolean
		if nextCloud() then
			return true
		end
		local kept = tripShop
		tripShop = nil
		local _, item = nextPurchase()
		tripShop = kept
		return item ~= nil
	end

	-- Cette méthode permet de savoir s'il peut payer une boulette : avec sa réserve, ou avec tout ce qu'il a quand il n'y a plus rien d'autre à acheter.
	local function canTreat(): boolean
		return options.collect
			and (tripShop == nil or tripShop == Upgrades.KIOSK)
			and wallet.Coins >= Upgrades.boulettePrice(player.collection.copies)
			and (purse >= Upgrades.boulettePrice(player.collection.copies) or not hasOther())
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
			purse = math.max(purse - Upgrades.boulettePrice(player.collection.copies), 0)
			sim:buyBoulette(1)
		end
		table.insert(log.boulettes, { at = sim.now, isNew = album() > count, isGift = isGift })
		waitUntil = sim.now + OPEN_SECONDS + (options.hesitation or 0)
		readUntil = waitUntil
	end

	-- Cette méthode permet d'avancer le joueur simulé tout droit vers un point ; renvoie vrai à l'arrivée, et sa direction.
	local function step(x: number, z: number): (boolean, number, number)
		local dx, dz = x - player.x, z - player.z
		local length = math.sqrt(dx * dx + dz * dz)
		local stride = (options.walkSpeed or Upgrades.walkSpeed(wallet.ShoeTier)) * dt
		if length <= stride then
			player.x, player.z = x, z
			return true, 0, heading
		end
		player.x += dx / length * stride
		player.z += dz / length * stride
		return false, dx / length, dz / length
	end

	-- Cette méthode permet de situer un point parmi les lieux de LINE ; renvoie son rang.
	local function placeOf(x: number, z: number): number
		for _, ground in Layout.TERRACES do
			local isIn = math.abs(x - ground.x) <= ground.halfX and math.abs(z - ground.z) <= ground.halfZ
			if isIn and (ground.id == "containers" or ground.id == "nest") then
				return if ground.id == "nest" then 6 else 1
			end
		end
		local zone = Layout.zoneAt(x, z)
		if zone == "deep" then
			return DEEP
		elseif zone then
			return table.find(LINE, zone) :: number
		end
		-- Sur le pont, ou sur la rampe de la colline
		return if x < 200 then (if z > Layout.RIVER.z then 3 else 2) elseif z > -95 then 4 else 5
	end

	-- Cette méthode permet de tracer un trajet d'un lieu à un autre : les points où passer, et { sling } là où l'on se fait catapulter.
	local function plan(from: number, to: number)
		local points = {}
		-- Cette méthode permet d'ajouter les passages d'un lieu à un autre, à pied.
		local function onFoot(first: number, last: number)
			for at = first, last - (if last > first then 1 else -1), if last > first then 1 else -1 do
				if last > first then
					for _, point in PASSAGES[at] do
						table.insert(points, point)
					end
				else
					local passage = PASSAGES[at - 1]
					for index = #passage, 1, -1 do
						table.insert(points, passage[index])
					end
				end
			end
		end
		if from == DEEP then
			for index = #SLUICEWAY, 1, -1 do
				table.insert(points, SLUICEWAY[index])
			end
			from = DOCKS
		end
		local last = if to == DEEP then DOCKS else to
		if from <= 3 and last >= 4 and visited[LINE[math.min(last, 5)]] then
			onFoot(from, 3)
			table.insert(points, { sling = if last == 4 then "toFair" else "toHill" })
			onFoot(math.min(last, 5), last)
		else
			onFoot(from, last)
		end
		if to == DEEP then
			table.move(SLUICEWAY, 1, #SLUICEWAY, #points + 1, points)
		end
		return points
	end

	-- Cette méthode permet de préparer sa tournée ; `set` : { make = Tour.new, order, sells, home, until }.
	local function newTour(set): any
		return set.make({
			loader = loader,
			sim = sim,
			player = player,
			step = step,
			order = set.order,
			sells = set.sells,
			home = set.home,
			hesitation = options.hesitation,
			reads = READ_SECONDS,
			-- Seulement dans une partie entière : ce qui l'appelle en ville, et son prochain achat là-haut
			errands = if options.climbs
				then {
					wantsTown = function(): boolean
						local _, item = nextPurchase()
						return item ~= nil and wallet.Coins - purse >= item.price or canTreat()
					end,
					nextCloud = function(): (string?, any)
						local kind, item = nextCloud()
						if kind and wallet.Coins - purse >= item.price then
							return kind, item
						end
						return nil, nil
					end,
					buy = function(kind: string, item)
						if sim:buy(1, kind) then
							table.insert(
								log.purchases,
								{ name = item.name, kind = kind, shop = item.shop, at = sim.now }
							)
						end
					end,
				}
				else nil,
		})
	end
	if options.tour then
		-- Il y commence
		loader:require("src/server/City").complete(player, "bean")
		player.x, player.z = Sky.START.x, Sky.START.z
		tour = newTour(options.tour)
	end

	-- Cette méthode permet d'avancer le joueur simulé vers un point, par les passages du monde ; renvoie vrai à l'arrivée, et sa direction.
	local function walk(x: number, z: number): (boolean, number, number)
		if tour then
			return tour:walk(x, z)
		end
		if options.fields then
			return step(x, z)
		end
		local goal = placeOf(x, z)
		if not route or route.goal ~= goal then
			local here = placeOf(player.x, player.z)
			route = { goal = goal, points = if here == goal then {} else plan(here, goal) }
		end
		local point = route.points[1]
		if not point then
			if placeOf(player.x, player.z) ~= goal then
				route = nil
			end
			return step(x, z)
		end
		local sling = if point.sling then Sling.find(point.sling) else nil
		local arrived, dirX, dirZ = step(if sling then sling.x else point[1], if sling then sling.z else point[2])
		if arrived then
			table.remove(route.points, 1)
			if sling then
				assert(sim:sling(1, sling.id), sling.id)
				local land = Sling.landing(sling)
				player.x, player.z, flyUntil = land.X, land.Z, sim.now + Sling.PULL + Sling.FLIGHT
			end
		end
		return false, dirX, dirZ
	end

	-- Cette méthode permet de choisir la page où il va peindre : celle que demande une quête une fois sur deux, sinon la suivante de sa ronde.
	local function pickField()
		if not roams or stand then
			return
		end
		round += 1
		local top = "downtown"
		for _, zone in Zones.LIST do
			top = if player.zones[zone.id] and ROUNDS[zone.id] then zone.id else top
		end
		-- Avant son troisième achat, il ne connaît que le parc
		bound = if #log.purchases < 3 then "first" else ROUNDS[top][(round - 1) % #ROUNDS[top] + 1]
		-- Cette méthode permet de lui faire choisir la page que demande une quête, ou une commande de Smudge.
		local function follow(entry)
			local where = entry.quest.goal.where or {}
			local field = if where.field
				then where.field
				elseif where.monster == "eraser" or entry.quest.goal.stat == "pagesTurned" then "first"
				elseif where.monster == "clown" then "bigtop"
				elseif where.monster == "sharpener" then "nest"
				elseif where.monster == "crab" then "quay"
				elseif where.monster == "punch" or where.kind == "oyster" then "reef"
				elseif entry.quest.goal.on == "sneeze" then "tongue"
				elseif where.kind == "train" then "ghosts"
				elseif where.kind == "octopus" then "deck"
				else nil
			-- Une porte fermée l'arrête : la quête attend, il peint ailleurs
			local page = if field then Fields.find(field) else nil
			if page and player.zones[page.zone] and not entry.isReady then
				bound = field
			end
		end
		for _, entry in if round % 2 == 0 then player.quests.active else {} do
			follow(entry)
		end
		local order = player.clips.orders.active.order
		if options.explores and round % 2 == 0 and order then
			follow(order)
		end
	end

	-- Cette méthode permet de trouver le jeton ou la flaque qu'il va ramasser : le plus proche de ceux qu'il a remarqués ; l'encre seulement
	-- s'il a de la place.
	local function litter()
		local best, bestDistance = nil, DETOUR
		local isIgnoring = options.monsters == "ignore"
		for _, drop in if isIgnoring then {} else player.drops do
			local isPuddle = drop.kind == "spill"
			local lasts = if isPuddle then Balance.health.spillSeconds else Balance.monsters.lootSeconds
			local isInk = isPuddle or drop.kind == "ink"
			local isWanted = not isInk or wallet.Ink < Wallet.capacity(wallet)
			local distance = math.sqrt((drop.x - player.x) ^ 2 + (drop.z - player.z) ^ 2)
			distance = if isPuddle then math.min(distance, DETOUR - 1) else distance
			-- Dans la cité, pas d'une île à l'autre : pots vides, il n'a plus de quoi peindre la route
			if tour and not tour:isNear(drop.x, drop.z) then
				continue
			end
			if isWanted and drop.untilAt - sim.now <= lasts - NOTICE and distance < bestDistance then
				best, bestDistance = drop, distance
			end
		end
		return best
	end

	-- Son vol en planeur : où il va, et sa hauteur ; nil : à pied
	local soaring: any = nil

	-- Cette méthode permet de rentrer verser depuis la colline : marcher jusqu'au bord, sauter, puis planer. Le serveur juge ce vol comme un vrai ; renvoie
	-- faux s'il n'y a pas de quoi voler d'ici.
	local function goHomeByAir(x: number, z: number): boolean
		local rim = RIMS[placeOf(player.x, player.z)]
		if wallet.GliderTier == 0 or not rim or options.fields then
			return false
		end
		if step(rim[1], rim[2]) then
			-- Le saut, une demi-seconde
			player.y = Layout.groundAt(player.x, player.z) + 6
			local dx, dz = x - player.x, z - player.z
			assert(sim:request(1, "glide", true, math.atan2(dx, dz)), "vol refusé")
			soaring = { x = x, z = z, y = player.y, readyAt = sim.now + 0.5 }
			route = nil
		end
		return true
	end

	-- Cette méthode permet d'avancer d'un pas dans son vol ; arrivé, il se replie et tombe à côté de sa cuve.
	local function soar()
		if sim.now < soaring.readyAt then
			return
		end
		local dx, dz = soaring.x - player.x, soaring.z - player.z
		local length = math.sqrt(dx * dx + dz * dz)
		if soaring.isDown then
			soaring.y -= 40 * dt
			player.y = soaring.y
			if soaring.y <= Layout.groundAt(player.x, player.z) then
				soaring, player.y = nil, nil
			end
			return
		end
		soaring.y -= Balance.glide.sink * dt
		player.x += dx / length * Balance.glide.speed * dt
		player.z += dz / length * Balance.glide.speed * dt
		player.y = soaring.y
		if length < FOLD or soaring.y <= Layout.groundAt(player.x, player.z) + 0.2 then
			sim:request(1, "glide", false)
			soaring.isDown = true
		end
	end

	local hunted: any = nil

	-- Cette méthode permet de trouver la cachette garnie qu'il va vérifier en chemin : une qu'il connaît, tout près et au même endroit.
	local function quarry(): any
		-- Décidé, il y va : sinon il hésiterait au bord d'une page
		if hunted and (player.clips.spots[hunted.id] or 1) <= 0 then
			return hunted
		end
		local best, bestDistance = nil, HUNT
		for index, spot in if options.explores then Clips.SPOTS else {} do
			local isKnown = index % 2 == 1 and (player.clips.spots[spot.id] or 1) <= 0
			local distance = math.sqrt((spot.x - player.x) ^ 2 + (spot.z - player.z) ^ 2)
			if isKnown and distance < bestDistance and placeOf(spot.x, spot.z) == placeOf(player.x, player.z) then
				best, bestDistance = spot, distance
			end
		end
		return best
	end

	-- Cette méthode permet de faire à Smudge une seule chose de ce qui attend : rendre, accepter, acheter un calque ; renvoie ses répliques à lire, ou nil.
	local function dealWithSmudge(isTrying: boolean): number?
		local quest, entry = Quests.current(player.quests, "smudge")
		local order = player.clips.orders.active.order
		if quest and (not entry or entry.isReady) then
			return if isTrying or sim:talk(1, if entry then "finish" else "accept", quest.id) then 2 else nil
		elseif order and order.isReady or not order and player.clips.offer then
			return if isTrying or sim:talk(1, if order then "finish" else "accept", "order") then 2 else nil
		elseif player.clips.count >= Clips.sheet.price and player.clips.sheets == 0 then
			return if isTrying or Rules.request(sim, 1, "buy", "sheet") then 1 else nil
		end
		return nil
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
				score += if options.bias then options.bias(item) else 0
				if options.seeks and item.kind == options.seeks then
					score -= if options.shares and Page.isFresh(item, sim.now) then 1000 else 2000
				elseif wantsBig and not item.zone then
					score += 1000
				elseif hasQuests and player.page:isWanted(item.kind) then
					score -= 60
				end
				if score < bestScore then
					best, bestScore = item, score
				end
			end
		end
		return best
	end

	-- Cette méthode permet de savoir s'il passe à côté d'une quête : celles d'ExploreQuests, sauf s'il explore.
	local function isIgnored(quest): boolean
		return quest ~= nil and quest.isExtra == true and (not options.explores or quest.id == "sketPipe")
	end

	-- Cette méthode permet de savoir si une quête mérite de quitter la page, auprès de quelqu'un du même coin (ou de n'importe où, `isAnywhere`) :
	-- "color" (son décor, l'encre est là), "visit" (elle est à accepter ou à rendre), et le personnage ; ou nil.
	local function errand(isAnywhere: boolean): (string?, string?)
		if tour or not hasQuests or player.pagesTurned < QUESTS_FROM_PAGE or player.page.turnAt then
			return nil, nil
		end
		local book, here = Quests.book(player.quests), placeOf(player.x, player.z)
		for _, npc in { "sket", "pigeon", "mamie", "zaza", "rocky", "bob" } do
			local quest, entry = Quests.current(player.quests, npc)
			if isIgnored(quest) or quest and Quests.isWaiting(player.quests, quest) then
				continue
			end
			local spot = Story.place(npc, book)
			local isNear = isAnywhere or placeOf(spot.x, spot.z) == here
			if not quest or not isNear or not Zones.allows(player.zones, spot.x, spot.z) then
				continue
			elseif not entry or entry.isReady then
				return "visit", npc
			end
			local cost = Balance.scenery[quest.goal.scenery or ""]
			if cost and cost.ink and wallet.Ink >= cost.ink then
				return "color", npc
			end
		end
		return nil, nil
	end

	-- Cette méthode permet de trouver un personnage de la ville à qui rendre une quête finie, lorsqu'il redescend de la cité ; nil : aucun. Ceux qui n'ont
	-- qu'une quête à proposer ne comptent pas, et ne cachent pas les suivants.
	local function creditor(): string?
		for _, entry in player.quests.active do
			local npc = entry.quest.npc
			local spot = Story.place(npc, Quests.book(player.quests))
			if
				entry.isReady
				and npc ~= "loopy"
				and not isIgnored(entry.quest)
				and Zones.allows(player.zones, spot.x, spot.z)
			then
				return npc
			end
		end
		return nil
	end

	-- Cette méthode permet de savoir si le joueur a dans ses pots de quoi finir le prochain décor qu'il veut ; renvoie son nom.
	local function affordable(): string?
		local id = options.decor and options.decor[nextDecor]
		local state = id and player.scenery[Layout.SCENERY_INDEX[id]]
		-- Une quête qui demande un décor passe d'abord
		local isFree = #log.purchases > boughtBefore
		for _, entry in player.quests.active do
			isFree = isFree and (entry.isReady or not entry.quest.goal.scenery)
		end
		return if state and isFree and wallet.Ink >= Balance.scenery[id].ink - state.spent then id else nil
	end

	-- Cette méthode permet de trouver le mini-boss que le joueur va frapper (`hunts`).
	local function prey()
		for _, monster in if options.hunts then player.page.monsters or {} else {} do
			local isUp = monster.state == "chase" or monster.state == "windup"
			if monster.species.isBoss and isUp and not monster.lostAt then
				return monster
			end
		end
		return nil
	end

	-- Cette méthode permet de se tenir juste hors de portée d'un monstre, et de le frapper.
	local function strikeAt(monster)
		local dx, dz = monster.x - player.x, monster.z - player.z
		local length = math.max(math.sqrt(dx * dx + dz * dz), 0.01)
		local gap = length - monster.radius
		if gap > 6 then
			step(player.x + dx / length * (gap - 6), player.z + dz / length * (gap - 6))
		end
		if sim.now >= nextStroke then
			nextStroke = sim.now + Upgrades.strokeInterval(wallet.BrushNotch)
			-- Raté : il peint dans le vide, à l'opposé
			dodgeSeed = (dodgeSeed * 1103515245 + 12345) % 2147483648
			local way = if dodgeSeed / 2147483648 < (options.lost or 0) then -1 else 1
			sim:stroke(1, player.x, player.z, dx / length * way, dz / length * way)
		end
	end

	-- Cette méthode permet de trouver le monstre dont le joueur s'écarte : il arme un coup qui le toucherait, et il l'a vu venir.
	local function threat()
		for _, monster in player.page.monsters or {} do
			if monster.state == "windup" then
				if monster.seenAt ~= monster.hitAt then
					monster.seenAt, monster.isSeen, monster.reactAt = monster.hitAt, willDodge(), sim.now + REACT
				end
				local gap = math.sqrt((player.x - monster.x) ^ 2 + (player.z - monster.z) ^ 2) - monster.radius
				local isClose = gap <= Balance.monsters.reach + Balance.monsters.slack + 1
				if monster.isSeen and isClose and sim.now >= monster.reactAt then
					return monster
				end
			end
		end
		return nil
	end

	local wasDown = false
	for _ = 1, minutes * 60 / dt do
		local beforeX, beforeZ = player.x, player.z
		if sim.now >= nextRest and mode == "paint" and player.page:covers(player.x, player.z) then
			restUntil = sim.now + options.rests.lasts
			nextRest = restUntil + options.rests.every
		end
		local isResting = sim.now < restUntil
		if wasDown and not player.downUntil then
			-- Réveillé chez lui : il refait son chemin
			route, target, waitUntil = nil, nil, sim.now + (options.hesitation or 0)
			if tour then
				flyUntil, mode = tour:revive(), "tour"
			end
			soaring = nil
		end
		wasDown = player.downUntil ~= nil
		-- Le serveur le suit depuis son atelier
		Health.trusts(player, sim.now, player.x, player.z)
		local foe = threat()
		if isResting then
			-- les bras ballants : seul ce qui est déjà lancé continue
		elseif options.idle then
			player.x, player.z =
				if options.fields then options.fields[1].x else 0, if options.fields then options.fields[1].z else 6
		elseif wasDown then
			-- à terre : il ne fait rien
		elseif soaring then
			soar()
		elseif foe then
			-- Droit à l'opposé du monstre, sans lâcher son dessin des yeux
			local dx, dz = player.x - foe.x, player.z - foe.z
			local length = math.max(math.sqrt(dx * dx + dz * dz), 0.01)
			step(player.x + dx / length * 10, player.z + dz / length * 10)
		elseif sim.now < flyUntil then
			-- en l'air : il ne fait rien d'autre
		elseif prey() then
			strikeAt(prey())
		elseif mode == "tour" then
			if tour:step() then
				mode, bound, paintingSince = "paint", tour.field, sim.now
			end
		elseif mode == "paint" and sim.now >= readUntil and litter() then
			local drop = litter()
			walk(drop.x, drop.z)
		elseif
			(hunted or mode == "return" or mode == "paint" and not player.page:covers(player.x, player.z, 6))
			and quarry()
		then
			hunted = quarry()
			walk(hunted.x, hunted.z)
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
			local leaving, npc = errand(false)
			local field = if options.fields then options.fields[1] else Fields.find(bound)
			-- Il n'est pas encore sur la page où il allait, ou la baleine l'en a chassé
			local isAway = if options.fields
				then player.page.field ~= field
				else roams and field ~= nil and not Fields.covers(field, player.x, player.z, 4)
			if leaving then
				mode, target, host = leaving, nil, npc
				coloring = if leaving == "color" then Quests.current(player.quests, npc :: string).goal.scenery else nil
			elseif isAway and field and not player.welcome then
				target = nil
				local edgeX = math.clamp(player.x, field.x - field.halfX + 2, field.x + field.halfX - 2)
				local edgeZ = math.clamp(player.z, field.z - field.halfZ + 2, field.z + field.halfZ - 2)
				walk(edgeX, edgeZ)
			elseif not target and sim.now >= waitUntil then
				startedAt = sim.now
				target = choose()
				share = if target and target.kind == options.seeks and not options.shares then 1 else share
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
			local sold = Balance.workshop.coinsPerInk * (1 + Wallet.sellBonus(wallet)) * Balance.testCoinMultiplier
			-- Le haricot l'attend : son encre est pour lui, pas pour la cuve
			local isGrowing = options.climbs ~= nil
				and player.zones[Sky.ID] == true
				and not City.isDone(player.city, "bean")
			local worth = wallet.Coins - purse + (if isGrowing then 0 else wallet.Ink * sold)
			local enough = not tour
				and (wanted and worth >= wanted.price or canTreat())
				and sim.now - paintingSince > 90
			if mode == "paint" and (wallet.Ink >= Wallet.capacity(wallet) or enough) then
				coloring = affordable()
				-- De quoi colorier ce qu'une quête demande, où que ce soit : il y va avant de verser
				local leaving, npc = errand(true)
				if leaving == "color" then
					host = npc
					coloring = Quests.current(player.quests, npc :: string).goal.scenery
				end
				mode = if tour then "tour" elseif coloring then "color" elseif isGrowing then "bean" else "return"
				-- De quoi acheter : à l'atelier ; sinon, à la cuve la plus proche
				local mustShop = wanted and worth >= wanted.price or canTreat()
				local hasBus = player.scenery[Layout.SCENERY_INDEX.bus].fill >= 1 and not options.noBus
				tripShop = nil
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
			local _, asked = Quests.current(player.quests, host or "")
			if asked and asked.isReady then
				mode = "visit"
			elseif player.scenery[index].fill >= 1 then
				if options.decor and coloring == options.decor[nextDecor] then
					table.insert(log.colored, { id = coloring, at = sim.now })
					nextDecor, boughtBefore = nextDecor + 1, #log.purchases
				end
				-- Sinon, un décor de quête rendu sur place : celui qui le demandait est à deux pas
				mode = "paint"
				waitUntil = sim.now + (options.hesitation or 0)
			elseif wallet.Ink == 0 then
				-- Un monstre lui en a fait perdre en route : il lui en manque un peu, il retourne en chercher
				mode = "paint"
				waitUntil = sim.now + (options.hesitation or 0)
			end
		elseif mode == "bean" then
			local bean = Sky.SITES.bean
			if City.isDone(player.city, "bean") then
				mode = "climb"
			elseif wallet.Ink == 0 then
				-- Les ateliers sont à deux pas : il y dépense ce qu'il a, sans rien verser
				mode, tripShop = "shop", nil
			elseif walk(bean.x, bean.z + bean.halfZ + Balance.stroke.offset) and sim.now >= nextStroke then
				nextStroke = sim.now + Upgrades.strokeInterval(wallet.BrushNotch)
				sim:stroke(1, player.x, player.z, 0, -1)
			end
		elseif mode == "climb" then
			if walk(Sky.LEAF.x, Sky.LEAF.z) then
				sim:request(1, "lift", "up")
			end
		elseif mode == "visit" then
			local quest, entry = Quests.current(player.quests, host :: string)
			local book = Quests.book(player.quests)
			if
				not quest
				or isIgnored(quest)
				or Quests.isWaiting(player.quests, quest)
				or (entry and not entry.isReady)
				or (sky and not entry)
			then
				-- Descendu de la cité, il repasse par les boutiques : on vient de le payer, et quelqu'un d'autre l'attend peut-être
				mode = if sky then "shop" else "paint"
				waitUntil = sim.now + (options.hesitation or 0)
			elseif not Story.canTalk(quest.npc, book, player.x, player.z, -4) then
				-- Jusque devant lui, comme un joueur : l'invite apparaît un peu avant
				local spot = Story.place(quest.npc, book)
				walk(spot.x, spot.z)
			else
				local isReady = entry ~= nil
				sim:talk(1, if isReady then "finish" else "accept", quest.id)
				waitUntil = sim.now + READ_SECONDS * #(if isReady then quest.thanks else quest.offer)
				readUntil = waitUntil
			end
		elseif mode == "smudge" then
			local smudge = Layout.CHARACTERS.smudge
			if not Story.canTalk("smudge", {}, player.x, player.z, -4) then
				walk(smudge.x, smudge.z)
			else
				local lines = dealWithSmudge(false)
				waitUntil = sim.now + READ_SECONDS * (lines or 0)
				readUntil = waitUntil
				mode = if lines then "smudge" else "paint"
			end
		elseif mode == "riddle" then
			local order = player.clips.orders.active.order
			if order and not order.isReady then
				local spot = Clips.BY_ID[order.quest.spot]
				walk(spot.x, spot.z)
			else
				mode = "paint"
			end
		elseif mode == "return" then
			local spot = if vat == "bus" then Layout.BUS_POUR else Layout.workshop(player.workshop)
			-- Le bord du disque suffit
			if vat == "bus" or not goHomeByAir(spot.x, spot.z) then
				walk(spot.x, spot.z)
			end
			if Layout.inside({ x = spot.x, z = spot.z, radius = spot.radius - 1 }, player.x, player.z) then
				mode = "pour"
				log.returns += 1
			end
		elseif mode == "pour" then
			if wallet.Ink == 0 then
				if vat == "home" then
					fillTeam()
					for _, id in if options.explores then player.collection.team else {} do
						if Rules.request(sim, 1, "stick", id) then
							break
						end
					end
				end
				-- On n'achète rien au bus : il repart aussitôt peindre
				mode = if vat == "bus" then "paint" else "shop"
				paintingSince = sim.now
				if mode == "paint" then
					pickField()
				end
			end
		elseif mode == "shop" then
			local kind, item = nextPurchase()
			if kind and wallet.Coins - purse >= item.price then
				local counter = Layout.SHOPS[item.shop].counter
				if walk(counter.x, counter.z) then
					tripShop = item.shop
					if kind == "slot" then
						sim:buySlot(1)
					else
						sim:buy(1, kind)
					end
					table.insert(log.purchases, { name = item.name, kind = kind, shop = item.shop, at = sim.now })
					waitUntil = sim.now + (options.hesitation or 0)
				end
			elseif canTreat() then
				if walk(Layout.DISPENSER.x, Layout.DISPENSER.z - 4) then
					tripShop = Upgrades.KIOSK
					open(false)
				end
			elseif player.slices > 0 and player.beatStacks == 0 and sim.now >= player.beatRestUntil then
				-- Une pizza l'attend : il rentre à pied, en passant par le camion
				local truck = Layout.SCENERY[Layout.SCENERY_INDEX.truck]
				walk(truck.x, truck.z)
				if player.slices > 0 then
					paintingSince = sim.now
				end
			elseif sky and tripShop then
				-- Descendu exprès : il fait le tour des boutiques
				tripShop = nil
			elseif sky then
				-- Il remonte, après avoir rendu ce qui est fait ; il n'accepte plus rien en ville
				host = creditor()
				mode = if host then "visit" else "climb"
			else
				-- Il retourne peindre, en passant voir ceux qui l'attendent
				local leaving, npc = errand(true)
				mode, host = if leaving == "visit" then "visit" else "paint", npc
				local order = player.clips.orders.active.order
				if mode == "paint" and options.explores and dealWithSmudge(true) then
					mode = "smudge"
				elseif mode == "paint" and options.explores and order and order.quest.spot and not order.isReady then
					mode = "riddle"
				end
				paintingSince, tripShop = sim.now, nil
				pickField()
			end
		end
		if options.maxed or options.drain then
			wallet.Ink = 0
		end
		sim:step(dt)
		for id in player.zones do
			log.zones[id] = log.zones[id] or sim.now
		end
		visited[Layout.zoneAt(player.x, player.z) or "downtown"] = true
		-- À pied (ou en l'air) d'un lieu à un autre : tout ce qui n'est pas marcher en peignant
		local isMoving = player.x ~= beforeX or player.z ~= beforeZ or sim.now < flyUntil
		local isOnPage = player.page:covers(player.x, player.z, 6)
		local minute = math.floor(sim.now / 60) + 1
		log.walked[minute] = (log.walked[minute] or 0)
			+ (if isMoving and (mode ~= "paint" or not isOnPage) then dt / 60 else 0)
		if mode == "paint" and isOnPage then
			log.fields[player.page.field.id] = (log.fields[player.page.field.id] or 0) + dt
		end
		-- Dans sa tournée, une page sans grand dessin reste à son premier numéro, comme en vrai
		local isHarder = not tour or player.page.field.big ~= nil
		if stand and isHarder and player.page.number ~= gear.page and not player.page.turnAt then
			-- Il y arrive : une page aussi avancée que `gear` le dit
			player.page.number = gear.page
			player.page:layout(sim.now, player.x, player.z)
		end
		if gear and player.page.turnAt then
			player.page.number = gear.page - 1
		end
		-- Sans quêtes, personne ne lui montre les boulettes : il découvre le kiosque seul, au même moment du jeu
		local knowsBalls = if options.noQuests
			then player.pagesTurned >= TREAT_PAGES
			else player.quests.done[TREAT_QUEST]
		if options.collect and knowsBalls then
			purse += math.max(wallet.Coins - coinsBefore, 0) * (options.treat or TREAT)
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
		for _, event in sim:drainEvents() do
			if event.type == "sneeze" and event.flies then
				-- Il s'envole : le client de son joueur le porterait jusque-là
				player.x, player.z, flyUntil = event.toX, event.toZ, sim.now + event.seconds
				route, target = nil, nil
			elseif event.type == "caught" then
				player.x, player.z, flyUntil = event.toX, event.toZ, sim.now + event.seconds
				target = nil
				if tour then
					tour:land()
					mode = "tour"
				end
			elseif event.type == "lift" and event.ok then
				player.x, player.z, flyUntil = event.toX, event.toZ, sim.now + event.seconds
				route, target = nil, nil
				if event.way == "down" then
					tour, mode, tripShop = nil, "shop", nil
					fillTeam()
				else
					sky = sky or tour or newTour(options.climbs)
					tour, mode = sky, "tour"
					tour:arrive()
				end
			elseif event.type == "city" and event.result == "finish" then
				table.insert(log.city, { id = event.id, floor = event.floor, at = sim.now })
				-- Il relâche le bouton, et choisit de payer la suite
				sim:request(1, "release")
			end
		end
		player.page:drainChanges()
		if options.onStep then
			options.onStep(sim, player, if isResting then "rest" else mode, dt)
		end
		if tour and (options.tour or options.climbs)["until"] and tour.rank > #tour.order then
			break
		end
	end

	local ink = player.stats.ink
	-- `sky` : la partie peut finir pendant qu'il est en ville
	log.player, log.tour, log.minutes = player, tour or sky, sim.now / 60 + dt
	log.found = album()
	log.stats = player.stats
	log.total = ink.brush + ink.scribble + ink.rain + ink.move
	-- Tout ce qu'il a gagné, en pièces, encre des pots comprise (sans achat : `gear`)
	log.income = wallet.Coins + wallet.Ink * Balance.workshop.coinsPerInk
	log.troopShare = (log.total - ink.brush) / math.max(log.total, 1)
	return log
end

return Bot
