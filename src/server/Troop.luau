-- Décisions des gribouillis : suivre, courir vers la peinture fraîche, peindre. Règles pures ; le client anime.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local ServerScriptService = game:GetService("ServerScriptService")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Balance = require(Shared:WaitForChild("Balance"))
local Characters = require(Shared:WaitForChild("Characters"))
local Layout = require(Shared:WaitForChild("Layout"))
local Server = ServerScriptService:WaitForChild("Server")
local Moves = require(Server:WaitForChild("Moves"))
local Page = require(Server:WaitForChild("Page"))
local Perks = require(Server:WaitForChild("Perks"))
local Stride = require(Server:WaitForChild("Stride"))

local settings = Balance.scribble
local ARRIVE_DISTANCE = 1.6
-- Un dessin qui bouge (la gomme) échappe à celui qui le peint au-delà de cette distance : il lui court après
local ESCAPE_DISTANCE = 4

local Troop = {}

-- Cette méthode permet de créer un gribouillis à côté de son joueur lorsqu'il entre dans l'équipe ; `index` : sa case, qui ne
-- sert qu'à le placer. Sa vitesse de peinture (`power`) suit ses étoiles, voir Sim:syncTroop.
function Troop.new(id: string, index: number, x: number, z: number)
	local dx, dz = Layout.followOffset(index)
	return {
		id = id,
		ink = Characters.BY_ID[id].ink,
		index = index,
		power = 1,
		-- Un Bagarreur s'en prend d'abord à la gomme
		isFighter = Characters.isFighter(id),
		x = x + dx,
		z = z + dz,
		mode = "follow",
		wait = 0,
		work = 0,
		-- Coup en cours (voir Moves) : fin de son geste, et suite d'un coup qui dure
		busyUntil = 0,
		act = nil,
	}
end

-- Cette méthode permet de connaître le score d'un dessin pour un gribouillis, le plus petit étant le meilleur : proche, et
-- peu fréquenté.
local function scoreOf(scribble, item): number
	local distance = math.sqrt((item.x - scribble.x) ^ 2 + (item.z - scribble.z) ^ 2)
	return distance + item.claims * settings.crowdPenalty
end

-- Cette méthode permet de savoir si un petit dessin est déjà pris par un gribouillis de sa couleur : ceux d'une autre couleur
-- le lui laissent et restent libres pour le suivant. Une zone du grand dessin est trop longue pour un seul, la gomme aussi : tous y vont.
local function isServed(player, scribble, item): boolean
	if settings.colorPenalty <= 0 or item.zone or item.index == Page.GUM or not scribble.ink then
		return false
	end
	local ink = Page.inkOf(item)
	if scribble.ink == ink then
		return false
	end
	for _, other in player.scribbles do
		if other.target == item and other.ink == ink then
			return true
		end
	end
	return false
end

-- Cette méthode permet de savoir si assez de monde s'occupe déjà de la gomme : elle encaisse à son rythme, un de plus perdrait son temps.
local function isCrowded(scribble, item, now: number): boolean
	return item.index == Page.GUM
		and item.claims >= Balance.gum.crowd
		and scribble.target ~= item
		and not Page.isRival(scribble, item, now)
end

-- Cette méthode permet de trouver le meilleur dessin lorsqu'un gribouillis cherche du travail : la peinture fraîche de son
-- joueur (`fresh`), ou n'importe quel dessin à portée du joueur ; proche, et peu fréquenté.
local function search(sim, player, scribble, fresh: boolean)
	local radius = if fresh then settings.leash else settings.idleRadius
	local best, bestScore = nil, math.huge
	for _, item in player.page.items do
		if if fresh then Page.isFresh(item, sim.now) else Page.isAlive(item) and not Page.isSpared(item, sim.now) then
			local isTaken = isServed(player, scribble, item) or isCrowded(scribble, item, sim.now)
			if Page.distance(item, player.x, player.z) <= radius and not isTaken then
				-- Elle clignote et personne ne s'en occupe : les désœuvrés foncent dessus
				local isLastCall = not fresh and item.index == Page.GUM
				local isFirst = isLastCall or Page.isRival(scribble, item, sim.now)
				local score = if isFirst then -math.huge else scoreOf(scribble, item)
				if score < bestScore or not best then
					best, bestScore = item, score
				end
			end
		end
	end
	return best
