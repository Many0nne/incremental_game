-- Décisions des gribouillis : suivre, courir vers la peinture fraîche, peindre. Règles pures ; le client anime.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local ServerScriptService = game:GetService("ServerScriptService")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Balance = require(Shared:WaitForChild("Balance"))
local Characters = require(Shared:WaitForChild("Characters"))
local Layout = require(Shared:WaitForChild("Layout"))
local Server = ServerScriptService:WaitForChild("Server")
local Page = require(Server:WaitForChild("Page"))
local Perks = require(Server:WaitForChild("Perks"))

local settings = Balance.scribble
local ARRIVE_DISTANCE = 1.6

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
		x = x + dx,
		z = z + dz,
		mode = "follow",
		wait = 0,
		work = 0,
	}
end

-- Cette méthode permet de changer l'activité d'un gribouillis et de prévenir les clients lorsqu'elle change vraiment ;
-- `x`, `z` : là où il va, car chaque joueur a ses propres dessins.
local function setMode(sim, player, scribble, mode: string, x: number?, z: number?)
	local pace = sim:troopPace(player)
	if scribble.mode == mode and scribble.sent == scribble.target and scribble.sentPace == pace then
		return
	end
	scribble.mode = mode
	scribble.sent = scribble.target
	scribble.sentPace = pace
	sim:emit({
		type = "scribble",
		playerId = player.id,
		id = scribble.id,
		mode = mode,
		x = x,
		z = z,
		faceX = scribble.target and scribble.target.x,
		pace = pace,
	})
end

-- Cette méthode permet de libérer le dessin visé lorsqu'il est fini, trop loin, ou remplacé par un meilleur.
function Troop.release(scribble)
	if scribble.target then
		scribble.target.claims -= 1
		scribble.target = nil
	end
end

-- Cette méthode permet de réserver un dessin lorsqu'un gribouillis le choisit : la troupe se répartit d'elle-même.
local function claim(scribble, item, fresh: boolean)
	Troop.release(scribble)
	item.claims += 1
	scribble.target = item
	scribble.targetFresh = fresh
	scribble.work = 0
	if scribble.mode == "paint" then
		scribble.mode = "done"
	end
end

-- Cette méthode permet de connaître le score d'un dessin pour un gribouillis, le plus petit étant le meilleur : proche, et
-- peu fréquenté.
local function scoreOf(scribble, item): number
	local distance = math.sqrt((item.x - scribble.x) ^ 2 + (item.z - scribble.z) ^ 2)
	return distance + item.claims * settings.crowdPenalty
end

-- Cette méthode permet de savoir si un petit dessin est déjà pris par un gribouillis de sa couleur : ceux d'une autre couleur
-- le lui laissent et restent libres pour le suivant. Une zone du grand dessin est trop longue pour un seul : tous y vont.
local function isServed(player, scribble, item): boolean
	if settings.colorPenalty <= 0 or item.zone or not scribble.ink then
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

-- Cette méthode permet de trouver le meilleur dessin lorsqu'un gribouillis cherche du travail : la peinture fraîche de son
-- joueur (`fresh`), ou n'importe quel dessin à portée du joueur ; proche, et peu fréquenté.
local function search(sim, player, scribble, fresh: boolean)
	local radius = if fresh then settings.leash else settings.idleRadius
	local best, bestScore = nil, math.huge
	for _, item in player.page.items do
		if if fresh then Page.isFresh(item, sim.now) else Page.isAlive(item) then
			if Page.distance(item, player.x, player.z) <= radius and not isServed(player, scribble, item) then
				local score = scoreOf(scribble, item)
				if score < bestScore then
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

-- Cette méthode permet à chaque dessin frais d'appeler d'abord les gribouillis libres de sa couleur, le plus proche en
-- premier, avant que la troupe se serve ; les autres (et les violets, qui vont partout) choisissent ensuite dans `step`.
function Troop.callColors(sim, player)
	if settings.colorPenalty <= 0 or player.welcome or not Layout.onPage(player.x, player.z, 6) then
		return
	end
	local free, fresh = {}, {}
	for _, scribble in player.scribbles do
		local target = scribble.target
		local isBusy = target and Page.isAlive(target) and (scribble.targetFresh or Page.isFresh(target, sim.now))
		if scribble.ink and not isBusy then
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
		claim(table.remove(free, bestAt), best, true)
	end
