local Bot = require("../lib/Bot")
local Talk = require("../lib/Talk")

return function(T, Loader)
	local loader = Loader.new()
	local Art = loader:require("src/shared/Art")
	local ArtIds = loader:require("src/shared/ArtIds")
	local Balance = loader:require("src/shared/Balance")
	local Drawings = loader:require("src/shared/Drawings")
	local Fields = loader:require("src/shared/Fields")
	local Layout = loader:require("src/shared/Layout")
	local Rarity = loader:require("src/shared/Rarity")
	local QuestList = loader:require("src/shared/QuestList")
	local QuestLog = loader:require("src/shared/QuestLog")
	local Story = loader:require("src/shared/Story")
	local Page = loader:require("src/server/Page")
	local QuestBook = loader:require("src/shared/QuestBook")
	local Dialogue = loader:require("src/shared/Dialogue")
	local Species = loader:require("src/shared/Species")
	local Zones = loader:require("src/shared/Zones")
	local Quests = loader:require("src/server/Quests")
	local Sim = loader:require("src/server/Sim")

	local SKET = Layout.CHARACTERS.sket

	-- Cette méthode permet d'obtenir un hasard reproductible.
	local function dice(seed: number)
		return function(): number
			seed = (seed * 1103515245 + 12345) % 2147483648
			return seed / 2147483648
		end
	end

	-- Cette méthode permet de lire où en est la quête du personnage que visite le test (Sket au départ).
	local function of(player)
		return Talk.of(player)
	end

	-- La même chose, toujours à jour, pour un test qui la relit après chaque geste.
	local function live(player): any
		return setmetatable({}, {
			__index = function(_, name)
				return Talk.of(player)[name]
			end,
		})
	end

	-- Cette méthode permet de faire avancer la partie par petits pas.
	local function run(sim, seconds: number)
		for _ = 1, math.round(seconds * 30) do
			sim:step(1 / 30)
		end
	end

	-- Cette méthode permet de préparer un joueur sans troupe, page dessinée, première quête acceptée ; `list` remplace les quêtes du jeu.
	local function setup(seed: number?, list)
		local sim = Sim.new(dice(seed or 7))
		local player = sim:addPlayer(1)
		player.welcome, player.scribbles, player.asker = nil, {}, "sket"
		if list then
			player.quests = Quests.new(list)
		end
		run(sim, 3)
		T.expect(Talk.say(sim, player, Story, "accept"))
		sim:drainEvents()
		return sim, player
	end

	-- Cette méthode permet de colorier d'un coup un élément du décor.
	local function color(player, id: string)
		for _, item in player.scenery do
			if item.id == id then
				item.fill = 1
			end
		end
	end

	-- Cette méthode permet d'aller parler à celui qui demande : lui rendre sa quête, et accepter la suivante.
	local function visit(sim, player)
		run(sim, 0.1)
		Talk.visit(sim, player, Story)
		run(sim, 0.1)
	end

	-- Cette méthode permet de finir un dessin d'un genre donné.
	local function pop(sim, player, kind: string, source: string?)
		for index = 1, Page.SLOTS do
			local item = player.page.items[index]
			if item.kind == kind and item.state == "alive" then
				sim:paint(player, index, 1e6, source or "brush")
				return
			end
		end
		error("absent de la page : " .. kind)
	end

	-- Cette méthode permet de finir le grand dessin et d'attendre la page suivante.
	local function turnPage(sim, player)
		for index = Page.SLOTS + 1, Page.SLOTS + Drawings.BIG_ZONES do
			sim:paint(player, index, 1e6, "brush")
		end
		run(sim, 5)
	end

	-- Cette méthode permet de compter les dessins d'un genre que l'on peut peindre ou qui se tracent.
	local function present(player, kind: string): number
		return player.page:countKinds()[kind] or 0
	end

	T.describe("Quêtes de Sket, puis de Pigeon", function()
		T.it(
			"chaque entrée est complète : id unique, personnage placé, récompense, image, dessins qui existent",
			function()
				local seen = {}
				for _, quest in QuestList do
					T.expect(not seen[quest.id], `{quest.id} en double`)
					seen[quest.id] = true
					T.expect(Layout.CHARACTERS[quest.npc] ~= nil, `{quest.id} : personnage sans place`)
					local gift = Balance.quests.boulettes[quest.id]
					local hasReward = Balance.quests.coins[quest.id] or gift or quest.clips or quest.sheets
					T.expect(hasReward, `{quest.id} : sans récompense`)
					T.expect(not gift or gift == "any" or Rarity.BY_ID[gift], `{quest.id} : rareté inconnue`)
					-- Une image à montrer dans l'onglet, à faire comme faite
					local icons = { QuestLog.icon(quest, false), QuestLog.icon(quest, true) }
					for _, name in icons do
						T.expect(ArtIds[name] ~= nil and Art.id(name) ~= "", `{quest.id} : image {name}`)
					end
					local goal, forms = quest.goal, 0
					for _, form in { "scenery", "stat", "on" } do
						forms += if goal[form] then 1 else 0
					end
					T.expectEqual(forms, 1, `{quest.id} : un seul but`)
					T.expect(not goal.scenery or Balance.scenery[goal.scenery] ~= nil, `{quest.id} : décor inconnu`)
					for _, kind in quest.needs or {} do
						T.expect(Drawings.KINDS[kind] ~= nil, `{quest.id} : dessin inconnu`)
					end
					-- Une page au moins, dans la zone de celui qui demande, a de quoi la remplir
					local home = Layout.CHARACTERS[quest.npc]
					local zone = Layout.zoneAt(home.x, home.z)
					local isDoable = quest.needs == nil
					for _, field in Fields.LIST do
						for _, kind in if field.zone == zone then quest.needs or {} else {} do
							isDoable = isDoable or table.find(field.kinds, kind) ~= nil
						end
					end
					T.expect(isDoable, `{quest.id} : aucun dessin demandé dans {zone}`)
				end
			end
		)

		T.it(
			"elles se suivent, une à la fois, et donnent 100 pièces, 250 pièces, une boulette, puis 500 et 600 pièces",
			function()
				local sim, player = setup()
				local quests = live(player)
				local function earned(): number
					local coins = player.wallet.Coins / Balance.testCoinMultiplier
					player.wallet.Coins = 0
					return coins
				end
				T.expectEqual(quests.quest.id, "sketRamp")
				visit(sim, player)
				T.expectEqual(quests.quest.id, "sketRamp", "rien à rendre : lui parler ne fait rien")
				color(player, "ramp1")
				run(sim, 0.1)
				T.expect(quests.isReady)
				player.x, player.z = SKET.x, SKET.z
				run(sim, 3)
				T.expectEqual(earned(), 0, "passer à côté ne suffit plus : il faut lui parler")
				player.x, player.z = 0, 46
				T.expect(not sim:talk(1, "finish", "sketRamp"), "ni de loin")
				T.expectEqual(earned(), 0)
				visit(sim, player)
				T.expectEqual(earned(), 100)

				T.expectEqual(quests.quest.id, "sketSkates")
				for count = 1, 3 do
					T.expect(not quests.isReady)
					pop(sim, player, "skate", if count == 2 then "scribble" else "brush")
					T.expectEqual(quests.count, count, "le joueur ou sa troupe, peu importe")
				end
				visit(sim, player)
				T.expectEqual(earned(), 250)

				T.expectEqual(quests.quest.id, "sketPages")
				turnPage(sim, player)
				run(sim, 0.1)
				T.expectEqual(quests.count, 1)
				T.expect(not quests.isReady)
				turnPage(sim, player)
				earned()
				sim:drainEvents()
				visit(sim, player)
				T.expectEqual(earned(), 0, "une boulette à la place des pièces")
				T.expectEqual(table.concat(player.collection.gifts, ","), "feutre")
				local told = nil
				for _, event in sim:drainEvents() do
					told = if event.type == "quest" then event else told
				end
				T.expect(told and told.isGift, "le client sait qu'il a reçu une boulette")
				-- Loin de l'atelier : elle s'ouvre quand même, et donne un feutre qu'il n'avait pas
				T.expect(sim:request(1, "gift"))
				for _, event in sim:drainEvents() do
					if event.type == "boulette" then
						T.expect(event.ok and event.isGift and event.isNew)
						T.expectEqual(event.rarity, "feutre")
					end
				end
				T.expectEqual(#player.collection.gifts, 0)
				-- Pigeon, lui, attendait depuis le début
				player.asker = "pigeon"
				T.expectEqual(quests.quest.id, "pigeonThree")
				T.expect(Talk.say(sim, player, Story, "accept"))
				for _, id in { "zippy", "grumpf", "plume" } do
					player.collection.copies[id] = 1
				end
				earned()
				visit(sim, player)
				T.expectEqual(earned(), 500)
				T.expectEqual(quests.quest.id, "pigeonGum")
				turnPage(sim, player)
				earned()
				visit(sim, player)
				T.expectEqual(earned(), 0, "il lui faut sa tête")
				sim:emit({ type = "pop", playerId = 1, monster = "crab" })
				T.expect(not quests.isReady, "une gomme, pas un crabe")
				sim:emit({ type = "pop", playerId = 1, monster = "eraser" })
				T.expect(quests.isReady)
				visit(sim, player)
				T.expectEqual(earned(), 600)
				T.expect(player.quests.done.pigeonGum)
				T.expectEqual(#player.stats.quests, 5)
				turnPage(sim, player)
				visit(sim, player)
				T.expectEqual(#player.stats.quests, 5, "rien de plus à rendre")
				T.expectEqual(quests.id, "pigeonCrabs", "Pigeon l'envoie sur les quais (ExploreQuests)")
			end
		)

		T.it("les skates d'avant la demande ne comptent pas, les autres dessins non plus", function()
			local sim, player = setup()
			pop(sim, player, "skate")
			color(player, "ramp1")
			visit(sim, player)
			T.expectEqual(of(player).count, 0)
			pop(sim, player, "skull")
			pop(sim, player, "rat")
			T.expectEqual(of(player).count, 0)
		end)

		T.it("rien ne se compte avant l'accord : ni dessin, ni page garantie, ni récompense", function()
			local sim, player = setup()
			color(player, "ramp1")
			run(sim, 0.1)
			T.expect(Talk.say(sim, player, Story, "finish"))
			T.expectEqual(of(player).id, "sketSkates")
			T.expect(not of(player).isAccepted)
			T.expectEqual(#Quests.wanted(player.quests), 0)
			pop(sim, player, "skate")
			T.expectEqual(of(player).count, 0)
			T.expect(not Talk.say(sim, player, Story, "finish"), "rien à rendre")
			T.expect(Talk.say(sim, player, Story, "accept"))
			T.expectEqual(of(player).count, 0, "ceux d'avant ne comptent pas")
			T.expectEqual(Quests.wanted(player.quests)[1].count, 3)
			T.expect(not Talk.say(sim, player, Story, "accept"), "une seule fois")
			pop(sim, player, "skate")
			T.expectEqual(of(player).count, 1)
		end)

		T.it("une demande déjà remplie est prête dès l'accord", function()
			local sim, player = setup()
			player.pagesTurned = 6
			color(player, "ramp1")
			player.quests.done.sketSkates = true
			run(sim, 0.1)
			T.expect(Talk.say(sim, player, Story, "finish"))
			T.expectEqual(of(player).id, "sketPages")
			run(sim, 1)
			T.expect(not of(player).isReady, "pas avant d'avoir dit oui")
			T.expect(Talk.say(sim, player, Story, "accept"))
			T.expect(of(player).isReady, "déjà deux pages : validée sans rien refaire, sans attendre un pas")
			T.expect(Talk.say(sim, player, Story, "finish"))
			T.expectEqual(#player.stats.quests, 2)
		end)

		T.it(
			"une quête dont le but est ailleurs attend que sa zone s'ouvre ; en attendant, une phrase, sans signe",
			function()
				local rank = {}
				for index, zone in Zones.LIST do
					rank[zone.id] = index
				end
				-- Cette méthode permet de trouver la première zone où l'on peut remplir un but ; nil : partout.
				local function placeOf(goal): string?
					local where = goal.where or {}
					local best = nil
					if goal.on == "sneeze" then
						-- La baleine, et elle seule
						return Fields.find(Balance.sneeze.field).zone
					end
					local function add(zone: string)
						best = if best == nil or rank[zone] < rank[best] then zone else best
					end
					local index = if goal.scenery then Layout.SCENERY_INDEX[goal.scenery] else where.index
					if index then
						add(Layout.zoneAt(Layout.SCENERY[index].x, Layout.SCENERY[index].z) :: string)
					elseif where.field then
						add(Fields.find(where.field).zone)
					end
					for _, field in Fields.LIST do
						local has = where.kind and table.find(field.kinds, where.kind) ~= nil
						for _, lair in if where.monster then Species.PAGES[field.id] or {} else {} do
							has = has or lair.species == where.monster
						end
						if has then
							add(field.zone)
						end
					end
					return best
				end
				local waiting = 0
				for _, quest in QuestList do
					local zone = placeOf(quest.goal)
					T.expectEqual(quest.zone, if zone == "downtown" then nil else zone, `{quest.id} : zone`)
					local home = Layout.CHARACTERS[quest.npc]
					local own = Layout.zoneAt(home.x, home.z) :: string
					if quest.zone and rank[quest.zone] > rank[own] then
						waiting += 1
						local words = quest.wait
						T.expect(
							words and #words <= 112 and not string.find(words, "[{}]"),
							`{quest.id} : que dit-il ?`
						)
						local sim, player = setup()
						for _, other in QuestList do
							if other == quest then
								break
							end
							player.quests.done[other.id] = true
						end
						sim:step(0.1)
						player.x, player.z =
							Story.place(quest.npc, Quests.book(player.quests)).x,
							Story.place(quest.npc, Quests.book(player.quests)).z
						-- Sa zone à lui est ouverte, pas celle de la quête
						player.zones = { downtown = true, [own] = true }
						sim:step(0.01)
						local book = QuestBook.read(Quests.describe(player.quests))
						T.expectEqual(book[quest.id].state, "wait", quest.id)
						T.expectEqual(Dialogue.sign(quest.npc, book), nil, `{quest.id} : pas de signe`)
						T.expectEqual(Dialogue.open(quest.npc, book, 1).lines[1], words)
						player.nextTalkAt = 0
						T.expect(not sim:talk(1, "accept", quest.id), `{quest.id} : acceptée trop tôt`)
						player.zones[quest.zone] = true
						sim:emit({ type = "zone", playerId = 1, id = quest.zone, need = 0 })
						book = QuestBook.read(Quests.describe(player.quests))
						T.expectEqual(book[quest.id].state, "offer", quest.id)
						T.expectEqual(Dialogue.sign(quest.npc, book), "offer")
					end
				end
				T.expect(waiting >= 5, `{waiting} quêtes qui attendent`)
			end
		)

		T.it("le serveur ne croit pas le client : trop loin, autre quête, ordre inconnu, double envoi", function()
			local sim, player = setup()
			color(player, "ramp1")
			run(sim, 0.1)
			player.x, player.z = SKET.x, SKET.z
			for _, order in { { "finish", "sketPages" }, { "finish", nil }, { "win", "sketRamp" }, { {}, "sketRamp" } } do
				T.expect(not sim:talk(1, order[1], order[2]))
				run(sim, 0.2)
			end
			T.expect(not sim:talk(2, "finish", "sketRamp"), "joueur absent")
			T.expect(sim:talk(1, "finish", "sketRamp"))
			run(sim, 0.2)
			T.expect(not sim:talk(1, "finish", "sketRamp"))
			T.expectEqual(#player.stats.quests, 1)
		end)

		T.it("une fois sur son skate, on lui parle sur sa rampe, plus à son ancienne place", function()
			local DONE = { state = "done", count = 0 }
			local riding = { sketRamp = DONE, sketSkates = DONE }
			T.expectEqual(Story.place("sket", {}), SKET)
			T.expectEqual(Story.place("sket", { sketRamp = DONE }), SKET)
			local ramp = Story.place("sket", riding)
			T.expect(ramp ~= SKET)
			T.expectEqual(
				Story.place("sket", { sketRamp = DONE, sketSkates = DONE, sketPages = DONE, sketBoombox = DONE }),
				ramp,
				"pour toujours"
			)
			local done, pose = Story.progress("sket", riding)
			T.expectEqual(done, 2)
			T.expectEqual(pose, "skating")
			-- Aucune des deux places ne se touche depuis la page : l'invite n'y gêne pas qui peint
			for _, spot in { SKET, ramp } do
				for _, field in Fields.LIST do
					T.expect(Fields.distance(field, spot.x, spot.z) > spot.radius, `depuis {field.id}`)
				end
			end
			T.expect(not Story.canTalk("sket", riding, SKET.x - 5, SKET.z))
			T.expect(Story.canTalk("sket", riding, ramp.x, ramp.z))
			T.expect(Story.canTalk("pigeon", {}, Layout.CHARACTERS.pigeon.desk.x, -90), "du bout du pont")
		end)

		T.it("chaque joueur a les siennes", function()
			local sim, player = setup()
			local friend = sim:addPlayer(2)
			friend.asker = "sket"
			color(player, "ramp1")
			visit(sim, player)
			T.expectEqual(of(player).id, "sketSkates")
			T.expectEqual(of(friend).id, "sketRamp")
			pop(sim, player, "skate")
			T.expectEqual(of(friend).count, 0)
		end)
	end)

	T.describe("Page garantie", function()
		T.it("tant que la quête en demande, la page contient assez de skates, quelle que soit la graine", function()
			for seed = 1, 30 do
				local sim, player = setup(seed)
				player.wallet.PotTier = #Balance.pots
				local rng = dice(seed + 100)
				-- Au pire moment : la page n'en a plus un seul
				for index = 1, Page.SLOTS do
					local item = player.page.items[index]
					if item.kind == "skate" then
						item.kind = "eye"
					end
				end
				color(player, "ramp1")
				run(sim, 0.1)
				visit(sim, player)
				T.expectEqual(of(player).id, "sketSkates")
				player.x, player.z = 0, 20
				local turned = false
				for _ = 1, 700 do
					sim:step(1 / 30)
					local quests = of(player)
					if quests.isReady then
						break
					end
					local left = 3 - quests.count
					if not player.page.turnAt then
						T.expect(
							present(player, "skate") >= left,
							`graine {seed} : {present(player, "skate")} pour {left}`
						)
					end
					-- Il finit n'importe quoi sauf des skates, puis tourne la page, puis s'y met
					local index = math.floor(rng() * Page.SLOTS) + 1
					if player.page.items[index].kind ~= "skate" or turned then
						sim:paint(player, index, 1e6, "brush")
					elseif not turned and sim.now > 9 then
						turned = true
						for zone = Page.SLOTS + 1, Page.SLOTS + Drawings.BIG_ZONES do
							sim:paint(player, zone, 1e6, "brush")
						end
					end
				end
				T.expect(of(player).isReady, `graine {seed} : quête finie, {of(player).count} sur 3`)
			end
		end)

		T.it(
			"ne remplace ni un dessin commencé, ni un dessin à effet, ni ce que le joueur a sous les pieds",
			function()
				local changed = 0
				for seed = 1, 30 do
					local sim, player = setup(seed)
					player.x, player.z = 0, 20
					local before = {}
					for index = 1, Page.SLOTS do
						local item = player.page.items[index]
						if item.kind == "skate" then
							item.kind = "eye"
						end
						if index % 2 == 0 then
							sim:paint(player, index, 1, "brush")
						end
						before[index] = { kind = item.kind, painted = item.painted }
					end
					player.page:want({ { kinds = { "skate" }, count = 3 } }, sim.now, player.x, player.z)
					for index = 1, Page.SLOTS do
						local item, old = player.page.items[index], before[index]
						if item.kind ~= old.kind then
							changed += 1
							local gap = math.sqrt((item.x - player.x) ^ 2 + (item.z - player.z) ^ 2) - item.radius
							T.expectEqual(old.painted, 0, `graine {seed}`)
							T.expect(not Drawings.KINDS[old.kind].effect, `graine {seed} : {old.kind} remplacé`)
							T.expect(gap > Balance.page.handyDistance, `graine {seed} : à {gap} studs`)
						end
					end
				end
				T.expect(changed > 60, `{changed} remplacements seulement`)
			end
		)

		T.it("vingt huîtres demandées : quatre entourées à la fois, pas toute la page", function()
			for seed = 1, 5 do
				local goal = { on = "pop", where = { kind = "skate" }, count = 20 }
				local sim, player = setup(seed, { { id = "test", npc = "sket", goal = goal, needs = { "skate" } } })
				T.expectEqual(Quests.wanted(player.quests)[1].count, 4)
				run(sim, 10)
				local count = present(player, "skate")
				T.expect(count >= 4 and count <= 8, `graine {seed} : {count}`)
				player.quests.active.test.count = 18
				T.expectEqual(Quests.wanted(player.quests)[1].count, 2, "les deux dernières")
			end
		end)

		T.it("sans quête qui demande un dessin, la page ne change rien d'elle-même", function()
			local sim, player = setup()
			player.page:drainChanges()
			run(sim, 5)
			T.expectEqual(#player.page:drainChanges(), 0)
		end)
	end)

	T.describe("Moteur : une quête n'est que des données", function()
		-- Cette méthode permet de jouer une seule quête, celle dont on donne le but.
		local function play(goal, needs)
			local sim, player = setup(7, { { id = "test", npc = "sket", goal = goal, needs = needs } })
			return sim, player, live(player)
		end

		T.it("4, 6 et 10 : le panier, le bus, douze pages", function()
			for _, id in { "hoop", "bus" } do
				local sim, player, quests = play({ scenery = id })
				run(sim, 0.1)
				T.expect(not quests.isReady, id)
				color(player, id)
				run(sim, 0.1)
				T.expect(quests.isReady, id)
			end
			local sim, player, quests = play({ stat = "pagesTurned", count = 12 })
			player.pagesTurned = 11
			run(sim, 0.1)
			T.expectEqual(quests.count, 11)
			player.pagesTurned = 12
			run(sim, 0.1)
			T.expect(quests.isReady)
		end)

		T.it("5 et 7 : battre une gomme, trois rouges finis par des rouges", function()
			local sim, _, quests = play({ on = "eraser", where = { beaten = true } })
			sim:emit({ type = "eraser", playerId = 1, beaten = false })
			sim:emit({ type = "eraser", playerId = 2, beaten = true })
			T.expect(not quests.isReady, "manquée, ou battue par un autre")
			sim:emit({ type = "eraser", playerId = 1, beaten = true })
			T.expect(quests.isReady)
			sim, _, quests = play({ on = "pop", where = { color = "red", by = "red" }, count = 3 })
			for _, by in { "red", "blue", "red", "red" } do
				T.expect(not quests.isReady)
				sim:emit({ type = "pop", playerId = 1, color = "red", by = by })
			end
			T.expect(quests.isReady)
		end)

		T.it("8 : dix dessins payés double sur une même page, le compte repart à la page suivante", function()
			local sim, player, quests = play({ on = "pop", where = { double = true }, count = 10, samePage = true })
			for _ = 1, 9 do
				sim:emit({ type = "pop", playerId = 1, double = true })
			end
			turnPage(sim, player)
			T.expectEqual(quests.count, 0)
			for _ = 1, 10 do
				sim:emit({ type = "pop", playerId = 1, double = true })
			end
			turnPage(sim, player)
			T.expect(quests.isReady, "gagnée, elle le reste")
		end)

		T.it("9 : trois boombox en même temps, et la page en garde assez", function()
			local sim, player, quests = play({ stat = "beatStacks", count = 3 }, { "boombox" })
			run(sim, 2)
			T.expect(present(player, "boombox") >= 3)
			pop(sim, player, "boombox")
			run(sim, Balance.beat.seconds + 2)
			T.expectEqual(quests.count, 0, "l'effet est passé")
			T.expectEqual(present(player, "boombox"), 0, "parties avec la musique")
			run(sim, Balance.beat.rest[1])
			T.expect(present(player, "boombox") >= 3, "revenues après le calme")
			for _ = 1, 3 do
				pop(sim, player, "boombox")
			end
			run(sim, Balance.beat.seconds + 1)
			T.expect(quests.isReady, "les trois ont sonné ensemble : acquis")
		end)
	end)

	T.describe("Rythme des quêtes (robot, 4 s d'hésitation)", function()
		-- Le robot va voir qui il croise : l'ordre n'est fixe que pour un même personnage. Une heure de jeu en laisse toujours une au moins à faire
		T.itSplit(
			"celles d'un même personnage se suivent, et personne n'en reste sans : 9 au moins en 38 min, dont 2 en un quart d'heure",
			{ 1, 2, 3 },
			function(seed)
				return Bot.play(Loader.new(), 38, { seed = seed, hesitation = 4 }).stats.quests
			end,
			function(games)
				for seed, quests in games do
					local early, places = 0, {}
					for index, quest in quests do
						places[quest.id] = index
						early += if quest.at < 15 * 60 then 1 else 0
					end
					T.expect(#quests >= 9, `graine {seed} : {#quests} quêtes`)
					T.expect(early >= 2, `graine {seed} : {early} en un quart d'heure`)
					local last = {}
					for _, quest in QuestList do
						local place = places[quest.id] or math.huge
						T.expect(place >= (last[quest.npc] or 0), `graine {seed} : {quest.id} avant la précédente`)
						last[quest.npc] = place
					end
				end
			end
		)
	end)
end
