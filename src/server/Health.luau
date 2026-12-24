-- La vie d'un joueur : un coup de monstre en enlève, elle remonte seule au calme ; à zéro, il est KO, une moitié de son encre reste en flaque là
-- où il est tombé, il se réveille devant son atelier et sa troupe y dort un moment. Une mort de Roblox (chute hors du monde, réinitialisation)
-- suit le même chemin. Règles pures, sans service Roblox ; réglages dans Balance.health.
--
-- Événements, pour son joueur seul : "ko", `x`, `z` là où sera la flaque, `seconds` à terre, `ink` laissée, `isDead` si c'est Roblox qui le fait
-- réapparaître ; "wake", `x`, `y`, `z` où il se relève, pieds au sol, et `seconds` de repos de sa troupe. Pour le serveur : "home", il faut le reposer
-- devant son atelier, son client n'y est toujours pas.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local ServerScriptService = game:GetService("ServerScriptService")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Balance = require(Shared:WaitForChild("Balance"))
local Layout = require(Shared:WaitForChild("Layout"))
local Server = ServerScriptService:WaitForChild("Server")
local Drops = require(Server:WaitForChild("Drops"))
local Stride = require(Server:WaitForChild("Stride"))

local settings = Balance.health
-- Pieds à moins de tant de studs du sol : il y est posé
local STANDING = 2
-- Le serveur ramène le joueur chez lui, et l'y voit donc aussitôt ; mais les places que son client a envoyées avant d'y être arrivent encore. Mesuré dans
-- Studio, 3 fois sur 13 avec de la latence : 0,55 s après le réveil à 300 ms, 0,83 à 0,88 s à 600 ms, pendant 4 à 9 images, et Roblox passe par des
-- places intermédiaires. L'arrivée se confirme donc quand on l'a suivi `CONFIRM` secondes sans saut. Vu chez lui : à moins de `DOORSTEP` studs de l'endroit où il
-- se relève, ou de `NEARBY` s'il est à plus de `APART` de là où il est tombé
local CONFIRM = 2
local DOORSTEP, NEARBY, APART = 12, 30, 10
-- Un joueur qui marche avance à `PACE` studs par seconde au plus, avec `SLACK` studs de marge ; ses nouvelles manquent rarement plus de `HICCUP` secondes.
-- Au-delà, c'est un saut
local PACE, SLACK, HICCUP = 32, 3, 0.5
-- Toujours pas là : on le repose devant chez lui toutes les `RETRY` secondes ; au bout de `GIVE_UP`, on le croit quand même, sinon il resterait bloqué
local RETRY, GIVE_UP = 1.5, 10

local Health = {}

-- Cette méthode permet de donner à un joueur qui arrive tout ce que suit ce module : pleine vie, debout en (x, z).
function Health.setup(player, x: number, z: number)
	player.health, player.hurtAt = settings.most, -math.huge
	-- À terre jusqu'à cet instant ; nil : debout. `isDead` : Roblox seul le relèvera, en le faisant réapparaître
	player.downUntil, player.isDead = nil, false
	-- Fin du repos de sa troupe ; `arriving` : ce qu'on sait de lui tant que son arrivée chez lui n'est pas confirmée depuis son réveil, nil sinon (voir `trusts`)
	player.restUntil, player.arriving = 0, nil
	-- Dernier endroit où il avait les pieds au sol
	player.solidX, player.solidZ = x, z
end

-- Cette méthode permet de savoir si un joueur est à terre : il ne peint, ne verse, ne ramasse ni ne saute.
function Health.isDown(player): boolean
	return player.downUntil ~= nil
end

-- Cette méthode permet de savoir si la troupe d'un joueur est en état de travailler : lui debout, et elle reposée.
function Health.isCrewUp(player, now: number): boolean
	return player.downUntil == nil and now >= player.restUntil
end

-- Cette méthode permet de mettre un joueur KO ; `isDead` : son personnage est vraiment mort. Déjà à terre, il ne perd rien de plus.
function Health.knockOut(sim, player, isDead: boolean?)
	if player.downUntil then
		player.isDead = player.isDead or isDead == true
		return
	end
	local feet = player.y or Layout.groundAt(player.x, player.z)
	player.health, player.downUntil, player.isDead = 0, sim.now + settings.fall, isDead == true
	-- Un vol en cours s'arrête là, en planeur compris
	player.boostUntil, player.flyingUntil, player.glide = 0, 0, nil
	player.stats.monsters.kos += 1
	for _, scribble in player.scribbles do
		Stride.release(scribble)
		scribble.mode, scribble.act, scribble.busyUntil = "done", nil, 0
	end
	-- Au-dessus de sa page, juste sous lui ; ailleurs (en vol, hors du monde), là où il avait encore pied
	local isAbove = player.page:covers(player.x, player.z) and feet > Layout.groundAt(player.x, player.z) - STANDING
	local x, z = if isAbove then player.x else player.solidX, if isAbove then player.z else player.solidZ
	local ink = Drops.spill(sim, player, x, z)
	sim:emit({
		type = "ko",
		playerId = player.id,
		x = x,
		z = z,
		seconds = settings.fall,
		ink = ink,
		isDead = player.isDead,
	})