end

-- Cette méthode permet d'avancer vers un point sans le dépasser ; renvoie la distance restante.
local function moveTo(scribble, x: number, z: number, distance: number): number
	local dx, dz = x - scribble.x, z - scribble.z
	local length = math.sqrt(dx * dx + dz * dz)
	if length <= distance then
		scribble.x, scribble.z = x, z
		return 0
	end
	scribble.x += dx / length * distance
	scribble.z += dz / length * distance
	return length - distance
end

-- Cette méthode permet de choisir ce que fait un gribouillis : garder son dessin, courir à la peinture fraîche, s'occuper.
local function choose(sim, player, scribble, dt: number)
	local onPage = Layout.onPage(player.x, player.z, 6)
	local target = scribble.target
	if target then
		local far = (target.x - player.x) ^ 2 + (target.z - player.z) ^ 2 > (settings.leash + target.radius) ^ 2
		if not Page.isAlive(target) or far or not onPage then
			Troop.release(scribble)
			scribble.mode = "done"
		end
	end
	if not onPage then
		return
	end
	-- La peinture fraîche passe avant tout le reste ; un dessin qui redevient frais aussi
	if scribble.target and Page.isFresh(scribble.target, sim.now) then
		scribble.targetFresh = true
	elseif not (scribble.target and scribble.targetFresh) then
		local fresh = search(sim, player, scribble, true)
		if fresh and fresh ~= scribble.target then
			claim(scribble, fresh, true)
		end
	end
	if not scribble.target then
		scribble.wait -= dt
		if scribble.wait <= 0 then
			local idle = search(sim, player, scribble, false)
			if idle then
				claim(scribble, idle, false)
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
	moveTo(scribble, goalX, goalZ, settings.speed * sim:troopPace(player) * leap * dt)
	setMode(sim, player, scribble, "follow")
end

-- Cette méthode permet d'occuper la troupe tant qu'un nouveau joueur n'a rien peint : elle ne peint pas à sa place, et va
-- montrer le premier dessin (`mode` "point") s'il ne comprend pas.
local function guide(sim, player, scribble, dt: number)
	local item = player.page.items[Page.WELCOME_SLOT]
	if player.welcome.step < 2 then
		follow(sim, player, scribble, dt)
		return
	end
	local dx, dz = Layout.workOffset(scribble.index, item.radius)
	moveTo(scribble, item.x + dx, item.z + dz, settings.speed * dt)
	setMode(sim, player, scribble, "point", item.x + dx, item.z + dz)
end

-- Cette méthode permet de faire vivre un gribouillis pendant `dt` secondes : choisir, courir, peindre.
function Troop.step(sim, player, scribble, dt: number)
	if player.welcome then
		guide(sim, player, scribble, dt)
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
	if scribble.mode ~= "paint" then
		if moveTo(scribble, goalX, goalZ, settings.speed * pace * dt) > ARRIVE_DISTANCE then
			setMode(sim, player, scribble, "run", goalX, goalZ)
			return
		end
		setMode(sim, player, scribble, "paint", goalX, goalZ)
	end

	local loud = Perks.paintPace(player, scribble.x, scribble.z)
	scribble.work += dt * pace * loud * scribble.power * (if scribble.targetFresh then 1 else settings.idlePace)
	Page.keepFresh(item, settings.paintSeconds, sim.now)
	while scribble.target == item and scribble.work >= settings.paintSeconds do
		scribble.work -= settings.paintSeconds
		if sim:paint(player, item.index, 1, "scribble") then
			scribble.wait = settings.idleDelay
			Troop.release(scribble)
			scribble.mode = "done"
		elseif not Page.isAlive(item) then
			break
		end
	end
end

return table.freeze(Troop)
