-- Joueur simulé : trace des lacets sur le champ, ramasse les bulles proches, achète le moins cher. Il rentre pots pleins,
-- ou après 1 min 30 de peinture dès que son encre suffit au prochain achat (l'encart de l'interface le lui dit).
-- Sert aux tests de rythme et à `lune run tools/pace.luau`. Il joue sans temps mort : un débutant est plus lent.
local Bot = {}

local WALK_SPEED = 20

-- Cette méthode permet de jouer `minutes` minutes et de renvoyer les mesures de la partie ;
-- options : `idle` (reste immobile sans peindre), `seed`, `chaseBubbles`, `hesitation` (secondes perdues par trajet et
-- achat), `maxed` (tout l'équipement dès le départ, pots vidés sur place : compare des gains sans les trajets),
-- `drain` (pots vidés sur place seulement).
function Bot.play(loader, minutes: number, options)
	options = options or {}
	local Balance = loader:require("src/shared/Balance")
	local Layout = loader:require("src/shared/Layout")
	local Upgrades = loader:require("src/shared/Upgrades")
	local Wallet = loader:require("src/server/Wallet")
	local Sim = loader:require("src/server/Sim")

	-- Générateur congruentiel : même graine, même partie
	local seed = options.seed or 1
	local function random(): number
		seed = (seed * 1103515245 + 12345) % 2147483648
		return seed / 2147483648
	end

	local sim = Sim.new(random)
	local player = sim:addPlayer(1)
	local wallet = player.wallet
	if options.maxed then
		wallet.PotTier, wallet.BrushTier, wallet.Scribbles = #Balance.pots, #Balance.brushes, #Balance.scribbles
		sim:syncTroop(player)
		player.field:setCoats(Balance.brushes[wallet.BrushTier].coats)
	end
	local dt, nextStroke, waitUntil = 1 / 30, 0, options.hesitation or 0
	local mode, lane, lanes = "paint", 1, { -36, -27, -18, -9, 0, 9, 18, 27, 36 }
	local goalX, goalZ, heading = player.x, player.z, -1
	local paintingSince = 0
	-- Cette méthode permet de lire un palier du joueur simulé lorsqu'il consulte le catalogue.
	local function tierOf(name: string): number
		return wallet[Upgrades.FIELDS[name]]
	end
	local log = { purchases = {}, returns = 0, earned = 0 }

	-- Cette méthode permet d'avancer le joueur simulé vers un point ; renvoie vrai à l'arrivée.
	local function walk(x: number, z: number): (boolean, number, number)
		local dx, dz = x - player.x, z - player.z
		local length = math.sqrt(dx * dx + dz * dz)
		local stride = WALK_SPEED * dt
		if length <= stride then
			player.x, player.z = x, z
			return true, 0, heading
		end
		player.x += dx / length * stride
		player.z += dz / length * stride
		return false, dx / length, dz / length
	end

	for _ = 1, minutes * 60 / dt do
		if options.idle then
			player.x, player.z = 0, 0
		elseif sim.now < waitUntil then
			-- hésitation simulée : le joueur regarde sans rien faire
		elseif mode == "paint" then
			local tx, tz = goalX, goalZ
			if options.chaseBubbles ~= false then
				for _, bubble in player.bubbles do
					if (bubble.x - player.x) ^ 2 + (bubble.z - player.z) ^ 2 < 25 ^ 2 then
						tx, tz = bubble.x, bubble.z
					end
				end
			end
			local arrived, dirX, dirZ = walk(tx, tz)
			if arrived and tx == goalX and tz == goalZ then
				if math.abs(player.z) > 30 and player.z * heading > 0 then
					lane = lane % #lanes + 1
					heading = -heading
					goalX, goalZ = lanes[lane], player.z
				else
					goalX, goalZ = player.x, 36 * heading
				end
			end
			if sim.now >= nextStroke then
				nextStroke = sim.now + Upgrades.strokeInterval(wallet.BrushNotch)
				sim:stroke(1, player.x, player.z, dirX, if dirX == 0 and dirZ == 0 then heading else dirZ)
			end
			local _, wanted = Upgrades.cheapest(tierOf)
			local worth = wallet.Coins + wallet.Ink * Balance.workshop.coinsPerInk * Balance.testCoinMultiplier
			local enough = wanted and worth >= wanted.price and sim.now - paintingSince > 90
			if wallet.Ink >= Wallet.capacity(wallet) or enough then
				mode = "return"
				waitUntil = sim.now + (options.hesitation or 0)
			end
		elseif mode == "return" then
			if walk(Layout.POUR.x, Layout.POUR.z) then
				mode = "pour"
				log.returns += 1
			end
		elseif mode == "pour" then
			if wallet.Ink == 0 then
				mode = "shop"
			end
		elseif mode == "shop" then
			local kind, item = Upgrades.cheapest(tierOf)
			if kind and wallet.Coins >= item.price then
				if walk(Layout.STANDS[kind].x, Layout.STANDS[kind].z) then
					sim:buy(1, kind)
					table.insert(log.purchases, { name = item.name, kind = kind, at = sim.now })
					waitUntil = sim.now + (options.hesitation or 0)
				end
			elseif walk(Layout.BOOKMARK.x, Layout.BOOKMARK.z) then
				player.x, player.z = Layout.SPAWN.x, Layout.SPAWN.z
				lane, heading = 5, -1
				goalX, goalZ = player.x, player.z
				mode = "paint"
				paintingSince = sim.now
			end
		end
		if options.maxed or options.drain then
			wallet.Ink = 0
		end
		sim:step(dt)
		sim:drainEvents()
		player.field:drainChanges()
	end

	local ink = player.stats.ink
	log.stats = player.stats
	log.total = ink.brush + ink.scribble + ink.splash
	log.troopShare = (ink.scribble + ink.splash) / math.max(log.total, 1)
	return log
end

return Bot
