-- Ceux qui vivent dans la cité du ciel (docs/design/ciel.md, partie 6) : Kite Bully, Big Grumble et ses visites, Loopy, ses quêtes et son avion. Une règle, un
-- test.
local fs = require("@lune/fs")

local Brawl = require("../lib/Brawl")
local Deep = require("../lib/Deep")
local Talk = require("../lib/Talk")

return function(T, Loader)
	local STEP = 1 / 30

	-- Cette méthode permet de charger un jeu où la cité est là, avec un joueur sur l'île d'arrivée ; `castle` : étages déjà peints.
	local function setup(castle: number?)
		local loader = Deep.sky()
		local kit: any = { loader = loader }
		for name, path in
			{
				Art = "shared/Art",
				Balance = "shared/Balance",
				Chatter = "shared/Chatter",
				Data = "shared/City",
				Dialogue = "shared/Dialogue",
				Fields = "shared/Fields",
				Folk = "shared/SkyFolk",
				Layout = "shared/Layout",
				Lift = "shared/Lift",
				QuestBook = "shared/QuestBook",
				QuestList = "shared/QuestList",
				QuestLog = "shared/QuestLog",
				Sky = "shared/Sky",
				Species = "shared/Species",
				Story = "shared/Story",
				City = "server/City",
				Grumble = "server/Grumble",
				Health = "server/Health",
				Monsters = "server/Monsters",
				Page = "server/Page",
				Paving = "server/Paving",
				Pocket = "server/Pocket",
				Quests = "server/Quests",
				SaveFormat = "server/SaveFormat",
				Wallet = "server/Wallet",
			}
		do
			kit[name] = loader:require("src/" .. path)
		end
		kit.draw = 0.5
		local sim = loader:require("src/server/Sim").new(function()
			return kit.draw
		end)
		-- Les monstres ne laissent aucun trombone au hasard
		sim.luck = function()
			return 0.99
		end
		kit.sim = sim
		-- Cette méthode permet d'accueillir un joueur monté par le haricot, pots vides.
		function kit.join(id: number, floors: number?)
			local player = sim:addPlayer(id)
			player.welcome, player.zones.sky, player.scribbles = nil, true, {}
			player.wallet.PotTier = 7
			player.city.castle.floors = floors or 0
			kit.City.complete(player, "bean")
			player.x, player.z = kit.Sky.START.x, kit.Sky.START.z
			return player
		end
		kit.player = kit.join(1, castle)
		sim:step(STEP)
		sim:drainEvents()
		return kit
	end

	-- Cette méthode permet de faire avancer la partie ; `each` est appelée avant chaque pas. Renvoie les événements de type `kind`, ou d'acte `kind`.
	local function run(kit, seconds: number, kind: string?, each: (() -> ())?)
		local list = {}
		for _ = 1, math.round(seconds / STEP) do
			if each then
				each()
			end
			kit.sim:step(STEP)
			for _, event in kit.sim:drainEvents() do
				if kind == nil or event.type == kind or event.act == kind then
					table.insert(list, event)
				end
			end
		end
		return list
	end

	-- Cette méthode permet de poser un joueur au bord sud d'une page, et de l'y faire vivre : il piétine, sans peindre.
	local function stay(kit, player, page: string)
		local field = kit.Fields.find(page)
		return function()
			player.x = field.x + 3 * math.sin(kit.sim.now * 2)
			player.z = field.z + field.halfZ - 2
			player.health = 100
		end
	end

	-- Cette méthode permet de faire se poser Big Grumble tout de suite, son joueur au bord de la page ; renvoie le monstre, réveillé.
	local function land(kit, player, page: string?)
		local where = page or "court"
		player.grumble.wait = kit.Balance.grumble.warn
		run(kit, kit.Balance.grumble.warn + 2, nil, stay(kit, player, where))
		local boss = kit.Monsters.boss(player, where)
		T.expect(boss and kit.Monsters.isAwake(boss), "il devait être posé")
		return boss
	end

	T.describe("Kite Bully", function()
		T.it("sans la cité, ni lui, ni Big Grumble, ni Loopy n'existent", function()
			local loader = Loader.new()
			loader:require("src/shared/Sky")
			local Species, Layout = loader:require("src/shared/Species"), loader:require("src/shared/Layout")
			T.expectEqual(Species.BY_ID.kite, nil)
			T.expectEqual(#Species.LIST, 5)
			T.expectEqual(next(Species.GUESTS), nil)
			T.expectEqual(Layout.CHARACTERS.loopy, nil)
			for _, quest in loader:require("src/shared/QuestList") do
				T.expect(quest.npc ~= "loopy", quest.id)
			end
		end)

		T.it("sur les trois pages du ciel, plus fort que ceux de la mer, et jamais plus rapide qu'un joueur", function()
			local kit = setup()
			local kite, punch = kit.Species.BY_ID.kite, kit.Species.BY_ID.punch
			for _, field in kit.Sky.PAGES do
				local lairs = kit.Species.PAGES[field.id]
				T.expect(#lairs == 1 or #lairs == 2, field.id)
				for _, lair in lairs do
					T.expectEqual(lair.species, "kite")
				end
			end
			T.expect(kite.health > punch.health and kite.coins > punch.coins and kite.speed < 16)
			T.expect(math.ceil(kit.Balance.health.most / kite.hit) >= 4)
			T.expect(kite.windup >= 0.6)
		end)

		T.it("il fond sur qui approche, mais ne suit personne sur la route", function()
			local kit = setup()
			local player, sim = kit.player, kit.sim
			local field = kit.Fields.find("kites")
			local home = kit.Monsters.of(player.pages.kites or sim:newPage(player, field))[1]
			player.x, player.z = home.homeX - 18, home.homeZ
			T.expect(#run(kit, 1, "appear") >= 1)
			-- Au bord nord de l'île, là où l'on commence sa route, puis dessus
			player.x, player.z = 0, -622
			for _, event in
				run(kit, 6, "monster", function()
					player.x = 2 * math.sin(sim.now * 3)
				end)
			do
				T.expect(event.act ~= "windup" and event.act ~= "strike", event.act)
				T.expect(kit.Fields.covers(field, event.x, event.z), "il a quitté sa page")
			end
			for _, monster in kit.Monsters.of(player.page) do
				T.expectEqual(monster.state, "absent")
			end
		end)

		T.it("chaque monstre du ciel a son allure à l'écran, avec des images déjà envoyées", function()
			local kit = setup()
			local Styles = kit.loader:require("src/client/MonsterStyles")
			for _, species in kit.Folk.SPECIES do
				local style = Styles[species.id]
				T.expect(style, species.id)
				for _, look in { "repos", "attaque", "touche" } do
					T.expect(kit.Art.id(`{style.art}_{look}`) ~= "", `{species.id} : case vide`)
				end
			end
		end)
	end)

	T.describe("Big Grumble : ses visites", function()
		T.it("après douze minutes à jouer dans la cité, annoncé 20 s avant, sur la cour", function()
			local kit = setup()
			local player = kit.player
			local set = kit.Balance.grumble
			T.expectEqual(set.every, 720)
			local move = stay(kit, player, "kites")
			T.expectEqual(#run(kit, set.every - set.warn - 1, "grumble", move), 0)
			local start = kit.sim.now
			local events = run(kit, set.warn + 2, "grumble", move)
			T.expectEqual(#events, 2)
			T.expectEqual(events[1].act, "warn")
			T.expectEqual(events[1].seconds, 20)
			T.expectEqual(events[1].page, "court")
			T.expectEqual(events[2].act, "land")
			T.expectEqual(player.grumble.landed, "court")
			T.expect(kit.sim.now - start <= set.warn + 2.1)
		end)

		T.it("ni en ville, ni immobile, ni sans le haricot, le temps ne passe pas", function()
			local kit = setup()
			local player = kit.player
			local before = player.grumble.wait
			run(kit, 30, nil, function()
				player.x, player.z = 3 * math.sin(kit.sim.now), 40
			end)
			T.expectEqual(player.grumble.wait, before, "en ville")
			player.x, player.z = kit.Sky.START.x, kit.Sky.START.z
			run(kit, 100)
			T.expect(before - player.grumble.wait <= kit.Balance.monsters.idle + 1, "parti sans quitter le jeu")
			before = player.grumble.wait
			player.city.bean.floors = 2
			run(kit, 10, nil, stay(kit, player, "kites"))
			T.expectEqual(player.grumble.wait, before, "sans le haricot")
		end)

		T.it("la terrasse peinte, c'est là qu'il se pose", function()
			local kit = setup(6)
			land(kit, kit.player, "roof")
			T.expectEqual(kit.player.grumble.landed, "roof")
			T.expectEqual(kit.player.page.field.id, "roof")
		end)

		T.it("parti sans être battu, il n'enlève rien, et reviendra après douze autres minutes", function()
			local kit = setup()
			local player = kit.player
			player.wallet.Coins, player.wallet.Ink = 500, 700
			player.grumble.wait = kit.Balance.grumble.warn
			local events = run(
				kit,
				kit.Balance.grumble.warn + kit.Balance.grumble.stays + 1,
				"grumble",
				stay(kit, player, "kites")
			)
			T.expectEqual(events[#events].act, "gone")
			T.expectEqual(player.wallet.Coins, 500)
			T.expectEqual(player.wallet.Ink, 700)
			T.expectEqual(player.grumble.landed, nil)
			T.expect(player.grumble.wait > kit.Balance.grumble.every - 2)
		end)

		T.it("on se bat encore à l'heure de partir : il reste jusqu'au bout", function()
			local kit = setup()
			local player = kit.player
			local boss = land(kit, player)
			local move = stay(kit, player, "court")
			run(kit, kit.Balance.grumble.stays + 5, nil, function()
				move()
				kit.Monsters.hurt(kit.sim, player, boss, 0.01, "brush")
			end)
			T.expect(kit.Monsters.isAwake(boss), "il est parti en plein combat")
			T.expectEqual(run(kit, 11, "grumble", move)[1].act, "gone")
		end)

		T.it("les Kite Bullies lui laissent la page, et reviennent après lui", function()
			local kit = setup()
			local player = kit.player
			local boss = land(kit, player)
			for _, monster in kit.Monsters.of(player.page) do
				T.expect(monster == boss or monster.state == "absent", `le {monster.id}`)
			end
			kit.Monsters.sendAway(kit.sim, player, "court")
			player.grumble.landed = nil
			local lair = kit.Monsters.of(player.page)[1]
			player.x, player.z = lair.homeX - 18, lair.homeZ
			T.expect(#run(kit, 7, "appear") > 0)
			T.expectEqual(boss.state, "absent")
		end)

		T.it(
			"quitter la page puis revenir : il est toujours là, avec ses blessures ; à la visite suivante, guéri",
			function()
				local kit = setup()
				local player = kit.player
				local boss = land(kit, player)
				kit.Monsters.hurt(kit.sim, player, boss, 20, "brush")
				local left = boss.health
				T.expect(left < boss.most)
				run(kit, 8, nil, stay(kit, player, "kites"))
				T.expectEqual(boss.state, "absent")
				local back = run(kit, 7, "appear", stay(kit, player, "court"))[1]
				T.expectEqual(back.health, left)
				T.expectEqual(back.most, boss.most)
				kit.Monsters.sendAway(kit.sim, player, "court")
				player.grumble.landed = nil
				T.expectEqual(land(kit, player).health, boss.most)
			end
		)

		T.it("posé, il épargne la route de son joueur, pas celle d'un ami", function()
			local kit = setup()
			local player, sim = kit.player, kit.sim
			local friend = kit.join(2)
			land(kit, player)
			local x, z = kit.Sky.stormAt(sim.now)
			sim.road:add("1:1", x, z, sim.now)
			sim.road:add("2:1", x, z, sim.now)
			local mine, theirs = sim.road.blobs["1:1"].fallsAt, sim.road.blobs["2:1"].fallsAt
			kit.Paving.dry(sim, 0.5)
			T.expectEqual(sim.road.blobs["1:1"].fallsAt, mine)
			T.expect(sim.road.blobs["2:1"].fallsAt < theirs - 1)
			T.expectEqual(friend.grumble.landed, nil)
		end)
	end)

	T.describe("Big Grumble : le combat", function()
		T.it("chacun le sien : l'ami à côté ne le voit pas, ne gagne rien, et garde son attente", function()
			local kit = setup()
			local player = kit.player
			local friend = kit.join(2)
			local boss = land(kit, player)
			local wait = friend.grumble.wait
			friend.x, friend.z = player.x, player.z
			kit.sim:step(STEP)
			T.expect(kit.Monsters.boss(friend, "court") ~= boss)
			T.expectEqual(#kit.Monsters.awake(friend.page), 0)
			boss.wakeAt = -1000
			kit.sim:drainEvents()
			kit.Monsters.hurt(kit.sim, player, boss, 1e6, "brush")
			for _, event in kit.sim:drainEvents() do
				T.expectEqual(event.playerId, 1, event.type)
			end
			T.expectEqual(#friend.clips.loose, 0)
			T.expect(math.abs(friend.grumble.wait - wait) < 1)
		end)

		T.it("la troupe ne lui fait rien tant que son joueur ne peint pas", function()
			local kit = setup()
			local player, sim = kit.player, kit.sim
			local boss = land(kit, player)
			for _, source in { "scribble", "move" } do
				kit.Monsters.hurt(sim, player, boss, 5, source)
				T.expectEqual(boss.health, boss.most, source)
			end
			player.lastPaintAt = sim.now
			kit.Monsters.hurt(sim, player, boss, 5, "scribble")
			T.expectEqual(boss.health, boss.most - 5)
			-- Un monstre ordinaire, lui, se bat sans attendre
			kit.Monsters.sendAway(sim, player, "court")
			player.grumble.landed, player.lastPaintAt = nil, -math.huge
			local kite = kit.Monsters.of(player.page)[1]
			player.x, player.z = kite.homeX - 18, kite.homeZ
			run(kit, 7)
			T.expect(kit.Monsters.isAwake(kite))
			kit.Monsters.hurt(sim, player, kite, 5, "scribble")
			T.expectEqual(kite.health, kite.most - 5)
		end)

		T.it(
			"tant que son joueur ne peint pas, sa troupe le laisse ; dès qu'il s'arrête, ceux qui se battaient aussi",
			function()
				local kit = setup()
				local player, sim = kit.player, kit.sim
				local team = { "blot", "zippy", "grumpf", "plume" }
				player.wallet.Slots, player.collection.team = #team, table.clone(team)
				for _, id in team do
					player.collection.copies[id] = 1
				end
				sim:syncTroop(player)
				local boss = land(kit, player)
				-- Ceux qu'ils ont déjà portés aux Kite Bullies, avant lui
				local before = {}
				for index, scribble in player.scribbles do
					before[index] = scribble.blows
				end
				local move = stay(kit, player, "court")
				-- Cette méthode permet de compter ceux qui sont sur lui ; `seconds` : le plus grand nombre pendant ce temps.
				local function fighters(seconds: number): number
					local most = 0
					run(kit, seconds, nil, function()
						move()
						local count = 0
						for _, scribble in player.scribbles do
							count += if scribble.target == boss then 1 else 0
						end
						most = math.max(most, count)
					end)
					return most
				end
				T.expectEqual(fighters(5), 0, "il ne peint pas")
				for index, scribble in player.scribbles do
					T.expectEqual(scribble.blows, before[index], "un coup dépensé pour rien")
				end
				player.lastPaintAt = sim.now
				T.expect(fighters(3) >= 2, "il peint : elle y va")
				local hurt = boss.health
				T.expect(hurt < boss.most)
				fighters(kit.Balance.page.handSeconds)
				T.expectEqual(fighters(3), 0, "il s'est arrêté : elle le lâche")
				T.expectEqual(boss.claims, 0)
			end
		)

		T.it("aucun coup, si fort soit-il, ne l'abat en moins de 24 s", function()
			local kit = setup()
			local player, sim = kit.player, kit.sim
			local boss = land(kit, player)
			local from, move = boss.wakeAt, stay(kit, player, "court")
			while boss.state ~= "absent" and sim.now - from < 60 do
				run(kit, STEP, nil, function()
					move()
					kit.Monsters.hurt(sim, player, boss, 1e6, "brush")
				end)
			end
			local seconds = sim.now - from
			T.expect(seconds >= kit.Balance.grumble.least - 1.1 and seconds < 30, `{seconds} s`)
		end)

		T.it("battu : trois trombones à coup sûr, une boulette une fois sur quatre, ni pièces ni encre", function()
			for _, case in { { draw = 0.2, balls = 1 }, { draw = 0.3, balls = 0 } } do
				local kit = setup()
				local player, sim = kit.player, kit.sim
				local boss = land(kit, player)
				boss.wakeAt, kit.draw = -1000, case.draw
				local coins = player.wallet.Coins
				T.expect(kit.Monsters.hurt(sim, player, boss, 1e6, "brush"))
				local clips, acts, balls = 0, {}, 0
				for _, event in sim:drainEvents() do
					clips += if event.type == "clipDrop" then 1 else 0
					acts[event.act or event.type] = event
					for _, drop in if event.type == "drop" then event.list else {} do
						T.expectEqual(drop.kind, "boulette")
						balls += 1
					end
				end
				T.expectEqual(clips, 3)
				T.expectEqual(balls, case.balls)
				T.expect(acts.beaten and acts.dead)
				T.expectEqual(player.grumble.landed, nil)
				T.expectEqual(player.grumble.wait, kit.Balance.grumble.every)
				-- Ils attendent bien plus longtemps que ceux d'un monstre, et se ramassent en passant
				run(kit, 30)
				T.expectEqual(#player.clips.loose, 3)
				for _, drop in table.clone(player.clips.loose) do
					player.x, player.z = drop.x, drop.z
					run(kit, STEP)
				end
				T.expectEqual(player.clips.count, 3)
				T.expectEqual(player.wallet.Coins, coins)
			end
		end)

		T.it(
			"battu, dix secondes de paix sur sa page, puis les Kite Bullies reviennent ; un absent garde son attente",
			function()
				local kit = setup()
				local player, sim = kit.player, kit.sim
				local boss = land(kit, player)
				local kites = kit.Monsters.of(player.page)
				-- Celui-ci vient d'être battu : il lui reste bien plus à attendre
				kites[2].readyAt = sim.now + 200
				local late = kites[2].readyAt
				boss.wakeAt = -1000
				T.expect(kit.Monsters.hurt(sim, player, boss, 1e6, "brush"))
				sim:drainEvents()
				-- Il ramasse tout près du repaire
				local function gather()
					player.x, player.z = kites[1].homeX + 3 * math.sin(sim.now), kites[1].homeZ + 18
					player.health = 100
				end
				T.expectEqual(#run(kit, kit.Balance.grumble.calm - 0.5, "appear", gather), 0)
				T.expectEqual(#run(kit, 2, "appear", gather), 1)
				T.expectEqual(kites[2].readyAt, late)
			end
		)

		T.it("aucune moustache ne lui va : l'objet reste dans la poche", function()
			local kit = setup()
			local player = kit.player
			local boss = land(kit, player)
			player.pocket.items.mustache = 1
			player.x, player.z = boss.x + boss.radius + 1, boss.z
			local ok, reason = kit.Pocket.request(kit.sim, 1, "mustache")
			T.expect(not ok and reason == "monster")
			T.expectEqual(player.pocket.items.mustache, 1)
		end)

		local cases = {}
		for seed = 1, 3 do
			table.insert(cases, { profile = "bon", size = 10, seed = seed, low = 30, high = 52 })
			table.insert(cases, { profile = "moyen", size = 4, seed = seed, low = 30, high = 100 })
			table.insert(cases, { profile = "bon", size = 14, seed = seed, isStrong = true, low = 20, high = 35 })
			table.insert(cases, { profile = "bon", size = 10, seed = seed, passive = true })
		end
		T.itSplit(
			"40 s environ pour un bon joueur, jamais moins de 20, et rien pour qui ne peint pas",
			cases,
			function(case)
				local row = Brawl.play(case)
				return { seconds = row.seconds or 0, clips = row.clips }
			end,
			function(rows)
				for index, row in rows do
					local case = cases[index]
					local name = `{case.profile}, {case.size} gribouillis, graine {case.seed} : {row.seconds} s`
					if case.passive then
						T.expect(row.seconds == 0 and row.clips == 0, name)
					else
						T.expect(row.seconds >= case.low and row.seconds <= case.high and row.clips == 3, name)
					end
				end
			end
		)
	end)

	T.describe("Loopy", function()
		T.it("ses cinq quêtes : complètes, courtes, avec une récompense et une image déjà envoyée", function()
			local kit = setup()
			local ids = {}
			for _, quest in kit.QuestList do
				if quest.npc == "loopy" then
					table.insert(ids, quest.id)
					T.expectEqual(quest.zone, "sky")
					T.expect(#quest.offer >= 2 and #quest.offer <= 4 and #quest.thanks <= 2 and #quest.deal <= 16)
					local lines = table.clone(quest.offer)
					table.move(quest.thanks, 1, #quest.thanks, #lines + 1, lines)
					table.insert(lines, quest.remind)
					for _, line in lines do
						local text = kit.Dialogue.fill(quest, line)
						T.expect(#text <= 112, `{quest.id} : {#text} lettres, « {text} »`)
						T.expect(not string.find(text, "[{}]") and not string.find(text, "nil"), text)
					end
					T.expect(#kit.Dialogue.fill(quest, quest.task) <= 40, quest.task)
					T.expect(kit.QuestLog.reward(quest) ~= "")
					for _, isReady in { false, true } do
						T.expect(kit.Art.id(kit.QuestLog.icon(quest, isReady)) ~= "", `{quest.id} : case vide`)
					end
				end
			end
			T.expectEqual(table.concat(ids, ","), "loopyMill,loopyCourt,loopyJars,loopyKites,loopyGrumble")
			T.expect(#kit.Chatter.loopy.start >= 2)
			T.expect(string.find(kit.Dialogue.fill(kit.Story.find("loopyMill"), "{ink}"), "30,000", 1, true))
		end)

		T.it("à l'arrivée d'abord ; dans son hangar une fois l'étage 1 peint", function()
			local kit = setup()
			local player, sim = kit.player, kit.sim
			local home = kit.Layout.CHARACTERS.loopy
			local up = home.upstairs
			T.expectEqual(kit.Story.place("loopy", { city = player.city }), home)
			T.expectEqual(kit.Sky.islandAt(home.x, home.z), "skyTown")
			T.expectEqual(kit.Sky.storeyAt(up.x, up.z), 1)
			for _, field in kit.Sky.PAGES do
				T.expect(not kit.Fields.covers(field, home.x, home.z, 3), `sur la page {field.id}`)
			end
			-- Là-haut, elle n'écoute pas d'en bas ; et l'inverse
			player.x, player.z = up.x, up.z
			T.expect(not sim:talk(1, "accept", "loopyMill"), "l'étage n'est pas à lui")
			player.city.castle.floors = 1
			T.expectEqual(kit.Story.place("loopy", { city = player.city }), up)
			player.x, player.z, player.nextTalkAt = home.x, home.z, 0
			T.expect(not sim:talk(1, "accept", "loopyMill"), "elle n'est plus en bas")
			player.x, player.z, player.nextTalkAt = up.x, up.z, 0
			T.expect(sim:talk(1, "accept", "loopyMill"))
		end)

		T.it("le carnet de l'écran la place au même endroit que le serveur, et suit chaque étage", function()
			for floors = 0, 2 do
				local kit = setup(floors)
				local player = kit.player
				kit.sim:step(STEP)
				-- Ce que publie le serveur, relu comme le fait init.client
				local book = kit.QuestBook.read(kit.Quests.describe(player.quests))
				kit.Data.join(kit.Data.describe(player.city), book)
				local shown = kit.Story.place("loopy", book)
				T.expectEqual(shown, kit.Story.place("loopy", { city = player.city }), `{floors} étages`)
				player.x, player.z, player.nextTalkAt = shown.x, shown.z, 0
				T.expect(
					kit.sim:talk(1, "accept", "loopyMill"),
					`{floors} étages : elle ne répond pas là où on la voit`
				)
			end
			-- Sauvegarde pas encore là : le carnet reste vide, comme Cast l'attend
			local empty = {}
			setup().Data.join(nil, empty)
			T.expectEqual(next(empty), nil)
			local source = fs.readFile("src/client/init.client.luau")
			T.expect(string.find(source, 'City.join(player:GetAttribute("City"), book)', 1, true), "le carnet")
			T.expect(string.find(source, 'GetAttributeChangedSignal("City")', 1, true), "un étage fini le rafraîchit")
		end)

		-- Cette méthode permet de lui faire proposer la quête `id`, celles d'avant déjà rendues, et de l'accepter à sa place du moment.
		local function ask(kit, id: string)
			local player = kit.player
			for _, quest in kit.Folk.QUESTS do
				if quest.id == id then
					break
				end
				player.quests.done[quest.id] = true
			end
			local x, z = player.x, player.z
			local spot = kit.Story.place("loopy", { city = player.city })
			player.x, player.z, player.nextTalkAt = spot.x, spot.z, 0
			T.expect(kit.sim:talk(1, "accept", id), id)
			player.x, player.z = x, z
			kit.sim:step(STEP)
			return player.quests.active[id]
		end

		T.it("le moulin et la cour : faits avant ou après l'accord, ils comptent", function()
			local kit = setup()
			local entry = ask(kit, "loopyMill")
			T.expect(not entry.isReady)
			kit.player.city.mill.floors = 1
			kit.sim:step(STEP)
			T.expect(entry.isReady)
			entry = ask(kit, "loopyCourt")
			T.expect(not entry.isReady)
			kit.player.x, kit.player.z = 0, -735
			kit.sim:step(STEP)
			T.expect(entry.isReady)
			-- L'avance que verse le panneau d'essai (TrialStart) n'est pas une visite : c'est cette quête qui apprend la route
			kit = setup()
			kit.player.city.castle.spent = 48000
			entry = ask(kit, "loopyCourt")
			T.expect(not entry.isReady, "réussie sans avoir bougé")
			-- Le bord de l'île du château suffit
			kit.player.x, kit.player.y, kit.player.z = 40, kit.Sky.Y, -718
			kit.sim:step(STEP)
			T.expect(entry.isReady)
			-- Son château a déjà un étage : il y est forcément allé
			kit = setup(1)
			T.expect(ask(kit, "loopyCourt").isReady)
		end)

		T.it("les pots pleins : du départ au château sans tomber, et rien d'autre ne compte", function()
			local kit = setup()
			local player, sim = kit.player, kit.sim
			local entry = ask(kit, "loopyJars")
			local full = kit.Wallet.capacity(player.wallet)
			-- Cette méthode permet d'aller du départ au château avec `ink` ; `onWay` : ce qui lui arrive en route.
			local function cross(ink: number, onWay: (() -> ())?)
				player.x, player.y, player.z, player.wallet.Ink = 0, kit.Sky.Y, -615, ink
				player.paving.rideUntil, player.flyingUntil = nil, 0
				sim:step(STEP)
				player.x, player.z = 0, -668
				if onWay then
					onWay()
				end
				sim:step(STEP)
				player.paving.rideUntil, player.paving.looseAt, player.flyingUntil = nil, nil, 0
				player.x, player.z = 0, -735
				sim:step(STEP)
				-- Rester là ne livre pas deux fois
				sim:step(STEP)
			end
			cross(full)
			T.expectEqual(entry.count, 1)
			cross(full * 0.6)
			T.expectEqual(entry.count, 1, "pots à moitié")
			cross(full, function()
				player.wallet.Ink = full * 0.3
			end)
			T.expectEqual(entry.count, 1, "vidés en route")
			cross(full, function()
				kit.Paving.catch(sim, player)
			end)
			T.expectEqual(entry.count, 1, "tombé")
			cross(full, function()
				player.flyingUntil = sim.now + 1
			end)
			T.expectEqual(entry.count, 1, "en vol")
			cross(full)
			cross(full)
			T.expect(entry.isReady)
		end)

		T.it("quatre Kite Bullies, puis Big Grumble ; à la fin, sa boulette et ses trombones", function()
			local kit = setup()
			local player, sim = kit.player, kit.sim
			local entry = ask(kit, "loopyKites")
			sim:emit({ type = "pop", playerId = 1, monster = "punch" })
			for _ = 1, 4 do
				T.expect(not entry.isReady)
				sim:emit({ type = "pop", playerId = 1, monster = "kite" })
			end
			T.expect(entry.isReady)
			entry = ask(kit, "loopyGrumble")
			local boss = land(kit, player)
			boss.wakeAt = -1000
			kit.Monsters.hurt(sim, player, boss, 1e6, "brush")
			T.expect(entry.isReady)
			local spot = kit.Story.place("loopy", { city = player.city })
			local clips = player.clips.count
			player.x, player.z, player.nextTalkAt = spot.x, spot.z, 0
			T.expect(sim:talk(1, "finish", "loopyGrumble"))
			T.expectEqual(player.collection.gifts[1], "aquarelle")
			T.expectEqual(player.clips.count, clips + 5)
		end)
	end)

	T.describe("L'avion de Loopy", function()
		-- Cette méthode permet de demander l'avion depuis son disque.
		local function board(kit)
			local player = kit.player
			player.x, player.y, player.z = kit.Sky.PLANE.x, nil, kit.Sky.PLANE.z
			kit.sim:step(1)
			kit.sim:drainEvents()
			local ok, reason = kit.sim:request(1, "lift", "plane")
			return ok, reason, kit.sim:drainEvents()
		end

		T.it("il emmène au plus haut étage peint, et l'on y est chez soi", function()
			for floors = 1, 6 do
				local kit = setup(floors)
				local ok, reason, events = board(kit)
				T.expect(ok, `{floors} : {reason}`)
				local go = events[#events]
				T.expectEqual(go.way, "plane")
				T.expectEqual(kit.Sky.storeyAt(go.toX, go.toZ), floors)
				T.expectNear(go.toY, kit.Layout.groundAt(go.toX, go.toZ), 1e-6)
				T.expect(kit.City.allows(kit.player, go.toX, go.toZ))
				-- Il passe au-dessus de la façade, jamais sous les îles
				local V = require("@lune/roblox").Vector3.new
				local from, to = V(go.x, go.y, go.z), V(go.toX, go.toY, go.toZ)
				local Castle = kit.loader:require("src/shared/Castle")
				for step = 0, 100 do
					local at = kit.Lift.at("plane", from, to, step / 100)
					T.expect(at.Y >= kit.Sky.Y - 1e-6, `à {at.Y}`)
					if at.Z < Castle.SOUTH + 2 and at.Z > Castle.SOUTH then
						T.expect(at.Y > kit.Sky.Y + Castle.LINTEL, `{floors} : dans la façade, à {at.Y}`)
					end
				end
				T.expectNear((kit.Lift.at("plane", from, to, 1) - to).Magnitude, 0, 1e-3)
				-- Porté au-dessus du vide, aucun nuage ne vient le chercher
				for step = 1, 95 do
					local at = kit.Lift.at("plane", from, to, step * STEP / go.seconds)
					kit.player.x, kit.player.y, kit.player.z = at.X, at.Y, at.Z
					kit.sim:step(STEP)
				end
				for _, event in kit.sim:drainEvents() do
					T.expect(event.type ~= "caught" and event.type ~= "cityBack", event.type)
				end
			end
		end)

		T.it("refusé sans étage peint, de loin, sans le haricot, ou les pots chargés", function()
			local kit = setup()
			T.expectEqual(select(2, board(kit)), "closed")
			kit = setup(2)
			local player = kit.player
			player.wallet.Ink = kit.Wallet.capacity(player.wallet) * 0.5
			local ok, reason, events = board(kit)
			T.expect(not ok and reason == "heavy")
			T.expect(events[#events].type == "lift" and events[#events].ok == false, "son écran sait pourquoi")
			player.wallet.Ink = 0
			player.city.bean.floors = 2
			T.expectEqual(select(2, board(kit)), "closed")
			player.city.bean.floors = 3
			player.x, player.z = 60, -540
			kit.sim:step(1)
			T.expectEqual(select(2, kit.sim:request(1, "lift", "plane")), "far")
		end)

		T.it("son disque est sur l'île, loin de la page, de la cuve et du toboggan", function()
			local Sky, Fields = setup().Sky, setup().Fields
			T.expectEqual(Sky.islandAt(Sky.PLANE.x, Sky.PLANE.z), "skyTown")
			T.expect(not Fields.covers(Fields.find("kites"), Sky.PLANE.x, Sky.PLANE.z, 10))
			for _, other in { Sky.VAT, Sky.SLIDE, Sky.START } do
				T.expect((other.x - Sky.PLANE.x) ^ 2 + (other.z - Sky.PLANE.z) ^ 2 > 20 ^ 2)
			end
		end)
	end)

	T.describe("Ce qui se garde", function()
		-- Cette méthode permet d'enregistrer un joueur, puis de le faire revenir dans une autre partie.
		local function rejoin(kit, raw)
			local progress, data, repairs = kit.SaveFormat.read(raw)
			T.expect(progress, tostring(data))
			local other = setup()
			local player = other.sim:addPlayer(2)
			other.SaveFormat.restore(other.sim, player, progress)
			return player, other, repairs, data
		end

		T.it("l'attente de Big Grumble et les quêtes de Loopy, commencées ou rendues", function()
			local kit = setup()
			local player = kit.player
			player.grumble.wait = 300.4
			player.quests.done.loopyMill = true
			player.quests.active.loopyCourt = nil
			player.quests.done.loopyCourt = true
			player.quests.active.loopyJars = { quest = kit.Story.find("loopyJars"), count = 2, isReady = false }
			local saved = kit.SaveFormat.write({}, player)
			local back, _, repairs = rejoin(kit, saved)
			T.expectEqual(#repairs, 0)
			T.expectEqual(back.grumble.wait, 301)
			T.expect(back.quests.done.loopyMill)
			T.expectEqual(back.quests.active.loopyJars.count, 2)
		end)

		T.it(
			"la cour déjà vue, même sans rien y avoir peint ; une ancienne sauvegarde ne l'a pas vue, sauf un étage peint",
			function()
				local kit = setup()
				kit.player.x, kit.player.y, kit.player.z = 0, kit.Sky.Y, -735
				kit.sim:step(STEP)
				local saved = kit.SaveFormat.write({}, kit.player)
				local back, _, repairs = rejoin(kit, saved)
				T.expectEqual(#repairs, 0)
				T.expectEqual(back.courtSeen, 1)
				T.expectEqual(rejoin(kit, { version = 4, welcomed = true }).courtSeen, 0)
				local old, other =
					rejoin(kit, { version = 4, welcomed = true, city = { castle = { floors = 1, spent = 0 } } })
				other.sim:step(STEP)
				T.expectEqual(old.courtSeen, 1)
				-- Jamais vue : rien à noter
				T.expectEqual(kit.SaveFormat.write({}, setup().player).courtSeen, nil)
			end
		)

		T.it("parti pendant sa visite : il se réannonce au retour, au lieu d'être perdu", function()
			local kit = setup()
			land(kit, kit.player)
			local back = rejoin(kit, kit.SaveFormat.write({}, kit.player))
			T.expectEqual(back.grumble.wait, 0)
			T.expectEqual(back.grumble.landed, nil)
		end)

		T.it(
			"une ancienne sauvegarde se charge : l'attente entière, aucune quête faite ; abîmée, elle se répare",
			function()
				local kit = setup()
				local back, _, repairs, data = rejoin(kit, { version = 4, coins = 50, welcomed = true })
				T.expectEqual(#repairs, 0)
				T.expectEqual(back.grumble.wait, kit.Balance.grumble.every)
				T.expectEqual(back.quests.done.loopyMill, nil)
				T.expectEqual(kit.SaveFormat.write(data, back).grumble, nil, "rien à noter")
				for wrong, expected in { [-5] = 0, [1e9] = kit.Balance.grumble.every } do
					local fixed, _, list = rejoin(kit, { version = 4, grumble = wrong })
					T.expectEqual(fixed.grumble.wait, expected)
					T.expectEqual(list[1], "grumble")
				end
			end
		)

		T.it("sur un serveur sans la cité, tout cela traverse la sauvegarde sans se perdre", function()
			local kit = setup()
			kit.player.grumble.wait = 300
			kit.player.quests.done.loopyMill = true
			local saved = kit.SaveFormat.write({}, kit.player)
			local loader = Loader.new()
			local Format = loader:require("src/server/SaveFormat")
			local progress, data = Format.read(saved)
			local sim = loader:require("src/server/Sim").new(function()
				return 0.5
			end)
			local player = sim:addPlayer(1)
			Format.restore(sim, player, progress)
			for _ = 1, 30 do
				sim:step(STEP)
			end
			local after = Format.write(data, player)
			T.expectEqual(after.grumble, 300)
			T.expect(after.quests.loopyMill.done)
		end)
	end)
end
