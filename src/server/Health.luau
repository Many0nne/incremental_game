-- La vie d'un joueur : un coup de monstre en enlève, elle remonte seule au calme ; à zéro, il est KO, une moitié de son encre reste en flaque là
-- où il est tombé, il se réveille devant son atelier et sa troupe y dort un moment. Une mort de Roblox (chute hors du monde, réinitialisation)
-- suit le même chemin. Règles pures, sans service Roblox ; réglages dans Balance.health.
--
-- Événements, pour son joueur seul : "ko", `x`, `z` là où sera la flaque, `seconds` à terre, `ink` laissée, `isDead` si c'est Roblox qui le fait
-- réapparaître ; "wake", `x`, `y`, `z` où il se relève, pieds au sol, et `seconds` de repos de sa troupe.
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
-- Ramené chez lui, son client envoie encore son ancienne place un instant : on ne la croit pas pendant ce temps, à plus de tant de studs
local ARRIVE_SECONDS, ARRIVE_NEAR = 1.5, 30

local Health = {}

-- Cette méthode permet de donner à un joueur qui arrive tout ce que suit ce module : pleine vie, debout en (x, z).
function Health.setup(player, x: number, z: number)
	player.health, player.hurtAt = settings.most, -math.huge
	-- À terre jusqu'à cet instant ; nil : debout. `isDead` : Roblox seul le relèvera, en le faisant réapparaître
	player.downUntil, player.isDead = nil, false
	-- Fin du repos de sa troupe, et de l'attente de son arrivée chez lui
	player.restUntil, player.homeUntil = 0, 0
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
	-- Un vol en cours s'arrête là
	player.boostUntil, player.flyingUntil = 0, 0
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
	local x, z = shop.x, shop.spawn
	Health.setup(player, x, z)
	-- `lastX`, `lastZ` : sinon, il aurait l'air d'avoir traversé les rampes en route
	player.x, player.z, player.y, player.lastX, player.lastZ = x, z, nil, x, z
	player.homeUntil = sim.now + ARRIVE_SECONDS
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

-- Cette méthode permet de croire, ou non, la place que le serveur relève : juste après un KO, l'ancienne traîne encore en route.
function Health.trusts(player, now: number, x: number, z: number): boolean
	if now >= player.homeUntil then
		return true
	end
	local shop = Layout.workshop(player.workshop)
	if (x - shop.x) ^ 2 + (z - shop.spawn) ^ 2 > ARRIVE_NEAR ^ 2 then
		return false
	end
	player.homeUntil = 0
	return true
end

-- Cette méthode permet de faire vivre un joueur pendant `dt` secondes : se relever, reprendre de la vie au calme. `feet` : hauteur de ses pieds.
function Health.step(sim, player, dt: number, feet: number)
	if player.downUntil then
		if not player.isDead and sim.now >= player.downUntil then
			Health.wake(sim, player)
		end
		return
	end
	if math.abs(feet - Layout.groundAt(player.x, player.z)) < STANDING then
		player.solidX, player.solidZ = player.x, player.z
	end
	if player.health < settings.most and sim.now - player.hurtAt >= settings.calm then
		player.health = math.min(player.health + settings.perSecond * dt, settings.most)
	end
end

return table.freeze(Health)
