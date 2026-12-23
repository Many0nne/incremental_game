-- Les objets de poche de Smudge (#77) : panneau « peinture fraîche », pochoir, moustache. Ce qu'ils font, ce qu'ils refusent, et ce qu'ils ne permettent pas.
return function(T, Loader)
	local loader = Loader.new()
	local Balance = loader:require("src/shared/Balance")
	local Buffs = loader:require("src/shared/Buffs")
	local Data = loader:require("src/shared/Pocket")
	local Drawings = loader:require("src/shared/Drawings")
	local Fields = loader:require("src/shared/Fields")
	local Layout = loader:require("src/shared/Layout")
	local Species = loader:require("src/shared/Species")
	local Story = loader:require("src/shared/Story")
	local Places = loader:require("src/shared/Clips")
	local Clips = loader:require("src/server/Clips")
	local Health = loader:require("src/server/Health")
	local Monsters = loader:require("src/server/Monsters")
	local Pocket = loader:require("src/server/Pocket")
	local SaveFormat = loader:require("src/server/SaveFormat")
	local Sim = loader:require("src/server/Sim")
	local Troop = loader:require("src/server/Troop")

	local STEP = 1 / 30

	-- Cette méthode permet d'obtenir un hasard reproductible.
	local function dice(seed: number)
		return function(): number
			seed = (seed * 1103515245 + 12345) % 2147483648
			return seed / 2147483648
		end
	end

	-- Cette méthode permet de faire avancer la partie par petits pas.
	local function run(sim, seconds: number)
		for _ = 1, math.round(seconds * 30) do
			sim:step(STEP)
		end
	end

	-- Cette méthode permet de préparer un joueur au milieu du parc, page dessinée, sans troupe, la poche pleine et de grands pots.
	local function setup(seed: number?)
		local sim = Sim.new(dice(seed or 7))
		sim.luck = dice(5)
		local player = sim:addPlayer(1)
		player.welcome, player.scribbles = nil, {}
		player.wallet.PotTier = #Balance.pots
		player.x, player.z = 0, 0
		for _, item in Data.LIST do
			player.pocket.items[item.id] = Data.most
		end
		run(sim, 3)
		sim:drainEvents()
		return sim, player, Troop.new("krok", 1, 0, 0)
	end

	-- Cette méthode permet de trouver un dessin à peindre sans effet, le plus proche du joueur ; `isFar` : le plus loin.
	local function pick(player, isFar: boolean?): number
		local best, bestGap = nil, nil
		for index, item in player.page.items do
			if item.state == "alive" and not item.zone and not Drawings.KINDS[item.kind].effect then
				local gap = (item.x - player.x) ^ 2 + (item.z - player.z) ^ 2 * 1
				if not bestGap or (if isFar then gap > bestGap else gap < bestGap) then
					best, bestGap = index, gap
				end
			end
		end
		return best :: any
	end

	-- Cette méthode permet de faire finir un dessin par la troupe, commencé ou non par la main du joueur ; renvoie l'événement et l'encre d'un paiement simple.
	local function finish(sim, player, scribble, index: number, isTouched: boolean): (any, number)
		local item = player.page.items[index]
		if isTouched then
			sim:paint(player, index, 1, "brush")
		end
		sim:drainEvents()
		sim:paint(player, index, 1e6, "scribble", scribble)
		for _, event in sim:drainEvents() do
			if event.type == "pop" then
				return event, player.page:worth(item)
			end
		end
		error("rien n'est fini")
	end

	-- Cette méthode permet de lister les événements d'une sorte, et d'oublier tous les autres.
	local function told(sim, kind: string)
		local list = {}
		for _, event in sim:drainEvents() do
			if event.type == kind then
				table.insert(list, event)
			end
		end
		return list
	end

	-- Cette méthode permet de placer le joueur près d'un monstre de la ville, réveillé ; renvoie le monstre.
	local function meetMonster(sim, player)
		player.wallet.Slots = 2
		local lair = Monsters.of(player.page)[1]
		player.x, player.z = lair.homeX + 18, lair.homeZ
		run(sim, 1.2)
		T.expect(Monsters.isAwake(lair), lair.state)
		sim:drainEvents()
		return lair
	end

	T.describe("La poche", function()
		T.it("vide au départ ; s'achète à Smudge, trois de chaque au plus ; un refus ne coûte rien", function()
			local sim = Sim.new(dice(1))
			local player = sim:addPlayer(1)
			local smudge = Layout.CHARACTERS.smudge
			T.expectEqual(Pocket.describe(player), "sign=0,stencil=0,mustache=0")
			player.x, player.z, player.clips.count = smudge.x, smudge.z, 6
			for _ = 1, Data.most do
				T.expect(Clips.request(sim, 1, "buy", "sign"))
			end
			T.expectEqual(player.clips.count, 6 - 3 * Data.BY_ID.sign.price)
			local ok, reason = Clips.request(sim, 1, "buy", "sign")
			T.expect(not ok and reason == "full")
			T.expect(Clips.request(sim, 1, "buy", "mustache"))
			ok, reason = Clips.request(sim, 1, "buy", "stencil")
			T.expect(ok and player.clips.count == 0, tostring(reason))
			T.expectEqual(Pocket.describe(player), "sign=3,stencil=1,mustache=1")
			local counts, total = Data.read(Pocket.describe(player))
			T.expect(counts.sign == 3 and total == 5)
			ok, reason = Clips.request(sim, 1, "buy", "stencil")
			T.expect(not ok and reason == "clips")
		end)

		T.it("rien dans la poche, objet inconnu : refusé, et rien ne change", function()
			local sim, player = setup()
			player.pocket.items.sign = 0
			local ok, reason = Pocket.request(sim, 1, "sign")
			T.expect(not ok and reason == "empty")
			for _, odd in { "sheet", "", 3, {} } do
				T.expect(not Pocket.request(sim, 1, odd))
			end
			T.expectEqual(player.pocket.items.sign, 0)
		end)

		T.it("chaque objet a son image, un nom et une phrase courts", function()
			local ArtIds = loader:require("src/shared/ArtIds")
			for _, item in Data.LIST do
				T.expect(ArtIds[item.image] and ArtIds[item.image].id ~= "", item.image)
				T.expect(#item.name <= 18 and #item.words <= 56, item.words)
				-- Plus long, la fiche du manteau le coupait (vu dans Studio)
				T.expect(#item.short <= 30, item.short)
			end
		end)
	end)

	T.describe("Le panneau « peinture fraîche »", function()
		T.it("dans son cercle, ce qui payait double paie x4 ; le reste ne change pas", function()
			local sim, player, krok = setup()
			local event, worth = finish(sim, player, krok, pick(player), true)
			T.expectEqual(event.ink, worth * 2)
			T.expectEqual(event.times, nil)
			T.expect(Pocket.request(sim, 1, "sign"))
			local placed = told(sim, "pocket")[1]
			T.expect(placed.ok and placed.seconds == Data.sign.seconds and placed.x == player.x)
			event, worth = finish(sim, player, krok, pick(player), true)
			T.expectEqual(event.ink, worth * 4)
			T.expectEqual(event.times, 4)
			T.expect(event.double, "il compte toujours comme un x2 pour les quêtes")
			event, worth = finish(sim, player, krok, pick(player), false)
			T.expectEqual(event.ink, worth, "sans la main du joueur : rien de plus")
			T.expectEqual(event.times, nil)
			-- Il peignait, mais pas ce dessin, qu'un coup a mouillé : x2, pas x4
			local near = pick(player)
			local wet = player.page.items[near]
			wet.handAt, wet.freshUntil, player.lastPaintAt = sim.now, sim.now + 5, sim.now
			event, worth = finish(sim, player, krok, near, false)
			T.expect(event.double)
			T.expectEqual(event.ink, worth * 2)
			local far = pick(player, true)
			local item = player.page.items[far]
			T.expect((item.x - player.x) ^ 2 + (item.z - player.z) ^ 2 > Data.sign.radius ^ 2)
			event, worth = finish(sim, player, krok, far, true)
			T.expectEqual(event.ink, worth * 2, "hors du cercle")
			run(sim, Data.sign.seconds)
			event, worth = finish(sim, player, krok, pick(player), true)
			T.expectEqual(event.ink, worth * 2, "son temps est passé")
		end)

		T.it("toute l'encre passe par les pots : pleins, il ne donne rien", function()
			local sim, player, krok = setup()
			player.wallet.PotTier = 1
			player.wallet.Ink = Balance.pots[1].capacity - 5
			T.expect(Pocket.request(sim, 1, "sign"))
			local coins = player.wallet.Coins
			local event = finish(sim, player, krok, pick(player), true)
			T.expectEqual(event.ink, 5)
			T.expectEqual(player.wallet.Coins, coins)
		end)

		T.it("Radin ajoute sa part, il ne la multiplie pas", function()
			local sim, player = setup()
			local radin = Troop.new("radin", 1, 0, 0)
			T.expect(Pocket.request(sim, 1, "sign"))
			local event, worth = finish(sim, player, radin, pick(player), true)
			T.expectEqual(event.ink, worth * (4 + Balance.moves.radin.extra))
		end)

		T.it(
			"un à la fois, 3 min entre deux, sur une page seulement ; quitter le jeu n'efface pas l'attente",
			function()
				local sim, player = setup()
				player.x, player.z = 0, 90
				local ok, reason = Pocket.request(sim, 1, "sign")
				T.expect(not ok and reason == "page")
				player.x, player.z = 0, 0
				T.expect(Pocket.request(sim, 1, "sign"))
				T.expectEqual(player.pocket.items.sign, Data.most - 1)
				run(sim, Data.sign.wait - 5)
				ok, reason = Pocket.request(sim, 1, "sign")
				T.expect(not ok and reason == "wait")
				T.expectEqual(player.pocket.items.sign, Data.most - 1, "refusé : gardé")
				local _, data = SaveFormat.read({})
				local progress = SaveFormat.read(SaveFormat.write(data, player))
				local other = Sim.new(dice(2))
				local after = other:addPlayer(1)
				SaveFormat.restore(other, after, progress)
				T.expectEqual(Pocket.describe(after), "sign=2,stencil=3,mustache=3")
				T.expect(after.pocket.signWait > 3 and after.pocket.signWait <= 6, tostring(after.pocket.signWait))
				run(sim, 6)
				T.expect(Pocket.request(sim, 1, "sign"))
			end
		)

		T.it("le joueur qui s'arrête ne gagne plus rien par lui : sa peinture sèche comme d'habitude", function()
			local sim, player = setup()
			player.wallet.Slots = 4
			sim:syncTroop(player)
			T.expect(Pocket.request(sim, 1, "sign"))
			for _, near in player.page:near(0, 0, 25) do
				sim:paint(player, near.index, 1, "brush")
			end
			run(sim, Balance.page.freshSeconds + 0.1)
			sim:drainEvents()
			run(sim, 20)
			local doubles = 0
			for _, event in told(sim, "pop") do
				doubles += if event.double then 1 else 0
				T.expectEqual(event.times, nil)
			end
			T.expect(doubles > 0, "la troupe finit encore, payée x2, ce qu'elle tenait déjà")
		end)
	end)

	T.describe("Le pochoir", function()
		-- Cette méthode permet de faire retracer par le crayon les dessins finis, et de compter ceux du genre `kind` parmi `count` nouveaux de la taille `class`.
		local function redraw(sim, player, krok, class: string, count: number): { string }
			local kinds = {}
			for _ = 1, count do
				local chosen = nil
				for index, item in player.page.items do
					if item.state == "alive" and item.class == class and index <= player.page.slots then
						chosen = chosen or index
					end
				end
				finish(sim, player, krok, chosen :: any, false)
				for _ = 1, 240 do
					sim:step(STEP)
					if player.page.items[chosen :: any].state == "alive" then
						break
					end
				end
				table.insert(kinds, player.page.items[chosen :: any].kind)
			end
			return kinds
		end

		T.it(
			"les 8 suivants sans effet, de la même taille, sont celui qu'il vient de finir ; boombox et bombes reviennent comme avant",
			function()
				local sim, player, krok = setup()
				local index = pick(player)
				local kind = player.page.items[index].kind
				local class = Drawings.KINDS[kind].class
				finish(sim, player, krok, index, true)
				run(sim, 3)
				T.expect(Pocket.request(sim, 1, "stencil"))
				local left, shown = Pocket.stencilOf(player)
				T.expect(left == Data.stencil.count and shown == kind)
				local other = if class == "small" then "medium" else "small"
				redraw(sim, player, krok, other, 2)
				T.expectEqual((Pocket.stencilOf(player)), Data.stencil.count, "l'autre taille n'en use pas")
				local copies, effects = 0, 0
				for _ = 1, 40 do
					if Pocket.stencilOf(player) == 0 then
						break
					end
					local made = redraw(sim, player, krok, class, 1)[1]
					if Drawings.KINDS[made].effect then
						effects += 1
					else
						T.expectEqual(made, kind)
						copies += 1
					end
				end
				T.expectEqual(copies, Data.stencil.count, "ni plus, ni moins")
				T.expect(effects > 0, "il n'a pas mangé les dessins à effet")
				T.expectEqual((Pocket.stencilOf(player)), 0)
				T.expectEqual(player.page.stencil, nil)
			end
		)

		T.it("jamais une boombox ni une bombe ; il faut avoir fini un dessin ici, de sa main", function()
			local sim, player, krok = setup()
			local ok, reason = Pocket.request(sim, 1, "stencil")
			T.expect(not ok and reason == "last")
			finish(sim, player, krok, pick(player), false)
			T.expect(not Pocket.request(sim, 1, "stencil"), "fini sans lui")
			for index, item in player.page.items do
				if item.state == "alive" and not item.zone and Drawings.KINDS[item.kind].effect then
					sim:paint(player, index, 1e6, "brush")
				end
			end
			T.expect(not Pocket.request(sim, 1, "stencil"), "une bombe ne se copie pas")
			T.expectEqual(player.pocket.items.stencil, Data.most)
			finish(sim, player, krok, pick(player), true)
			T.expect(Pocket.request(sim, 1, "stencil"))
			ok, reason = Pocket.request(sim, 1, "stencil")
			T.expect(not ok and reason == "busy")
		end)

		T.it("page tournée ou quittée : il est perdu, et la nouvelle page est normale", function()
			local sim, player, krok = setup()
			player.zones = { downtown = true, docks = true, fair = true, hill = true }
			finish(sim, player, krok, pick(player), true)
			T.expect(Pocket.request(sim, 1, "stencil"))
			local first = player.page
			local park = Fields.find("skatepark")
			player.x, player.z = park.x, park.z
			run(sim, 0.2)
			T.expect(player.page ~= first)
			T.expectEqual(first.stencil, nil)
			T.expectEqual((Pocket.stencilOf(player)), 0)
			player.x, player.z = 0, 0
			run(sim, 0.2)
			finish(sim, player, krok, pick(player), true)
			T.expect(Pocket.request(sim, 1, "stencil"))
			for zone = 1, Drawings.BIG_ZONES do
				sim:paint(player, player.page.slots + zone, 1e6, "brush")
			end
			T.expectEqual(player.page.stencil, nil)
			run(sim, 6)
			T.expectEqual((Pocket.stencilOf(player)), 0)
		end)
	end)

	T.describe("La fausse moustache", function()
		T.it("le monstre a plus de vie et frappe plus fort ; une par monstre ; battu, le double de jetons", function()
			local sim, player = setup()
			local monster = meetMonster(sim, player)
			local species, most, level = monster.species, monster.most, monster.level
			T.expect(Pocket.request(sim, 1, "mustache"))
			local event = told(sim, "pocket")[1]
			T.expectEqual(event.monster, monster.id)
			T.expectEqual(event.level, level + 2)
			T.expectEqual(monster.most, most + math.round(species.health * 0.35 * 2))
			T.expectEqual(event.health, monster.health)
			T.expectEqual(monster.species.hit, math.round(species.hit * Data.mustache.hit))
			T.expectEqual(monster.species.id, species.id)
			local ok, reason = Pocket.request(sim, 1, "mustache")
			T.expect(not ok and reason == "monster", "il en a déjà une")
			T.expectEqual(player.pocket.items.mustache, Data.most - 1)
			player.quests.active.rockyMustache = { quest = Story.find("rockyMustache"), count = 0, isReady = false }
			player.x, player.z = player.x + 15, player.z
			Monsters.hurt(sim, player, monster, 1e6, "brush")
			local coins, ink, angry = 0, 0, nil
			for _, told in sim:drainEvents() do
				if told.type == "drop" then
					for _, drop in told.list do
						coins += if drop.kind == "coins" then drop.amount else 0
						ink += if drop.kind == "ink" then drop.amount else 0
					end
				elseif told.type == "pop" then
					angry = told.angry
				end
			end
			local baseCoins, baseInk = Species.loot(species, level)
			T.expectEqual(coins, baseCoins * 2)
			T.expectEqual(ink, baseInk * 2)
			T.expect(angry)
			T.expectEqual(player.quests.active.rockyMustache.count, 1)
			-- Il reviendra comme avant
			T.expect(monster.species == species and monster.most == most and monster.angry == nil)
		end)

		T.it("un monstre ordinaire ne compte pas pour Rocky", function()
			local sim, player = setup()
			local monster = meetMonster(sim, player)
			player.quests.active.rockyMustache = { quest = Story.find("rockyMustache"), count = 0, isReady = false }
			Monsters.hurt(sim, player, monster, 1e6, "brush")
			T.expectEqual(player.quests.active.rockyMustache.count, 0)
			T.expectEqual(#told(sim, "drop"), 1)
		end)

		T.it("s'il rentre chez lui, la moustache est rendue et il redevient lui-même", function()
			local sim, player = setup()
			local monster = meetMonster(sim, player)
			local species, most = monster.species, monster.most
			T.expect(Pocket.request(sim, 1, "mustache"))
			player.x, player.z = 0, 95
			run(sim, Balance.monsters.forget + 1)
			T.expectEqual(monster.state, "absent")
			T.expectEqual(player.pocket.items.mustache, Data.most)
			T.expect(monster.species == species and monster.most == most and monster.angry == nil)
		end)

		T.it("trop loin ou endormi : refusé", function()
			local sim, player = setup()
			local ok, reason = Pocket.request(sim, 1, "mustache")
			T.expect(not ok and reason == "monster")
			local monster = meetMonster(sim, player)
			player.x = monster.x + monster.radius + Data.mustache.reach + 1
			player.z = monster.z
			T.expect(not Pocket.request(sim, 1, "mustache"))
			T.expectEqual(player.pocket.items.mustache, Data.most)
		end)

		T.it("la boulette tombe dans 15 % des cas, pour toutes les espèces", function()
			for _, species in Species.LIST do
				local second = (Data.mustache.boulette - species.boulette) / (1 - species.boulette)
				local either = 1 - (1 - species.boulette) * (1 - second)
				T.expectNear(either, 0.15, 1e-9, species.id)
			end
		end)
	end)

	T.describe("Après un KO", function()
		T.it("à terre puis troupe endormie : ni objet, ni trombone ; ensuite tout reprend", function()
			local sim, player = setup()
			local bus = Places.BY_ID.busStop
			Health.knockOut(sim, player)
			local ok, reason = Pocket.request(sim, 1, "sign")
			T.expect(not ok and reason == "rest")
			run(sim, Balance.health.fall + 0.2)
			T.expect(not Health.isDown(player) and not Health.isCrewUp(player, sim.now), "debout, sa troupe dort")
			ok, reason = Pocket.request(sim, 1, "stencil")
			T.expect(not ok and reason == "rest")
			player.x, player.z = bus.x, bus.z
			sim:step(STEP)
			T.expectEqual(player.clips.count, 0, "pas pendant que sa troupe dort")
			run(sim, Balance.health.rest)
			T.expectEqual(player.clips.count, 1)
			T.expectEqual(Pocket.describe(player), "sign=3,stencil=3,mustache=3", "rien n'a été dépensé")
			player.x, player.z = 0, 0
			sim:step(STEP)
			T.expect(Pocket.request(sim, 1, "sign"))
		end)

		T.it("un panneau déjà posé continue de compter son temps, et le pochoir reste sur la page", function()
			local sim, player, krok = setup()
			finish(sim, player, krok, pick(player), true)
			T.expect(Pocket.request(sim, 1, "sign") and Pocket.request(sim, 1, "stencil"))
			local before = Pocket.signTimes(player, sim.now)
			Health.knockOut(sim, player)
			run(sim, 5)
			local after = Pocket.signTimes(player, sim.now)
			T.expect(before - after >= 4 and before - after <= 6, `{before} puis {after}`)
			T.expect(Pocket.stencilOf(player) > 0)
		end)

		T.it("le monstre à moustache qui met KO rentre chez lui et la rend", function()
			local sim, player = setup()
			local monster = meetMonster(sim, player)
			local species = monster.species
			T.expect(Pocket.request(sim, 1, "mustache"))
			-- Il frappe pour de vrai, plus fort que son espèce
			local full = player.health
			player.x, player.z = monster.x + 1, monster.z
			run(sim, species.windup + Balance.monsters.grace + 1)
			T.expectEqual(full - player.health, math.round(species.hit * Data.mustache.hit))
			Health.hurt(sim, player, 1000)
			run(sim, Balance.health.fall + Balance.monsters.forget + 1)
			T.expectEqual(monster.state, "absent")
			T.expect(monster.species == species and monster.angry == nil)
			T.expectEqual(player.pocket.items.mustache, Data.most)
		end)
	end)

	T.describe("Ce que l'écran sait", function()
		T.it("panneau et pochoir ont leur carré d'effet, avec leur temps et leur compte", function()
			local sim, player, krok = setup()
			local index = pick(player)
			local kind = player.page.items[index].kind
			finish(sim, player, krok, index, true)
			T.expect(Pocket.request(sim, 1, "sign"))
			T.expect(Pocket.request(sim, 1, "stencil"))
			run(sim, 4)
			local signLeft, signWait = Pocket.signTimes(player, sim.now)
			local stencilLeft, stencilKind = Pocket.stencilOf(player)
			T.expect(signLeft >= 25 and signLeft <= 27 and signWait >= 175 and signWait <= 177)
			local values = { SignLeft = signLeft, StencilLeft = stencilLeft, StencilKind = stencilKind }
			local list = Buffs.read(function(name)
				return (values :: any)[name]
			end)
			T.expectEqual(#list, 2)
			T.expectEqual(list[1].id, "sign")
			T.expectEqual(list[1].lasts, Data.sign.seconds)
			T.expectEqual(list[2].icon, Drawings.KINDS[kind].fill, "le dessin que le crayon refait")
			T.expectEqual(list[2].stacks, stencilLeft)
		end)
	end)
end
