-- Simulation complète d'une partie, sans service Roblox : le serveur l'alimente (positions, coups de pinceau) et
-- transmet ses événements aux clients ; les tests Lune la font tourner avec un joueur simulé.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local ServerScriptService = game:GetService("ServerScriptService")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Balance = require(Shared:WaitForChild("Balance"))
local Boost = require(Shared:WaitForChild("Boost"))
local CityData = require(Shared:WaitForChild("City"))
local Drawings = require(Shared:WaitForChild("Drawings"))
local Fields = require(Shared:WaitForChild("Fields"))
local Layout = require(Shared:WaitForChild("Layout"))
local Road = require(Shared:WaitForChild("Road"))
local Sling = require(Shared:WaitForChild("Sling"))
local Story = require(Shared:WaitForChild("Story"))
local Upgrades = require(Shared:WaitForChild("Upgrades"))
local Zones = require(Shared:WaitForChild("Zones"))

local Server = ServerScriptService:WaitForChild("Server")
local Brush = require(Server:WaitForChild("Brush"))
local City = require(Server:WaitForChild("City"))
local Clips = require(Server:WaitForChild("Clips"))
local Collection = require(Server:WaitForChild("Collection"))
local Drops = require(Server:WaitForChild("Drops"))
local Glider = require(Server:WaitForChild("Glider"))
local Grumble = require(Server:WaitForChild("Grumble"))
local Haul = require(Server:WaitForChild("Haul"))
local Health = require(Server:WaitForChild("Health"))
local Monsters = require(Server:WaitForChild("Monsters"))
local Moves = require(Server:WaitForChild("Moves"))
local Page = require(Server:WaitForChild("Page"))
local Paving = require(Server:WaitForChild("Paving"))
local Perks = require(Server:WaitForChild("Perks"))
local Pocket = require(Server:WaitForChild("Pocket"))
local Purchases = require(Server:WaitForChild("Purchases"))
local Quests = require(Server:WaitForChild("Quests"))
local Scenery = require(Server:WaitForChild("Scenery"))
local Sneeze = require(Server:WaitForChild("Sneeze"))
local Stride = require(Server:WaitForChild("Stride"))
local Troop = require(Server:WaitForChild("Troop"))
local Wallet = require(Server:WaitForChild("Wallet"))
local Workshops = require(Server:WaitForChild("Workshops"))

local Sim = {}
Sim.__index = Sim

-- Temps au moins entre deux demandes d'un client : aucun joueur ne clique plus vite, un client modifié si
local ASK_SECONDS = 0.15
-- Événement qui répond à une demande, quand il n'a pas le nom de l'action
local ANSWERS = { gift = "boulette", charge = "store", flyPour = "store" }
-- Pages ouvertes d'avance : tours de rangement par pas de simulation, pour tout le serveur (environ 1 ms sur la plus grande page)
local OPENING_ROUNDS = 8

-- Cette méthode permet de démarrer une partie vide lorsque le serveur se lance ; `fields` remplace les pages du jeu dans les tests.
function Sim.new(random: () -> number, fields: { Fields.Field }?)
	if fields then
		Layout.setSheets(fields :: any)
	end
	local self = setmetatable({
		now = 0,
		random = random,
		players = {},
		events = {},
		fields = fields or Fields.LIST,
		-- Qui occupe quel atelier (Workshops)
		workshops = Workshops.new(),
		-- La route du ciel, commune à tous (Paving)
		road = Road.new(),
	}, Sim)
	Layout.setRoad(function(x: number, z: number): boolean
		return self.road:holds(x, z, self.now)
	end)
	return self
end

-- Cette méthode permet de donner son atelier à un joueur dès qu'il se connecte, avant même sa sauvegarde : c'est là qu'il apparaît.
-- Renvoie son numéro ; 0 : la place commune.
function Sim:claim(id: number): number
	return Workshops.claim(self.workshops, id)
end

-- Cette méthode permet de rendre l'atelier d'un joueur qui s'en va, même en plein chargement.
function Sim:release(id: number)
	Workshops.release(self.workshops, id)
end

-- Cette méthode permet de noter un événement à transmettre aux clients lorsqu'il se passe quelque chose de visible ; la
-- quête de son joueur en tient compte. `field` : la page où est ce joueur, dont `index` numérote les dessins.
function Sim:emit(event)
	table.insert(self.events, event)
	local player = self.players[event.playerId]
	if player then
		event.field = player.page.field.id
		Pocket.notify(self, player, event)
		Quests.notify(player.quests, event)
		Clips.notify(self, player, event)
		Grumble.notify(self, player, event)
	end
end

-- Cette méthode permet de récupérer puis d'oublier les événements lorsque le serveur les envoie.
function Sim:drainEvents()
	local events = self.events
	self.events = {}
	return events
end

