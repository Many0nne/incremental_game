-- Ce qui est posé au sol et se ramasse en passant dessus : les jetons d'un monstre battu, et l'encre d'un joueur KO. Chacun est à un
-- joueur (`player.drops`), et disparaît au bout de son temps. Règles pures, sans service Roblox ; réglages dans Balance.monsters et
-- Balance.health.
--
-- Événements : "drop", `list` de { id, kind, amount, x, z } posés d'un coup en (`x`, `z`), pour `seconds` secondes ;
-- "take", `id`, `kind`, `amount` ramassé, et `left` ce qui reste au sol (pots pleins). Passé son temps, un jeton s'en va sans événement.
-- `kind` : "coins", "ink", "boulette", ou "spill", l'encre laissée par le joueur KO.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local ServerScriptService = game:GetService("ServerScriptService")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Balance = require(Shared:WaitForChild("Balance"))
local Species = require(Shared:WaitForChild("Species"))
local Server = ServerScriptService:WaitForChild("Server")
local Collection = require(Server:WaitForChild("Collection"))
local Wallet = require(Server:WaitForChild("Wallet"))

local settings = Balance.monsters
-- Une flaque se reprend une fois que son joueur, réveillé chez lui, en a été vu à plus de tant de studs : il doit y revenir
local AWAY = 6

local Drops = {}

-- Cette méthode permet de poser des jetons autour de (x, z) et de les annoncer.
local function put(sim, player, list, x: number, z: number, seconds: number)
	local told = {}
	for order, drop in list do
		player.dropCount += 1
		drop.id, drop.untilAt = player.dropCount, sim.now + seconds
		table.insert(player.drops, drop)
		told[order] = { id = drop.id, kind = drop.kind, amount = drop.amount, x = drop.x, z = drop.z }
	end
	sim:emit({ type = "drop", playerId = player.id, list = told, x = x, z = z, seconds = seconds })
end

-- Cette méthode permet de garder un point sur la page : un jeton tombé à l'eau serait perdu.
local function clampToPage(field, x: number, z: number): (number, number)
	return math.clamp(x, field.x - field.halfX, field.x + field.halfX),
		math.clamp(z, field.z - field.halfZ, field.z + field.halfZ)
end

-- Cette méthode permet de partager une somme entre `count` jetons, sans perdre une unité.
local function split(list, kind: string, amount: number, count: number)
	for at = count, 1, -1 do
		local share = math.ceil(amount / at)
		if share > 0 then
			table.insert(list, { kind = kind, amount = share })
		end
		amount -= share
	end
end

-- Cette méthode permet de faire éclater un monstre battu en jetons, en cercle autour de lui.
function Drops.loot(sim, player, monster)
	local coins, ink = Species.loot(monster.species, monster.level)
	local list: { any } = {}
	split(list, "coins", coins, settings.tokens.coins)
	split(list, "ink", ink, settings.tokens.ink)
	if sim.random() < monster.species.boulette then
		table.insert(list, { kind = "boulette", amount = 1 })
	end
	local start = sim.random() * math.pi * 2
	for order, drop in list do
		local angle = start + order / #list * math.pi * 2
		drop.x, drop.z = clampToPage(
			player.page.field,
			monster.x + math.cos(angle) * settings.ring,
			monster.z + math.sin(angle) * settings.ring
		)
	end
	put(sim, player, list, monster.x, monster.z, settings.lootSeconds)
end

-- Cette méthode permet de laisser en flaque, en (x, z), une part de l'encre du joueur qui vient de tomber KO ; renvoie combien.
function Drops.spill(sim, player, x: number, z: number): number
	local ink = math.floor(player.wallet.Ink * Balance.health.spill)
	if ink <= 0 then
		return 0
	end
	player.wallet.Ink -= ink
	player.stats.monsters.spilled += ink
	put(sim, player, { { kind = "spill", amount = ink, x = x, z = z } }, x, z, Balance.health.spillSeconds)
	return ink
end

-- Cette méthode permet de donner un jeton au joueur qui passe dessus ; renvoie ce qu'il en a pris : pots pleins, l'encre reste au sol.
local function take(player, drop): number
	local stats = player.stats.monsters
	if drop.kind == "coins" then
		local coins = drop.amount * Balance.testCoinMultiplier
		player.wallet.Coins += coins
		stats.coins += coins
		return drop.amount
	elseif drop.kind == "boulette" then
		Collection.give(player.collection)
		stats.boulettes += 1
		return drop.amount
	end
	local ink = Wallet.addInk(player.wallet, drop.amount)
	if drop.kind == "spill" then
		stats.recovered += ink
	else
		stats.ink += ink
	end
	return ink
end

-- Cette méthode permet de fermer les flaques d'un joueur qui se réveille : il lui faudra y retourner pour les reprendre.
function Drops.lockSpills(player)
	for _, drop in player.drops do
		drop.isLocked = drop.kind == "spill"
	end
end

-- Cette méthode permet de savoir si un jeton attend encore son joueur ; une flaque s'ouvre quand il est arrivé chez lui, et loin d'elle.
local function isLocked(player, drop): boolean
	if drop.isLocked and not player.arriving then
		drop.isLocked = (drop.x - player.x) ^ 2 + (drop.z - player.z) ^ 2 <= AWAY ^ 2
	end
	return drop.isLocked == true
end

-- Cette méthode permet de ramasser ce que le joueur touche, et d'oublier ce qui est resté trop longtemps.
function Drops.step(sim, player)
	for at = #player.drops, 1, -1 do
		local drop = player.drops[at]
		if sim.now >= drop.untilAt then
			table.remove(player.drops, at)
		elseif
			not isLocked(player, drop) and (drop.x - player.x) ^ 2 + (drop.z - player.z) ^ 2 <= settings.take ^ 2
		then
			local taken = take(player, drop)
			drop.amount -= taken
			if drop.amount <= 0 then
				table.remove(player.drops, at)
			end
			if taken > 0 then
				sim:emit({
					type = "take",
					playerId = player.id,
					id = drop.id,
					kind = drop.kind,
					amount = taken,
					left = drop.amount,
				})
			end
		end
	end
end

return table.freeze(Drops)
