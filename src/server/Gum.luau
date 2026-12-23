-- La gomme : elle tombe sur la page, avale la peinture des dessins commencés, grossit, puis s'en va en rotant. Elle est un dessin
-- de la page comme un autre (Page.GUM) : pinceau, troupe, pluie et coups la colorient par Sim:paint, sans rien savoir d'elle. Ce
-- module ne tient que ce qu'elle décide : venir, manger, détaler, partir. Règles pures, sans service Roblox.
--
-- États : "fall" (elle tombe, intouchable), "alive", puis "rest" (coloriée, elle a éclaté), "left" (repartie) ou "gone" (emportée
-- par la page). Événement "gum" : `act` = "land", "bite" (`index` du dessin mordu), "poke" (frôlée), "dash" ou "left", et sa place `x`, `z`.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local ServerScriptService = game:GetService("ServerScriptService")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Balance = require(Shared:WaitForChild("Balance"))
local Drawings = require(Shared:WaitForChild("Drawings"))
local Server = ServerScriptService:WaitForChild("Server")
local Page = require(Server:WaitForChild("Page"))
local Stride = require(Server:WaitForChild("Stride"))

local settings = Balance.gum
-- Elle garde cette distance avec les bords de la page
local MARGIN = 5
-- Pendant qu'elle marche, sa place est envoyée au client à ce rythme
local TELL_EVERY = 0.1
-- Détour qu'elle fait pour un dessin presque fini plutôt que pour un dessin à peine commencé, en studs
local GREED = 20
-- Ce que coûte à ses yeux un stud de plus entre son repas et le joueur : elle aime être vue
local SHOW_OFF = 0.7
-- Une zone du grand dessin est son repas de secours, quand aucun petit dessin n'est commencé tout près : autant de studs de détour
local ZONE_DETOUR = 30

local Gum = {}

-- Cette méthode permet de convertir un travail en S (petits dessins de la page) en couches entières.
local function layers(page, work: number): number
	return math.max(1, math.round(work * page:workOf("small")))
end

-- Cette méthode permet de garder un point sur la page.
local function clampToPage(page, x: number, z: number): (number, number)
	local field = page.field
	local reachX, reachZ = field.halfX - MARGIN, field.halfZ - MARGIN
	return math.clamp(x, field.x - reachX, field.x + reachX), math.clamp(z, field.z - reachZ, field.z + reachZ)
end

-- Cette méthode permet de prévenir le client : sa place, son ventre et le temps qui lui reste.
local function tell(page, item, now: number)
	item.seconds = math.max(item.leavesAt - now, 0)
	item.toldAt, item.toldX, item.toldZ = now, item.x, item.z
	page.changed[Page.GUM] = true
end

-- Cette méthode permet d'annoncer un de ses gestes.
local function announce(sim, player, item, act: string, index: number?)
	sim:emit({ type = "gum", playerId = player.id, act = act, x = item.x, z = item.z, index = index })
end

-- Cette méthode permet de mettre à jour ce que son ventre change : sa taille, son travail, ce qu'elle rendra.
local function fill(page, item, taken: number)
	item.eaten += taken
	item.belly = math.min(item.eaten / layers(page, settings.appetite), 1)
	item.work = layers(page, settings.work) + math.round(item.eaten * settings.workPerEaten)
	-- Une couche volée se compte au prix de la peinture fraîche : ce qu'elle aurait rapporté
	item.bonus = item.eaten * settings.payback * Balance.page.freshMultiplier
	item.radius = settings.thin + (settings.fat - settings.thin) * item.belly
end

-- Cette méthode permet de savoir si le joueur joue vraiment : son pinceau a peint quelque chose il y a peu.
local function isPlaying(player, now: number): boolean
	return now - player.lastPaintAt < settings.idle
end

-- Cette méthode permet de savoir si la quête en cours attend encore une gomme battue.
local function isHunted(player): boolean
	local quests = player.quests
	local goal = quests.quest and quests.quest.goal
	return goal ~= nil
		and quests.isAccepted
		and not quests.isReady
		and goal.on == "pop"
		and (goal.where or {}).kind == "gum"
end

-- Cette méthode permet de tirer le temps entre deux gommes, en secondes.
local function pause(sim): number
	return settings.every * (1 + (sim.random() * 2 - 1) * settings.jitter)
