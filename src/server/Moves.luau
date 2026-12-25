-- Les coups des gribouillis : ce que fait chacun quand il finit un dessin que son joueur a touché, ou de temps en temps face à un monstre. Un
-- coup par entrée de LIST, au nom (`id`) de son gribouillis, et ses réglages dans Balance.moves : en ajouter un ne touche ni Troop, ni Sim.
-- Règles pures, sans service Roblox. Un coup peint avec la source "move", qui n'en déclenche jamais un autre (Sim:paint).
--
-- Une entrée a au moins une de ces fonctions ; `turn` = { sim, player, scribble, item (le dessin fini), set (ses réglages) } :
--   pay(turn, ink)   change ce que rapporte le dessin fini ; renvoie son encre, qui va toujours dans les pots
--   start(turn)      le coup part ; renvoie les dessins à toucher, { item, work (en couches), wet (secondes de peinture fraîche) }, et
--                    les monstres, { item, hurt (vie enlevée), stun (secondes d'étourdissement) } ; `item` du tour est alors parfois un monstre
--   step(turn, act, dt)   suite d'un coup qui dure, tant que `scribble.act` existe ; vrai s'il conduit lui-même le gribouillis
--   isReady(sim, player)  faux tant que ce coup ne peut pas repartir
-- `hurtsNone` : ce coup ne blesse aucun monstre ; face à l'un d'eux, il ne part que si le joueur peint. `turn.isBlunt` : le joueur ne peint pas, le coup
-- blesse les monstres sans toucher aux dessins
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local ServerScriptService = game:GetService("ServerScriptService")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Balance = require(Shared:WaitForChild("Balance"))
local Server = ServerScriptService:WaitForChild("Server")
local Drops = require(Server:WaitForChild("Drops"))
local Monsters = require(Server:WaitForChild("Monsters"))
local Page = require(Server:WaitForChild("Page"))
local Stride = require(Server:WaitForChild("Stride"))
local Wallet = require(Server:WaitForChild("Wallet"))

local settings = Balance.moves
-- Peinture fraîche tout juste assez longue pour payer double un dessin fini dans la foulée
local DOUBLE_SECONDS = 0.1

local LIST: { [string]: any } = {}
local Moves = { LIST = LIST }

-- Cette méthode permet de convertir un travail en S (petits dessins de la page) en couches entières : l'encre et les pièces ne
-- comptent pas de fractions.
local function layers(turn, work: number): number
	return if work > 0 then math.max(1, math.round(work * turn.player.page:workOf("small"))) else 0
end

-- Cette méthode permet de trouver les `count` cibles les plus proches du dessin fini : les dessins à peindre que `accepts(dessin, distance)`
-- retient, et tout monstre à portée ; un Bagarreur frappe d'abord les monstres.
local function nearest(turn, count: number, accepts: ((any, number) -> boolean)?)
	local found = {}
	for index, item in turn.player.page.items do
		if Page.isAlive(item) then
			local distance = Page.distance(item, turn.item.x, turn.item.z)
			if not accepts or accepts(item, distance) then
				table.insert(found, { item = item, distance = distance, index = index })
			end
		end
	end
	for _, monster in Monsters.awake(turn.player.page) do
		local distance = Monsters.distance(monster, turn.item.x, turn.item.z)
		if distance <= Balance.monsters.near then
			-- Numéro négatif : à distance égale, il passe avant tout dessin
			local score = if turn.scribble.isFighter then -math.huge else distance
			table.insert(found, { item = monster, distance = score, index = -monster.id })
		end
	end
	table.sort(found, function(a, b)
		return if a.distance == b.distance then a.index < b.index else a.distance < b.distance
	end)
	local list = {}
	for at = 1, math.min(count, #found) do
		list[at] = found[at].item
	end
	return list
end

-- Cette méthode permet de trouver le couloir droit qui part du dessin fini et croise le plus de cibles, `set.most` au plus, sur `set.long` studs de long et
-- `set.width` de large. Renvoie ces cibles, de la plus proche à la plus lointaine ; le tour garde les deux bouts du couloir (`from`, `to`), le second juste
-- après la dernière : le client suit la même ligne.
-- Il part de côté, à `SIDEWAYS` près : vers le fond de la page, on ne verrait que le dos de celui qui file, et son trait se tasserait
local HEADINGS, SIDEWAYS = 9, math.rad(35)
local function lane(turn)
	local set, from = turn.set, turn.item
	local spots = {}
	for index, item in turn.player.page.items do
		if Page.isAlive(item) then
			table.insert(spots, { item = item, index = index })
		end
	end
	for _, monster in Monsters.awake(turn.player.page) do
		table.insert(spots, { item = monster, index = -monster.id })
	end
	local best, bestX, bestZ = {}, 1, 0
	for heading = 1, HEADINGS * 2 do
		local tilt = ((heading - 1) % HEADINGS / (HEADINGS - 1) * 2 - 1) * SIDEWAYS
		local dirX, dirZ = math.cos(tilt) * (if heading > HEADINGS then -1 else 1), math.sin(tilt)
		local found = {}
		for _, spot in spots do
			local dx, dz = spot.item.x - from.x, spot.item.z - from.z
			local along = dx * dirX + dz * dirZ
			-- Il touche ce que son trait croise : le bord du dessin suffit
			local across = math.abs(dx * dirZ - dz * dirX) - spot.item.radius
			if along >= 0 and along <= set.long and across <= set.width / 2 then
				table.insert(found, { item = spot.item, along = along, index = spot.index })
			end
		end
		table.sort(found, function(a, b)
			return if a.along == b.along then a.index < b.index else a.along < b.along
		end)
		for at = #found, set.most + 1, -1 do
			found[at] = nil
		end
		if #found > #best then
			best, bestX, bestZ = found, dirX, dirZ
		end
	end
	local list = {}
	for at, spot in best do
		list[at] = spot.item
	end
	local long = if #best > 0 then best[#best].along + 4 else 0
	turn.from, turn.to = { x = from.x, z = from.z }, { x = from.x + bestX * long, z = from.z + bestZ * long }
	return list
end

-- Cette méthode permet de connaître la vie qu'un coup enlève à un monstre ; `work` en S, absent : un coup qui finirait un dessin.
local function damage(work: number?): number
	return (work or Balance.monsters.whole) * Balance.monsters.move
end

-- Cette méthode permet de connaître le travail d'un coup qui finit un dessin.
local function most(turn, item): number
	return math.min(item.work, turn.player.page:workOf("medium"))
end

-- Cette méthode permet de préparer le même coup sur plusieurs dessins ; `work` en S, absent : il les finit, à la mesure d'un dessin
-- moyen au plus.
local function hitAll(turn, items, work: number?, wet: number?)
	local hits = {}
	for _, item in items do
		if item.species then
			table.insert(hits, { item = item, hurt = damage(work) })
		else
			table.insert(hits, { item = item, work = if work then layers(turn, work) else most(turn, item), wet = wet })
		end
	end
	return hits
end

-- Cette méthode permet de savoir si un dessin est petit, griffonnages compris.
local function isSmall(item): boolean
	return item.class == "small" or item.class == "doodle"
end

-- Cette méthode permet de peindre ou de blesser ce que touche un gribouillis en mouvement (traînée, géant), une seule fois chacun.
local function sweep(turn, act, width: number)
	local player, scribble = turn.player, turn.scribble
	for _, item in if act.isBlunt then {} else player.page.items do
		if Page.isAlive(item) and not act.done[item] and Page.distance(item, scribble.x, scribble.z) <= width then
			act.done[item] = true
			turn.sim:paint(player, item.index, layers(turn, turn.set.work), "move", scribble)
		end
	end
	for _, monster in Monsters.awake(player.page) do
		if not act.done[monster] and Monsters.distance(monster, scribble.x, scribble.z) <= width then
			act.done[monster] = true
			Monsters.hurt(turn.sim, player, monster, damage(turn.set.work), "move")
		end
	end
end

-- Blot éclabousse les dessins les plus proches
LIST.blot = {
	start = function(turn)
		return hitAll(turn, nearest(turn, turn.set.count), turn.set.work)
	end,
}

-- Zippy hurle : toute la troupe accélère. Un cri en cours ne se prolonge pas ; le suivant attend la fin du premier, puis un temps de souffle
LIST.zippy = {
	hurtsNone = true,
	isReady = function(sim, player): boolean
		return sim.now >= player.hasteUntil + settings.zippy.rest
	end,
	start = function(turn)
		turn.player.hasteUntil = turn.sim.now + turn.set.seconds
		turn.player.hastePace = turn.set.pace
		turn.player.hasteBy = turn.scribble.id
		return nil
	end,
}

-- Grumpf cogne la zone la plus proche du grand dessin, ou un monstre
LIST.grumpf = {
	start = function(turn)
		return hitAll(
			turn,
			nearest(turn, 1, function(item)
				return item.zone ~= nil
			end),
			turn.set.work
		)
	end,
}

-- Plume lance ses avions vers les dessins commencés les plus loin de toute la troupe, et les finit, payés double même secs : à qui en
-- commence beaucoup et avance. Faute de dessins commencés, des zones commencées ; face à un monstre, le monstre
LIST.plume = {
	start = function(turn)
		if turn.item.species then
			return hitAll(turn, { turn.item })
		end
		local found = {}
		for index, item in turn.player.page.items do
			if Page.isAlive(item) and item.painted > 0 then
				local score = math.huge
				for _, scribble in turn.player.scribbles do
					score = math.min(score, Page.distance(item, scribble.x, scribble.z))
				end
				score -= if item.zone then 1e6 else 0
				table.insert(found, { item = item, score = score, index = index })
			end
		end
		table.sort(found, function(a, b)
			return if a.score == b.score then a.index < b.index else a.score > b.score
		end)
		local list = {}
		for at = 1, math.min(turn.set.count, #found) do
			list[at] = found[at].item
		end
		return hitAll(turn, list, nil, DOUBLE_SECONDS)
	end,
}

-- Mine avance d'un trait les dessins identiques et les laisse mouillés : finis à temps, ils paient double ; une zone n'a pas de jumeau, un monstre non plus : une zone avance à la place.
-- `leaves` : un dessin que le joueur n'a pas touché reste à finir, même si la troupe l'a avancé (Moves.land)
LIST.mine = {
	start = function(turn)
		local model = turn.item
		local isAlone = model.zone ~= nil or model.species ~= nil
		local twins = nearest(turn, if isAlone then 1 else 99, function(item)
			return if isAlone then item.zone ~= nil else not item.zone and item.kind == model.kind
		end)
		local hits = hitAll(turn, twins, if isAlone then turn.set.alone else turn.set.work, turn.set.seconds)
		for _, hit in hits do
			hit.leaves = true
		end
		return hits
	end,
}

-- Krok croque les petits dessins les plus proches
LIST.krok = {
	start = function(turn)
		return hitAll(turn, nearest(turn, turn.set.count, isSmall))
	end,
}

-- Skwiz fuit : sa prochaine course, si elle part bientôt, peint tout ce qu'elle traverse
LIST.skwiz = {
	start = function(turn)
		turn.scribble.act = { done = {}, untilAt = turn.sim.now + settings.seconds + turn.set.waits }
		return nil
	end,
	step = function(turn, act)
		if turn.scribble.mode == "run" then
			act.hasRun = true
			sweep(turn, act, turn.set.width)
		elseif act.hasRun or turn.sim.now >= act.untilAt then
			turn.scribble.act = nil
		end
		return false
	end,
}

-- Radin fait payer ce dessin plus cher
LIST.radin = {
	pay = function(turn, ink: number): number
		return ink + math.round(most(turn, turn.item) * turn.player.page.inkPerWork * turn.set.extra)
	end,
}

-- Boucan rallume les dessins commencés les plus proches, même secs
LIST.boucan = {
	start = function(turn)
		local started = nearest(turn, turn.set.count, function(item)
			return item.painted > 0
		end)
		return hitAll(turn, started, turn.set.work, Balance.page.freshSeconds)
	end,
}

-- Tako donne un coup de pinceau par bras : ces dessins restent mouillés, la troupe y court et ils paient double
LIST.tako = {
	start = function(turn)
		local dry = nearest(turn, turn.set.count, function(item)
			return not item.zone and not Page.isFresh(item, turn.sim.now)
		end)
		return hitAll(turn, dry, turn.set.work, turn.set.seconds)
	end,
}

-- Buvard pose une feuille de plus sur les pots : elle boit l'encre qui déborde, et la sortie dure plus longtemps
LIST.buvard = {
	hurtsNone = true,
	start = function(turn)
		Wallet.addSheet(turn.player.wallet)
		return nil
	end,
}

-- Piko touche de ses piquants tous les dessins autour
LIST.piko = {
	start = function(turn)
		return hitAll(
			turn,
			nearest(turn, 99, function(_, distance)
				return distance <= turn.set.radius
			end),
			turn.set.work
		)
	end,
}

-- Volt finit d'un éclair les dessins les plus proches, petits ou moyens
LIST.volt = {
	start = function(turn)
		return hitAll(
			turn,
			nearest(turn, turn.set.count, function(item)
				return not item.zone
			end)
		)
	end,
}

-- Mégalo devient géant et peint tout ce qu'il piétine, sans s'éloigner de son joueur
LIST.megalo = {
	start = function(turn)
		turn.scribble.act = { done = {}, untilAt = turn.sim.now + settings.seconds + turn.set.seconds }
		turn.seconds = turn.set.seconds
		return nil
	end,
	step = function(turn, act, dt: number)
		local sim, player, scribble = turn.sim, turn.player, turn.scribble
		if sim.now >= act.untilAt or player.page.turnAt or not player.page:covers(player.x, player.z, 6) then
			scribble.act = nil
			Stride.release(scribble)
			scribble.mode = "done"
			return false
		end
		local goal = scribble.target
		if not goal or act.done[goal] or not (Page.isAlive(goal) or goal.species and Monsters.isAwake(goal)) then
			-- Le plus proche de lui, pas du dessin qu'il a fini
			local near = nearest({ sim = sim, player = player, item = scribble, scribble = scribble }, 3, function(item)
				return not act.done[item] and Page.distance(item, player.x, player.z) <= Balance.scribble.leash
			end)
			goal = nil
			for _, item in near do
				-- Un monstre déjà piétiné reste à portée : il passe au suivant
				goal = goal or if act.done[item] then nil else item
			end
			if not goal then
				Stride.release(scribble)
				return false
			end
			Stride.claim(scribble, goal, false)
		end
		Stride.setMode(sim, player, scribble, "run", turn.set.speed / Balance.scribble.speed, goal.x, goal.z)
		Stride.moveTo(scribble, goal.x, goal.z, turn.set.speed * dt)
		sweep(turn, act, turn.set.radius)
		return true
	end,
}

-- Kado fouille dans son pot : des taches d'encre tombent autour du dessin fini. À son joueur d'aller les ramasser ; pots pleins, elles restent au sol
LIST.kado = {
	hurtsNone = true,
	start = function(turn)
		local page = turn.player.page
		Drops.scatter(turn.sim, turn.player, {
			ink = math.round(layers(turn, turn.set.work) * page.inkPerWork),
			tokens = { ink = turn.set.drops },
			x = turn.item.x,
			z = turn.item.z,
			seconds = turn.set.lasts,
			by = turn.scribble.id,
		})
		return nil
	end,
}

-- Plouf fait un plat : tous les dessins autour sont éclaboussés, et les monstres restent étourdis un moment
LIST.plouf = {
	start = function(turn)
		local hits = hitAll(
			turn,
			nearest(turn, 99, function(_, distance)
				return distance <= turn.set.radius
			end),
			turn.set.work
		)
		for _, hit in hits do
			hit.stun = if hit.hurt then turn.set.stun else nil
		end
		return hits
	end,
}

-- Méduz électrise le pinceau de son joueur, qui devient géant (Brush.held). Comme le cri de Zippy : rien ne le prolonge, puis un temps de souffle
LIST.meduz = {
	hurtsNone = true,
	isReady = function(sim, player): boolean
		return sim.now >= player.wideUntil + settings.meduz.rest
	end,
	start = function(turn)
		turn.player.wideUntil, turn.player.wideBy = turn.sim.now + turn.set.seconds, turn.scribble.id
		turn.seconds = turn.set.seconds
		return nil
	end,
}

-- Splaf surfe d'un bord à l'autre de la page : une bande à la hauteur du dessin fini, les plus proches de lui d'abord
LIST.splaf = {
	start = function(turn)
		return hitAll(
			turn,
			nearest(turn, turn.set.count, function(item)
				return math.abs(item.z - turn.item.z) <= turn.set.width / 2
			end),
			turn.set.work
		)
	end,
}

-- Vrill perce tout droit, foret en avant : le couloir où il croise le plus de dessins
LIST.vrill = {
	start = function(turn)
		return hitAll(turn, lane(turn), turn.set.work)
	end,
}

-- Ouate brumise : la peinture de son joueur sèche bien plus lentement (Sim:paint) ; ses dessins commencés, et les plus proches, deviennent frais, et prennent
-- un soupçon de couleur. Comme le cri de Zippy : rien ne le prolonge, puis un temps de souffle
LIST.ouate = {
	hurtsNone = true,
	isReady = function(sim, player): boolean
		return sim.now >= player.dampUntil + settings.ouate.rest
	end,
	start = function(turn)
		turn.player.dampUntil, turn.player.dampBy = turn.sim.now + turn.set.seconds, turn.scribble.id
		turn.seconds = turn.set.seconds
		-- Les plus proches d'abord : ce sont eux qui ont une goutte à l'écran
		local list = nearest(turn, turn.set.near, function(item)
			return not item.zone
		end)
		for _, item in turn.player.page.items do
			if Page.isAlive(item) and item.by.brush > 0 and not table.find(list, item) then
				table.insert(list, item)
			end
		end
		-- Compté depuis le dernier geste du joueur, pas depuis la brume : sinon des dessins resteraient mouillés jusqu'à 23 s après lui
		local wet = turn.set.dries - (turn.sim.now - turn.player.lastPaintAt)
		local hits = {}
		for _, item in list do
			-- La brume ne blesse aucun monstre
			if not item.species then
				table.insert(
					hits,
					{ item = item, work = layers(turn, turn.set.work), wet = wet, isKept = true, spares = true }
				)
			end
		end
		return hits
	end,
}

-- Bizou plante sa trompe dans les dessins les plus proches, l'un après l'autre
LIST.bizou = {
	start = function(turn)
		return hitAll(turn, nearest(turn, turn.set.count), turn.set.work)
	end,
}

-- Flash part en éclair : d'un bord à l'autre d'un large couloir, de dessin en dessin
LIST.flash = {
	start = function(turn)
		return hitAll(turn, lane(turn), turn.set.work)
	end,
}

-- Cette méthode permet de réunir ce dont un coup a besoin ; nil si ce gribouillis n'en a pas.
local function turnOf(sim, player, scribble, item)
	local move = LIST[scribble.id]
	if not move then
		return nil, nil
	end
	return move, { sim = sim, player = player, scribble = scribble, item = item, set = settings[scribble.id] }
end

-- Cette méthode permet de savoir si un gribouillis peut refaire son coup : celui de Zippy a un temps de souffle.
local function isReady(sim, player, scribble): boolean
	local ready = LIST[scribble.id].isReady
	return ready == nil or ready(sim, player)
end

-- Cette méthode permet de savoir si un dessin fini donne droit à un coup : un gribouillis le finit, son joueur l'a touché, et il peint encore.
function Moves.isEarned(sim, player, item, source: string, scribble): boolean
	return source == "scribble"
		and scribble ~= nil
		and LIST[scribble.id] ~= nil
		and Page.isInHand(item, player, sim.now)
		and isReady(sim, player, scribble)
end

-- Cette méthode permet de changer ce que rapporte le dessin qui donne un coup ; renvoie son encre.
function Moves.pay(sim, player, scribble, item, ink: number): number
	local move, turn = turnOf(sim, player, scribble, item)
	if move and move.pay then
		return move.pay(turn, ink)
	end
	return ink
end

-- Cette méthode permet de lancer un coup : le gribouillis s'arrête le temps de son geste, et ses effets touchent les dessins un peu
-- après, quand on les voit arriver. Événement "move" : `x`, `z` d'où il part, `index` du dessin fini, `targets` les dessins
-- touchés, `monsters` les monstres touchés, `seconds` la durée d'un coup qui se prolonge, `from`, `to` les bouts { x, z } de son couloir. Face à un
-- monstre, `index` est absent.
-- `isBlunt` : le joueur ne peint pas, rien ne se peint non plus.
function Moves.start(sim, player, scribble, item, isBlunt: boolean?)
	local move, turn = turnOf(sim, player, scribble, item)
	if not move or player.page.turnAt then
		return
	end
	turn.isBlunt = isBlunt
	local hits = if move.start then move.start(turn) or {} else {}
	if isBlunt then
		for at = #hits, 1, -1 do
			if not hits[at].hurt then
				table.remove(hits, at)
			end
		end
		if scribble.act then
			scribble.act.isBlunt = true
		end
	end
	scribble.busyUntil = sim.now + settings.seconds
	if #hits > 0 then
		table.insert(
			player.strikes,
			{ at = sim.now + (turn.set.lands or settings.lands), hits = hits, scribble = scribble }
		)
	end
	local targets = {}
	local struck = {}
	for _, hit in hits do
		if hit.hurt then
			table.insert(struck, hit.item.id)
		else
			table.insert(targets, hit.item.index)
		end
	end
	player.stats.moves[scribble.id] = (player.stats.moves[scribble.id] or 0) + 1
	sim:emit({
		type = "move",
		playerId = player.id,
		id = scribble.id,
		x = scribble.x,
		z = scribble.z,
		index = item.index,
		targets = targets,
		monsters = if #struck > 0 then struck else nil,
		seconds = turn.seconds,
		from = turn.from,
		to = turn.to,
	})
end

-- Cette méthode permet à un combattant de faire son coup face au monstre `foe` ; ceux qui ne changent que le gain d'un dessin n'en ont pas. Si le
-- joueur ne peint plus, il blesse le monstre sans rien peindre : on se bat sans peindre, on ne peint pas sans jouer.
function Moves.fight(sim, player, scribble, foe)
	local move = LIST[scribble.id]
	local isBlunt = not Page.isPainting(player, sim.now)
	if move and move.start and isReady(sim, player, scribble) and not (isBlunt and move.hurtsNone) then
		Moves.start(sim, player, scribble, foe, isBlunt)
	end
end

-- Cette méthode permet de faire arriver les coups partis un peu plus tôt : mouiller, puis peindre. Un dessin fini entre-temps, ou
-- emporté par la page, n'est plus touché.
function Moves.land(sim, player)
	for at = #player.strikes, 1, -1 do
		local strike = player.strikes[at]
		-- Un coup peut finir le grand dessin : la page tourne et emporte tous les autres
		if strike and sim.now >= strike.at then
			table.remove(player.strikes, at)
			for _, hit in strike.hits do
				if hit.hurt then
					if hit.stun then
						Monsters.stun(sim, player, hit.item, hit.stun, settings[strike.scribble.id].rest)
					end
					Monsters.hurt(sim, player, hit.item, hit.hurt, "move")
				elseif player.page.items[hit.item.index] == hit.item and Page.isAlive(hit.item) then
					if hit.wet then
						player.page:wet(hit.item.index, hit.wet, sim.now, strike.scribble.id, hit.isKept)
					end
					-- Jugé à l'arrivée du coup : le dessin a pu avancer depuis son départ. `spares` : aucun dessin n'est jamais fini, touché ou non
					local work = if hit.spares or hit.leaves and hit.item.by.brush == 0
						then math.min(hit.work, hit.item.work - hit.item.painted - 1)
						else hit.work
					if work > 0 then
						sim:paint(player, hit.item.index, work, "move", strike.scribble)
					end
				end
			end
		end
	end
end

-- Cette méthode permet de faire vivre le coup d'un gribouillis pendant `dt` secondes ; vrai s'il ne doit rien faire d'autre : il
-- est en plein geste, ou son coup le conduit.
function Moves.step(sim, player, scribble, dt: number): boolean
	if sim.now < scribble.busyUntil then
		return true
	end
	if not scribble.act then
		return false
	end
	-- Un coup qui dure cesse de peindre quand le joueur s'arrête
	scribble.act.isBlunt = scribble.act.isBlunt or not Page.isPainting(player, sim.now)
	local move, turn = turnOf(sim, player, scribble, nil)
	return move ~= nil and move.step(turn, scribble.act, dt)
end

return table.freeze(Moves)