-- Cette méthode permet d'accueillir un joueur avec son premier gribouillis lorsqu'il rejoint le serveur.
function Sim:addPlayer(id: number)
	local home = Page.new(self.random, self.fields[1])
	local workshop = self:claim(id)
	local shop = Layout.workshop(workshop)
	local player = {
		id = id,
		x = shop.x,
		z = shop.spawn,
		-- Hauteur de ses pieds, relevée par le serveur ; nil : ceux d'un joueur posé au sol (les tests)
		y = nil,
		-- Numéro de son atelier (Layout.WORKSHOPS), 0 : la place commune
		workshop = workshop,
		-- Zones ouvertes, pour toujours (Zones), et gribouillis différents trouvés
		zones = Zones.new(),
		found = 0,
		-- Zones dont il a vu la scène d'ouverture : elle ne se rejoue jamais (voir Sim:see)
		seen = {},
		wallet = Wallet.new(),
		-- Ce qu'il a acheté en Robux
		store = Purchases.new(),
		collection = Collection.new(),
		-- Ses pages, par `id` de Fields, créées à la première visite ; `page` : celle où il est, ou la dernière quittée, seule à vivre ;
		-- `home` : la première, celle de l'accueil ; `savedPages` : celles de sa sauvegarde, pour les rouvrir à leur niveau
		pages = { [home.field.id] = home },
		page = home,
		home = home,
		-- Celle qui se prépare avant sa visite, pour qu'on la voie de loin (voir stepOpening), et vrai quand toutes sont ouvertes
		opening = nil,
		isWorldOpen = false,
		savedPages = {},
		scenery = Scenery.new(),
		pagesTurned = 0,
		quests = Quests.new(),
		-- Grands dessins finis au moins une fois : leur affiche est sur le mur
		posters = {},
		-- Accueil d'un nouveau joueur, jusqu'à son premier coup de pinceau sur un dessin ; `since` : instant où il voit la
		-- page, `step` : aides déjà données
		welcome = { since = nil, step = 0 },
		-- Position au pas précédent, et fin du dernier saut de rampe
		lastX = shop.x,
		lastZ = shop.spawn,
		boostUntil = 0,
		boostSpeed = 0,
		-- Fin de son vol au lance-pierres : les pages qu'il survole ne deviennent pas la sienne
		flyingUntil = 0,
		-- Son vol en planeur, jusqu'à ce qu'il se pose ; nil : aucun (Glider)
		glide = nil,
		scribbles = {},
		-- Pluies de la page courante
		rains = home.rains,
		-- Fête : crans de vitesse, et sa fin ; puis le calme, jusqu'à `beatRestUntil` : `isQuiet`, aucune boombox sur ses pages (Page.isQuiet)
		beatStacks = 0,
		beatUntil = 0,
		beatRestUntil = 0,
		isQuiet = false,
		-- D'où vient la dernière fête : "truck" (pizza), ou "" (boombox)
		beatSource = "",
		-- Coups partis qui n'ont pas encore touché leurs dessins (ceux de la page courante), et cri de Zippy (voir Moves)
		strikes = home.strikes,
		hasteUntil = -math.huge,
		hastePace = 0,
		hasteBy = nil,
		-- Pinceau géant jusque-là, et le gribouillis à qui il le doit (Méduz)
		wideUntil = -math.huge,
		wideBy = nil,
		-- Sa peinture sèche lentement jusque-là, et le gribouillis à qui il le doit (Ouate)
		dampUntil = -math.huge,
		dampBy = nil,
		-- Sa baleine (voir Sneeze)
		sneeze = Sneeze.new(),
		-- Nouvelle page à qui le château d'eau doit son averse (voir Perks.onPage)
		showerOn = nil,
		-- Parts de pizza qui attendent au comptoir du camion
		slices = 0,
		-- Jetons et flaques à ramasser (voir Drops), et combien il y en a eu ; un monstre ne peut plus le toucher jusqu'à `safeUntil`
		drops = {},
		dropCount = 0,
		safeUntil = 0,
		nextStrokeAt = 0,
		nextAskAt = 0,
		nextTalkAt = 0,
		toldFastAt = -1,
		lastStrokeAt = -math.huge,
		-- Dernière fois que son pinceau a vraiment peint : allumé dans le vide, il ne compte pas
		lastPaintAt = -math.huge,
		-- Mesures de rythme : premier coup, premier retour, premier achat, encre par origine, temps sans rien à peindre
		stats = {
			ink = { brush = 0, scribble = 0, rain = 0, move = 0 },
			-- [gribouillis] = nombre de coups faits
			moves = {},
			effects = { beat = 0, rain = 0, pizza = 0, shower = 0 },
			lost = 0,
			doubles = 0,
			pops = 0,
			pageTurns = {},
			-- Monstres venus, battus, repartis, secondes de l'apparition à la mort, coups reçus, KO (de toute cause), encre laissée en flaque
			-- puis reprise, butin ramassé, et vie enlevée par origine
			monsters = {
				came = 0,
				beaten = 0,
				left = 0,
				fought = 0,
				hits = 0,
				kos = 0,
				spilled = 0,
				recovered = 0,
				coins = 0,
				ink = 0,
				boulettes = 0,
				hurt = { brush = 0, scribble = 0, move = 0 },
			},
			-- Éternuements, vols, et ce qu'il a ramassé de leurs jetons
			sneeze = { count = 0, flown = 0, coins = 0, ink = 0 },
			-- Vols en planeur, et fois où le nuage l'a ramené
			glides = { count = 0, caught = 0 },
			quests = {},
			onPage = 0,
			blank = 0,
			blankRun = 0,
			blankLongest = 0,
			turning = 0,
		},
	}
	Health.setup(player, player.x, player.z)
	Paving.setup(player)
	City.setup(player)
	Grumble.setup(player)
	Haul.setup(player)
	Clips.join(player)
	self.players[id] = player
	self:syncTroop(player)
	return player
end

-- Cette méthode permet de commencer l'accueil lorsqu'un nouveau joueur voit enfin la page : le crayon la trace sous ses
-- yeux, en commençant par un crâne devant lui. Sans effet sur un joueur qui revient.
function Sim:arrive(id: number)
	local player = self.players[id]
	if player then
		player.store.isHere = true
	end
	if player and player.welcome and not player.welcome.since then
		player.welcome.since = self.now
		player.home:layout(self.now, player.x, player.z, Layout.welcomeAt(player.workshop))
	end
end

-- Cette méthode permet de préparer une page qu'un joueur n'a jamais visitée, au niveau que dit sa sauvegarde ; ses dessins ne sont pas posés.
function Sim:newPage(player, field: Fields.Field)
	local page = Page.open(self.random, field)
	local saved = player.savedPages[field.id]
	page.number = if saved then saved.turned + 1 else 1
	if field.big then
		-- Pas un de ceux qu'il a déjà sous les yeux ailleurs, tant qu'il en reste d'autres
		local seen = table.clone(player.posters)
		for _, other in player.pages do
			seen[other.big] = seen[other.big] or other.field.big ~= nil
		end
		page.big = if saved and Page.offers(field, saved.big)
			then saved.big
			else Page.pickBig(seen, player.page.big, self.random, field)
	end
	return page
end

-- Cette méthode permet de poser les dessins d'une page neuve et de la donner à son joueur.
function Sim:openPage(player, page)
	page.demands = Quests.wanted(player.quests)
	page.isQuiet = player.isQuiet
	page:layout(self.now, player.x, player.z)
	player.pages[page.field.id] = page
	player.opening = nil
end

-- Cette méthode permet d'ouvrir d'avance, un peu à chaque pas, les pages que les joueurs n'ont pas encore visitées : de loin, on y voit déjà
-- les dessins qu'on y trouvera. Un seul joueur à la fois.
function Sim:stepOpening()
	for _, player in self.players do
		if player.isWorldOpen then
			continue
		end
		local page = player.opening
		for _, field in if page then {} else self.fields do
			-- Une zone en chantier n'a pas de pages, sauf pour qui y est déjà entré : le panneau d'essai mène à la cité du ciel
			local isThere = not Zones.isComing(field.zone) or player.zones[field.zone] == true
			if not player.pages[field.id] and isThere then
				page = self:newPage(player, field)
				player.opening = page
				break
			end
		end
		if not page then
			player.isWorldOpen = true
		elseif page:prepare(OPENING_ROUNDS) then
			self:openPage(player, page)
			page:finishDrawing(self.now)
			page:pause(self.now)
		end
		return
	end
