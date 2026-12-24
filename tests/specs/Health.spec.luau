-- La vie du joueur, le KO et le réveil (#103, docs/design/monstres.md) : une règle, un test. La scène à l'écran est jouée dans un monde simulé.
return function(T, Loader)
	local roblox = require("@lune/roblox")
	local Client = require("../lib/Client")
	local loader = Loader.new()
	local Balance = loader:require("src/shared/Balance")
	local Fields = loader:require("src/shared/Fields")
	local Layout = loader:require("src/shared/Layout")
	local Monsters = loader:require("src/server/Monsters")
	local Sim = loader:require("src/server/Sim")
	local V = roblox.Vector3.new

	local settings = Balance.health
	local STEP = 1 / 30

	-- Cette méthode permet de préparer un joueur au milieu d'une page, toutes portes ouvertes, avec une troupe et de l'encre.
	local function setup(field: string?)
		local seed = 11
		local sim = Sim.new(function(): number
			seed = (seed * 1103515245 + 12345) % 2147483648
			return seed / 2147483648
		end)
		local player = sim:addPlayer(1)
		player.welcome, player.wallet.PotTier, player.wallet.Ink = nil, #Balance.pots, 1001
		player.zones.docks, player.zones.fair, player.zones.hill = true, true, true
		player.wallet.Slots, player.collection.team = 3, { "blot", "zippy", "grumpf" }
		for _, id in player.collection.team do
			player.collection.copies[id] = 1
		end
		sim:syncTroop(player)
		local spot = Fields.find(field or "first")
		player.x, player.z = spot.x, spot.z
		return sim, player
	end

	-- Cette méthode permet de faire avancer la partie ; renvoie ses événements du type voulu, dans l'ordre.
	local function run(sim, seconds: number, wanted: string?)
		local list = {}
		for _ = 1, math.max(math.round(seconds / STEP), 1) do
			sim:step(STEP)
			for _, event in sim:drainEvents() do
				if event.type == wanted then
					table.insert(list, event)
				end
			end
		end
		return list
	end

	-- Cette méthode permet de faire arriver le client chez lui après un réveil : le serveur l'y voit assez longtemps pour le croire.
	local function arrive(sim, player)
		local shop = Layout.workshop(player.workshop)
		for _ = 1, 2.2 / STEP do
			sim:locate(player, shop.x, 0.1, shop.spawn)
			player.y = nil
			run(sim, STEP)
		end
	end

	-- Cette méthode permet de faire tomber puis réapparaître un joueur là où il est, puis de laisser son client en retard de `late` secondes : le serveur
	-- ne voit que l'ancienne place. Renvoie combien de fois il a fallu le reposer chez lui.
	local function lag(sim, player, late: number, isDead: boolean?): number
		local fellX, fellZ = player.x, player.z
		if isDead then
			sim:die(1)
			sim:respawn(1)
		else
			loader:require("src/server/Health").knockOut(sim, player)
			run(sim, settings.fall + 0.05)
		end
		local calls = 0
		for _ = 1, math.round(late / STEP) do
			sim:locate(player, fellX, 0.1, fellZ)
			player.y = nil
			calls += #run(sim, STEP, "home")
		end
		return calls
	end

	-- Cette méthode permet de laisser le premier monstre de la page mettre KO un joueur qui ne bouge plus.
	local function fallTo(sim, player)
		local monster = Monsters.of(player.page)[1]
		player.x, player.z = monster.homeX - 20, monster.homeZ
		local ko
		for _ = 1, 60 / STEP do
			-- Sa troupe le battrait avant
			player.lastPaintAt, monster.health = sim.now, 1e6
			ko = run(sim, STEP, "ko")[1]
			if ko then
				return ko, monster
			end
		end
		error("jamais KO")
	end

	T.describe("Vie : elle baisse et remonte", function()
		T.it("un coup en enlève ; elle attend 5 s de calme, puis remonte jusqu'au plein, pas plus", function()
			local sim, player = setup()
			run(sim, 0.1)
			local Health = loader:require("src/server/Health")
			Health.hurt(sim, player, 40)
			T.expectEqual(player.health, settings.most - 40)
			run(sim, settings.calm - 0.1)
			T.expectEqual(player.health, settings.most - 40)
			run(sim, 1.1)
			T.expectNear(player.health, settings.most - 40 + settings.perSecond, 2.5)
			-- Un autre coup remet l'attente à zéro
			Health.hurt(sim, player, 10)
			local left = player.health
			run(sim, settings.calm - 0.1)
			T.expectEqual(player.health, left)
			run(sim, 6)
			T.expectEqual(player.health, settings.most)
		end)
	end)

	T.describe("KO", function()
		T.it(
			"sur chaque page à monstre : flaque sur place, réveil chez soi, monstre rentré, page gardée",
			function()
				for _, id in { "first", "skatepark", "quay", "deck", "bigtop", "ghosts", "nest", "hill" } do
					local sim, player = setup(id)
					run(sim, 0.1)
					T.expectEqual(player.page.field.id, id)
					player.beatStacks, player.beatUntil = 2, math.huge
					local ko, monster = fallTo(sim, player)
					local fellX, fellZ, kept = player.x, player.z, player.wallet.Ink
					local turned, coins = player.pagesTurned, player.wallet.Coins
					T.expect(ko.ink > 0 and math.abs(ko.ink - kept) <= 1, `{id} : {ko.ink} au sol, {kept} gardée`)
					local puddle = player.drops[#player.drops]
					T.expectEqual(puddle.kind, "spill")
					T.expect(math.abs(puddle.x - fellX) < 0.01 and math.abs(puddle.z - fellZ) < 0.01, id)
					-- À terre : il ne reprend pas sa flaque, ne peint pas
					local during = run(sim, settings.fall - 0.1, "take")
					T.expectEqual(#during, 0, id)
					T.expect(not sim:stroke(1, player.x, player.z, 0, -1))
					local wake = run(sim, 0.2, "wake")[1]
					local shop = Layout.workshop(player.workshop)
					T.expect(wake and player.x == shop.x and player.z == shop.spawn, id)
					T.expectEqual(player.health, settings.most)
					T.expect(not Monsters.isAwake(monster), `{id} : le monstre le cherche encore`)
					run(sim, Balance.monsters.forget)
					T.expectEqual(monster.state, "absent", id)
					-- Ce qu'il avait en cours est là
					T.expectEqual(player.page.field.id, id)
					T.expect(
						player.pagesTurned == turned and player.wallet.Coins == coins and player.beatStacks >= 2,
						id
					)
					-- Il retourne chercher sa flaque
					arrive(sim, player)
					player.x, player.z = fellX, fellZ
					local taken = run(sim, STEP, "take")[1]
					T.expect(taken and taken.kind == "spill" and taken.amount == ko.ink, id)
				end
			end
		)

		T.it("la flaque attend 60 s, pas plus ; pots vides, aucune", function()
			local sim, player = setup()
			run(sim, 0.1)
			sim:die(1)
			sim:respawn(1)
			run(sim, settings.spillSeconds - 0.3)
			T.expectEqual(#player.drops, 1)
			run(sim, 0.4)
			T.expectEqual(#player.drops, 0)
			player.wallet.Ink = 0
			sim:die(1)
			T.expectEqual(#player.drops, 0)
		end)

		T.it("la troupe dort 8 s près de lui, sans peindre ni se battre, puis repart", function()
			local sim, player = setup()
			run(sim, 1)
			fallTo(sim, player)
			for _, scribble in player.scribbles do
				T.expect(scribble.target == nil, `{scribble.id} tient encore quelque chose`)
			end
			run(sim, settings.fall + 0.1)
			-- Revenu sur sa page tout de suite, avec de la peinture fraîche : rien n'y fait
			player.x, player.z = 0, 20
			local painted = player.stats.ink.scribble
			for _, item in player.page.items do
				item.freshUntil = sim.now + 20
			end
			local shop = Layout.workshop(player.workshop)
			run(sim, settings.rest - 0.4)
			T.expectEqual(player.stats.ink.scribble, painted)
			for _, scribble in player.scribbles do
				T.expectEqual(scribble.mode, "rest")
				local gap = math.sqrt((scribble.x - shop.x) ^ 2 + (scribble.z - shop.spawn) ^ 2)
				T.expect(gap < 12, `{scribble.id} dort à {gap} studs`)
			end
			run(sim, 1)
			for _, scribble in player.scribbles do
				T.expect(scribble.mode ~= "rest", scribble.id)
			end
			run(sim, 12)
			T.expect(player.stats.ink.scribble > painted, "elle ne peint plus jamais")
		end)

		T.it("en plein vol, ou hors du monde : l'encre tombe au dernier endroit où il avait pied", function()
			local sim, player = setup()
			player.x, player.z = 8, -80
			run(sim, 0.1)
			player.x, player.y, player.z = 60, 30, -96
			player.boostUntil, player.flyingUntil = sim.now + 5, sim.now + 5
			run(sim, 0.1)
			player.y = -300
			run(sim, 0.1)
			sim:die(1)
			local puddle = player.drops[1]
			T.expect(puddle.x == 8 and puddle.z == -80, `{puddle.x}, {puddle.z}`)
			T.expect(player.boostUntil == 0 and player.flyingUntil == 0, "son vol continue")
			-- Au-dessus de sa page, sans l'avoir encore touchée : juste sous lui
			local other, flyer = setup()
			flyer.x, flyer.y, flyer.z = 30, 12, 10
			run(other, 0.1)
			other:die(1)
			T.expect(flyer.drops[1].x == 30 and flyer.drops[1].z == 10, `{flyer.drops[1].x}, {flyer.drops[1].z}`)
			-- Mort pour de bon : seule sa réapparition le relève
			run(sim, 10)
			T.expect(player.downUntil ~= nil)
			sim:respawn(1)
			T.expect(player.downUntil == nil)
			T.expectEqual(player.stats.monsters.kos, 1)
		end)

		T.it(
			"mort pendant qu'il est à terre, ou mort jamais annoncée : une seule moitié perdue à chaque fois",
			function()
				local sim, player = setup()
				run(sim, 0.1)
				fallTo(sim, player)
				local kept = player.wallet.Ink
				sim:die(1)
				run(sim, settings.fall + 1)
				T.expect(player.downUntil ~= nil, "relevé alors que son personnage est mort")
				sim:respawn(1)
				T.expectEqual(player.wallet.Ink, kept)
				-- Tombé dans le vide sans que Roblox ne le dise : la réapparition suffit
				sim:respawn(1)
				T.expectEqual(player.wallet.Ink, math.ceil(kept / 2))
				T.expect(player.downUntil == nil)
				-- Un joueur inconnu ne casse rien
				sim:die(99)
				sim:respawn(99)
			end
		)

		T.it("deux KO de suite, et pendant une page qui tourne : tout repart", function()
			local sim, player = setup()
			run(sim, 0.5)
			sim:turnPage(player)
			fallTo(sim, player)
			run(sim, settings.fall + 0.1)
			player.x, player.z = 0, 0
			run(sim, 2)
			fallTo(sim, player)
			T.expectEqual(player.stats.monsters.kos, 2)
			run(sim, settings.fall + settings.rest + 5)
			T.expect(player.page.turnAt == nil and player.health == settings.most)
			player.page:describeAll()
		end)

		T.it("réveillé, son ancienne place encore en route ne le renvoie pas là-bas", function()
			local sim, player = setup()
			run(sim, 0.1)
			local ko = fallTo(sim, player)
			run(sim, settings.fall + 0.1)
			sim:locate(player, ko.x, 0.5, ko.z)
			T.expect(player.x ~= ko.x, "il reprendrait sa flaque sans y retourner")
			local shop = Layout.workshop(player.workshop)
			sim:locate(player, shop.x + 1, 0.2, shop.spawn)
			T.expectEqual(player.x, shop.x + 1)
			-- Arrivé : il va où il veut
			arrive(sim, player)
			sim:locate(player, 0, 0.5, 20)
			T.expectEqual(player.z, 20)
		end)

		T.it(
			"client en retard : la flaque l'attend, il est reposé chez lui, puis la reprend en y retournant",
			function()
				for _, isDead in { false, true } do
					for late, wanted in { [0.5] = 0, [2] = 1, [5] = 3 } do
						local label = `{late} s de retard, mort : {isDead}`
						local sim, player = setup("ghosts")
						run(sim, 0.1)
						local fellX, fellZ = player.x, player.z
						local calls = lag(sim, player, late, isDead)
						local kept, shop = player.wallet.Ink, Layout.workshop(player.workshop)
						T.expect(kept == 500 or kept == 501, `{label} : {kept} d'encre`)
						T.expect(player.x == shop.x and player.z == shop.spawn, `{label} : son ancienne place est crue`)
						T.expectEqual(calls, wanted, label)
						arrive(sim, player)
						T.expectEqual(#run(sim, 3, "home"), 0, `{label} : arrivé, on ne le déplace plus`)
						player.x, player.z = fellX, fellZ
						T.expectEqual(#run(sim, STEP, "take"), 1, label)
					end
				end
			end
		)

		T.it(
			"vu chez lui par le seul fait du serveur, puis ancienne place, puis arrivé : la flaque ne revient pas",
			function()
				for _, stale in { 0.1, 0.5, 1 } do
					for _, seen in { STEP, 0.55, 1.5 } do
						local label = `vu {seen} s, puis périmé {stale} s`
						local sim, player = setup("ghosts")
						run(sim, 0.1)
						local fellX, fellZ = player.x, player.z
						sim:die(1)
						sim:respawn(1)
						local kept, shop = player.wallet.Ink, Layout.workshop(player.workshop)
						-- Cette méthode permet de laisser le serveur voir le joueur au même endroit pendant un moment.
						local function see(x: number, z: number, seconds: number)
							for _ = 1, math.max(math.round(seconds / STEP), 1) do
								sim:locate(player, x, Layout.groundAt(x, z), z)
								run(sim, STEP)
							end
						end
						see(shop.x, shop.spawn, seen)
						see(fellX, fellZ, stale)
						T.expectEqual(player.wallet.Ink, kept, `{label} : reprise à distance`)
						T.expect(player.x == shop.x and player.z == shop.spawn, `{label} : son ancienne place est crue`)
						see(shop.x, shop.spawn, 2.2)
						T.expectEqual(player.wallet.Ink, kept, label)
						T.expectEqual(player.arriving, nil, `{label} : arrivée jamais confirmée`)
						see(fellX, fellZ, STEP)
						T.expect(player.wallet.Ink > kept, `{label} : un vrai retour doit la rendre`)
					end
				end
			end
		)

		T.it("parti aussitôt à pied, chaque pas est cru, même si une ancienne place passe au milieu", function()
			-- [studs par seconde] : pieds nus, bottes-fusées ; `every` : images entre deux places reçues (300 ms de réseau haché)
			for _, speed in { 20, 28 } do
				for _, every in { 1, 9 } do
					local label = `{speed} studs/s, une place toutes les {every} images`
					local sim, player = setup("ghosts")
					run(sim, 0.1)
					local fellX, fellZ = player.x, player.z
					sim:die(1)
					sim:respawn(1)
					local kept, shop = player.wallet.Ink, Layout.workshop(player.workshop)
					local calls = 0
					-- Comme mesuré : l'ancienne place, puis des places entre les deux
					local past = { [24] = 0, [25] = 0.1, [26] = 0.6 }
					for frame = 0, 90 do
						local z = shop.spawn - speed * STEP * (frame - frame % every)
						local back = past[frame]
						local isStale = back ~= nil
						local seenX = if back then fellX + (shop.x - fellX) * back else shop.x
						sim:locate(player, seenX, 0.1, if back then fellZ + (z - fellZ) * back else z)
						player.y = nil
						if not isStale then
							T.expect(
								math.abs(player.z - z) < 1e-6,
								`{label}, image {frame} : {player.z} au lieu de {z}`
							)
						end
						T.expectEqual(player.x, shop.x, label)
						calls += #run(sim, STEP, "home")
					end
					T.expectEqual(calls, 0, `{label} : reposé chez lui en pleine marche`)
					T.expectEqual(player.arriving, nil, label)
					T.expectEqual(player.wallet.Ink, kept, label)
				end
			end
		end)

		T.it("client qui n'arrive jamais : cru de nouveau après 10 s, jamais bloqué, mais sans sa flaque", function()
			local sim, player = setup("ghosts")
			run(sim, 0.1)
			local fellX, fellZ = player.x, player.z
			local calls = lag(sim, player, 9.8)
			T.expectEqual(calls, 6)
			local kept = player.wallet.Ink
			sim:locate(player, fellX, 16.4, fellZ)
			T.expect(player.x ~= fellX, "cru trop tôt")
			run(sim, 0.5)
			sim:locate(player, fellX, 16.4, fellZ)
			T.expect(player.x == fellX and player.z == fellZ, "bloqué chez lui")
			T.expectEqual(#run(sim, 2, "home"), 0, "on ne le déplace plus")
			-- S'éloigner et revenir ne suffit pas : il n'est toujours pas passé chez lui
			sim:locate(player, fellX + 20, 16.4, fellZ)
			run(sim, 0.2)
			sim:locate(player, fellX, 16.4, fellZ)
			run(sim, 0.2)
			T.expectEqual(player.wallet.Ink, kept)
			-- Rentré pour de bon, il peut aller la chercher
			arrive(sim, player)
			sim:locate(player, fellX, 16.4, fellZ)
			T.expectEqual(#run(sim, STEP, "take"), 1)
		end)

		T.it("tombé tout près de l'atelier, ou devant : la flaque ne revient qu'après un vrai retour", function()
			for _, gap in { 28, 18, 9, 3, 0 } do
				for _, late in { 0.2, 2 } do
					local label = `tombé à {gap} studs, {late} s de retard`
					local sim, player = setup()
					local shop = Layout.workshop(player.workshop)
					player.x, player.z = shop.x, shop.spawn - gap
					run(sim, 0.1)
					lag(sim, player, late)
					arrive(sim, player)
					run(sim, 1)
					T.expect(player.wallet.Ink <= 501, `{label} : reprise sans bouger`)
					T.expectEqual(player.arriving, nil, label)
					-- Il s'en va, puis revient
					sim:locate(player, shop.x + 15, 0.1, shop.spawn - gap)
					run(sim, 0.1)
					sim:locate(player, shop.x, 0.1, shop.spawn - gap)
					T.expectEqual(#run(sim, STEP, "take"), 1, label)
				end
			end
		end)

		T.it("deux KO de suite, client en retard : chaque flaque attend son retour", function()
			local sim, player = setup("ghosts")
			run(sim, 0.1)
			local fellX, fellZ = player.x, player.z
			lag(sim, player, 2)
			arrive(sim, player)
			player.x, player.z = fellX + 10, fellZ
			run(sim, 0.1)
			lag(sim, player, 5)
			local kept = player.wallet.Ink
			T.expect(kept == 250 or kept == 251, `{kept}`)
			T.expectEqual(#player.drops, 2)
			arrive(sim, player)
			for step = 0, 1 do
				player.x, player.z = fellX + 10 * step, fellZ
				run(sim, STEP)
			end
			T.expectEqual(#player.drops, 0)
			T.expectEqual(player.wallet.Ink, 1001)
		end)

		T.it(
			"un nouveau joueur qui se réinitialise garde sa troupe éveillée : elle lui montre le premier dessin",
			function()
				local sim = Sim.new(function()
					return 0.5
				end)
				local player = sim:addPlayer(1)
				sim:arrive(1)
				run(sim, 0.1)
				sim:die(1)
				sim:respawn(1)
				T.expectEqual(player.restUntil, 0)
				run(sim, 12)
				T.expectEqual(player.scribbles[1].mode, "point")
			end
		)
	end)

	T.describe("KO à l'écran", function()
		-- Cette méthode permet de préparer notre joueur dans le monde simulé, à (0 ; 20) ; `step` avance la physique puis l'affichage.
		local function stage()
			local me = Client.newPlayer(1, "Lina", { Workshop = 2 })
			local own, world, _, calls, before = Client.world({ me })
			own.cache["src/client/GearView.luau"].spin = function() end
			me.CharacterRemoving = { Connect = function() end }
			me.root.Position, me.root.CFrame = V(0, 3.4, 20), roblox.CFrame.new(0, 3.4, 20)
			me.root.Size, me.humanoid.MoveDirection = V(2, 2, 1), V(0, 0, 0)
			local KoView = own:require("src/client/KoView")
			return KoView,
				me,
				function(seconds: number)
					for _ = 1, math.ceil(seconds * 60) do
						before.fire(1 / 60)
						KoView.step(1 / 60)
					end
				end,
				calls,
				world
		end

		T.it("il s'étale en moins de deux secondes sur place, puis se relève devant chez lui, libre", function()
			T.expect(settings.fall < 2)
			local KoView, me, step, _, world = stage()
			local humanoid = me.humanoid
			KoView.onKo({ seconds = settings.fall }, me.root)
			T.expect(KoView.isDown() and humanoid.PlatformStand)
			step(settings.fall)
			local lying = me.root.CFrame
			T.expect(math.abs(lying.X) < 0.01 and math.abs(lying.Z - 20) < 0.01, "il a glissé")
			T.expect(lying.LookVector.Y < -0.99, `à plat ventre : {lying.LookVector.Y}`)
			KoView.onWake({ x = -15, y = 0.1, z = 92 }, me.root)
			T.expect(not KoView.isDown() and not humanoid.PlatformStand)
			T.expect(math.abs(me.root.CFrame.X + 15) < 0.01 and me.root.CFrame.LookVector.Z < -0.99, "face au parc")
			-- Même si son corps paraît encore couché, la caméra regarde le parc
			me.root.CFrame = lying
			step(0.1)
			-- `CFrame.lookAt` de Lune regarde à l'envers de celui de Roblox : on compare à ce qu'il donne pour le nord (vérifié dans Studio)
			local north = roblox.CFrame.lookAt(V(0, 0, 0), V(0, -0.35, -1)).LookVector
			T.expect((world.CurrentCamera.CFrame.LookVector - north).Magnitude < 1e-3)
			step(1)
		end)

		T.it("sans nouvelles du serveur, ou s'il meurt vraiment, il n'est jamais bloqué", function()
			local KoView, me, step = stage()
			local humanoid = me.humanoid
			KoView.onKo({ seconds = settings.fall }, me.root)
			step(settings.fall + 2.2)
			T.expect(not KoView.isDown() and not humanoid.PlatformStand)
			KoView.onKo({ seconds = settings.fall, isDead = true }, me.root)
			T.expect(not KoView.isDown(), "Roblox s'en charge")
			KoView.onKo({ seconds = settings.fall }, nil)
			KoView.onWake({ x = 0, y = 0, z = 0 }, nil)
			step(0.5)
		end)
	end)
end
