-- Une page d'un joueur (chacun a les siennes, une par entrée de shared/Fields) : ses dessins, le grand dessin en zones, la peinture fraîche,
-- le grand crayon qui redessine, et la page qui se tourne. Règles pures, sans service Roblox.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local ServerScriptService = game:GetService("ServerScriptService")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Balance = require(Shared:WaitForChild("Balance"))
local Drawings = require(Shared:WaitForChild("Drawings"))
local Fields = require(Shared:WaitForChild("Fields"))
local Doodles = require(ServerScriptService:WaitForChild("Server"):WaitForChild("Doodles"))

local settings = Balance.page
-- La première page : celle où arrive un nouveau joueur
local FIRST = Fields.LIST[1]
-- Premier dessin d'un nouveau joueur : le premier des petits
local WELCOME_SLOT = FIRST.medium + 1
-- Attente avant de rechercher une place quand il n'y en a pas
local DOODLE_RETRY = 0.25
-- Tours pour écarter les dessins d'une page neuve ; moins sur une page qui en a plus que la première, pour ne pas figer le serveur
local ROUNDS = 260
-- Un joueur ne voit pas tracer ce qui se redessine loin de lui : au moins tant de secondes par dessin, pour que son client l'anime
local SHOWN_SECONDS = 0.3

local Page = {}
Page.__index = Page

-- Numéros de la première page ; ceux d'une page quelconque : `slots` et `firstDoodle` de son état
Page.SLOTS = FIRST.small + FIRST.medium
Page.WELCOME_SLOT = WELCOME_SLOT
Page.FIRST_DOODLE = Page.SLOTS + Drawings.BIG_ZONES + 1

-- Cette méthode permet de jeter au hasard les emplacements d'une page qui commence ; `settle` les écarte ensuite.
-- `welcome` : première page d'un nouveau joueur, un petit dessin est cloué en ce point, au bord, devant son atelier.
-- Tout se calcule depuis le centre de la page (`field`).
local function scatter(field: Fields.Field, random: () -> number, welcome: { x: number, z: number }?)
	local halfX, halfZ = field.halfX, field.halfZ
	local spots = {}
	for index = 1, field.small + field.medium do
		local class = if index <= field.medium then "medium" else "small"
		local radius = Drawings.CLASS_SIZE[class] * 0.5 + 1
		table.insert(spots, {
			class = class,
			radius = radius,
			x = (random() * 2 - 1) * (halfX - radius),
			z = (random() * 2 - 1) * (halfZ - radius),
		})
	end
	if welcome then
		local first = spots[WELCOME_SLOT]
		first.x, first.z, first.isPinned = welcome.x - field.x, welcome.z - field.z, true
	end
	local rounds = math.floor(ROUNDS * math.min(Page.SLOTS / (field.small + field.medium), 1))
	return { field = field, spots = spots, round = 0, rounds = rounds }
end

-- Cette méthode permet d'écarter des emplacements jetés en vrac, pendant `most` tours au plus : ils se repoussent jusqu'à laisser la place à
-- chacun et au grand dessin. Renvoie vrai quand c'est fini.
local function settle(cast, most: number): boolean
	local field, spots, rounds = cast.field, cast.spots, cast.rounds
	local halfX, halfZ, big = field.halfX, field.halfZ, field.big
	local last = math.min(cast.round + most, rounds)
	for round = cast.round + 1, last do
		local push = if round < rounds * 10 // 13 then 0.5 else 0.3
		local hasMoved = false
		for i, a in spots do
			for j = i + 1, #spots do
				local b = spots[j]
				local dx, dz = b.x - a.x, b.z - a.z
				local reach = a.radius + b.radius
				if math.abs(dx) >= reach or math.abs(dz) >= reach then
					continue
				end
				local distance = math.max(math.sqrt(dx * dx + dz * dz), 0.01)
				local overlap = reach - distance
				if overlap > 0 then
					hasMoved = true
					local ux, uz = dx / distance, dz / distance
					-- Un dessin cloué ne bouge pas : l'autre fait tout le chemin
					local pushA = if a.isPinned then 0 elseif b.isPinned then push * 2 else push
					local pushB = if b.isPinned then 0 elseif a.isPinned then push * 2 else push
					a.x -= ux * overlap * pushA
					a.z -= uz * overlap * pushA
					b.x += ux * overlap * pushB
					b.z += uz * overlap * pushB
				end
			end
			if a.isPinned then
				continue
			end
			-- Le grand dessin repousse par son bord le plus proche
			local overX = if big then Drawings.BIG_SIZE.x / 2 + a.radius - math.abs(a.x - big.x) else 0
			local overZ = if big then Drawings.BIG_SIZE.z / 2 + a.radius - math.abs(a.z - big.z) else 0
			if big and overX > 0 and overZ > 0 then
				hasMoved = true
				if overX < overZ then
					a.x += (if a.x < big.x then -1 else 1) * overX
				else
					-- Au nord s'il y tient, sinon au sud
					local fits = big.z - Drawings.BIG_SIZE.z / 2 + halfZ >= a.radius * 2
					a.z += (if fits and a.z < big.z then -1 else 1) * overZ
				end
			end
			a.x = math.clamp(a.x, -halfX + a.radius, halfX - a.radius)
			a.z = math.clamp(a.z, -halfZ + a.radius, halfZ - a.radius)
		end
		-- Chacun a sa place : les tours suivants n'y changeraient rien
		if not hasMoved then
			last = rounds
			break
		end
	end
	cast.round = last
	return last >= rounds