end

-- Cette méthode permet de savoir si un dessin peut être mangé : commencé, pas fini, zone du grand dessin comprise.
local function isEdible(item): boolean
	return item.index ~= Page.GUM and Page.isAlive(item) and item.painted > 0
end

-- Cette méthode permet de trouver le dessin commencé le plus tentant depuis (x, z), à moins de `settings.sight` du joueur.
local function findPrey(page, player, x: number, z: number)
	local best, bestScore = nil, math.huge
	for _, item in page.items do
		if isEdible(item) and Page.distance(item, player.x, player.z) <= settings.sight then
			-- Proche, sous les yeux du joueur, et déjà bien peint : elle aime les grosses parts
			local score = math.sqrt((item.x - x) ^ 2 + (item.z - z) ^ 2) - GREED * item.painted / item.work
			score += Page.distance(item, player.x, player.z) * SHOW_OFF
			score += if item.zone then ZONE_DETOUR else 0
			if score < bestScore then
				best, bestScore = item, score
			end
		end
	end
	return best
end

-- Cette méthode permet de la faire tomber près du joueur, du côté d'un dessin commencé mais pas dessus : il la voit arriver, puis marcher
-- vers son repas.
local function arrive(sim, player, prey)
	local page, now = player.page, sim.now
	local toward = math.atan2(prey.z - player.z, prey.x - player.x)
	local side = if sim.random() < 0.5 then -1 else 1
	local x, z, bestDistance = prey.x, prey.z, -1
	-- D'un côté ou de l'autre du dessin ; contre un bord de la page, celui qui la laisse à distance du joueur
	for _, turn in { side * 0.7, -side * 0.7, side * 1.5 } do
		local tryX, tryZ = clampToPage(
			page,
			player.x + math.cos(toward + turn) * settings.landing,
			player.z + math.sin(toward + turn) * settings.landing
		)
		local distance = math.sqrt((tryX - player.x) ^ 2 + (tryZ - player.z) ^ 2)
		if distance > bestDistance + 1 then
			x, z, bestDistance = tryX, tryZ, distance
		end
	end
	local item = {
		index = Page.GUM,
		class = "gum",
		kind = "gum",
		x = x,
		z = z,
		angle = 0,
		state = "fall",
		readyAt = now + settings.fall,
		leavesAt = now + settings.fall + settings.stay,
		eaten = 0,
		biteAt = 0,
		dashAt = 0,
	}
	page:reset(item)
	fill(page, item, 0)
	page.items[Page.GUM] = item
	player.gumAt = now + pause(sim)
	player.stats.gums.came += 1
	tell(page, item, now)
	announce(sim, player, item, "land")
end

-- Cette méthode permet de choisir où elle détale : le bond qui l'éloigne le plus du joueur sans sortir de la page.
local function flee(item, player)
	local reach = settings.dash * (1 - settings.weight * item.belly)
	local away = math.atan2(item.z - player.z, item.x - player.x)
	local bestDistance = -1
	for _, turn in { 0, 0.7, -0.7, 1.4, -1.4 } do
		local x, z =
			clampToPage(player.page, item.x + math.cos(away + turn) * reach, item.z + math.sin(away + turn) * reach)
		local distance = (x - player.x) ^ 2 + (z - player.z) ^ 2
		if distance > bestDistance + 1 then
			item.goalX, item.goalZ, bestDistance = x, z, distance
		end
	end
end

-- Cette méthode permet de la faire marcher vers son repas et mordre dedans ; repue, elle ne bouge plus : elle digère.
local function feed(sim, player, item, dt: number)
	local page, now = player.page, sim.now
	local room = layers(page, settings.appetite) - item.eaten
	if room <= 0 then
		return
	end
	local prey = item.prey
	if not prey or not isEdible(prey) then
		prey = findPrey(page, player, item.x, item.z)
		item.prey = prey
	end
	if not prey then
		return
	end
	-- Au bord du dessin, à l'opposé du joueur : qui défend son dessin ne la touche pas sans le vouloir
	local away = math.atan2(prey.z - player.z, prey.x - player.x)
	local reach = prey.radius * 0.9 + item.radius + settings.elbow
	local goalX, goalZ = clampToPage(page, prey.x + math.cos(away) * reach, prey.z + math.sin(away) * reach)
	-- Installée, elle n'en fait pas le tour à chaque pas du joueur
	local isServed = item.table == prey and Page.distance(prey, item.x, item.z) <= item.radius + settings.elbow + 1
	if not isServed and Stride.moveTo(item, goalX, goalZ, settings.speed * dt) > 0.5 then
		return
	end
	item.table = prey
	if now >= item.biteAt then
		item.biteAt = now + settings.biteEvery
		local taken = page:erase(prey.index, math.min(layers(page, settings.bite), room))
		player.stats.gums.eaten += taken
		fill(page, item, taken)
		tell(page, item, now)
		announce(sim, player, item, "bite", prey.index)
	end
