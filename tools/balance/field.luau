--!optimize 2
-- La page simulée : dessins, grand crayon, pinceau, troupe, coups, gomme et lumière. Reprend les règles de src/server
-- (Page, Troop, Brush, Sim) sans Roblox et au pas de `config.dt`, et y ajoute celles de docs/design/premiere-heure.md.
-- `S` désigne le travail d'un petit dessin de la page en cours : les coups se comptent en S pour suivre la progression.
local field = {}

local HALF_X, HALF_Z = 70, 54
local BIG = { x = 0, z = -20, width = 62, depth = 31 }
local SIZE = { small = 14, medium = 20 }
local TOUCH = 0.4

-- Centre, rayon et couleur (1 rouge, 2 bleu, 3 jaune) des dix zones du grand dessin, relevés sur le dragon
local ZONES = {
	{ x = -20.0, z = 5.7, radius = 6.8, color = 1 },
	{ x = -11.0, z = 3.9, radius = 4.1, color = 3 },
	{ x = -2.1, z = 3.5, radius = 6.2, color = 2 },
	{ x = 12.6, z = 1.9, radius = 6.4, color = 1 },
	{ x = 6.5, z = -5.3, radius = 6.5, color = 3 },
	{ x = 22.3, z = 5.6, radius = 4.0, color = 2 },
	{ x = 26.1, z = -0.2, radius = 5.0, color = 3 },
	{ x = -6.6, z = 10.0, radius = 4.0, color = 1 },
	{ x = 13.4, z = 7.7, radius = 4.3, color = 3 },
	{ x = 3.0, z = 9.0, radius = 4.0, color = 2 },
}

-- Cette méthode permet de créer un générateur aléatoire reproductible lorsqu'on veut rejouer la même partie.
function field.random(seed: number): () -> number
	local state = seed * 7919 + 17
	return function()
		state = (state * 16807) % 2147483647
		return state / 2147483647
	end
end

-- Cette méthode permet de disposer les emplacements en vrac, comme Page.luau, lorsqu'on prépare un jeu de pages.
local function scatter(config, random)
	local spots = {}
	for index = 1, config.page.small + config.page.medium do
		local class = if index <= config.page.medium then "medium" else "small"
		local radius = SIZE[class] * 0.5 + 1
		table.insert(spots, {
			class = class,
			radius = radius,
			x = (random() * 2 - 1) * (HALF_X - radius),
			z = (random() * 2 - 1) * (HALF_Z - radius),
		})
	end
	for round = 1, 260 do
		local push = if round < 200 then 0.5 else 0.3
		for i, a in spots do
			for j = i + 1, #spots do
				local b = spots[j]
				local dx, dz = b.x - a.x, b.z - a.z
				local distance = math.max(math.sqrt(dx * dx + dz * dz), 0.01)
				local overlap = a.radius + b.radius - distance
				if overlap > 0 then
					local ux, uz = dx / distance * overlap * push, dz / distance * overlap * push
					a.x -= ux
					a.z -= uz
					b.x += ux
					b.z += uz
				end
			end
			local overX = BIG.width / 2 + a.radius - math.abs(a.x - BIG.x)
			local overZ = BIG.depth / 2 + a.radius - math.abs(a.z - BIG.z)
			if overX > 0 and overZ > 0 then
				if overX < overZ then
					a.x += (if a.x < BIG.x then -1 else 1) * overX
				else
					local fits = BIG.z - BIG.depth / 2 + HALF_Z >= a.radius * 2
					a.z += (if fits and a.z < BIG.z then -1 else 1) * overZ
				end
			end
			a.x = math.clamp(a.x, -HALF_X + a.radius, HALF_X - a.radius)
			a.z = math.clamp(a.z, -HALF_Z + a.radius, HALF_Z - a.radius)
		end
	end
	return spots
end