end

-- Cette méthode permet de changer la page courante lorsque le joueur entre sur une autre : celle qu'il quitte se fige avec ses coups
-- et ses pluies, la troupe lâche ses dessins et le suit.
function Sim:stepField(player)
	if self.now < player.flyingUntil then
		return
	end
	local field = Fields.current(self.fields, player.page.field, player.x, player.z, Sim.feet(player), function(one)
		return one.zone == nil or player.zones[one.zone] == true and CityData.allows(player.city, one.x, one.z)
	end)
	self:enterField(player, field)
end

-- Cette méthode permet de donner au joueur une autre page à farmer lorsqu'il y entre, ou qu'un décor l'y appelle ; rien si c'est déjà la sienne.
function Sim:enterField(player, field: Fields.Field)
	if field == player.page.field then
		return
	end
	Monsters.quit(self, player)
	for _, scribble in player.scribbles do
		Stride.release(scribble)
		scribble.mode = "done"
	end
	player.page:pause(self.now)
	local page = player.pages[field.id]
	if page then
		page:resume(self.now, #player.scribbles)
	else
		page = player.opening
		if not page or page.field ~= field then
			page = self:newPage(player, field)
		end
		self:openPage(player, page)
	end
	player.page, player.strikes, player.rains = page, page.strikes, page.rains
	-- Le client change de page à cet événement : tout ce qui le suit parle de la nouvelle
	self:emit({ type = "field", playerId = player.id })
	for _, rain in page.rains do
		local delay = math.max(rain.nextAt - self.now, 0)
		local seconds = math.max(rain.untilAt - self.now - delay, 0) + Balance.rain.lead
		self:emit({
			type = "rain",
			playerId = player.id,
			x = rain.x,
			z = rain.z,
			seconds = seconds,
			delay = delay,
			isBack = true,
		})
	end
end

-- Cette méthode permet de laisser les pages quittées finir ce qui se redessine, vues de loin.
function Sim:driftPages(player)
	for _, page in player.pages do
		if page ~= player.page and not page.isStill then
			page:drift(self.now, #player.scribbles, player.x, player.z)
		end
	end
end

-- Cette méthode permet d'oublier un joueur, ses pages et sa troupe lorsqu'il quitte le serveur ; son atelier se libère.
function Sim:removePlayer(id: number)
	self.players[id] = nil
	self:release(id)
end

-- Cette méthode permet de connaître la marche d'un joueur (1 = pieds nus) selon ses chaussures : sa troupe le suit d'autant plus vite.
function Sim.stridePace(player): number
	return Upgrades.walkSpeed(player.wallet.ShoeTier) / Balance.walk
end

-- Cette méthode permet de connaître la hauteur des pieds d'un joueur : la vraie, sinon celle du sol sous lui.
function Sim.feet(player): number
	return player.y or Layout.groundAt(player.x, player.z)
end

-- Cette méthode permet d'ouvrir les zones que la collection d'un joueur mérite : la vitre de leur porte tombe, pour toujours. Événement
-- "zone" : `id`, et `need`, le chiffre de sa porte.
function Sim:stepZones(player)
	player.found = Collection.found(player.collection)
	for _, zone in Zones.open(player.zones, player.found) do
		self:emit({ type = "zone", playerId = player.id, id = zone.id, need = zone.need })
	end
end

-- Cette méthode permet de noter qu'un joueur a vu s'ouvrir la zone `zoneId`, quand son écran le dit ; faux si elle est inconnue ou encore fermée.
function Sim:see(id: number, zoneId: any): (boolean, string?)
	local player = self.players[id]
	if not player or type(zoneId) ~= "string" or not Zones.BY_ID[zoneId] then
		return false, "unknown"
	elseif not player.zones[zoneId] then
		return false, "closed"
	end
	player.seen[zoneId] = true
	return true, nil
end

-- Cette méthode permet de mettre la troupe à jour lorsqu'une case, l'équipe, les étoiles ou le moulin changent : ceux qui restent
-- continuent leur travail, les autres lâchent le leur.
function Sim:syncTroop(player)
	Collection.fill(player.collection, player.wallet.Slots)
	local windmill = CityData.bonus(player.city, "crew")
	local old, troop = {}, {}
	for _, scribble in player.scribbles do
		old[scribble.id] = scribble
	end
	for slot, id in player.collection.team do
		if id ~= "" then
			local scribble = old[id] or Troop.new(id, slot, player.x, player.z)
			old[id] = nil
			scribble.index, scribble.power = slot, Collection.power(player.collection, id) + windmill
			table.insert(troop, scribble)
		end
	end
	for _, scribble in old do
		Stride.release(scribble)
	end
	player.scribbles = troop
end

-- Cette méthode permet de connaître la vitesse de la troupe (1 = normale) lorsque des boombox sont actives, que Zippy a hurlé ou qu'elle est en fête
-- (server/Purchases) : tout s'ajoute.
function Sim:troopPace(player): number
	local haste = if self.now < player.hasteUntil then player.hastePace else 0
	return 1 + player.beatStacks * Balance.beat.speedPerStack + haste + Purchases.pace(player)
end

-- Cette méthode permet de dire à toutes les pages d'un joueur si le crayon peut y tracer des boombox.
function Sim:setQuiet(player, isQuiet: boolean)
	player.isQuiet = isQuiet
	for _, page in player.pages do
		page.isQuiet = isQuiet
	end
end

-- Cette méthode permet d'accélérer la troupe de `stacks` crans lorsqu'une boombox est finie ou que des parts de pizza sont prises
-- (`source` "truck"). La première lance la fête ; les suivantes ne la rallongent pas. Renvoie faux, sans rien faire, pendant le calme.
function Sim:addBeat(player, x: number, z: number, stacks: number, source: string?): boolean
	if self.now < player.beatRestUntil then
		return false
	elseif player.beatStacks == 0 then
		player.beatUntil = self.now + Balance.beat.seconds
	end
	player.beatStacks = math.min(player.beatStacks + stacks, Balance.beat.maxStacks)
	player.beatSource = source or ""
	self:emit({ type = "beat", playerId = player.id, x = x, z = z, stacks = player.beatStacks, source = source })
	return true
end

-- Cette méthode permet de finir la fête à son heure : les boombox quittent les pages avec elle, et reviennent après le calme, d'autant plus
-- long que la fête était forte.
function Sim:stepBeat(player)
	if player.beatStacks > 0 and self.now >= player.beatUntil then
		-- Sket en attend trois à la fois : raté, on réessaie sans attendre davantage
		local rank = if player.page:isWanted("boombox") then 1 else player.beatStacks
		player.beatRestUntil = self.now + Balance.beat.rest[rank]
		player.beatStacks = 0
		self:setQuiet(player, true)
		for _, page in player.pages do
			page:hush(self.now, page == player.page)
		end
	elseif player.isQuiet and self.now >= player.beatRestUntil then
		self:setQuiet(player, false)
	end
end

-- Cette méthode permet de faire pleuvoir de la peinture autour d'un point, dans `delay` secondes ; `source` "tower" : la goutte
-- vient du château d'eau ; "shop" : averse achetée. `lasts` : sa durée, celle d'une bombe sinon ; `isQuiet` : la suite d'une averse, sans rien annoncer.
function Sim:addRain(player, x: number, z: number, delay: number, source: string?, lasts: number?, isQuiet: boolean?)
	local seconds = lasts or Balance.rain.seconds
	local startAt = self.now + delay
	local untilAt = startAt + seconds - Balance.rain.lead
	table.insert(player.rains, { x = x, z = z, untilAt = untilAt, nextAt = startAt })
	self:emit({
		type = "rain",
		playerId = player.id,
		x = x,
		z = z,
		seconds = seconds,
		delay = delay,
		source = source,
		isBack = if isQuiet then true else nil,
	})
end

-- Cette méthode permet de déclencher l'effet d'un dessin que le joueur a touché lorsqu'il vient d'être fini : boombox ou pluie de peinture.
function Sim:trigger(player, item)
	local effect = Drawings.KINDS[item.kind].effect
	if effect then
		player.stats.effects[effect] += 1
	end
	if effect == "beat" then
		self:addBeat(player, item.x, item.z, 1)
	elseif effect == "rain" then
		self:addRain(player, item.x, item.z, Balance.rain.lead)
	end
end

-- Cette méthode permet de tourner la page lorsque la dernière zone du grand dessin est finie : l'encre des dessins en
-- cours est rendue, et la page paie sa récompense en pièces, à la mesure de ses petits dessins.
function Sim:turnPage(player)
	for _, scribble in player.scribbles do
		Stride.release(scribble)
	end
	local big = player.page.big
	local isNew = not player.posters[big]
	player.posters[big] = true
	local crews = {}
	for _, item in player.page.items do
		if Page.isAlive(item) then
			table.insert(crews, item.crew)
		end
	end
	local owed = player.page:startTurn(self.now, player.posters)
	local refund = Wallet.addInk(player.wallet, owed)
	for _, crew in crews do
		-- Rien de commencé : rien à rendre
		self:payCrew(
			player,
			crew,
			if owed > 0 then refund / owed * player.page.inkPerWork / Balance.page.inkPerWork else 0
		)
	end
	player.stats.ink.brush += refund
	table.clear(player.rains)
	table.clear(player.strikes)
	player.pagesTurned += 1
	Perks.onTurn(player)
	-- `workOf` vaut encore pour la page finie : son numéro ne change qu'à l'arrivée de la suivante
	local ink = math.round(Balance.page.turnCoins * player.page:workOf("small") * player.page.inkPerWork)
	local coins = (ink * Balance.workshop.coinsPerInk + (player.page.field.prize or 0)) * Balance.testCoinMultiplier
	coins = Wallet.earn(player.wallet, coins)
	table.insert(player.stats.pageTurns, self.now)
	self:emit({ type = "turn", playerId = player.id, coins = coins, big = big })
	if isNew then
		self:emit({ type = "poster", playerId = player.id, id = big })
	end
end

-- Cette méthode permet de noter qui a peint `layers` couches d'un dessin. Pendant le cri de Zippy, ce que la troupe fait de plus
-- grâce à lui est à son nom.
function Sim:credit(player, item, layers: number, source: string, id: string)
	local crew, share = item.crew, 0
	if source == "scribble" and player.hasteBy and self.now < player.hasteUntil then
		share = player.hastePace / self:troopPace(player)
		crew[player.hasteBy] = (crew[player.hasteBy] or 0) + layers * share
	end
	crew[id] = (crew[id] or 0) + layers * (1 - share)
end

-- Cette méthode permet de mettre au compte de chaque gribouillis l'encre d'un dessin payé ; `kept` : la part qui n'a pas débordé.
function Sim:payCrew(player, crew: { [string]: number }, kept: number)
	for id, layers in crew do
		Collection.earn(player.collection, id, layers * Balance.page.inkPerWork * kept)
	end
end

-- Cette méthode permet de peindre un dessin d'un joueur et de le payer lorsqu'il est fini ; `source` vaut "brush",
-- "scribble", "rain" ou "move" ; `scribble` : le gribouillis qui peint, ou dont le coup peint ; son coup part s'il finit lui-même un
-- dessin que le joueur a touché. Renvoie vrai si le dessin vient d'être fini.
function Sim:paint(player, index: number, work: number, source: string, scribble: any?): boolean
	local item = player.page.items[index]
	local before = item.painted
	local dries, keeper = nil, nil
	if self.now < player.dampUntil then
		dries, keeper = Balance.moves.ouate.dries, player.dampBy
	end
	local ink, double = player.page:paint(index, work, source, self.now, dries, keeper)
	if scribble and item.painted > before then
		self:credit(player, item, item.painted - before, source, scribble.id)
	elseif source == "brush" and self.now < player.wideUntil then
		-- Ce que le pinceau géant pose de plus est au nom de qui l'a grossi
		local own = (item.painted - before) * (1 - 1 / Balance.moves.meduz.layers)
		item.crew[player.wideBy] = (item.crew[player.wideBy] or 0) + own
	end
	if source == "brush" then
		-- Il a compris le geste : l'accueil est fini
		player.welcome = nil
		player.lastPaintAt = if item.painted > before then self.now else player.lastPaintAt
	end
	if not ink then
		return false
	end
	local plain = ink
	ink = Pocket.finish(self, player, item, ink, double)
	local hasMove = Moves.isEarned(self, player, item, source, scribble)
	-- `due` : ce que vaut le dessin, coup compris ; `gained` : ce qui n'a pas débordé
	local due = if hasMove then Moves.pay(self, player, scribble, item, ink) else ink
	-- Un dessin doré (phare) ne se cumule ni avec le x7 de Radin, ni avec le panneau de Smudge : le plus grand compte
	local golden = City.gild(self, player, item, plain) or 0
	local isGold = golden > due
	if isGold then
		due, player.pocket.times = golden, nil
	end
	local gained = Wallet.addInk(player.wallet, due)
	-- La main du joueur d'abord : sans lui, une boombox ou une bombe éclate et paie, rien de plus
	local effect = if not item.zone and Page.isInHand(item, player, self.now)
		then Drawings.KINDS[item.kind].effect
		else nil
	local stats = player.stats
	-- Répartition mesurée par couches peintes ; le bonus de peinture fraîche revient à qui finit le dessin
	local kept = gained / due
	local worth = player.page:worth(item)
	local bonus = ink - worth
	local rate = kept * worth / (item.work * Balance.page.inkPerWork)
	for author, painted in item.by do
		stats.ink[author] += painted * Balance.page.inkPerWork * rate
	end
	stats.ink[source] += bonus * kept
	stats.ink[if isGold then source else "move"] += (due - ink) * kept
	self:payCrew(player, item.crew, rate)
	-- Le double revient à celui dont le coup a mouillé ce dessin, ou l'a gardé frais plus longtemps ; sinon à qui le finit
	local doubler = item.wetBy or self.now >= item.dryAt and item.keptBy or scribble and scribble.id
	if double and doubler then
		Collection.earn(player.collection, doubler, bonus * kept)
	end
	if hasMove and not isGold then
		Collection.earn(player.collection, scribble.id, (due - ink) * kept)
	end
	stats.lost += due - gained
	stats.pops += 1
	stats.firstPopAt = stats.firstPopAt or self.now
	if double then
		stats.doubles += 1
	end
	self:emit({
		type = "pop",
		playerId = player.id,
		index = index,
		kind = item.kind,
		ink = gained,
		double = double,
		-- Doré : il a payé Balance.city.goldTimes fois plus
		gold = if isGold then true else nil,
		-- Couleur du dessin (une zone n'en dit pas), et celle du gribouillis qui l'a fini : ce que regarde une quête
		color = if item.zone then nil else Page.inkOf(item),
		by = scribble and scribble.ink,
		source = source,
		full = gained < due,
		-- Qui fait son coup sur ce dessin (voir Moves), et l'effet qu'il déclenche
		move = if hasMove then scribble.id else nil,
		-- Qui l'a fini, si son joueur l'a commencé et peint encore ; même sans coup : Zippy souffle entre deux cris
		helper = if source == "scribble"
				and scribble
				and Page.isInHand(item, player, self.now)
			then scribble.id
			else nil,
		effect = effect,
	})
	Sneeze.tickle(self, player, item)
	if item.zone then
		if player.page:isComplete() then
			self:turnPage(player)
		end
	elseif effect then
		self:trigger(player, item)
	end
	if hasMove then
		Moves.start(self, player, scribble, item)
	end
	return true
end

-- Cette méthode permet de colorier le décor lorsqu'un coup de pinceau tombe à côté de la page, sur une silhouette.
function Sim:strokeScenery(player, tipX: number, tipZ: number)
	local index = Layout.sceneryAt(tipX, tipZ, Balance.sceneryReach)
	if not index then
		return
	end
	local result = Scenery.paint(player.scenery, index, player.wallet)
	if result ~= "done" then
		self:emit({ type = "scenery", playerId = player.id, index = index, result = result })
	end
	if result == "finish" then
		Perks.onFinish(self, player, Layout.SCENERY[index].id)
	end
end

-- Cette méthode permet d'appliquer un coup de pinceau demandé par un client lorsqu'il est plausible : cadence
-- respectée et position proche de celle que voit le serveur. Renvoie faux si le coup est refusé.
function Sim:stroke(id: number, x: number, z: number, dirX: number, dirZ: number): boolean
	local player = self.players[id]
	local length = math.sqrt(dirX * dirX + dirZ * dirZ)
	-- `not (a <= b)` écarte aussi les NaN envoyés par un client malveillant
	if not player or not (length > 0.01 and length < 10) or Health.isDown(player) then
		return false
	end
	-- Dans le ciel, ni sur une île ni sur la route : il n'est nulle part
	if not Paving.trusts(player, self.now) or Glider.isBusy(player) then
		return false
	end
	-- Mieux chaussé, il prend plus d'avance sur ce que voit le serveur
	local drift = Balance.stroke.maxDrift * Sim.stridePace(player)
	if self.now < player.boostUntil then
		drift += player.boostSpeed * Balance.boost.lagSeconds
	end
	if not ((x - player.x) ^ 2 + (z - player.z) ^ 2 <= drift ^ 2) then
		return false
	end
	if self.now < player.nextStrokeAt - Balance.stroke.earlyTolerance then
		return false
	end
	-- Ni depuis une zone fermée ou un étage qui n'est pas à lui, ni par-dessus leur bord
	if not City.allows(player, player.x, player.z) or not City.allows(player, x, z) then
		return false
	end
	player.nextStrokeAt = math.max(self.now, player.nextStrokeAt) + Upgrades.strokeInterval(player.wallet.BrushNotch)
	player.lastStrokeAt = self.now
	player.stats.startedAt = player.stats.startedAt or self.now

	dirX, dirZ = dirX / length, dirZ / length
	local tier = player.wallet.BrushTier
	-- Au pied d'une page perchée, son bord est à portée de pinceau, mais pas à portée de bras
	local isInReach = Fields.isInReach(player.page.field, Sim.feet(player))
	local isWide = self.now < player.wideUntil
	local work = Brush.held(tier, isWide).work
	local targets = if isInReach then Brush.targets(player.page, tier, x, z, dirX, dirZ, isWide) else {}
	for _, index in targets do
		self:paint(player, index, work, "brush")
	end
	-- Le même coup blesse les monstres qui sont devant lui : il peint toujours autant
	local hasHit = false
	for _, monster in if isInReach then Monsters.awake(player.page) else {} do
		if Brush.touches(tier, x, z, dirX, dirZ, monster, isWide) then
			hasHit = true
			player.lastPaintAt = self.now
			Monsters.hurt(self, player, monster, work * Balance.monsters.brush, "brush")
		end
	end
	local tipX, tipZ = Brush.tip(x, z, dirX, dirZ)
	if #targets > 0 or hasHit or City.paint(self, player, tipX, tipZ) then
		return true
	elseif City.allows(player, tipX, tipZ) then
		self:strokeScenery(player, tipX, tipZ)
	end
	return true
end

-- Cette méthode permet de peindre la route du ciel devant un joueur (Paving.pave).
function Sim:pave(id: number, list: any)
	Paving.pave(self, id, list)
end

-- Cette méthode permet de retrouver un joueur lorsqu'il achète dans une boutique (Layout.SHOPS) ; sinon nil et la raison : "far", ou
-- "closed" si sa zone n'est pas ouverte.
function Sim:atShop(id: number, shop: string?): (any, string?)
	local player = self.players[id]
	if not player or not shop then
		return nil, "unknown"
	elseif Layout.shopAt(player.x, player.z) ~= shop then
		return nil, "far"
	elseif not City.allows(player, player.x, player.z) then
		return nil, "closed"
	end
	return player, nil
end

-- Cette méthode permet d'acheter le palier suivant d'une famille, dans la boutique qui la vend. `tier` : le palier que le joueur a sous les
-- yeux ; si ce n'est pas le suivant, "order" : un double appui n'achète jamais l'article d'après.
function Sim:buy(id: number, kind: string, tier: any): (boolean, string?)
	local owner = self.players[id]
	if not owner or type(kind) ~= "string" or not Upgrades.FIELDS[kind] then
		return false, "unknown"
	end
	local item = Upgrades.next(kind, function(name)
		return owner.wallet[Upgrades.FIELDS[name]]
	end)
	-- Plus rien à vendre dans cette famille : n'importe quel comptoir le dit
	local player, problem = self:atShop(id, if item then item.shop else Layout.shopAt(owner.x, owner.z) or "none")
	if not player then
		return false, problem
	end
	local ok, reason = false, "order" :: string?
	if tier == nil or tier == player.wallet[Upgrades.FIELDS[kind]] + 1 then
		ok, reason = Wallet.buy(player.wallet, kind)
	end
	if ok then
		player.stats.firstBuyAt = player.stats.firstBuyAt or self.now
		if kind == "scribble" then
			Collection.addSlot(player.collection, player.wallet.Slots)
		end
		self:syncTroop(player)
	end
	local owned = player.wallet[Upgrades.FIELDS[kind]]
	self:emit({ type = "buy", playerId = id, kind = kind, tier = owned, ok = ok, reason = reason })
	return ok, reason
end

-- Cette méthode permet d'acheter la case suivante, quel que soit son rang ; au-delà de la 4e, elle est vide.
-- Événement "slot" : `slot`, `id` de qui l'occupe ("" : personne), et ce qu'elle apporte, `gift` et `starter` (Collection.addSlot).
function Sim:buySlot(id: number): (boolean, string?)
	local player, problem = self:atShop(id, Upgrades.KIOSK)
	if not player then
		return false, problem
	end
	local slot = player.wallet.Slots + 1
	local price = Upgrades.slotPrice(slot)
	local gift, starter = nil, nil
	if not price then
		problem = "max"
	elseif not Wallet.spend(player.wallet, price) then
		problem = "poor"
	else
		player.wallet.Slots = slot
		gift, starter = Collection.addSlot(player.collection, slot)
		self:syncTroop(player)
	end
	local ok = problem == nil
	local owner = player.collection.team[slot]
	self:emit({
		type = "slot",
		playerId = id,
		ok = ok,
		reason = problem,
		slot = slot,
		id = owner,
		gift = gift,
		starter = starter,
	})
	return ok, problem
end

-- Cette méthode permet d'ouvrir une boulette et d'annoncer ce qui en sort ; le tirage est fait ici, et enregistré, avant
-- que le client ne montre quoi que ce soit.
function Sim:openBoulette(player, gift: string?)
	local neon = CityData.bonus(player.city, "neon")
	local result = Collection.open(player.collection, self.random, gift, player.zones, neon)
	self:syncTroop(player)
	local event: any = table.clone(result)
	event.type, event.playerId, event.ok, event.isGift = "boulette", player.id, true, gift ~= nil
	self:emit(event)
	return result
end

-- Cette méthode permet d'acheter une boulette, ouverte aussitôt. `seen` : le prix que le joueur a sous les yeux ; s'il a changé (il vient d'en ouvrir une
-- offerte), "price" : il ne paie jamais que ce qu'il a lu. Événement "boulette" : voir Collection.open.
function Sim:buyBoulette(id: number, seen: any): (boolean, string?)
	local player, problem = self:atShop(id, Upgrades.KIOSK)
	if not player then
		return false, problem
	end
	local collection = player.collection
	local price = Upgrades.boulettePrice(collection.copies)
	if seen ~= nil and seen ~= price then
		self:emit({ type = "boulette", playerId = id, ok = false, reason = "price" })
		return false, "price"
	elseif not Wallet.spend(player.wallet, price) then
		self:emit({ type = "boulette", playerId = id, ok = false, reason = "poor" })
		return false, "poor"
	end
	collection.bought += 1
	self:openBoulette(player)
	return true, nil
end

-- Cette méthode permet d'ouvrir, n'importe où, la plus ancienne boulette offerte ; "none" s'il n'y en a pas.
function Sim:openGift(id: number): (boolean, string?)
	local player = self.players[id]
	if not player then
		return false, "unknown"
	end
	local gift = table.remove(player.collection.gifts, 1)
	if not gift then
		self:emit({ type = "boulette", playerId = id, ok = false, reason = "none" })
		return false, "none"
	end
	self:openBoulette(player, gift)
	return true, nil
end

-- Cette méthode permet de mettre un gribouillis possédé dans une case, chez soi et sans rien payer ; celui qui l'occupait
-- retourne au carnet. Événement "equip" ; raisons d'un refus : "far", ou voir Collection.equip.
function Sim:equip(id: number, slot: any, scribbleId: any): (boolean, string?)
	local player = self.players[id]
	if not player then
		return false, "unknown"
	elseif not Layout.atHome(player.x, player.z, player.workshop) then
		return false, "far"
	end
	local ok, reason = Collection.equip(player.collection, slot, scribbleId)
	if ok then
		self:syncTroop(player)
		self:emit({ type = "equip", playerId = id, ok = true, slot = slot, id = scribbleId })
	else
		self:emit({ type = "equip", playerId = id, ok = false, reason = reason })
	end
	return ok, reason
end

-- Cette méthode permet de lancer un joueur au lance-pierres `slingId` : il est sur son disque, et la zone où il retombe lui est ouverte. Événement
-- "sling", vu de tous : `x`, `y`, `z` d'où il part, `toX`, `toY`, `toZ` où il arrive, pieds au sol.
function Sim:sling(id: number, slingId: any): (boolean, string?)
	local player, sling = self.players[id], Sling.find(slingId)
	if not player or not sling or self.now < player.flyingUntil or Health.isDown(player) then
		return false, "unknown"
	end
	local reach = { x = sling.x, z = sling.z, radius = sling.radius + Sling.LAG }
	local isUp = math.abs(Sim.feet(player) - Layout.floorAt(sling.x, sling.z)) < Sling.LAG
	if not isUp or not Layout.inside(reach, player.x, player.z) then
		return false, "far"
	elseif not player.zones[sling.zone] or not player.zones[sling.to] then
		return false, "closed"
	end
	local from = Vector3.new(player.x, Sim.feet(player), player.z)
	local to = Sling.landing(sling)
	local seconds = Sling.PULL + Sling.FLIGHT
	player.flyingUntil = self.now + seconds + Balance.boost.graceSeconds
	-- Ses coups de pinceau restent acceptés malgré la vitesse, et aucune rampe ne le relance en route
	player.boostUntil = player.flyingUntil
	player.boostSpeed = math.sqrt((to.X - from.X) ^ 2 + (to.Z - from.Z) ^ 2) / Sling.FLIGHT
	self:emit({
		type = "sling",
		playerId = id,
		ok = true,
		id = sling.id,
		x = from.X,
		y = from.Y,
		z = from.Z,
		toX = to.X,
		toY = to.Y,
		toZ = to.Z,
	})
	return true, nil
end

-- Ce qu'un client peut demander, et qui y répond
local REQUESTS = {
	buy = Sim.buy,
	slot = Sim.buySlot,
	boulette = Sim.buyBoulette,
	gift = Sim.openGift,
	equip = Sim.equip,
	sling = Sim.sling,
	lift = City.lift,
	clips = Clips.request,
	pocket = Pocket.request,
	charge = Purchases.use,
	flyPour = Purchases.pour,
}

-- Cette méthode permet de traiter une demande d'un client (`action` de REQUESTS) au rythme où un joueur peut cliquer ; rien de
-- ce qu'il envoie n'est cru. Raisons propres à cette porte : "unknown", "fast". Un refus "far", "closed" ou "fast" répond par le même
-- événement qu'une réussite : l'écran qui attend n'est jamais laissé sans nouvelles.
function Sim:request(id: number, action: any, a: any, b: any): (boolean, string?)
	local player = self.players[id]
	-- Un simple réglage : sans réponse, et sans retarder l'achat qui suivrait
	if player and action == "music" and type(a) == "boolean" then
		player.isMusicOff = a
		return true
	elseif action == "seen" then
		return self:see(id, a)
	elseif player and action == "kiosk" then
		-- Il l'a ouvert : la leçon du kiosque est finie pour toujours (server/Guide)
		player.seenKiosk = true
		return true
	elseif player and action == "storeSeen" then
		Purchases.see(player)
		return true
	elseif player and action == "release" then
		-- Il a relâché le pinceau après avoir fini un étage de la cité
		City.release(player)
		return true
	elseif action == "glide" then
		-- Il vole déjà sur son écran : sa propre cadence, sans retarder un achat
		return Glider.request(self, id, a, b)
	end
	local handler = if type(action) == "string" then REQUESTS[action] else nil
	if not player or not handler then
		return false, "unknown"
	end
	local answer: any = { type = ANSWERS[action] or action, playerId = id, ok = false, reason = "fast" }
	if action == "buy" and type(a) == "string" and Upgrades.FIELDS[a] then
		answer.kind = a
	end
	if self.now < player.nextAskAt then
		-- Une seule réponse par rafale : un client modifié ne fait pas travailler le réseau
		if player.toldFastAt ~= player.nextAskAt then
			player.toldFastAt = player.nextAskAt
			self:emit(answer)
		end
		return false, "fast"
	end
	player.nextAskAt = self.now + ASK_SECONDS
	local ok, reason = handler(self, id, a, b)
	if reason == "far" or reason == "closed" then
		answer.reason = reason
		self:emit(answer)
	end
	return ok, reason
end

-- Cette méthode permet de faire tomber la pluie d'une bombe de peinture : elle arrose au hasard les dessins autour, et compte comme un
-- travail de la troupe (double sur la peinture fraîche). Jamais une boombox ni une autre bombe : pas de réaction en chaîne.
function Sim:stepRains(player)
	local settings = Balance.rain
	for at = #player.rains, 1, -1 do
		local rain = player.rains[at]
		while rain and self.now >= rain.nextAt and rain.nextAt < rain.untilAt do
			rain.nextAt += settings.interval / player.page.rainShare
			local near = {}
			for _, spot in player.page:near(rain.x, rain.z, settings.radius) do
				local item = player.page.items[spot.index]
				if item.zone or not Drawings.KINDS[item.kind].effect then
					table.insert(near, spot)
				end
			end
			if #near > 0 then
				local pick = near[math.floor(self.random() * #near) + 1]
				-- En couches entières : l'encre et les pièces ne comptent pas de fractions
				local work = math.max(1, math.round(settings.work * player.page:workOf("small")))
				self:paint(player, pick.index, work, "rain")
			end
			-- Une goutte peut finir le grand dessin : la page tourne et emporte ses pluies
			rain = player.rains[at]
		end
		if rain and self.now >= rain.untilAt then
			table.remove(player.rains, at)
		end
	end
end

-- Cette méthode permet de verser l'encre lorsque le joueur se tient devant une cuve : celle de son atelier, ou son bus colorié ; ou de n'importe où, dans la cuve
-- volante de la boutique en Robux ("fly").
function Sim:stepPour(player, dt: number)
	local vat = Layout.vatAt(player.x, player.z, Perks.has(player, "bus"), player.workshop)
		or (if player.store.isPouring then "fly" else nil)
	if not vat or Glider.isBusy(player) or Health.isDown(player) or not City.allows(player, player.x, player.z) then
		Wallet.stopPour(player.wallet)
		return
	end
	local had = player.wallet.Ink
	-- Une troupe qui dort encore après un KO n'aide pas
	Wallet.pour(player.wallet, dt, if Health.isCrewUp(player, self.now) then #player.scribbles else 1)
	if had > 0 then
		player.stats.firstReturnAt = player.stats.firstReturnAt or self.now
		if player.wallet.Ink == 0 then
			self:emit({ type = "poured", playerId = player.id, vat = vat })
		end
	end
end

-- Cette méthode permet d'aider un nouveau joueur qui ne peint toujours pas : une aide de plus à chaque palier.
function Sim:stepWelcome(player)
	local welcome = player.welcome
	local after = welcome and Balance.welcome.helpAt[welcome.step + 1]
	if after and welcome.since and player.page == player.home and self.now - welcome.since >= after then
		welcome.step += 1
		self:emit({ type = "help", playerId = player.id, step = welcome.step, index = Page.WELCOME_SLOT })
	end
end

-- Cette méthode permet de lancer le joueur lorsqu'il franchit une rampe, ou entre dans le panier, qu'il a colorié.
function Sim:stepBoost(player)
	local fromX, fromZ = player.lastX, player.lastZ
	player.lastX, player.lastZ = player.x, player.z
	if self.now < player.boostUntil or Health.isDown(player) then
		return
	end
	for index, spot in Layout.SCENERY do
		local side = if player.scenery[index].fill >= 1
			then Boost.enters(spot, fromX, fromZ, player.x, player.z)
			else nil
		if side then
			local launch = Boost.launch(spot, side, player.zones, player.x, player.z)
			player.boostUntil = self.now + launch.seconds + Balance.boost.graceSeconds
			player.boostSpeed = launch.speed
			self:emit({ type = "boost", playerId = player.id, index = index, side = side, seconds = launch.seconds })
			return
		end
	end
end

-- Cette méthode permet de relever où en sont les quêtes acceptées à chaque pas.
function Sim:stepQuest(player)
	Quests.step(player.quests, player)
end

-- Cette méthode permet de répondre à un joueur qui parle au personnage de la quête `questId` : "accept" la commence, "finish" la rend et la
-- paie. Les quêtes des autres personnages continuent. Renvoie faux s'il est trop loin, si ce n'est pas le moment, ou à une cadence impossible : rien
-- ne change.
function Sim:talk(id: number, action: any, questId: any): boolean
	local player = self.players[id]
	if not player or self.now < player.nextTalkAt then
		return false
	end
	player.nextTalkAt = self.now + ASK_SECONDS
	if questId == "order" then
		return Clips.talk(self, player, action)
	end
	local asked = if type(questId) == "string" then Quests.find(player and player.quests, questId) else nil
	if not asked or Quests.current(player.quests, asked.npc) ~= asked then
		return false
	end
	local book: any = Quests.book(player.quests)
	-- Loopy s'installe au château quand son premier étage est peint (Story.place)
	book.city = player.city
	if not Story.canTalk(asked.npc, book, player.x, player.z, Story.LAG) then
		return false
	elseif not City.allows(player, player.x, player.z) then
		return false
	elseif action == "accept" then
		return Quests.accept(player.quests, asked.npc, player)
	end
	local quest = if action == "finish" then Quests.finish(player.quests, asked.npc) else nil
	if quest then
		local coins = (Balance.quests.coins[quest.id] or 0) * Balance.testCoinMultiplier
		coins = Wallet.earn(player.wallet, coins)
		-- Une boulette offerte s'ouvre quand et où le joueur veut
		local gift = Balance.quests.boulettes[quest.id]
		if gift then
			Collection.give(player.collection, gift)
		end
		Scenery.reward(player.scenery, quest.id)
		table.insert(player.stats.quests, { id = quest.id, at = self.now })
		self:emit({ type = "quest", playerId = player.id, id = quest.id, coins = coins, isGift = gift ~= nil })
	end
	return quest ~= nil
end

-- Cette méthode permet de mesurer le temps passé sur la page sans rien à peindre à portée : la crainte du testeur.
function Sim:measureBlank(player, dt: number)
	local stats = player.stats
	-- L'attente du départ (chargement, lecture de la consigne) ne compte pas
	if not stats.startedAt or not player.page:covers(player.x, player.z) then
		stats.blankRun = 0
		return
	end
	stats.onPage += dt
	if #player.page:near(player.x, player.z, Balance.page.handyDistance) > 0 then
		stats.blankRun = 0
		return
	end
	stats.blank += dt
	stats.blankRun += dt
	stats.blankLongest = math.max(stats.blankLongest, stats.blankRun)
	if player.page.turnAt then
		stats.turning += dt
	end
end

-- Cette méthode permet de noter la mort du personnage d'un joueur (chute hors du monde, réinitialisation) : c'est un KO comme un autre, dont il ne se
-- relève qu'en réapparaissant (`respawn`).
function Sim:die(id: number)
	local player = self.players[id]
	if player then
		Health.knockOut(self, player, true)
	end
end

-- Cette méthode permet de relever un joueur dont le personnage vient de réapparaître, même si sa mort nous a échappé.
function Sim:respawn(id: number)
	local player = self.players[id]
	if player then
		Health.knockOut(self, player, true)
		Health.wake(self, player)
	end
end

-- Cette méthode permet de relever la place d'un joueur et la hauteur de ses pieds, telles que le serveur les voit.
function Sim:locate(player, x: number, y: number, z: number)
	if Health.trusts(player, self.now, x, z) then
		player.x, player.y, player.z = x, y, z
	end
end

-- Cette méthode permet d'avancer toute la partie de `dt` secondes : page, vie, boombox, gribouillis, coups, baleine, monstres, pluies, versement.
function Sim:step(dt: number)
	self.now += dt
	self:stepOpening()
	Paving.dry(self, dt)
	for _, player in self.players do
		self:stepZones(player)
		self:stepField(player)
		Health.step(self, player, dt, Sim.feet(player))
		Paving.step(self, player, dt)
		City.step(self, player)
		Haul.step(self, player)
		Grumble.step(self, player, dt)
		Glider.step(self, player)
		self:driftPages(player)
		player.page:want(Quests.wanted(player.quests), self.now, player.x, player.z)
		if player.page:step(self.now, #player.scribbles, player.x, player.z) then
			self:emit({ type = "page", playerId = player.id, number = player.page.number })
			Perks.onPage(player)
		end
		self:stepBeat(player)
		if Health.isCrewUp(player, self.now) then
			Troop.rally(self, player)
			Troop.callColors(self, player)
		end
		for _, scribble in player.scribbles do
			Troop.step(self, player, scribble, dt)
		end
		Moves.land(self, player)
		Sneeze.step(self, player)
		Monsters.step(self, player, dt)
		if not Health.isDown(player) then
			Drops.step(self, player)
		end
		Clips.step(self, player, dt)
		Purchases.step(self, player, dt)
		self:stepRains(player)
		self:stepPour(player, dt)
		self:stepWelcome(player)
		self:stepBoost(player)
		Perks.step(self, player)
		self:stepQuest(player)
		self:measureBlank(player, dt)
	end
end

return Sim
