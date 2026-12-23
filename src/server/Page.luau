-- La page d'un joueur (chacun a la sienne, au même endroit) : ses dessins, le grand dessin en zones, la peinture fraîche,
-- le grand crayon qui redessine, et la page qui se tourne. Règles pures, sans service Roblox.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local ServerScriptService = game:GetService("ServerScriptService")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Balance = require(Shared:WaitForChild("Balance"))
local Drawings = require(Shared:WaitForChild("Drawings"))
local Layout = require(Shared:WaitForChild("Layout"))
local Doodles = require(ServerScriptService:WaitForChild("Server"):WaitForChild("Doodles"))

local settings = Balance.page
local SLOTS = settings.small + settings.medium
-- Premier dessin d'un nouveau joueur : le premier des petits
local WELCOME_SLOT = settings.medium + 1
-- Les griffonnages suivent les zones du grand dessin : ils s'ajoutent à la page à mesure qu'elle se peint
local FIRST_DOODLE = SLOTS + Drawings.BIG_ZONES + 1
-- Attente avant de rechercher une place quand il n'y en a pas
local DOODLE_RETRY = 0.25
-- La gomme : un dessin de plus, hors de la suite des emplacements, que pinceau, troupe, pluie et coups trouvent donc comme les autres
local GUM = Drawings.GUM
-- Un coup qui tombe à moins de ces studs d'elle est pour elle, pas pour le dessin sous ses pieds
local GUM_GRIP = 1.5

local Page = {}
Page.__index = Page

Page.SLOTS = SLOTS
Page.WELCOME_SLOT = WELCOME_SLOT
Page.FIRST_DOODLE = FIRST_DOODLE
Page.GUM = GUM

-- Cette méthode permet de disposer les emplacements en vrac, sans chevauchement, lorsqu'une page commence : des points
-- tirés au hasard se repoussent jusqu'à laisser la place à chacun et au grand dessin.
-- `isWelcome` : première page d'un nouveau joueur, un petit dessin est cloué devant lui et rien d'autre à portée de pinceau.
local function scatter(random: () -> number, isWelcome: boolean?)
	local halfX, halfZ = Layout.PAGE.halfX, Layout.PAGE.halfZ
	local spots = {}
	for index = 1, SLOTS do
		local class = if index <= settings.medium then "medium" else "small"
		local radius = Drawings.CLASS_SIZE[class] * 0.5 + 1
		table.insert(spots, {
			class = class,
			radius = radius,
			x = (random() * 2 - 1) * (halfX - radius),
			z = (random() * 2 - 1) * (halfZ - radius),
		})
	end
	if isWelcome then
		local first = spots[WELCOME_SLOT]
		first.x, first.z, first.isPinned = Layout.WELCOME.x, Layout.WELCOME.z, true
		-- La pointe du pinceau d'un joueur qui n'a pas bougé : une place vide, retirée à la fin
		table.insert(
			spots,
			{ radius = 3, x = Layout.SPAWN.x, z = Layout.SPAWN.z - Balance.stroke.offset, isPinned = true }
		)
	end
	local big = Layout.BIG
	for round = 1, 260 do
		local push = if round < 200 then 0.5 else 0.3
		for i, a in spots do
			for j = i + 1, #spots do
				local b = spots[j]
				local dx, dz = b.x - a.x, b.z - a.z
				local distance = math.max(math.sqrt(dx * dx + dz * dz), 0.01)
				local overlap = a.radius + b.radius - distance
				if overlap > 0 then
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
			local overX = Drawings.BIG_SIZE.x / 2 + a.radius - math.abs(a.x - big.x)
			local overZ = Drawings.BIG_SIZE.z / 2 + a.radius - math.abs(a.z - big.z)
			if overX > 0 and overZ > 0 then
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
	end
	if isWelcome then
		table.remove(spots)
	end
	return spots
end