-- Cette méthode permet de démarrer une partie lorsqu'on fournit les réglages et un profil de joueur.
function field.new(config, profile, seed: number)
	local random = field.random(seed)
	local g = {
		config = config,
		profile = profile,
		random = random,
		now = 0,
		zone = 1,
		page = 1,
		dominant = nil,
		x = 0,
		z = 46,
		ink = 0,
		-- Ce que boivent les feuilles de Buvard, en part des pots
		sheets = 0,
		coins = 0,
		-- Pièces arrivées sans passer par les pots : à encaisser par career.luau
		direct = 0,
		brush = 1,
		notch = 0,
		pot = 1,
		troop = {},
		wanted = nil,
		beatStacks = 0,
		beatUntil = 0,
		hasteUntil = 0,
		rains = {},
		lights = {},
		nextStroke = 0,
		pauseUntil = 0,
		choices = 0,
		nextEraser = math.huge,
		doublesOnPage = 0,
		finished = {},
		matched = 0,
		layouts = {},
		stats = {
			ink = 0,
			lost = 0,
			brush = 0,
			troop = 0,
			coup = 0,
			doubles = 0,
			pops = 0,
			coups = 0,
			erasers = 0,
			onPage = 0,
			blank = 0,
			pages = 0,
			turns = {},
		},
	}
	-- Seize dispositions suffisent : les tirer à chaque page coûterait plus que toute la partie
	for index = 1, 16 do
		g.layouts[index] = scatter(config, random)
	end
	field.layout(g)
	return g
end

-- Cette méthode permet de connaître la contenance des pots, feuilles de Buvard comprises.
function field.capacity(g): number
	return g.config.pots[g.pot].cap * (1 + g.sheets)
end

-- Cette méthode permet d'ajouter un gribouillis à la troupe lorsqu'il entre dans une case ; `stars` : ses étoiles.
function field.join(g, character, stars: number)
	table.insert(g.troop, {
		character = character,
		color = character.color,
		coup = g.config.coups[character.coup],
		power = 1 + g.config.collection.perStar * stars,
		index = #g.troop + 1,
		x = g.x,
		z = g.z,
		wait = 0,
		work = 0,
		painting = false,
	})
end

-- Cette méthode permet de connaître le travail d'une classe de dessin lorsque la page se pose ou qu'un coup part.
function field.workOf(g, class: string): number
	local page = g.config.page
	local rate = if class == "zone" then page.growth.zone else page.growth.drawing
	local growth = math.min(1 + rate * (g.page - 1), page.growth.max)
	return math.max(1, math.round(page.work[class] * growth * g.config.zones[g.zone].work))
end

-- Cette méthode permet de choisir le dessin d'un emplacement lorsque le crayon trace : pas deux fois le même, plutôt un
-- absent, plutôt la couleur dominante de la page, toujours de quoi déclencher les effets et remplir la quête.
local function pickKind(g, class: string, previous)
	local count = {}
	for _, item in g.items do
		if item.kind and item.state ~= "rest" then
			count[item.kind] = (count[item.kind] or 0) + 1
		end
	end
	local best, bestScore = nil, math.huge
	for _, kind in g.config.kinds[g.config.zones[g.zone].kinds] do
		if kind.class == class and kind ~= previous then
			local score = (count[kind] or 0) + g.random() * 0.9
			if kind.keep and (count[kind] or 0) < kind.keep then
				score -= kind.keep + 1
			elseif kind.effect and not count[kind] then
				score -= 0.5
			end
			if g.dominant and kind.color == g.dominant then
				score -= g.config.page.dominance
			end
			if g.wanted and g.wanted.kind == kind.name and (count[kind] or 0) < 3 then
				score -= 1.5
			end
			if score < bestScore then
				best, bestScore = kind, score
			end
		end
	end
	return best
end

-- Cette méthode permet de rendre un dessin à son trait nu lorsqu'il se dessine.
local function reset(item)
	item.painted = 0
	item.freshUntil = 0
	item.bonus = false
	item.wet = false
	item.claims = 0
end