end

-- Cette méthode permet de trouver à un gribouillis libre un dessin frais de sa couleur parmi `fresh`, avec un petit détour au
-- plus. Jamais un dessin plus fréquenté que celui qu'il délaisse, ni un qui sécherait avant son arrivée : la couleur ne
-- coûte donc aucun dessin à la troupe.
local function searchOwn(scribble, fresh, now: number, speed: number)
	local plain, plainScore = nil, math.huge
	local own, ownScore = nil, math.huge
	for _, item in fresh do
		local score = scoreOf(scribble, item)
		if score < plainScore then
			plain, plainScore = item, score
		end
		if Page.inkOf(item) == scribble.ink and score < ownScore then
			local distance = math.sqrt((item.x - scribble.x) ^ 2 + (item.z - scribble.z) ^ 2)
			if distance < (item.freshUntil - now) * speed then
				own, ownScore = item, score
			end
		end
	end
	if own and own.claims <= plain.claims and ownScore <= plainScore + settings.colorPenalty then
		return own, ownScore
	end
	return nil, math.huge
end

-- Cette méthode permet de savoir si un Bagarreur a une gomme fraîche à combattre : aucune couleur ne l'en détourne.
local function hasRival(player, scribble, now: number): boolean
	local gum = player.page.items[Page.GUM]
	return gum ~= nil and Page.isRival(scribble, gum, now)
end

-- Cette méthode permet à chaque dessin frais d'appeler d'abord les gribouillis libres de sa couleur, le plus proche en
-- premier, avant que la troupe se serve ; les autres (et les violets, qui vont partout) choisissent ensuite dans `step`.
function Troop.callColors(sim, player)
	if settings.colorPenalty <= 0 or player.welcome or not player.page:covers(player.x, player.z, 6) then
		return
	end
	local free, fresh = {}, {}
	for _, scribble in player.scribbles do
		local target = scribble.target
		local isBusy = target and Page.isAlive(target) and (scribble.targetFresh or Page.isFresh(target, sim.now))
		if
			scribble.ink
			and not isBusy
			and not hasRival(player, scribble, sim.now)
			and not scribble.act
			and sim.now >= scribble.busyUntil
		then
			table.insert(free, scribble)
		end
	end
	if #free == 0 then
		return
	end
	for _, item in player.page.items do
		if Page.isFresh(item, sim.now) and Page.distance(item, player.x, player.z) <= settings.leash then
			table.insert(fresh, item)
		end
	end
	local speed = settings.speed * sim:troopPace(player)
	while #fresh > 0 and #free > 0 do
		local bestAt, best, bestScore = nil, nil, math.huge
		for at, scribble in free do
			local item, score = searchOwn(scribble, fresh, sim.now, speed)
			if item and score < bestScore then
				bestAt, best, bestScore = at, item, score
			end
		end
		if not bestAt then
			return
		end
		Stride.claim(table.remove(free, bestAt), best, true)
	end
end

-- Cette méthode permet de choisir ce que fait un gribouillis : garder son dessin, courir à la peinture fraîche, s'occuper.
local function choose(sim, player, scribble, dt: number)
	local onPage = player.page:covers(player.x, player.z, 6)
	local target = scribble.target
	if target then
		local far = (target.x - player.x) ^ 2 + (target.z - player.z) ^ 2 > (settings.leash + target.radius) ^ 2
		if not Page.isAlive(target) or far or not onPage then
			Stride.release(scribble)
			scribble.mode = "done"
		end
	end
	if not onPage then
		return
	end
	-- La peinture fraîche passe avant tout le reste ; un dessin qui redevient frais aussi. Un Bagarreur lâche tout pour la gomme
	local isDrawn = hasRival(player, scribble, sim.now) and scribble.target ~= player.page.items[Page.GUM]
	if not isDrawn and scribble.target and Page.isFresh(scribble.target, sim.now) then
		scribble.targetFresh = true
	elseif isDrawn or not (scribble.target and scribble.targetFresh) then
		local fresh = search(sim, player, scribble, true)
		if fresh and fresh ~= scribble.target then
			Stride.claim(scribble, fresh, true)
		end
	end
	if not scribble.target then
		scribble.wait -= dt
		if scribble.wait <= 0 then
			local idle = search(sim, player, scribble, false)
			if idle then
				Stride.claim(scribble, idle, false)
			else
				scribble.wait = 0.3
			end
		end
	end