end

-- Cette méthode permet de la faire vivre pendant `dt` secondes. Coloriée, elle détale par bonds et oublie de manger ; sinon elle mange.
-- Joueur parti, tout s'arrête : elle ne vole jamais rien dans son dos.
local function live(sim, player, item, dt: number, isHere: boolean)
	local page, now = player.page, sim.now
	if not isHere then
		item.leavesAt += dt
		return
	end
	if now >= item.leavesAt then
		item.state = "left"
		player.stats.gums.left += 1
		tell(page, item, now)
		announce(sim, player, item, "left")
		return
	end
	if item.pokedAt ~= item.heardAt then
		-- Frôlée : elle sursaute, puis s'écarte d'un bond
		item.heardAt, item.dashAt = item.pokedAt, now + settings.startle
		announce(sim, player, item, "poke")
	end
	local isPoked = item.pokedAt ~= nil and now - item.pokedAt < settings.poke
	if isPoked or Page.isFresh(item, now) then
		if now >= item.dashAt then
			item.dashAt = now + settings.dashEvery
			flee(item, player)
			announce(sim, player, item, "dash")
		end
		if item.goalX and Stride.moveTo(item, item.goalX, item.goalZ, settings.dashSpeed * dt) == 0 then
			item.goalX = nil
		end
	elseif isPlaying(player, now) then
		feed(sim, player, item, dt)
	end
	local hasMoved = item.x ~= item.toldX or item.z ~= item.toldZ
	local isWarning = item.leavesAt - now <= settings.warn and item.seconds > settings.warn
	if isWarning or hasMoved and now >= item.toldAt + TELL_EVERY then
		tell(page, item, now)
	end
end

-- Cette méthode permet de faire venir la gomme quand son heure est là, puis de la faire vivre ; une seule à la fois.
function Gum.step(sim, player, dt: number)
	local page = player.page
	local isHere = page:covers(player.x, player.z, 6)
	local item = page.items[Page.GUM]
	local isWanted = isHunted(player)
	if player.gumWanted and not isWanted then
		-- Battue pour la quête : le rythme normal reprend
		player.gumAt = sim.now + pause(sim)
	end
	player.gumWanted = isWanted
	-- Ce que le joueur a tourné partout compte : une petite page, qui ne se tourne jamais, a aussi ses gommes
	local isDue = isWanted or math.max(page.number, player.pagesTurned + 1) >= settings.fromPage
	if item and item.state == "fall" then
		if sim.now >= item.readyAt then
			item.state = "alive"
			tell(page, item, sim.now)
		end
	elseif item and Page.isAlive(item) then
		live(sim, player, item, dt, isHere)
	elseif isDue and not page.turnAt and not player.welcome then
		player.gumAt = player.gumAt or sim.now + settings.first
		if isWanted then
			-- La quête commence, ou la précédente est repartie, ou la page l'a emportée : elle se presse
			player.gumAt = math.min(player.gumAt, sim.now + settings.hunt)
		end
		-- Grand dessin presque fini : la page l'emporterait en plein repas. Elle attend la suivante, sauf si une quête la réclame
		local isCalm = isWanted or Drawings.BIG_ZONES - page.zonesDone > settings.zonesLeft
		local isTime = isHere and isCalm and sim.now >= player.gumAt and isPlaying(player, sim.now)
		local prey = if isTime then findPrey(page, player, player.x, player.z) else nil
		if prey then
			arrive(sim, player, prey)
		end
	end
end

return table.freeze(Gum)