end

-- Cette méthode permet de relever un joueur devant son atelier, pleine vie ; sa troupe se couche autour de lui.
function Health.wake(sim, player)
	local shop = Layout.workshop(player.workshop)
	local x, z, fellX, fellZ = shop.x, shop.spawn, player.x, player.z
	Health.setup(player, x, z)
	Drops.lockSpills(player)
	-- `lastX`, `lastZ` : sinon, il aurait l'air d'avoir traversé les rampes en route
	player.x, player.z, player.y, player.lastX, player.lastZ = x, z, nil, x, z
	-- `seenAt` : depuis quand on le suit, nil s'il n'est pas là ; `isKnown` : on l'a déjà vu ; `x`, `z`, `at` : la
	-- dernière place crue, et depuis quand
	player.arriving = {
		fellX = fellX,
		fellZ = fellZ,
		seenAt = nil,
		isKnown = false,
		x = x,
		z = z,
		at = sim.now,
		nextAt = sim.now + RETRY,
		untilAt = sim.now + GIVE_UP,
	}
	-- Un nouveau joueur a encore besoin que sa troupe lui montre le premier dessin
	player.restUntil = if player.welcome then 0 else sim.now + settings.rest
	for _, scribble in player.scribbles do
		scribble.x, scribble.z = Layout.followSpot(scribble.index, x, z)
	end
	sim:emit({
		type = "wake",
		playerId = player.id,
		x = x,
		y = Layout.groundAt(x, z),
		z = z,
		seconds = player.restUntil - sim.now,
	})
end

-- Cette méthode permet d'enlever `amount` points de vie à un joueur ; renvoie vrai s'il en tombe KO.
function Health.hurt(sim, player, amount: number): boolean
	if player.downUntil then
		return false
	end
	player.health, player.hurtAt = player.health - amount, sim.now
	if player.health > 0 then
		return false
	end
	Health.knockOut(sim, player)
	return true
end

-- Cette méthode permet de croire, ou non, la place que le serveur relève après un réveil : on suit le joueur depuis chez lui, et un saut est
-- ignoré. Passé `GIVE_UP`, on le croit où qu'il soit, mais `arriving` reste : ses flaques attendent son arrivée (Drops.step).
function Health.trusts(player, now: number, x: number, z: number): boolean
	local arriving = player.arriving
	if not arriving then
		return true
	end
	local shop = Layout.workshop(player.workshop)
	local home = math.sqrt((x - shop.x) ^ 2 + (z - shop.spawn) ^ 2)
	local fell = math.sqrt((x - arriving.fellX) ^ 2 + (z - arriving.fellZ) ^ 2)
	local stride = math.sqrt((x - arriving.x) ^ 2 + (z - arriving.z) ^ 2)
	local since = now - arriving.at
	local isJump = stride > PACE * math.min(since, HICCUP) + SLACK
	local isHome = home <= DOORSTEP or (home <= NEARBY and fell > APART)
	-- Déjà suivi avant un saut, il reprend sa marche où qu'il en soit
	local isBack = isHome or (arriving.isKnown and fell > APART and stride <= PACE * since + SLACK)
	if (arriving.seenAt and isJump) or not (arriving.seenAt or isBack) then
		if arriving.seenAt then
			-- Une place périmée : on recommence à l'attendre
			arriving.seenAt, arriving.nextAt = nil, now + RETRY
		end
		return now >= arriving.untilAt
	end
	arriving.seenAt, arriving.isKnown = arriving.seenAt or now, true
	if stride > 0.1 then
		-- Sans nouvelles, le serveur relit la même place : le temps court depuis la dernière qui a changé
		arriving.x, arriving.z, arriving.at = x, z, now
	end
	if now - arriving.seenAt >= CONFIRM then
		player.arriving = nil
	end
	return true
end

-- Cette méthode permet de reposer devant son atelier un joueur qu'on n'y a toujours pas vu.
local function callHome(sim, player)
	local arriving = player.arriving
	if arriving and not arriving.seenAt and sim.now >= arriving.nextAt and sim.now < arriving.untilAt then
		arriving.nextAt += RETRY
		sim:emit({ type = "home", playerId = player.id })
	end
end

-- Cette méthode permet de faire vivre un joueur pendant `dt` secondes : se relever, reprendre de la vie au calme. `feet` : hauteur de ses pieds.
function Health.step(sim, player, dt: number, feet: number)
	if player.downUntil then
		if not player.isDead and sim.now >= player.downUntil then
			Health.wake(sim, player)
		end
		return
	end
	callHome(sim, player)
	if math.abs(feet - Layout.groundAt(player.x, player.z)) < STANDING then
		player.solidX, player.solidZ = player.x, player.z
	end
	if player.health < settings.most and sim.now - player.hurtAt >= settings.calm then
		player.health = math.min(player.health + settings.perSecond * dt, settings.most)
	end
end

return table.freeze(Health)
