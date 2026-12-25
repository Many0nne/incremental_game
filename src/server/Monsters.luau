-- Les monstres d'un joueur : chacun a les siens, comme ses dessins. Ce module tient leur vie : apparaître quand il approche de leur repaire,
-- marcher vers lui, annoncer un coup, frapper, le perdre de vue, mourir, revenir. Qui ils sont et où ils vivent : shared/Species ; qui les
-- combat : Troop.rally, Moves et Sim:stroke, par Monsters.hurt. Ce qu'ils font tomber est dans server/Drops. Règles pures, sans service Roblox.
--
-- États : "absent", "appear" (intouchable), "chase", "windup" (il s'arrête et arme son coup).
-- Événement "monster", toujours avec `id` (rang du repaire sur la page) et `act` :
--   appear  `species`, `level`, `health`, `most` (sa vie entière), `x`, `z`, `seconds`   il surgit, et bougera dans `seconds`
--   state   `x`, `z`, `health`, `hurt` (perdu depuis le dernier)   au plus toutes les Balance.monsters.tellEvery secondes, s'il a changé
--   windup  `x`, `z`, `seconds`   son coup part dans `seconds` ; le client le fait frapper à cet instant, sans attendre la suite
--   strike  `x`, `z`, `isHit`, `damage` (vie enlevée)   il a frappé, ou manqué ; touché, on le sait `grace` secondes plus tard
--   stun    `x`, `z`, `seconds`   étourdi : il ne bouge plus, et le coup qu'il annonçait ne partira pas
--   left    `x`, `z`   il a perdu le joueur et s'en va
--   dead    `x`, `z`, `seconds` (avant son retour)
-- Un mini-boss (Species.GUESTS) n'a pas de repaire : server/Grumble dit quand il est posé. Les autres se cachent alors ; il ne quitte pas la page quand il
-- perd son joueur, et garde ses blessures jusqu'à la fin de sa visite.
-- Une mort émet aussi "pop" avec `monster` = son espèce et `level` : c'est ce que comptent les quêtes.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local ServerScriptService = game:GetService("ServerScriptService")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Balance = require(Shared:WaitForChild("Balance"))
local Fields = require(Shared:WaitForChild("Fields"))
local Species = require(Shared:WaitForChild("Species"))
local Server = ServerScriptService:WaitForChild("Server")
local City = require(Server:WaitForChild("City"))
local Drops = require(Server:WaitForChild("Drops"))
local Health = require(Server:WaitForChild("Health"))
local Page = require(Server:WaitForChild("Page"))
local Stride = require(Server:WaitForChild("Stride"))

local settings = Balance.monsters
-- Un joueur qui n'a pas bougé d'autant de studs est resté sur place
local STILL = 2
-- Directions essayées pour surgir à côté d'un joueur qui se tient sur le repaire
local TURNS = 12

local Monsters = {}

-- Cette méthode permet de garder un point sur la page, à une marge de ses bords.
local function clampToPage(field, x: number, z: number, margin: number): (number, number)
	local reachX, reachZ = math.max(field.halfX - margin, 0), math.max(field.halfZ - margin, 0)
	return math.clamp(x, field.x - reachX, field.x + reachX), math.clamp(z, field.z - reachZ, field.z + reachZ)
end

-- Cette méthode permet de mesurer la distance entre deux points du sol.
local function distance(ax: number, az: number, bx: number, bz: number): number
	return math.sqrt((ax - bx) ^ 2 + (az - bz) ^ 2)
end

-- Cette méthode permet de lister les monstres d'une page, créés la première fois qu'on les demande ; vide si personne n'y vit.
function Monsters.of(page)
	if not page.monsters then
		page.monsters = {}
		local lairs: { Species.Lair } = table.clone(Species.PAGES[page.field.id] or {})
		table.insert(lairs, Species.GUESTS[page.field.id])
		for id, lair in lairs do
			local species = Species.BY_ID[lair.species]
			local homeX, homeZ = Species.homeOf(page.field, lair)
			page.monsters[id] = {
				id = id,
				species = species,
				level = lair.level,
				radius = species.radius,
				most = Species.health(species, lair.level),
				homeX = homeX,
				homeZ = homeZ,
				state = "absent",
				-- Instant où il peut (re)venir
				readyAt = 0,
				-- Gribouillis qui le combattent (Stride.claim)
				claims = 0,
			}
		end
	end
	return page.monsters
end

-- Cette méthode permet de savoir si un monstre peut être touché : là, et pas en train de surgir ni de repartir.
function Monsters.isAwake(monster): boolean
	return (monster.state == "chase" or monster.state == "windup") and not monster.lostAt
end

-- Cette méthode permet de lister les monstres que la troupe et le pinceau peuvent combattre.
function Monsters.awake(page)
	local list = {}
	for _, monster in Monsters.of(page) do
		if Monsters.isAwake(monster) then
			table.insert(list, monster)
		end
	end
	return list
end

-- Cette méthode permet de mesurer la distance d'un point au bord d'un monstre, négative dessus.
function Monsters.distance(monster, x: number, z: number): number
	return distance(monster.x, monster.z, x, z) - monster.radius
end

-- Cette méthode permet de savoir si un joueur n'est plus tout nouveau (premier achat, ou assez de pages tournées) : avant, aucun monstre ne
-- le dérange.
function Monsters.areOpen(player): boolean
	local wallet = player.wallet
	return not player.welcome
		and (
			wallet.PotTier > 1
			or wallet.BrushTier > 1
			or wallet.BrushNotch > 0
			or wallet.Slots > 1
			or player.collection.bought > 0
			or player.pagesTurned >= settings.pages
		)
end

-- Cette méthode permet d'annoncer ce que fait un monstre ; `more` : ce que cet acte ajoute.
local function announce(sim, player, monster, act: string, more: { [string]: any }?)
	local event: { [string]: any } = more or {}
	event.type, event.playerId, event.act, event.id = "monster", player.id, act, monster.id
	event.x, event.z = monster.x, monster.z
	monster.toldAt, monster.toldX, monster.toldZ = sim.now, monster.x, monster.z
	sim:emit(event)
end

-- Cette méthode permet de donner sa place et sa vie au client, s'il a changé et pas trop souvent.
local function tell(sim, player, monster)
	if sim.now < monster.toldAt + settings.tellEvery then
		return
	end
	local hasMoved = distance(monster.x, monster.z, monster.toldX, monster.toldZ) > 0.5
	if hasMoved or monster.hurt > 0 then
		announce(sim, player, monster, "state", { health = monster.health, hurt = monster.hurt })
		monster.hurt = 0
	end
end

-- Cette méthode permet de rendre à la troupe ceux qui combattaient un monstre qui n'est plus là.
local function dismiss(player, monster)
	for _, scribble in player.scribbles do
		if scribble.target == monster then
			Stride.release(scribble)
			scribble.mode = "done"
		end
	end
end

-- Cette méthode permet de faire surgir un monstre : à son repaire, ou un peu plus loin si le joueur s'y tient déjà.
local function appear(sim, player, monster)
	local field = player.page.field
	local x, z = monster.homeX, monster.homeZ
	if distance(x, z, player.x, player.z) < settings.away then
		local start, best = sim.random() * math.pi * 2, -1
		for turn = 1, TURNS do
			local angle = start + turn / TURNS * math.pi * 2
			local tryX, tryZ = clampToPage(
				field,
				player.x + math.cos(angle) * settings.away * 1.2,
				player.z + math.sin(angle) * settings.away * 1.2,
				monster.radius + settings.edge
			)
			-- Contre un bord, la première place assez loin ; à défaut, la plus loin
			local gap = math.min(distance(tryX, tryZ, player.x, player.z), settings.away)
			if gap > best then
				x, z, best = tryX, tryZ, gap
			end
		end
	end
	monster.x, monster.z = x, z
	-- Un mini-boss qui revient sur la même visite garde ses blessures
	monster.state, monster.health, monster.hurt = "appear", monster.kept or monster.most, 0
	monster.wakeAt, monster.strikeAt, monster.lostAt = sim.now + settings.appear, 0, nil
	-- Étourdi jusque-là, puis solide sur ses pattes jusque-là (Monsters.stun)
	monster.stunUntil, monster.steadyUntil = 0, 0
	monster.bornAt, monster.claims, monster.bornWith = sim.now, 0, monster.health
	player.stats.monsters.came += 1
	announce(sim, player, monster, "appear", {
		species = monster.species.id,
		level = monster.level,
		health = monster.health,
		most = monster.most,
		seconds = settings.appear,
	})
end

-- Cette méthode permet de renvoyer un monstre à son repaire, sans rien perdre ni gagner ; il reviendra, guéri, dans `seconds` secondes.
local function leave(sim, player, monster, seconds: number)
	dismiss(player, monster)
	monster.kept = if monster.species.isBoss then monster.health else nil
	monster.state, monster.lostAt, monster.readyAt = "absent", nil, sim.now + seconds
	player.stats.monsters.left += 1
	announce(sim, player, monster, "left")
end

-- Cette méthode permet de faire repartir tous les monstres d'une page lorsque son joueur passe sur une autre.
function Monsters.quit(sim, player)
	for _, monster in Monsters.of(player.page) do
		if monster.state ~= "absent" then
			leave(sim, player, monster, 0)
		end
	end
end

-- Cette méthode permet de trouver le mini-boss d'une page de ce joueur, là ou non ; nil s'il n'y en a pas, ou s'il n'y est jamais allé.
function Monsters.boss(player, pageId: string): any
	local page = player.pages[pageId]
	for _, monster in if page then Monsters.of(page) else {} do
		if monster.species.isBoss then
			return monster
		end
	end
	return nil
end

-- Cette méthode permet de renvoyer le mini-boss d'une page à la fin de sa visite ; la prochaine fois, il sera guéri.
function Monsters.sendAway(sim, player, pageId: string)
	local monster = Monsters.boss(player, pageId)
	if monster then
		if monster.state ~= "absent" then
			leave(sim, player, monster, 0)
		end
		monster.kept = nil
	end
end

-- Cette méthode permet de battre un monstre : il éclate en jetons, et ne reviendra qu'après son délai.
local function die(sim, player, monster)
	dismiss(player, monster)
	local species = monster.species
	monster.state, monster.readyAt, monster.kept = "absent", sim.now + species.back, nil
	local stats = player.stats.monsters
	stats.beaten += 1
	stats.fought += sim.now - monster.bornAt
	-- Un mini-boss battu laisse un moment de paix : son butin se ramasse sans se faire mordre
	for _, other in if species.isBoss then player.page.monsters else {} do
		if other ~= monster then
			other.readyAt = math.max(other.readyAt, sim.now + Balance.grumble.calm)
		end
	end
	announce(sim, player, monster, "dead", { seconds = species.back })
	Drops.loot(sim, player, monster)
	sim:emit({
		type = "pop",
		playerId = player.id,
		monster = species.id,
		level = monster.level,
		x = monster.x,
		z = monster.z,
	})
end

-- Cette méthode permet de blesser un monstre de `amount` lorsque le pinceau ("brush"), un gribouillis ("scribble") ou un coup ("move") le
-- touche ; renvoie vrai s'il vient d'en mourir. Un mini-boss ne sent la troupe que si son joueur peint : le regarder faire ne rapporte rien.
function Monsters.hurt(sim, player, monster, amount: number, source: string): boolean
	if not Monsters.isAwake(monster) then
		return false
	elseif monster.species.isBoss and source ~= "brush" and not Page.isPainting(player, sim.now) then
		return false
	end
	local taken = math.min(amount, monster.health)
	if monster.species.isBoss then
		-- La plus forte des équipes ne l'efface pas d'un coup : ce qu'il a pu perdre depuis qu'il est debout, une seconde d'avance comprise
		local room = monster.most * (sim.now - monster.wakeAt + 1) / Balance.grumble.least
		taken = math.clamp(room - (monster.bornWith - monster.health), 0, taken)
	end
	monster.health -= taken
	monster.hurt += taken
	monster.hurtAt = sim.now
	player.stats.monsters.hurt[source] += taken
	-- Les coups comptent des fractions : un dernier millième de vie ne se verrait pas
	if monster.health > 1e-6 then
		return false
	end
	die(sim, player, monster)
	return true
end

-- Cette méthode permet d'étourdir un monstre pendant `seconds` secondes : il s'arrête, et oublie le coup qu'il annonçait. Il tient ensuite bon pendant
-- `rest` secondes : une grande troupe l'empêcherait sinon de jamais frapper. Renvoie faux s'il tient bon.
function Monsters.stun(sim, player, monster, seconds: number, rest: number): boolean
	if not Monsters.isAwake(monster) or sim.now < monster.steadyUntil then
		return false
	end
	monster.state, monster.stunUntil = "chase", sim.now + seconds
	monster.steadyUntil = monster.stunUntil + rest
	announce(sim, player, monster, "stun", { seconds = seconds })
	return true
end

-- Cette méthode permet de savoir si le joueur est à portée du coup d'un monstre.
local function isInReach(player, monster): boolean
	return Monsters.distance(monster, player.x, player.z) <= settings.reach + settings.slack
end

-- Cette méthode permet de faire tomber le coup annoncé : s'il touche, le joueur perd de la vie, et peut en tomber KO.
local function strike(sim, player, monster)
	local isClose = isInReach(player, monster)
	-- Un joueur en plein saut de rampe passe au-dessus
	local isHit = isClose and sim.now >= player.safeUntil and sim.now >= player.boostUntil
	monster.state, monster.strikeAt = "chase", sim.now + monster.species.every
	announce(sim, player, monster, "strike", { isHit = isHit, damage = if isHit then monster.species.hit else 0 })
	if isHit then
		player.safeUntil = sim.now + settings.safe
		player.stats.monsters.hits += 1
		Health.hurt(sim, player, monster.species.hit)
	end
end

-- Cette méthode permet d'écarter un monstre d'un autre qui poursuit le même joueur : ils ne se marchent pas dessus.
local function part(page, monster)
	for _, other in page.monsters do
		if other.id < monster.id and other.state ~= "absent" then
			local dx, dz = monster.x - other.x, monster.z - other.z
			local gap, least = math.sqrt(dx * dx + dz * dz), monster.radius + other.radius
			if gap < least then
				-- Exactement l'un sur l'autre : vers l'est
				local ux, uz = if gap > 0.01 then dx / gap else 1, if gap > 0.01 then dz / gap else 0
				monster.x, monster.z = clampToPage(
					page.field,
					monster.x + ux * (least - gap),
					monster.z + uz * (least - gap),
					monster.radius
				)
			end
		end
	end
end

-- Cette méthode permet de faire vivre un monstre pendant `dt` secondes ; `isHere` : le joueur est là, et joue.
local function live(sim, player, monster, dt: number, isHere: boolean)
	local page, species = player.page, monster.species
	if not isHere then
		if not monster.lostAt then
			-- Il le perd de vue : son coup est oublié, ceux qui le combattaient rejoignent leur joueur
			monster.lostAt, monster.state = sim.now, "chase"
			dismiss(player, monster)
		elseif sim.now - monster.lostAt >= settings.forget and not species.isBoss then
			leave(sim, player, monster, settings.rest)
			return
		end
		Stride.moveTo(monster, monster.homeX, monster.homeZ, species.speed * dt)
		tell(sim, player, monster)
		return
	end
	monster.lostAt = nil
	if sim.now < monster.stunUntil then
		tell(sim, player, monster)
		return
	elseif monster.state == "windup" then
		-- Déjà dehors, il est sauf ; encore dedans, on laisse à sa sortie le temps d'arriver jusqu'ici
		if sim.now >= monster.hitAt + (if isInReach(player, monster) then settings.grace else 0) then
			strike(sim, player, monster)
		else
			tell(sim, player, monster)
		end
		return
	end
	local gap = Monsters.distance(monster, player.x, player.z)
	if gap <= settings.reach then
		if sim.now >= monster.strikeAt then
			monster.state, monster.hitAt = "windup", sim.now + species.windup
			announce(sim, player, monster, "windup", { seconds = species.windup })
			return
		end
	else
		local x, z = clampToPage(page.field, player.x, player.z, monster.radius)
		-- Il s'arrête juste à portée, jamais sur le joueur
		Stride.moveTo(monster, x, z, math.min(species.speed * dt, gap - settings.reach * 0.8))
	end
	part(page, monster)
	tell(sim, player, monster)
end

-- Cette méthode permet de savoir si le joueur est vraiment là : il a bougé ou peint il y a peu. Parti sans quitter le jeu, il ne se fait
-- pas voler dans son dos.
function Monsters.isPlaying(sim, player): boolean
	if not player.stillX or distance(player.x, player.z, player.stillX, player.stillZ) > STILL then
		player.stillX, player.stillZ, player.movedAt = player.x, player.z, sim.now
	end
	return sim.now - math.max(player.movedAt, player.lastPaintAt) < settings.idle
end

-- Cette méthode permet de faire vivre les monstres de la page où est le joueur.
function Monsters.step(sim, player, dt: number)
	local list = Monsters.of(player.page)
	if #list == 0 or not Monsters.areOpen(player) then
		return
	end
	-- Ni à travers la vitre d'une zone fermée, ni depuis le pied d'une page perchée
	local isAllowed = City.allows(player, player.x, player.z) and Fields.isInReach(player.page.field, sim.feet(player))
	-- Un joueur KO ne l'intéresse plus : il rentre chez lui
	local isHere = isAllowed
		and not Health.isDown(player)
		and Monsters.isPlaying(sim, player)
		and player.page:covers(player.x, player.z, settings.margin)
	local hasBoss = player.grumble.landed == player.page.field.id
	for _, monster in list do
		local isBoss = monster.species.isBoss == true
		if hasBoss and not isBoss and monster.state ~= "absent" then
			-- Même les autres monstres ont peur de lui
			leave(sim, player, monster, settings.rest)
		elseif monster.state == "absent" then
			local isNear = isHere
				and isBoss == hasBoss
				and (isBoss or distance(monster.homeX, monster.homeZ, player.x, player.z) <= settings.sight)
			if isNear and sim.now >= monster.readyAt and not player.page.turnAt then
				appear(sim, player, monster)
			end
		elseif monster.state ~= "appear" then
			live(sim, player, monster, dt, isHere)
		elseif sim.now >= monster.wakeAt then
			monster.state = "chase"
		end
	end
end

return table.freeze(Monsters)