end

-- Cette méthode permet de suivre le joueur lorsqu'un gribouillis n'a rien à peindre.
local function follow(sim, player, scribble, dt: number)
	local dx, dz = Layout.followOffset(scribble.index)
	local goalX, goalZ = player.x + dx, player.z + dz
	-- Rattrapage après une téléportation (marque-page, réapparition)
	if (goalX - scribble.x) ^ 2 + (goalZ - scribble.z) ^ 2 > 70 ^ 2 then
		scribble.x, scribble.z = goalX, goalZ
	end
	-- Un saut de rampe emporte aussi la troupe
	local leap = if sim.now < player.boostUntil then Balance.boost.troopPace else 1
	Stride.moveTo(scribble, goalX, goalZ, settings.speed * sim:troopPace(player) * leap * dt)
	Stride.setMode(sim, player, scribble, "follow", sim:troopPace(player))
end

-- Cette méthode permet d'occuper la troupe tant qu'un nouveau joueur n'a rien peint : elle ne peint pas à sa place, et va
-- montrer le premier dessin (`mode` "point") s'il ne comprend pas.
local function guide(sim, player, scribble, dt: number)
	local item = player.home.items[Page.WELCOME_SLOT]
	if player.welcome.step < 2 or player.page ~= player.home then
		follow(sim, player, scribble, dt)
		return
	end
	local dx, dz = Layout.workOffset(scribble.index, item.radius)
	Stride.moveTo(scribble, item.x + dx, item.z + dz, settings.speed * dt)
	Stride.setMode(sim, player, scribble, "point", sim:troopPace(player), item.x + dx, item.z + dz)
end

-- Cette méthode permet de faire vivre un gribouillis pendant `dt` secondes : choisir, courir, peindre.
function Troop.step(sim, player, scribble, dt: number)
	if player.welcome then
		guide(sim, player, scribble, dt)
		return
	end
	if Moves.step(sim, player, scribble, dt) then
		return
	end
	local pace = sim:troopPace(player)
	choose(sim, player, scribble, dt)
	local item = scribble.target

	if not item then
		follow(sim, player, scribble, dt)
		return
	end

	local dx, dz = Layout.workOffset(scribble.index, item.radius)
	local goalX, goalZ = item.x + dx, item.z + dz
	local escaped = (goalX - scribble.x) ^ 2 + (goalZ - scribble.z) ^ 2 > ESCAPE_DISTANCE ^ 2
	if scribble.mode ~= "paint" or escaped then
		if Stride.moveTo(scribble, goalX, goalZ, settings.speed * pace * dt) > ARRIVE_DISTANCE then
			Stride.setMode(sim, player, scribble, "run", sim:troopPace(player), goalX, goalZ)
			return
		end
		Stride.setMode(sim, player, scribble, "paint", sim:troopPace(player), goalX, goalZ)
	end

	local loud = Perks.paintPace(player, scribble.x, scribble.z)
	scribble.work += dt * pace * loud * scribble.power * (if scribble.targetFresh then 1 else settings.idlePace)
	Page.keepFresh(item, settings.paintSeconds, sim.now)
	while scribble.target == item and scribble.work >= settings.paintSeconds do
		scribble.work -= settings.paintSeconds
		if sim:paint(player, item.index, 1, "scribble", scribble) then
			scribble.wait = settings.idleDelay
			Stride.release(scribble)
			scribble.mode = "done"
		elseif not Page.isAlive(item) then
			break
		end
	end
end

return table.freeze(Troop)