-- Cette méthode permet de créer la première page lorsqu'un joueur arrive ; `random` renvoie un nombre dans [0, 1[
-- (injecté pour rendre les tests reproductibles).
function Page.new(random: () -> number)
	local self = setmetatable({
		random = random,
		number = 1,
		items = {},
		changed = {},
		zonesDone = 0,
		-- Grand dessin de cette page, et celui de la suivante, choisi dès que la page se tourne
		big = Drawings.FIRST_BIG,
		nextBig = nil,
		-- Genres demandés par la quête en cours, et combien la page doit en contenir (voir Page:want)
		wantedKinds = nil,
		wantedCount = 0,
	}, Page)
	self:layout(0, Layout.SPAWN.x, Layout.SPAWN.z)
	return self
end

-- Cette méthode permet de choisir le grand dessin d'une page lorsque la précédente est finie : jamais le même deux fois de
-- suite, et d'abord un que le joueur n'a jamais fini (`finished[nom]`), dans l'ordre du catalogue ; ensuite, la surprise.
function Page.pickBig(finished: { [string]: boolean }, previous: string?, random: () -> number): string
	local others = {}
	for _, id in Drawings.BIGS do
		if id ~= previous then
			if not finished[id] then
				return id
			end
			table.insert(others, id)
		end
	end
	return others[math.floor(random() * #others) + 1] or Drawings.FIRST_BIG
end

-- Cette méthode permet de compter les dessins présents par genre, tracés ou en train de l'être, griffonnages à part.
function Page:countKinds(): { [string]: number }
	local count = {}
	for index = 1, SLOTS do
		local item = self.items[index]
		if item and item.kind and item.state ~= "rest" then
			count[item.kind] = (count[item.kind] or 0) + 1
		end
	end
	return count
end

-- Cette méthode permet de savoir quel dessin demandé par la quête manque à la page dans cette taille ; nil si elle en a
-- assez.
function Page:missingKind(class: string, count: { [string]: number }): string?
	local present, best = 0, nil
	for _, kind in self.wantedKinds or {} do
		present += count[kind] or 0
		if Drawings.KINDS[kind].class == class and (not best or (count[kind] or 0) < (count[best] or 0)) then
			best = kind
		end
	end
	return if present < self.wantedCount then best else nil
end

-- Cette méthode permet de garantir `count` dessins des genres `kinds` lorsqu'une quête en demande : s'il en manque, le
-- crayon remplace tout de suite des dessins que personne n'a touchés, les plus proches du joueur en (x, z) sans être sous
-- ses pieds.
function Page:want(kinds: { string }?, count: number, now: number, x: number, z: number)
	self.wantedKinds, self.wantedCount = kinds, count
	if not kinds or self.turnAt then
		return
	end
	while true do
		local present = self:countKinds()
		local best, bestKind, bestDistance = nil, nil, math.huge
		for index = 1, SLOTS do
			local item = self.items[index]
			local kind = self:missingKind(item.class, present)
			local isFree = item.state == "alive" and item.painted == 0 and item.claims == 0
			if kind and isFree and not table.find(kinds, item.kind) and not Drawings.KINDS[item.kind].effect then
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
	for _, kind in Drawings.byClass(class) do
		if kind ~= previous then
			local score = (count[kind] or 0) + self.random() * 0.9
			if Drawings.KINDS[kind].effect then
				local present = count[kind] or 0
				score -= present * (1 - settings.effectWeight) + (if present == 0 then 0.5 else 0)
			end
			if score < bestScore then
				best, bestScore = kind, score
			end
		end
	end
	return best or Drawings.byClass(class)[1]
end

-- Cette méthode permet de choisir ce que montre un griffonnage : un petit dessin sans effet, ni demandé par la quête en
-- cours, et le moins présent parmi les autres griffonnages.
function Page:pickDoodle(previous: string?): string
	local best, bestScore = "skull", math.huge
	for _, kind in Drawings.byClass("small") do
		local isWanted = self.wantedKinds and table.find(self.wantedKinds, kind)
		if kind ~= previous and not isWanted and not Drawings.KINDS[kind].effect then
			local score = self.random() * 0.9
			for index = FIRST_DOODLE, #self.items do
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
	return math.round(settings.work[class] * math.min(1 + rate * (self.number - 1), settings.growth.max))
end

-- Cette méthode permet de poser une nouvelle page de dessins : les petits se tracent en cascade en partant du joueur, en
-- (`x`, `z`) ; le grand est déjà là. `isWelcome` : pour un nouveau joueur, le crayon trace d'abord un crâne juste devant lui.
function Page:layout(now: number, x: number, z: number, isWelcome: boolean?)
	self.items = {}
	table.clear(self.changed)
	self.zonesDone = 0
	self.pencil = nil
	self.turnAt = nil
	self.doodleAt = 0
	for index, spot in scatter(self.random, isWelcome) do
		local item = {
			index = index,
			class = spot.class,
			x = spot.x,
			z = spot.z,
			radius = Drawings.CLASS_SIZE[spot.class] * Drawings.TOUCH_RATIO,
			angle = (self.random() * 2 - 1) * 16,
			work = self:workOf(spot.class),
			state = "draw",
		}
		self:reset(item)
		self.items[index] = item
		item.kind = self:pickKind(spot.class, nil)
		local distance = math.sqrt((spot.x - x) ^ 2 + (spot.z - z) ^ 2)
		item.seconds = 0.2 + math.min(distance / Layout.PAGE.halfX, 1) * settings.introSeconds
		item.readyAt = now + item.seconds
		if isWelcome and index == WELCOME_SLOT then
			item.kind = "skull"
			item.angle = 0
			item.seconds = Balance.welcome.drawSeconds
			item.readyAt = now + item.seconds
			self.pencil = index
		elseif isWelcome then
			item.state = "wait"
			item.drawAt = now + Balance.welcome.drawSeconds
			item.readyAt = item.drawAt + item.seconds
		end
	end
	for zone, spot in Drawings.BIG_ART[self.big].zones do
		local index = SLOTS + zone
		local item = {
			index = index,
			zone = zone,
			class = "zone",
			-- Une zone porte le nom de son grand dessin : le client sait lequel afficher
			kind = self.big,
			-- Son disque principal : là où on la voit, donc là où la troupe se place
			x = Layout.BIG.x + spot.touch[1].x,
			z = Layout.BIG.z + spot.touch[1].z,
			radius = spot.touch[1].radius,
			touch = spot.touch,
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
	item.wasFresh = false
	item.claims = 0
end

-- Cette méthode permet de connaître la couleur d'un dessin ou d'une zone (numéro de ModelKit.PAINTS) lorsqu'un gribouillis
-- cherche la sienne ; la gomme n'en a pas.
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

-- Cette méthode permet de savoir si troupe, pluie et coups épargnent un dessin : la gomme, tant que son joueur ne l'a pas attaquée et
-- qu'elle ne clignote pas. C'est lui qui choisit le moment ; une troupe de sept l'achevait sinon en quatre secondes, sans lui.
function Page.isSpared(item, now: number): boolean
	return item.index == GUM and not Page.isFresh(item, now) and item.leavesAt - now > Balance.gum.warn
end

-- Cette méthode permet de savoir si un gribouillis est un Bagarreur face à la gomme que son joueur vient d'attaquer : elle passe avant
-- tout autre dessin.
function Page.isRival(scribble, item, now: number): boolean
	return scribble.isFighter == true and item.index == GUM and Page.isFresh(item, now)
end

-- Cette méthode permet de garder un dessin frais lorsqu'un gribouillis est déjà en train de le peindre :
-- arrivé à temps, il ne perd jamais le double parce que la peinture sèche sous son pinceau.
function Page.keepFresh(item, seconds: number, now: number)
	if now < item.freshUntil then
		item.freshUntil = math.max(item.freshUntil, now + seconds)
	end
end

-- Cette méthode permet de mouiller un dessin pendant `seconds` secondes lorsqu'un coup le touche : la troupe y court, et il paie
-- double comme si le joueur venait de le peindre.
function Page:wet(index: number, seconds: number, now: number, who: string?)
	local item = self.items[index]
	if not Page.isFresh(item, now) then
		item.wetBy = who
	end
	item.freshUntil = math.max(item.freshUntil, now + seconds)
	item.wasFresh = true
	self.changed[index] = true
end

-- Cette méthode permet de distinguer, d'un coup de pinceau sur la gomme, qui la frôle de qui l'attaque : le premier la fait bondir
-- (`pokedAt`, voir Gum) ; insister quand elle s'est écartée engage le combat, et la troupe accourt.
function Page.isChallenge(item, now: number): boolean
	if Page.isFresh(item, now) then
		return true
	end
	local since = now - (item.pokedAt or -math.huge)
	if since > Balance.gum.pokeMemory then
		item.pokedAt = now
		return false
	end
	return since >= Balance.gum.poke
end

-- Cette méthode permet de limiter ce que la gomme encaisse : une réserve, qui se remplit avec le temps, borne les couches qu'elle prend.
-- Renvoie celles qui passent, entières ; plus son ventre est plein, plus le combat dure.
function Page.soak(item, work: number, now: number): number
	local gum = Balance.gum
	local most = math.max(item.work * gum.gulp, 2)
	local pace = item.work / (gum.lean + (gum.full - gum.lean) * item.belly)
	local room = math.min((item.room or most) + (now - (item.soakedAt or now)) * pace, most)
	local taken = math.min(work, math.floor(room))
	item.room, item.soakedAt = room - taken, now
	return taken
end

-- Cette méthode permet de passer des couches sur un dessin lorsque le joueur ("brush"), sa troupe ("scribble"), une bombe de
-- peinture ("rain") ou un coup ("move") le touche. Renvoie, s'il vient d'être fini (sinon nil), l'encre gagnée et si elle est doublée.
function Page:paint(index: number, work: number, source: string, now: number): (number?, boolean)
	local item = self.items[index]
	if not Page.isAlive(item) then
		return nil, false
	end
	local byTroop = source ~= "brush"
	local double = byTroop and Page.isFresh(item, now)
	local added = math.min(if index == GUM then Page.soak(item, work, now) else work, item.work - item.painted)
	item.painted += added
	item.by[source] += added
	self.changed[index] = true

	if item.painted < item.work then
		if not byTroop and (index ~= GUM or Page.isChallenge(item, now)) then
			item.wetBy = nil
			item.freshUntil = math.max(item.freshUntil, now + settings.freshSeconds)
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
		item.readyAt = now + settings.restSeconds
	end
	-- Le double porte sur le travail, comme partout ; ce que rend la gomme, lui, ne dépend pas de qui la finit
	local ink = Page.worth(item)
	local extra = if double then item.work * settings.inkPerWork * (settings.freshMultiplier - 1) else 0
	return ink + extra, double
end

-- Cette méthode permet de connaître l'encre que rapporte un dessin fini, sans le double : son travail, et pour la gomme ce qu'elle
-- rend (`bonus`, en couches).
function Page.worth(item): number
	return (item.work + (item.bonus or 0)) * settings.inkPerWork
end

-- Cette méthode permet à la gomme d'avaler jusqu'à `work` couches d'un dessin commencé ; renvoie ce qu'elle a pris. Chacun de ceux
-- qui l'ont peint en perd sa part ; entièrement effacé, le dessin redevient neuf.
function Page:erase(index: number, work: number): number
	local item = self.items[index]
	if not Page.isAlive(item) or item.painted <= 0 then
		return 0
	end
	local taken = math.min(work, item.painted)
	local kept = (item.painted - taken) / item.painted
	item.painted -= taken
	for _, shares in { item.by, item.crew } do
		for name, painted in shares do
			shares[name] = painted * kept
		end
	end
	if item.painted <= 0 then
		item.freshUntil, item.wetBy = 0, nil
	end
	self.changed[index] = true
	return taken
end

-- Cette méthode permet de savoir si le grand dessin est fini lorsqu'une zone vient de l'être.
function Page:isComplete(): boolean
	return self.zonesDone == Drawings.BIG_ZONES
end

-- Cette méthode permet de commencer à tourner la page lorsque le grand dessin est fini ; plus rien ne se peint jusqu'à
-- la suivante, dont le grand dessin est choisi ici selon ceux déjà finis. Renvoie l'encre des dessins en cours, pour que le
-- travail commencé ne soit pas perdu.
function Page:startTurn(now: number, finished: { [string]: boolean }): number
	self.nextBig = Page.pickBig(finished, self.big, self.random)
	local refund = 0
	for index, item in self.items do
		if item.state == "alive" then
			-- La gomme recrache aussi ce qu'elle avait dans le ventre
			refund += (item.painted + (item.eaten or 0)) * settings.inkPerWork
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

-- Cette méthode permet de préparer un griffonnage lorsque le grand dessin a assez de zones peintes et un vide à remplir près
-- du joueur (`x`, `z`) ; renvoie son emplacement, neuf ou libéré par un griffonnage fini, et la place trouvée.
function Page:nextDoodle(now: number, x: number, z: number)
	if now < self.doodleAt then
		return nil
	end
	local allowed = math.min(math.floor(self.zonesDone * settings.doodle.perZone), settings.doodle.most)
	-- Les autres sont loin et le joueur n'a rien sous la main : un de plus, pour lui
	local isAlone = #self:near(x, z, settings.handyDistance) == 0
	if isAlone then
		allowed = settings.doodle.most + 1
	end
	local free, present = nil, 0
	for index = FIRST_DOODLE, #self.items do
		local item = self.items[index]
		if item.state ~= "rest" then
			present += 1
		elseif now >= item.readyAt then
			free = free or item
		end
	end
	-- Un griffonnage qui vient d'éclater garde sa place dans le compte : il ne renaît pas aussitôt ailleurs
	if present >= allowed or not free and #self.items - FIRST_DOODLE + 1 >= allowed then
		return nil
	end
	local spotX, spotZ = Doodles.find(self.big, self.items, SLOTS + 1, Page.distance, x, z, isAlone)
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
	for index = 1, SLOTS do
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
	local speed = 1 + settings.drawPerScribble * math.max(troopSize - 1, 0)
	self:redraw(chosen, kind, now, settings.drawSeconds / speed / math.max(1, waiting / 2))
	self.pencil = chosen.index
end

-- Cette méthode permet de faire sécher, redessiner et tourner la page lorsque le temps avance, le joueur étant en (x, z). Renvoie vrai quand une
-- nouvelle page vient d'arriver.
function Page:step(now: number, troopSize: number, x: number, z: number): boolean
	if self.turnAt then
		if now < self.turnAt then
			return false
		end
		self.number += 1
		self.big, self.nextBig = self.nextBig, nil
		self:layout(now, x, z)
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
	if not item.touch then
		return { item }
	end
	local disks = {}
	for _, spot in item.touch do
		table.insert(disks, { x = Layout.BIG.x + spot.x, z = Layout.BIG.z + spot.z, radius = spot.radius })
	end
	return disks
end

-- Cette méthode permet de connaître la distance d'un point au bord d'un dessin, négative à l'intérieur.
function Page.distance(item, x: number, z: number): number
	local distance = math.sqrt((item.x - x) ^ 2 + (item.z - z) ^ 2) - item.radius
	for _, spot in item.touch or {} do
		local own = math.sqrt((Layout.BIG.x + spot.x - x) ^ 2 + (Layout.BIG.z + spot.z - z) ^ 2) - spot.radius
		distance = math.min(distance, own)
	end
	return distance
end

-- Cette méthode permet de lister les dessins à peindre dont le bord est à moins de `reach` d'un point, du plus proche au
-- plus lointain, lorsqu'un pinceau ou la pluie cherche ses cibles.
function Page:near(x: number, z: number, reach: number): { { index: number, distance: number } }
	local found = {}
	-- On peint ce qu'on voit : la zone dessinée sous ce point, le griffonnage, ou la gomme debout devant, passe devant ses voisines
	local seen = Drawings.zoneAt(self.big, x - Layout.BIG.x, z - Layout.BIG.z)
	for index, item in self.items do
		if Page.isAlive(item) then
			local distance = Page.distance(item, x, z)
			local isOnTop = item.class == "doodle" and distance <= 0 or index == GUM and distance <= GUM_GRIP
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
-- couches à passer, couches passées, peinture fraîche, durée du tracé (pour la gomme : temps qu'elle reste), ventre de la gomme (0 à 1) }.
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
		item.belly,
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