end

-- Cette méthode permet de lister les genres qu'une page accepte dans une taille.
local function kindsOf(field: Fields.Field, class: string): { string }
	local list = {}
	for _, kind in Drawings.byClass(class) do
		if not field.kinds or table.find(field.kinds, kind) then
			table.insert(list, kind)
		end
	end
	return list
end

-- Cette méthode permet de garder partout la même part de dessins à effet, quel que soit le nombre de genres (`kinds`) d'une page.
local function effectWeightOf(kinds: { string }): number
	local plain = 0
	for _, kind in kinds do
		plain += if Drawings.KINDS[kind].effect then 0 else 1
	end
	return settings.effectWeight * settings.effectPlain / math.max(plain, 1)
end

-- Cette méthode permet d'ouvrir une page encore vide lorsqu'un joueur y entre pour la première fois ; `layout` y pose les dessins.
-- `random` renvoie un nombre dans [0, 1[ (injecté pour rendre les tests reproductibles).
function Page.open(random: () -> number, field: Fields.Field)
	local slots = field.small + field.medium
	local small, medium = kindsOf(field, "small"), kindsOf(field, "medium")
	return setmetatable({
		field = field,
		-- Les zones du grand dessin suivent les emplacements ; puis viennent les griffonnages, à mesure qu'elle se peint
		slots = slots,
		firstDoodle = slots + (if field.big then Drawings.BIG_ZONES else 0) + 1,
		-- Centre du grand dessin
		bigX = field.x + (if field.big then field.big.x else 0),
		bigZ = field.z + (if field.big then field.big.z else 0),
		kinds = { small = small, medium = medium },
		effectWeight = { small = effectWeightOf(small), medium = effectWeightOf(medium) },
		inkPerWork = settings.inkPerWork * field.gain,
		-- Moins de dessins que sur la première : le crayon s'y presse, sinon ils sont tous finis avant qu'il en ait retracé un
		tempo = math.max(math.sqrt(Page.SLOTS / slots), 1),
		-- Part d'une pluie qui tombe sur la feuille : une bombe viderait à elle seule une page plus petite que son averse. Et sans grand dessin,
		-- dont les zones boivent la moitié des gouttes, chaque bombe en finirait une autre, sans fin
		rainShare = math.min(4 * field.halfX * field.halfZ / (math.pi * Balance.rain.radius ^ 2), 1)
			* (if field.big then 1 else Balance.rain.bigless),
		-- Coups partis et pluies en cours (voir Moves, Sim:addRain) : ils restent sur cette page si le joueur la quitte
		strikes = {},
		rains = {},
		-- Emplacements préparés d'avance (Page:prepare), et une feuille neuve est arrivée sans que son joueur soit là pour la voir
		cast = nil,
		isUnseen = false,
		-- Calme qui suit une fête (voir Sim:stepBeat) : le crayon ne trace pas de boombox
		isQuiet = false,
		random = random,
		-- Rang de la page en cours sur ce carnet-ci : une de plus que celles qu'on y a tournées
		number = 1,
		items = {},
		changed = {},
		zonesDone = 0,
		-- Grand dessin de cette page, et celui de la suivante, choisi dès que la page se tourne
		big = field.star or Drawings.FIRST_BIG,
		nextBig = nil,
		-- Ce que demandent les quêtes acceptées : liste de { kinds, count }, combien de dessins de ces genres elle doit contenir (Page:want)
		demands = {},
	}, Page)
end

-- Cette méthode permet de créer la page d'un joueur qui arrive, dessins posés.
function Page.new(random: () -> number, field: Fields.Field?)
	local own = field or FIRST
	local self = Page.open(random, own)
	-- Tracée depuis son bord sud, d'où l'on arrive
	self:layout(0, own.x, own.z + own.halfZ)
	return self
end

-- Cette méthode permet de préparer d'avance la place des dessins, `rounds` tours à la fois : d'un seul coup, une grande page fige le serveur.
-- Renvoie vrai quand `layout` n'a plus qu'à les poser.
function Page:prepare(rounds: number): boolean
	self.cast = self.cast or scatter(self.field, self.random)
	return settle(self.cast, rounds)
end

-- Cette méthode permet de montrer comme déjà tracée une page dont le joueur n'est pas là : de loin, elle est couverte de dessins.
function Page:finishDrawing(now: number)
	for index = 1, self.slots do
		local item = self.items[index]
		if item.state == "draw" then
			item.state, item.readyAt = "alive", now
			self.changed[index] = true
		end
	end
end

-- Cette méthode permet de savoir si un point est sur cette page, à une marge près.
function Page:covers(x: number, z: number, margin: number?): boolean
	return Fields.covers(self.field, x, z, margin)
end

-- Cette méthode permet de compter les pages déjà tournées ici ; celle qui se tourne en ce moment compte.
function Page:turned(): number
	return self.number - (if self.turnAt then 0 else 1)
end

-- Cette méthode permet de choisir le grand dessin d'une page lorsque la précédente est finie : jamais le même deux fois de
-- suite, et d'abord un que le joueur n'a jamais fini (`finished[nom]`), dans l'ordre du catalogue ; ensuite, la surprise. Une page qui a le
-- sien (`star`) le remet presque toujours, même deux fois de suite : les autres n'y passent qu'à l'occasion.
function Page.pickBig(
	finished: { [string]: boolean },
	previous: string?,
	random: () -> number,
	field: Fields.Field?
): string
	local star = if field then field.star else nil
	if star and (previous ~= star or random() >= settings.guestBig) then
		return star
	end
	local offered = (if field and field.bigs then field.bigs else Drawings.BIGS) :: { string }
	local others = {}
	for _, id in offered do
		if id ~= previous then
			if not finished[id] then
				return id
			end
			table.insert(others, id)
		end
	end
	return others[math.floor(random() * #others) + 1] or Drawings.FIRST_BIG
end

-- Cette méthode permet de savoir si une page propose un grand dessin, lorsqu'une sauvegarde en cite un.
function Page.offers(field: Fields.Field, id: string?): boolean
	return id ~= nil and table.find(field.bigs or Drawings.BIGS, id) ~= nil
end

-- Cette méthode permet de compter les dessins présents par genre, tracés ou en train de l'être, griffonnages à part.
function Page:countKinds(): { [string]: number }
	local count = {}
	for index = 1, self.slots do
		local item = self.items[index]
		if item and item.kind and item.state ~= "rest" then
			count[item.kind] = (count[item.kind] or 0) + 1
		end
	end
	return count
end

-- Cette méthode permet de savoir si le crayon peut tracer ce genre en ce moment : pas de boombox pendant le calme qui suit une fête.
function Page:canDraw(kind: string): boolean
	return not (self.isQuiet and Drawings.KINDS[kind].effect == "beat")
end

-- Cette méthode permet de savoir quel dessin demandé par une quête manque à la page dans cette taille ; nil si elle en a assez pour toutes.
function Page:missingKind(class: string, count: { [string]: number }): string?
	for _, demand in self.demands do
		local present, best = 0, nil
		for _, kind in demand.kinds do
			present += count[kind] or 0
			local isOffered = table.find(self.kinds[class], kind) ~= nil and self:canDraw(kind)
			if isOffered and (not best or (count[kind] or 0) < (count[best] or 0)) then
				best = kind
			end
		end
		if best and present < demand.count then
			return best
		end
	end
	return nil
end

-- Cette méthode permet de savoir si une quête acceptée demande ce genre de dessin.
function Page:isWanted(kind: string): boolean
	for _, demand in self.demands do
		if table.find(demand.kinds, kind) then
			return true
		end
	end
	return false
end

-- Cette méthode permet de garantir les dessins que demandent les quêtes (`demands`, voir Quests.wanted) : s'il en manque, le
-- crayon remplace tout de suite des dessins que personne n'a touchés, les plus proches du joueur en (x, z) sans être sous
-- ses pieds.
function Page:want(demands, now: number, x: number, z: number)
	self.demands = demands
	if #demands == 0 or self.turnAt then
		return
	end
	while true do
		local present = self:countKinds()
		local best, bestKind, bestDistance = nil, nil, math.huge
		for index = 1, self.slots do
			local item = self.items[index]
			local kind = self:missingKind(item.class, present)
			local isFree = item.state == "alive" and item.painted == 0 and item.claims == 0
			if kind and isFree and not self:isWanted(item.kind) and not Drawings.KINDS[item.kind].effect then
				local distance = math.sqrt((item.x - x) ^ 2 + (item.z - z) ^ 2) - item.radius
				if distance > settings.handyDistance and distance < bestDistance then
					best, bestKind, bestDistance = item, kind, distance
				end
			end
		end
		if not best then
			return
		end
		self:redraw(best, bestKind :: string, now, settings.drawSeconds)
	end
end

-- Cette méthode permet de choisir le prochain dessin d'un emplacement : d'abord ce que demande la quête ; sinon jamais le
-- même deux fois de suite, plutôt un dessin absent de la page, et de quoi garder toujours une boombox et une bombe à
-- peindre.
function Page:pickKind(class: string, previous: string?): string
	local count = self:countKinds()
	local missing = self:missingKind(class, count)
	if missing then
		return missing
	end
	local best, bestScore = nil, math.huge
	for _, kind in self.kinds[class] do
		if kind ~= previous and self:canDraw(kind) then
			local score = (count[kind] or 0) + self.random() * 0.9
			if Drawings.KINDS[kind].effect then
				local present = count[kind] or 0
				score -= present * (1 - self.effectWeight[class]) + (if present == 0 then 0.5 else 0)
			end
			if score < bestScore then
				best, bestScore = kind, score
			end
		end
	end
	local kind = best or self.kinds[class][1]
	-- Le pochoir de Smudge (server/Pocket) prend la place d'un dessin sans effet. Boombox et bombes reviennent comme d'habitude : sans elles, il faisait
	-- perdre de l'encre à qui l'essayait
	local stencil = self.stencil
	if stencil and stencil.class == class and not Drawings.KINDS[kind].effect then
		stencil.left -= 1
		self.stencil = if stencil.left > 0 then stencil else nil
		return stencil.kind
	end
	return kind
end

-- Cette méthode permet de choisir ce que montre un griffonnage : un petit dessin sans effet, ni demandé par la quête en
-- cours, et le moins présent parmi les autres griffonnages.
function Page:pickDoodle(previous: string?): string
	local best, bestScore = self.kinds.small[1], math.huge
	for _, kind in self.kinds.small do
		local isWanted = self:isWanted(kind)
		if kind ~= previous and not isWanted and not Drawings.KINDS[kind].effect then
			local score = self.random() * 0.9
			for index = self.firstDoodle, #self.items do
				score += if self.items[index].kind == kind then 1 else 0
			end
			if score < bestScore then
				best, bestScore = kind, score
			end
		end
	end
	return best
end

-- Cette méthode permet de connaître le travail d'un dessin ("small", "medium", "doodle") ou d'une zone ("zone") sur cette page.
function Page:workOf(class: string): number
	local rate = if class == "zone" then settings.growth.zone else settings.growth.drawing
	local growth = math.min(1 + rate * (self.number - 1), settings.growth.max)
	return math.round(settings.work[class] * growth * self.field.work)
end

-- Cette méthode permet de connaître l'encre que paie une couche sur cette page : son gain, puis de moins en moins passé la page `growth.pays`, pour
-- qu'un dessin y vaille toujours le même nombre.
function Page:rate(): number
	local rate, last = settings.growth.drawing, settings.growth.pays
	local grown = math.min(1 + rate * (self.number - 1), settings.growth.max)
	return settings.inkPerWork * self.field.gain * math.min((1 + rate * (last - 1)) / grown, 1)
end

-- Cette méthode permet de poser une nouvelle page de dessins : les petits se tracent en cascade en partant du joueur, en
-- (`x`, `z`) ; le grand est déjà là. `welcome` : pour un nouveau joueur, le crayon trace d'abord un crâne en ce point, devant lui.
function Page:layout(now: number, x: number, z: number, welcome: { x: number, z: number }?)
	self.items = {}
	self.inkPerWork = self:rate()
	table.clear(self.changed)
	self.zonesDone = 0
	self.pencil = nil
	self.turnAt = nil
	self.doodleAt = 0
	local field = self.field
	local cast = if welcome then nil else self.cast
	cast = cast or scatter(field, self.random, welcome)
	settle(cast, math.huge)
	self.cast = nil
	for index, spot in cast.spots do
		local item = {
			index = index,
			class = spot.class,
			x = field.x + spot.x,
			z = field.z + spot.z,
			radius = Drawings.CLASS_SIZE[spot.class] * Drawings.TOUCH_RATIO,
			angle = (self.random() * 2 - 1) * 16,
			work = self:workOf(spot.class),
			state = "draw",
		}
		self:reset(item)
		self.items[index] = item
		item.kind = self:pickKind(spot.class, nil)
		local distance = math.sqrt((item.x - x) ^ 2 + (item.z - z) ^ 2)
		item.seconds = 0.2 + math.min(distance / field.halfX, 1) * settings.introSeconds
		item.readyAt = now + item.seconds
		if welcome and index == WELCOME_SLOT then
			item.kind = "skull"
			item.angle = 0
			item.seconds = Balance.welcome.drawSeconds
			item.readyAt = now + item.seconds
			self.pencil = index
		elseif welcome then
			item.state = "wait"
			item.drawAt = now + Balance.welcome.drawSeconds
			item.readyAt = item.drawAt + item.seconds
		end
	end
	for zone, spot in if field.big then Drawings.BIG_ART[self.big].zones else {} do
		local index = self.slots + zone
		local touch = {}
		for at, disk in spot.touch do
			touch[at] = { x = self.bigX + disk.x, z = self.bigZ + disk.z, radius = disk.radius }
		end
		local item = {
			index = index,
			zone = zone,
			class = "zone",
			-- Une zone porte le nom de son grand dessin : le client sait lequel afficher
			kind = self.big,
			-- Son disque principal : là où on la voit, donc là où la troupe se place
			x = touch[1].x,
			z = touch[1].z,
			radius = touch[1].radius,
			touch = touch,
			angle = 0,
			work = self:workOf("zone"),
			state = "alive",
		}
		self:reset(item)
		self.items[index] = item
	end
	for index in self.items do
		self.changed[index] = true
	end
end

-- Cette méthode permet de rendre un dessin à son trait nu lorsqu'il se dessine.
function Page:reset(item)
	item.painted = 0
	item.by = { brush = 0, scribble = 0, rain = 0, move = 0 }
	-- [gribouillis] = couches qu'il y a mises, lui ou son coup ; `wetBy` : celui dont le coup l'a rendu frais, à qui revient le double
	item.crew = {}
	item.wetBy = nil
	item.freshUntil = 0
	-- `keptBy` : celui qui garde ce dessin frais plus longtemps (Ouate) ; `dryAt` : instant où il aurait séché sans lui. Au-delà, le double lui revient
	item.keptBy = nil
	item.dryAt = 0
	item.wasFresh = false
	item.claims = 0
end

-- Cette méthode permet de savoir si le joueur peint encore, où que ce soit : sans lui, rien ne se peint par un coup ou un effet.
function Page.isPainting(player, now: number): boolean
	return now - player.lastPaintAt <= settings.handSeconds
end

-- Cette méthode permet de savoir si finir ce dessin donne droit à un coup ou à un effet : son joueur l'a touché, et il peint encore.
function Page.isInHand(item, player, now: number): boolean
	return item.by.brush > 0 and Page.isPainting(player, now)
end

-- Cette méthode permet de connaître la couleur d'un dessin ou d'une zone (numéro de ModelKit.PAINTS) lorsqu'un gribouillis
-- cherche la sienne.
function Page.inkOf(item): number?
	return if item.zone then Drawings.BIG_ART[item.kind].zones[item.zone].ink else Drawings.KINDS[item.kind].ink
end

-- Cette méthode permet de savoir si un dessin peut être peint lorsqu'un pinceau ou un gribouillis cherche du travail.
function Page.isAlive(item): boolean
	return item.state == "alive"
end

-- Cette méthode permet de savoir si un dessin porte de la peinture fraîche lorsqu'un gribouillis cherche du travail.
function Page.isFresh(item, now: number): boolean
	return item.state == "alive" and now < item.freshUntil
end

-- Cette méthode permet de garder un dessin frais lorsqu'un gribouillis est déjà en train de le peindre :
-- arrivé à temps, il ne perd jamais le double parce que la peinture sèche sous son pinceau.
function Page.keepFresh(item, seconds: number, now: number)
	if now < item.freshUntil then
		item.freshUntil = math.max(item.freshUntil, now + seconds)
		-- Celui qui le peint l'aurait aussi gardé frais sans Ouate, s'il est arrivé à temps
		if now < item.dryAt then
			item.dryAt = math.max(item.dryAt, now + seconds)
		end
	end
end

-- Cette méthode permet de mouiller un dessin pendant `seconds` secondes lorsqu'un coup le touche : la troupe y court, et il paie
-- double comme si le joueur venait de le peindre. `isKept` : s'il était déjà frais, ce coup le prolonge, et on le note (`keptBy`).
function Page:wet(index: number, seconds: number, now: number, who: string?, isKept: boolean?)
	local item = self.items[index]
	if not Page.isFresh(item, now) then
		item.wetBy, item.keptBy = who, nil
	elseif isKept then
		item.keptBy = who
	end
	item.freshUntil = math.max(item.freshUntil, now + seconds)
	item.wasFresh = true
	self.changed[index] = true
end

-- Cette méthode permet de passer des couches sur un dessin lorsque le joueur ("brush"), sa troupe ("scribble"), une bombe de
-- peinture ("rain") ou un coup ("move") le touche ; `dries` : secondes que met à sécher la peinture du joueur, si ce n'est pas comme d'habitude, et
-- `keeper` : à qui il le doit. Renvoie, s'il vient d'être fini (sinon nil), l'encre gagnée et si elle est doublée.
function Page:paint(
	index: number,
	work: number,
	source: string,
	now: number,
	dries: number?,
	keeper: string?
): (number?, boolean)
	local item = self.items[index]
	if not Page.isAlive(item) then
		return nil, false
	end
	local byTroop = source ~= "brush"
	local double = byTroop and Page.isFresh(item, now)
	local added = math.min(work, item.work - item.painted)
	item.painted += added
	item.by[source] += added
	self.changed[index] = true

	if item.painted < item.work then
		if not byTroop then
			item.wetBy = nil
			item.dryAt = now + settings.freshSeconds
			-- Repeint après la brume : ce qu'elle avait prolongé plus loin que ce coup de pinceau reste à elle
			item.keptBy = keeper or if item.freshUntil > item.dryAt then item.keptBy else nil
			item.freshUntil = math.max(item.freshUntil, now + (dries or settings.freshSeconds))
			item.wasFresh = true
		end
		return nil, false
	end

	item.freshUntil = 0
	item.wasFresh = false
	if item.zone then
		item.state = "done"
		self.zonesDone += 1
	else
		item.state = "rest"
		item.readyAt = now + settings.restSeconds / self.tempo
	end
	return self:worth(item) * (if double then settings.freshMultiplier else 1), double
end

-- Cette méthode permet de connaître l'encre que rapporte un dessin fini, sans le double : son travail, toujours en encre entière.
function Page:worth(item): number
	return math.round(item.work * self.inkPerWork)
end

-- Cette méthode permet de savoir si le grand dessin est fini lorsqu'une zone vient de l'être ; sans grand dessin, jamais.
function Page:isComplete(): boolean
	return self.field.big ~= nil and self.zonesDone == Drawings.BIG_ZONES
end

-- Cette méthode permet de commencer à tourner la page lorsque le grand dessin est fini ; plus rien ne se peint jusqu'à
-- la suivante, dont le grand dessin est choisi ici selon ceux déjà finis. Renvoie l'encre des dessins en cours, pour que le
-- travail commencé ne soit pas perdu.
function Page:startTurn(now: number, finished: { [string]: boolean }): number
	self.nextBig = Page.pickBig(finished, self.big, self.random, self.field)
	local refund = 0
	for index, item in self.items do
		if item.state == "alive" then
			refund += math.round(item.painted * self.inkPerWork)
		end
		item.state = "gone"
		item.wasFresh = false
		self.changed[index] = true
	end
	self.pencil = nil
	self.turnAt = now + settings.riseSeconds + settings.turnSeconds
	return refund
end

-- Cette méthode permet de retracer un emplacement avec un nouveau dessin, en `seconds` secondes.
function Page:redraw(item, kind: string, now: number, seconds: number)
	self:reset(item)
	item.kind = kind
	item.state = "draw"
	item.angle = (self.random() * 2 - 1) * (if item.class == "doodle" then settings.doodle.lean else 16)
	item.seconds = seconds
	item.readyAt = now + seconds
	self.changed[item.index] = true
end

-- Cette méthode permet de faire partir les boombox avec la musique lorsque la fête finit : le crayon met un autre dessin à leur place, et
-- celui que le joueur avait commencé garde sa peinture. `isHere` : le joueur est sur cette page, elles s'y retracent sous ses yeux.
function Page:hush(now: number, isHere: boolean)
	for index = 1, self.slots do
		local item = self.items[index]
		if item and item.kind and not self:canDraw(item.kind) and item.state ~= "rest" and item.state ~= "gone" then
			item.kind = self:pickKind(item.class, item.kind)
			if isHere and item.state == "alive" then
				item.state, item.seconds = "draw", settings.drawSeconds
				item.readyAt = now + item.seconds
			end
			self.changed[index] = true
		end
	end
end

-- Cette méthode permet de préparer un griffonnage lorsque le grand dessin a assez de zones peintes et un vide à remplir près
-- du joueur (`x`, `z`) ; renvoie son emplacement, neuf ou libéré par un griffonnage fini, et la place trouvée.
function Page:nextDoodle(now: number, x: number, z: number)
	if not self.field.big or now < self.doodleAt then
		return nil
	end
	local allowed = math.min(math.floor(self.zonesDone * settings.doodle.perZone), settings.doodle.most)
	-- Les autres sont loin et le joueur n'a rien sous la main : un de plus, pour lui
	local isAlone = #self:near(x, z, settings.handyDistance) == 0
	if isAlone then
		allowed = settings.doodle.most + 1
	end
	local free, present = nil, 0
	for index = self.firstDoodle, #self.items do
		local item = self.items[index]
		if item.state ~= "rest" then
			present += 1
		elseif now >= item.readyAt then
			free = free or item
		end
	end
	-- Un griffonnage qui vient d'éclater garde sa place dans le compte : il ne renaît pas aussitôt ailleurs
	if present >= allowed or not free and #self.items - self.firstDoodle + 1 >= allowed then
		return nil
	end
	local spotX, spotZ = Doodles.find(self, Page.distance, x, z, isAlone)
	if not spotX then
		self.doodleAt = now + DOODLE_RETRY
		return nil
	end
	if not free then
		free = {
			index = #self.items + 1,
			class = "doodle",
			radius = Drawings.CLASS_SIZE.doodle * Drawings.TOUCH_RATIO,
			work = self:workOf("doodle"),
			state = "rest",
			readyAt = now,
			x = spotX,
			z = spotZ,
		}
		self:reset(free)
	end
	return free, spotX, spotZ
end

-- Cette méthode permet de connaître la durée d'un tracé du crayon lorsque `waiting` dessins l'attendent.
function Page:drawSeconds(troopSize: number, waiting: number): number
	local speed = 1 + settings.drawPerScribble * math.max(troopSize - 1, 0)
	return settings.drawSeconds / speed / math.max(1, waiting / 2) / self.tempo
end

-- Cette méthode permet de faire avancer le grand crayon : il trace un dessin à la fois, plutôt près du joueur (`x`, `z`) ou
-- qui attend depuis longtemps, d'autant plus vite que la troupe est grande ou que la file est longue.
function Page:stepPencil(now: number, troopSize: number, x: number, z: number)
	if self.pencil then
		local item = self.items[self.pencil]
		if now < item.readyAt then
			return
		end
		item.state = "alive"
		self.changed[item.index] = true
		self.pencil = nil
	end
	local chosen, bestScore, waiting = nil, math.huge, 0
	for index = 1, self.slots do
		local item = self.items[index]
		if item.state == "rest" and now >= item.readyAt then
			waiting += 1
			local distance = math.sqrt((item.x - x) ^ 2 + (item.z - z) ^ 2)
			local score = distance - (now - item.readyAt) * settings.drawPatience
			if score < bestScore then
				chosen, bestScore = item, score
			end
		end
	end
	-- Un vide au milieu du grand dessin passe comme les autres : au plus près du joueur
	local doodle, doodleX, doodleZ = self:nextDoodle(now, x, z)
	if doodle then
		waiting += 1
		if math.sqrt((doodleX - x) ^ 2 + (doodleZ - z) ^ 2) < bestScore then
			chosen = doodle
			doodle.x, doodle.z = doodleX, doodleZ
			self.items[doodle.index] = doodle
		end
	end
	if not chosen then
		return
	end
	local kind = if chosen.class == "doodle"
		then self:pickDoodle(chosen.kind)
		else self:pickKind(chosen.class, chosen.kind)
	self:redraw(chosen, kind, now, self:drawSeconds(troopSize, waiting))
	self.pencil = chosen.index
end

-- Cette méthode permet de figer la page lorsque le joueur la quitte ; seuls le crayon et la feuille qui se tourne y finissent leur travail
-- (`drift`), puis plus aucun calcul jusqu'à `resume`.
function Page:pause(now: number)
	self.pausedAt, self.caughtAt, self.isStill = now, now, false
end

-- Cette méthode permet de faire finir le crayon, et la feuille qui se tourne, lorsque le joueur est ailleurs, en (x, z) : vue de loin, la page
-- n'est jamais vide, et rien n'y change d'un coup à son retour. Coûte quelques secondes de calcul, puis plus rien (`isStill`).
function Page:drift(now: number, troopSize: number, x: number, z: number)
	if self.isStill then
		return
	elseif self.turnAt then
		if now >= self.turnAt then
			self:nextSheet(now, x, z)
			self:finishDrawing(now)
			self.isUnseen, self.isStill = true, true
		end
		return
	end
	self.isStill = self:catchUp(now, troopSize)
end

-- Cette méthode permet de rendre la page au joueur qui revient, telle qu'il l'a laissée : peinture fraîche, coups et pluies reprennent où ils
-- en étaient ; seul le crayon a continué, au rythme qu'il aurait eu. Le client a déjà tout.
function Page:resume(now: number, troopSize: number)
	local away = now - self.pausedAt
	for _, item in self.items do
		item.freshUntil += if item.wasFresh then away else 0
		item.dryAt += away
	end
	for _, strike in self.strikes do
		strike.at += away
	end
	for _, rain in self.rains do
		rain.nextAt += away
		rain.untilAt += away
	end
	if not self.turnAt then
		self:catchUp(now, troopSize)
	end
end

-- Cette méthode permet de retracer ce que le crayon aurait redessiné depuis le dernier appel, du plus ancien au plus récent. Renvoie vrai quand
-- plus rien n'attend.
function Page:catchUp(now: number, troopSize: number): boolean
	local waiting = {}
	for index = 1, self.slots do
		if self.items[index].state == "rest" then
			table.insert(waiting, self.items[index])
		end
	end
	table.sort(waiting, function(a, b)
		return if a.readyAt == b.readyAt then a.index < b.index else a.readyAt < b.readyAt
	end)
	local at = self.caughtAt
	if self.pencil then
		at = math.max(at, self.items[self.pencil].readyAt)
	end
	for rank, item in waiting do
		local seconds = self:drawSeconds(troopSize, #waiting - rank + 1)
		at = math.max(at, item.readyAt) + seconds
		if at > now then
			return false
		end
		self:redraw(item, self:pickKind(item.class, item.kind), at - seconds, seconds)
		item.state, item.seconds, self.caughtAt = "alive", math.max(seconds, SHOWN_SECONDS), at
	end
	return true
end

-- Cette méthode permet de mettre la feuille suivante lorsque la précédente est partie.
function Page:nextSheet(now: number, x: number, z: number)
	self.number += 1
	self.big, self.nextBig = self.nextBig, nil
	self:layout(now, x, z)
end

-- Cette méthode permet de faire sécher, redessiner et tourner la page lorsque le temps avance, le joueur étant en (x, z). Renvoie vrai quand une
-- nouvelle page vient d'arriver.
function Page:step(now: number, troopSize: number, x: number, z: number): boolean
	if self.turnAt then
		if now < self.turnAt then
			return false
		end
		self:nextSheet(now, x, z)
		return true
	elseif self.isUnseen then
		-- Arrivée pendant qu'il était ailleurs : il la découvre maintenant
		self.isUnseen = false
		return true
	end
	for index, item in self.items do
		if item.wasFresh and now >= item.freshUntil then
			item.wasFresh = false
			self.changed[index] = true
		elseif item.state == "wait" and now >= item.drawAt then
			item.state = "draw"
			self.changed[index] = true
		elseif item.state == "draw" and self.pencil ~= index and now >= item.readyAt then
			-- Dessins de la nouvelle page, tracés en cascade
			item.state = "alive"
			self.changed[index] = true
		end
	end
	self:stepPencil(now, troopSize, x, z)
	return false
end

-- Cette méthode permet de lister les disques où un dessin se touche, { x, z, radius } : un seul, sauf pour une zone étalée.
function Page.disks(item)
	return item.touch or { item }
end

-- Cette méthode permet de connaître la distance d'un point au bord d'un dessin, négative à l'intérieur.
function Page.distance(item, x: number, z: number): number
	local distance = math.sqrt((item.x - x) ^ 2 + (item.z - z) ^ 2) - item.radius
	for _, spot in item.touch or {} do
		local own = math.sqrt((spot.x - x) ^ 2 + (spot.z - z) ^ 2) - spot.radius
		distance = math.min(distance, own)
	end
	return distance
end

-- Cette méthode permet de lister les dessins à peindre dont le bord est à moins de `reach` d'un point, du plus proche au
-- plus lointain, lorsqu'un pinceau ou la pluie cherche ses cibles.
function Page:near(x: number, z: number, reach: number): { { index: number, distance: number } }
	local found = {}
	-- On peint ce qu'on voit : la zone dessinée sous ce point, ou le griffonnage, passe devant ses voisines
	local seen = if self.field.big then Drawings.zoneAt(self.big, x - self.bigX, z - self.bigZ) else nil
	for index, item in self.items do
		if Page.isAlive(item) then
			local distance = Page.distance(item, x, z)
			local isOnTop = item.class == "doodle" and distance <= 0
			if item.zone and item.zone == seen or isOnTop then
				distance = -math.huge
			end
			if distance <= reach then
				table.insert(found, { index = index, distance = distance })
			end
		end
	end
	table.sort(found, function(a, b)
		if a.distance == b.distance then
			return a.index < b.index
		end
		return a.distance < b.distance
	end)
	return found
end

-- Cette méthode permet de résumer un dessin pour le client lorsqu'il change : { numéro, état, genre (ou grand dessin), x, z, angle,
-- couches à passer, couches passées, peinture fraîche, durée du tracé }.
function Page:describe(index: number)
	local item = self.items[index]
	return {
		index,
		item.state,
		item.kind,
		item.x,
		item.z,
		item.angle,
		item.work,
		item.painted,
		item.wasFresh == true,
		item.seconds or 0,
	}
end

-- Cette méthode permet de décrire toute la page lorsqu'un client vient de charger le jeu.
function Page:describeAll()
	local list = {}
	for index in self.items do
		table.insert(list, self:describe(index))
	end
	return list
end

-- Cette méthode permet de récupérer puis d'oublier les dessins modifiés lorsque le serveur les envoie au client.
function Page:drainChanges()
	local list = {}
	for index in self.changed do
		table.insert(list, self:describe(index))
	end
	table.clear(self.changed)
	return list
end

return Page