-- Cette méthode permet de poser une page neuve lorsque la partie commence, que la page tourne ou que la zone change.
function field.layout(g)
	local config = g.config
	g.items = {}
	g.zonesDone = 0
	g.pencil = nil
	g.turnAt = nil
	g.target = nil
	g.eraser = nil
	g.doublesOnPage = 0
	g.small = field.workOf(g, "small")
	table.clear(g.rains)
	table.clear(g.lights)
	local spots = g.layouts[math.floor(g.random() * #g.layouts) + 1]
	-- Un miroir au hasard double la variété sans recalcul
	local flip = if g.random() < 0.5 then -1 else 1
	for index, spot in spots do
		local item = {
			index = index,
			class = spot.class,
			x = spot.x * flip,
			z = spot.z,
			radius = SIZE[spot.class] * TOUCH,
			work = field.workOf(g, spot.class),
			state = "draw",
		}
		reset(item)
		g.items[index] = item
		item.kind = pickKind(g, spot.class, nil)
		item.color = item.kind.color
		local distance = math.sqrt((item.x - g.x) ^ 2 + (item.z - g.z) ^ 2)
		item.readyAt = g.now + 0.2 + math.min(distance / HALF_X, 1) * config.page.introSeconds
	end
	g.slots = #spots
	for _, spot in ZONES do
		local item = {
			index = #g.items + 1,
			class = "zone",
			x = BIG.x + spot.x,
			z = BIG.z + spot.z,
			radius = spot.radius,
			color = spot.color,
			work = field.workOf(g, "zone"),
			state = "alive",
		}
		reset(item)
		table.insert(g.items, item)
	end
end

-- Cette méthode permet de savoir si un gribouillis ose peindre là lorsque la page est noire : près du joueur ou éclairé.
local function isLit(g, item): boolean
	local dark = g.config.zones[g.zone].dark
	if not dark then
		return true
	end
	if math.sqrt((item.x - g.x) ^ 2 + (item.z - g.z) ^ 2) - item.radius <= dark.halo then
		return true
	end
	for _, light in g.lights do
		if g.now < light.untilAt and (item.x - light.x) ^ 2 + (item.z - light.z) ^ 2 <= dark.radius ^ 2 then
			return true
		end
	end
	return false
end

-- Cette méthode permet de ranger de l'encre dans les pots lorsqu'un dessin est fini ; le trop-plein est perdu.
local function store(g, amount: number)
	local room = math.max(field.capacity(g) - g.ink, 0)
	local kept = math.min(room, amount)
	g.ink += kept
	g.stats.ink += kept
	g.stats.lost += amount - kept
end

-- Cette méthode permet de trouver les dessins les plus proches d'un point lorsqu'un coup cherche ses cibles.
local function nearest(g, x: number, z: number, reach: number, count: number, filter)
	local found = {}
	for _, item in g.items do
		if item.state == "alive" and item.class ~= "eraser" and (not filter or filter(item)) then
			local distance = math.sqrt((item.x - x) ^ 2 + (item.z - z) ^ 2) - item.radius
			if distance <= reach then
				table.insert(found, { item = item, distance = distance })
			end
		end
	end
	table.sort(found, function(a, b)
		return if a.distance == b.distance then a.item.index < b.item.index else a.distance < b.distance
	end)
	local list = {}
	for index = 1, math.min(count, #found) do
		list[index] = found[index].item
	end
	return list
end

-- Cette méthode permet de déclencher le coup d'un gribouillis lorsqu'il vient de finir un dessin touché par le joueur.
local function strike(g, scribble, item)
	local coup = scribble.coup
	if not coup or not coup.kind then
		return
	end
	g.stats.coups += 1
	local work = (coup.work or 0) * g.small
	local kind = coup.kind
	if kind == "splash" then
		for _, other in nearest(g, item.x, item.z, 60, coup.count) do
			field.paint(g, other, work, "coup")
		end
	elseif kind == "ring" then
		for _, other in nearest(g, item.x, item.z, coup.radius, 99) do
			field.paint(g, other, work, "coup")
		end
	elseif kind == "zone" then
		local list = nearest(g, item.x, item.z, 200, 1, function(other)
			return other.class == "zone"
		end)
		if list[1] then
			field.paint(g, list[1], work, "coup")
		end
	elseif kind == "finish" then
		for _, other in
			nearest(g, item.x, item.z, 60, coup.count, function(other)
				return other.class == "small"
			end)
		do
			field.paint(g, other, other.work, "coup")
		end
	elseif kind == "started" then
		for _, other in
			nearest(g, item.x, item.z, 200, coup.count, function(other)
				return other.class ~= "zone" and (coup.any or other.painted > 0)
			end)
		do
			field.paint(g, other, other.work, "coup")
		end
	elseif kind == "haste" then
		g.hasteUntil = g.now + coup.seconds
		g.hastePace = coup.pace
	elseif kind == "relight" then
		-- Même sèche : ce que le joueur a commencé redevient frais, dans la limite des `count` dessins les plus proches
		for _, other in
			nearest(g, item.x, item.z, 200, coup.count, function(other)
				return other.painted > 0
			end)
		do
			other.freshUntil = g.now + g.config.page.freshSeconds
			field.paint(g, other, work, "coup")
		end
	elseif kind == "wet" then
		for _, other in
			nearest(g, item.x, item.z, 60, coup.count, function(other)
				return other.class ~= "zone" and not other.bonus
			end)
		do
			other.bonus = true
			if coup.seconds then
				-- Mouillé : la troupe accourt comme sur la peinture fraîche, mais sans ta touche il n'y aura pas de coup
				other.freshUntil = math.max(other.freshUntil, g.now + coup.seconds)
				other.wet = true
			end
		end
	elseif kind == "sheet" then
		-- Une feuille de plus sur les pots, jusqu'au prochain versement
		g.sheets = math.min(g.sheets + coup.share, coup.share * coup.most)
	elseif kind == "far" then
		-- Les dessins commencés les plus loin de toute la troupe, finis et payés double
		local started = {}
		for _, other in g.items do
			if other.state == "alive" and other.class ~= "eraser" and other.class ~= "zone" and other.painted > 0 then
				local distance = math.huge
				for _, one in g.troop do
					distance = math.min(distance, (other.x - one.x) ^ 2 + (other.z - one.z) ^ 2)
				end
				table.insert(started, { item = other, distance = distance })
			end
		end
		table.sort(started, function(a, b)
			return if a.distance == b.distance then a.item.index < b.item.index else a.distance > b.distance
		end)
		for at = 1, math.min(coup.count, #started) do
			local other = started[at].item
			other.freshUntil = math.max(other.freshUntil, g.now + 1)
			field.paint(g, other, other.work, "coup")
		end
	elseif kind == "twins" then
		-- Une zone du grand dessin n'a pas de jumeau : la zone voisine avance à la place
		local zone = item.class == "zone"
		for _, other in
			nearest(g, item.x, item.z, 200, if zone then 1 else 99, function(other)
				return if zone then other.class == "zone" else other.kind == item.kind
			end)
		do
			if coup.double then
				other.freshUntil = math.max(other.freshUntil, g.now + 1)
			end
			field.paint(g, other, work, "coup")
		end
	elseif kind == "trail" then
		scribble.trail = { work = work, done = {} }
	elseif kind == "giant" then
		scribble.giant = { untilAt = g.now + coup.seconds, work = work, done = {} }
	end
end

-- Cette méthode permet de déclencher l'effet d'un dessin lorsqu'il vient d'être fini : boombox, pluie ou lumière.
local function trigger(g, item)
	local effect = item.kind and item.kind.effect
	local config = g.config
	if effect == "beat" then
		g.beatStacks = math.min(g.beatStacks + 1, config.beat.maxStacks)
		g.beatUntil = g.now + config.beat.seconds
	elseif effect == "rain" then
		table.insert(g.rains, { x = item.x, z = item.z, untilAt = g.now + config.rain.seconds, nextAt = g.now + 0.6 })
	elseif effect == "light" then
		for at = #g.lights, 1, -1 do
			if g.now >= g.lights[at].untilAt then
				table.remove(g.lights, at)
			end
		end
		table.insert(g.lights, { x = item.x, z = item.z, untilAt = g.now + config.zones[g.zone].dark.seconds })
	end
end

-- Cette méthode permet de peindre un dessin et de le payer lorsqu'il est fini ; `source` : brush, scribble, rain, coup ;
-- `scribble` : celui qui peint, pour son coup.
function field.paint(g, item, work: number, source: string, scribble)
	if item.state ~= "alive" or work <= 0 then
		return
	end
	local config = g.config
	local stats = g.stats
	local byTroop = source ~= "brush"
	local fresh = g.now < item.freshUntil
	local added = math.min(work, item.work - item.painted)
	item.painted += added
	if source == "brush" then
		stats.brush += added
	elseif source == "scribble" then
		stats.troop += added
	else
		stats.coup += added
	end
	if item.painted < item.work - 1e-6 then
		if not byTroop then
			item.freshUntil = g.now + config.page.freshSeconds
			item.wet = false
		end
		return
	end

	if item.class == "eraser" then
		store(g, item.eaten * config.eraser.payback)
		stats.erasers += 1
		item.state = "gone"
		g.eraser = nil
		return
	end
	local double = byTroop and fresh
	-- Un dessin mouillé par Tako paie une fois de plus : x2 seul, x3 s'il est aussi fini frais
	local pays = (if double then config.page.freshMultiplier else 1) + (if item.bonus and not item.wet then 1 else 0)
	local mine = double and source == "scribble" and not item.wet
	local coup = if mine then scribble.coup else nil
	if coup and coup.kind == "rich" then
		local extra = item.work * coup.extra
		store(g, if coup.cap then math.min(extra, coup.cap * g.small) else extra)
		stats.coups += 1
	end
	store(g, item.work * pays)
	stats.pops += 1
	if double then
		stats.doubles += 1
		g.doublesOnPage += 1
		if mine and scribble.color == 1 and item.color == 1 then
			g.matched += 1
		end
	end
	item.freshUntil = 0
	item.bonus = false
	if item.class == "zone" then
		item.state = "done"
		g.zonesDone += 1
	else
		item.state = "rest"
		item.readyAt = g.now + config.page.restSeconds
		g.finished[item.kind.name] = (g.finished[item.kind.name] or 0) + 1
		trigger(g, item)
	end
	if g.zonesDone == #ZONES and not g.turnAt then
		field.turn(g)
	elseif mine and not g.turnAt then
		strike(g, scribble, item)
	end
end

-- Cette méthode permet de tourner la page lorsque le grand dessin est fini : les dessins commencés sont rendus en encre.
function field.turn(g)
	local config = g.config
	local refund = 0
	for _, item in g.items do
		if item.state == "alive" and item.class ~= "eraser" then
			refund += item.painted
		end
		item.state = "gone"
	end
	store(g, refund)
	g.eraser = nil
	g.pencil = nil
	g.target = nil
	for _, scribble in g.troop do
		scribble.target = nil
		scribble.painting = false
		scribble.giant = nil
		scribble.trail = nil
	end
	g.turnAt = g.now + config.page.riseSeconds + config.page.turnSeconds
	g.stats.pages += 1
	table.insert(g.stats.turns, g.now)
	-- La récompense suit la richesse de la page : `turnReward` petits dessins
	g.direct += config.page.turnReward * g.small * config.zones[g.zone].value
end

-- Cette méthode permet de faire avancer le grand crayon lorsque des dessins attendent d'être retracés.
local function stepPencil(g)
	local page = g.config.page
	if g.pencil then
		if g.now < g.pencil.readyAt then
			return
		end
		g.pencil.state = "alive"
		g.pencil = nil
	end
	local chosen, bestScore, waiting = nil, math.huge, 0
	for index = 1, g.slots do
		local item = g.items[index]
		if item.state == "rest" and g.now >= item.readyAt then
			waiting += 1
			local distance = math.sqrt((item.x - g.x) ^ 2 + (item.z - g.z) ^ 2)
			local score = distance - (g.now - item.readyAt) * page.drawPatience
			if score < bestScore then
				chosen, bestScore = item, score
			end
		end
	end
	if not chosen then
		return
	end
	reset(chosen)
	chosen.kind = pickKind(g, chosen.class, chosen.kind)
	chosen.color = chosen.kind.color
	chosen.state = "draw"
	local speed = 1 + page.drawPerScribble * math.max(#g.troop - 1, 0)
	chosen.readyAt = g.now + page.drawSeconds / speed / math.max(1, waiting / 2)
	g.pencil = chosen
end

-- Cette méthode permet de connaître la vitesse de la troupe lorsque des boombox ou un Zippy l'encouragent.
local function troopPace(g): number
	local pace = 1 + g.beatStacks * g.config.beat.speedPerStack
	if g.now < g.hasteUntil then
		pace += g.hastePace
	end
	return pace
end

-- Cette méthode permet de lâcher le dessin visé lorsqu'il est fini, trop loin, ou remplacé par un meilleur.
local function release(scribble)
	if scribble.target then
		scribble.target.claims -= 1
		scribble.target = nil
	end
	scribble.painting = false
end

-- Cette méthode permet de choisir un dessin lorsqu'un gribouillis cherche du travail : proche, peu fréquenté, et de sa
-- couleur de préférence.
local function search(g, scribble, fresh: boolean)
	local settings = g.config.scribble
	local radius = if fresh then settings.leash else settings.idleRadius
	local best, bestScore = nil, math.huge
	for _, item in g.items do
		if item.state == "alive" and (if fresh then g.now < item.freshUntil else item.class ~= "eraser") then
			local reach = math.sqrt((item.x - g.x) ^ 2 + (item.z - g.z) ^ 2) - item.radius
			if reach <= radius and isLit(g, item) then
				local score = math.sqrt((item.x - scribble.x) ^ 2 + (item.z - scribble.z) ^ 2)
					+ item.claims * settings.crowdPenalty
				if scribble.color and item.color ~= scribble.color then
					score += settings.colorPenalty
				end
				if score < bestScore then
					best, bestScore = item, score
				end
			end
		end
	end
	return best
end

-- Cette méthode permet d'avancer vers un point sans le dépasser ; renvoie la distance restante.
local function moveTo(body, x: number, z: number, distance: number): number
	local dx, dz = x - body.x, z - body.z
	local length = math.sqrt(dx * dx + dz * dz)
	if length <= distance then
		body.x, body.z = x, z
		return 0
	end
	body.x += dx / length * distance
	body.z += dz / length * distance
	return length - distance
end

-- Cette méthode permet de peindre ce que touche un gribouillis en mouvement (traînée, géant) lorsqu'il passe dessus.
local function brushPast(g, scribble, pass, width: number)
	for _, item in g.items do
		if item.state == "alive" and item.class ~= "eraser" and not pass.done[item] then
			local reach = item.radius + width
			if (item.x - scribble.x) ^ 2 + (item.z - scribble.z) ^ 2 <= reach * reach then
				pass.done[item] = true
				field.paint(g, item, pass.work, "coup")
			end
		end
	end
end

-- Cette méthode permet de faire vivre un gribouillis pendant un pas de temps : choisir, courir, peindre.
local function stepScribble(g, scribble, dt: number, pace: number, anyFresh: boolean, onPage: boolean)
	local settings = g.config.scribble
	if scribble.giant then
		if g.now >= scribble.giant.untilAt or g.turnAt or not onPage then
			scribble.giant = nil
		else
			release(scribble)
			local giant = scribble.giant
			local goal = nearest(g, scribble.x, scribble.z, 200, 1, function(item)
				return not giant.done[item]
			end)[1]
			if goal then
				moveTo(scribble, goal.x, goal.z, scribble.coup.speed * dt)
				brushPast(g, scribble, giant, scribble.coup.radius)
			end
			return
		end
	end
	local target = scribble.target
	if target then
		local reach = settings.leash + target.radius
		local far = (target.x - g.x) ^ 2 + (target.z - g.z) ^ 2 > reach * reach
		if target.state ~= "alive" or far or not onPage or not isLit(g, target) then
			release(scribble)
			target = nil
		end
	end
	if onPage and not g.turnAt then
		if target and g.now < target.freshUntil then
			scribble.targetFresh = true
		elseif anyFresh and not (target and scribble.targetFresh) then
			local fresh = search(g, scribble, true)
			if fresh and fresh ~= target then
				release(scribble)
				fresh.claims += 1
				scribble.target, scribble.targetFresh, scribble.work = fresh, true, 0
				target = fresh
			end
		end
		if not target then
			scribble.wait -= dt
			if scribble.wait <= 0 then
				local idle = search(g, scribble, false)
				if idle then
					idle.claims += 1
					scribble.target, scribble.targetFresh, scribble.work = idle, false, 0
					target = idle
				else
					scribble.wait = 0.3
				end
			end
		end
	end
	if not target then
		if (g.x - scribble.x) ^ 2 + (g.z - scribble.z) ^ 2 > 4900 then
			scribble.x, scribble.z = g.x, g.z
		end
		local angle = math.rad(45 + (scribble.index - 1) * 90)
		moveTo(scribble, g.x + math.cos(angle) * 6.5, g.z + math.sin(angle) * 6.5, settings.speed * pace * dt)
		return
	end
	if not scribble.painting then
		local angle = math.rad(20 + (scribble.index - 1) * 105)
		local reach = target.radius * 0.75
		local goalX, goalZ = target.x + math.cos(angle) * reach, target.z + math.sin(angle) * reach
		local left = moveTo(scribble, goalX, goalZ, settings.speed * pace * dt)
		if scribble.trail then
			brushPast(g, scribble, scribble.trail, scribble.coup.width)
		end
		if left > 1.6 then
			return
		end
		scribble.painting = true
		scribble.trail = nil
		if scribble.target ~= target then
			return
		end
	end
	scribble.work += dt * pace * (if scribble.targetFresh then 1 else settings.idlePace)
	if g.now < target.freshUntil then
		target.freshUntil = math.max(target.freshUntil, g.now + settings.paintSeconds)
	end
	while scribble.target == target and scribble.work >= settings.paintSeconds do
		scribble.work -= settings.paintSeconds
		field.paint(g, target, scribble.power, "scribble", scribble)
		if target.state ~= "alive" then
			if scribble.target == target then
				release(scribble)
			end
			scribble.wait = settings.idleDelay
			break
		end
	end
end

-- Cette méthode permet de lister ce que touche un coup de pinceau lorsque le joueur est en (x, z) tourné vers sa cible.
local function touched(g, dirX: number, dirZ: number)
	local brush = g.config.brushes[g.brush]
	local tipX, tipZ = g.x + dirX * 4.5, g.z + dirZ * 4.5
	local list = {}
	if brush.shape == "nearest" then
		for _, item in nearest(g, tipX, tipZ, brush.reach, brush.count) do
			table.insert(list, item)
		end
	elseif brush.shape == "round" then
		for _, item in nearest(g, tipX, tipZ, brush.reach, 99) do
			table.insert(list, item)
		end
	else
		for _, item in nearest(g, tipX, tipZ, brush.width, 99) do
			local forward = (item.x - tipX) * dirX + (item.z - tipZ) * dirZ
			local side = (item.x - tipX) * -dirZ + (item.z - tipZ) * dirX
			local gapForward = math.max(math.abs(forward) - brush.depth / 2, 0)
			local gapSide = math.max(math.abs(side) - brush.width / 2, 0)
			if gapForward ^ 2 + gapSide ^ 2 <= item.radius ^ 2 then
				table.insert(list, item)
			end
		end
	end
	if g.eraser and g.target == g.eraser then
		table.insert(list, 1, g.eraser)
	end
	return list
end

-- Cette méthode permet de choisir le dessin suivant du joueur : le plus proche que personne n'a commencé, une fois sur
-- trois une zone du grand dessin ; la gomme mûre, la quête et la lumière passent devant selon le profil.
local function choose(g)
	local profile = g.profile
	if g.eraser then
		local ripe = g.eraser.eaten >= g.config.eraser.cap * g.small * profile.fatten
		if ripe or g.eraser.leavesAt - g.now < 14 then
			return g.eraser
		end
	end
	g.choices += 1
	local wantsBig = g.choices % 3 == 0
	local dark = g.config.zones[g.zone].dark
	local needsLight = dark and profile.plans
	if needsLight then
		for _, light in g.lights do
			if light.untilAt - g.now > 4 then
				needsLight = false
			end
		end
	end
	local best, bestScore = nil, math.huge
	for _, item in g.items do
		if item.state == "alive" and item.class ~= "eraser" then
			local score = math.sqrt((item.x - g.x) ^ 2 + (item.z - g.z) ^ 2)
			if g.now < item.freshUntil then
				score += 40
			end
			if wantsBig and item.class ~= "zone" then
				score += 1000
			end
			if g.wanted and item.kind and item.kind.name == g.wanted.kind then
				score -= 60
			elseif g.wanted and g.wanted.color and item.color == g.wanted.color then
				score -= 25
			end
			if needsLight and item.kind and item.kind.effect == "light" then
				score -= 2000
			elseif dark and profile.plans and not needsLight and not isLit(g, item) then
				score += 60
			end
			if score < bestScore then
				best, bestScore = item, score
			end
		end
	end
	return best
end

-- Cette méthode permet de faire peindre le joueur pendant un pas de temps : aller au dessin, y passer sa part, laisser la
-- troupe finir, souffler selon son profil.
function field.stepPainter(g, dt: number)
	local config, profile = g.config, g.profile
	if profile.idle or g.turnAt or g.now < g.pauseUntil then
		return
	end
	local target = g.target
	if target and (target.state ~= "alive" or target.painted >= g.leaveAt) then
		local lost = profile.lost
		g.pauseUntil = g.now + (g.now - g.startedAt) * lost / (1 - lost)
		g.target = nil
		return
	end
	if not target then
		target = choose(g)
		g.target = target
		g.startedAt = g.now
		if target then
			local share = if target.class == "eraser" then 1 else math.max(0.3, 0.8 - 0.15 * #g.troop)
			g.leaveAt = target.painted + (target.work - target.painted) * share
		else
			return
		end
	end
	local dirX, dirZ = 0, -1
	local goalX, goalZ = target.x, target.z + 4.5
	local dx, dz = goalX - g.x, goalZ - g.z
	local length = math.sqrt(dx * dx + dz * dz)
	if moveTo(g, goalX, goalZ, config.mesures.walkSpeed * dt) > 0 then
		dirX, dirZ = dx / length, dz / length
	end
	if g.now >= g.nextStroke then
		local interval = config.stroke.interval / (1 + config.notches.gain * g.notch)
		g.nextStroke = math.max(g.now - dt, g.nextStroke) + interval
		local work = config.brushes[g.brush].work
		for _, item in touched(g, dirX, dirZ) do
			field.paint(g, item, work, "brush")
		end
	end
end

-- Cette méthode permet de faire vivre la gomme lorsqu'elle est sur la page : elle avale les dessins commencés, grossit,
-- puis s'en va.
local function stepEraser(g, dt: number, onPage: boolean)
	local settings = g.config.eraser
	local eraser = g.eraser
	if not eraser then
		if g.now >= g.nextEraser and onPage and not g.turnAt then
			local prey = nearest(g, g.x, g.z, 60, 1, function(item)
				return item.class ~= "zone" and item.painted > 0
			end)[1]
			if prey then
				g.nextEraser = g.now + settings.every
				eraser = {
					index = 99,
					class = "eraser",
					x = prey.x,
					z = prey.z,
					radius = 4,
					work = settings.work * g.small,
					state = "alive",
					leavesAt = g.now + settings.stay,
					eaten = 0,
				}
				reset(eraser)
				g.eraser = eraser
				table.insert(g.items, eraser)
			end
		end
		return
	end
	if g.now >= eraser.leavesAt then
		eraser.state = "gone"
		g.eraser = nil
		if g.target == eraser then
			g.target = nil
		end
		return
	end
	local room = settings.cap * g.small - eraser.eaten
	local bite = math.min(settings.bite * g.small * dt, room)
	if bite > 0 then
		local prey = nearest(g, eraser.x, eraser.z, 45, 1, function(item)
			return item.class ~= "zone" and item.painted > 0
		end)[1]
		if prey then
			bite = math.min(bite, prey.painted)
			prey.painted -= bite
			eraser.eaten += bite
			moveTo(eraser, prey.x, prey.z, 10 * dt)
		end
	end
end

-- Cette méthode permet de mesurer le temps passé sur la page sans dessin à moins d'une demi-seconde de marche.
local function measureBlank(g, dt: number)
	g.stats.onPage += dt
	for _, item in g.items do
		if item.state == "alive" then
			local reach = item.radius + 10
			if (item.x - g.x) ^ 2 + (item.z - g.z) ^ 2 <= reach * reach then
				return
			end
		end
	end
	g.stats.blank += dt
end

-- Cette méthode permet d'avancer la page d'un pas de temps ; `onPage` est faux lorsque le joueur est à l'atelier ou en quête.
-- Renvoie vrai quand une nouvelle page vient d'arriver.
function field.step(g, dt: number, onPage: boolean): boolean
	g.now += dt
	if g.turnAt then
		if g.now >= g.turnAt then
			g.page += 1
			field.layout(g)
			return true
		end
	else
		for index = 1, g.slots do
			local item = g.items[index]
			if item.state == "draw" and item ~= g.pencil and g.now >= item.readyAt then
				item.state = "alive"
			end
		end
		stepPencil(g)
	end
	if g.beatStacks > 0 and g.now >= g.beatUntil then
		g.beatStacks = 0
	end
	local anyFresh = false
	for _, item in g.items do
		if item.freshUntil > g.now and item.state == "alive" then
			anyFresh = true
			break
		end
	end
	local pace = troopPace(g)
	if onPage then
		for _, scribble in g.troop do
			stepScribble(g, scribble, dt, pace, anyFresh, true)
		end
	else
		for _, scribble in g.troop do
			release(scribble)
		end
	end
	for at = #g.rains, 1, -1 do
		local rain = g.rains[at]
		while rain and g.now >= rain.nextAt and rain.nextAt < rain.untilAt do
			rain.nextAt += g.config.rain.interval
			local near = nearest(g, rain.x, rain.z, g.config.rain.radius, 99)
			if #near > 0 then
				field.paint(g, near[math.floor(g.random() * #near) + 1], g.config.rain.work * g.small, "rain")
			end
			rain = g.rains[at]
		end
		if rain and g.now >= rain.untilAt then
			table.remove(g.rains, at)
		end
	end
	stepEraser(g, dt, onPage)
	if onPage then
		measureBlank(g, dt)
	end
	return false
end

return field
