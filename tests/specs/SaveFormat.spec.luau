local Talk = require("../lib/Talk")

return function(T, Loader)
	local loader = Loader.new()
	local Balance = loader:require("src/shared/Balance")
	local QuestList = loader:require("src/shared/QuestList")
	local Zones = loader:require("src/shared/Zones")
	local Quests = loader:require("src/server/Quests")
	local Collection = loader:require("src/server/Collection")
	local SaveFormat = loader:require("src/server/SaveFormat")
	local Sim = loader:require("src/server/Sim")
	local Wallet = loader:require("src/server/Wallet")

	local START = {
		ink = 0,
		coins = 0,
		pagesTurned = 0,
		potTier = 1,
		brushTier = 1,
		brushNotch = 0,
		scribbles = 1,
		shoeTier = 0,
		gliderTier = 0,
		tailTier = 0,
	}

	-- Cette méthode permet d'accueillir un joueur neuf dans une partie à lui.
	local function newPlayer()
		local sim = Sim.new(function()
			return 0.5
		end)
		return sim, sim:addPlayer(1)
	end

	-- Cette méthode permet de compter les dessins que la page doit encore à une quête.
	local function owed(state): number
		local demand = state.page.demands[1]
		return if demand then demand.count else 0
	end

	-- Cette méthode permet de trouver un élément du décor par son nom, quel que soit son rang.
	local function find(state, id: string)
		for _, item in state.scenery do
			if item.id == id then
				return item
			end
		end
		error("décor absent : " .. id)
	end

	-- Cette méthode permet de comparer les champs simples d'une progression.
	local function expectFields(progress, expected)
		for name, value in expected do
			T.expectEqual(progress[name], value, name)
		end
	end

	T.describe("Flèche au sol : trois leçons dans la vie d'un joueur", function()
		local Guide = loader:require("src/server/Guide")

		-- Cette méthode permet de quitter le jeu et de revenir : la leçon qui reste à donner.
		local function comeBack(before): string
			local progress = SaveFormat.read(SaveFormat.write({ scenery = {} }, before))
			local sim, after = newPlayer()
			SaveFormat.restore(sim, after, progress)
			return Guide.lesson(after)
		end

		T.it("verser, puis acheter, puis plus rien ; chaque étape survit à une reconnexion", function()
			local _, state = newPlayer()
			T.expectEqual(Guide.lesson(state), "pour")
			T.expectEqual(comeBack(state), "pour")
			state.stats.firstReturnAt = 12
			T.expectEqual(Guide.lesson(state), "buy")
			T.expectEqual(comeBack(state), "buy")
			state.wallet.PotTier = 2
			T.expectEqual(Guide.lesson(state), "kiosk")
			T.expectEqual(comeBack(state), "kiosk")
			state.seenKiosk = true
			T.expectEqual(Guide.lesson(state), "")
			T.expectEqual(comeBack(state), "")
		end)

		T.it(
			"kiosque ouvert : absent d'une sauvegarde tant qu'il ne l'a pas vu ; la demande suffit, sans rien acheter",
			function()
				local sim, state = newPlayer()
				state.wallet.PotTier = 2
				T.expectEqual(SaveFormat.write({ scenery = {} }, state).kiosk, nil)
				T.expectEqual(SaveFormat.read({}).seenKiosk, false)
				T.expect((sim:request(1, "kiosk")))
				local written = SaveFormat.write({ scenery = {} }, state)
				T.expectEqual(written.kiosk, true)
				T.expectEqual(SaveFormat.read(written).seenKiosk, true)
				T.expectEqual(comeBack(state), "")
			end
		)

		T.it("tout achat compte ; une case ou une boulette apprend aussi le kiosque", function()
			for _, field in { "PotTier", "BrushTier", "BrushNotch", "Slots" } do
				local _, state = newPlayer()
				state.wallet[field] += 1
				T.expectEqual(Guide.lesson(state), if field == "Slots" then "" else "kiosk", field)
			end
			local _, state = newPlayer()
			state.collection.bought = 1
			T.expectEqual(Guide.lesson(state), "")
		end)

		T.it("version 1 sans `poured` : la migration garde ses pages, et il sait déjà verser", function()
			local raw = { version = 1, pagesTurned = 3, big = "roirat", ink = 20 }
			local progress, data, repairs = SaveFormat.read(raw)
			T.expectEqual(#repairs, 0)
			T.expectEqual(data.version, SaveFormat.VERSION)
			local id, page = next(progress.pages)
			T.expectEqual(page.turned, 3)
			T.expectEqual(page.big, "roirat")
			T.expectEqual(progress.poured, true)
			-- Relue après écriture : les deux y sont, au format d'aujourd'hui
			local sim, state = newPlayer()
			SaveFormat.restore(sim, state, progress)
			local written = SaveFormat.write(data, state)
			T.expectEqual(written.poured, true)
			T.expectEqual(written.pages[id].turned, 3)
			T.expectEqual(written.big, nil)
			T.expectEqual(SaveFormat.read(written).pages[id].turned, 3)
			T.expectEqual(comeBack(state), "buy")
		end)

		T.it(
			"version 1 où tout est à déduire : encre versée, pages par nom et quête acceptée ensemble",
			function()
				local raw = {
					version = 1,
					pagesTurned = 1,
					big = "roirat",
					coins = 60,
					quests = { sketRamp = { done = true }, sketSkates = { count = 2 } },
				}
				local progress, data, repairs = SaveFormat.read(raw)
				T.expectEqual(#repairs, 0)
				for turn = 1, 2 do
					local sim, state = newPlayer()
					SaveFormat.restore(sim, state, progress)
					T.expectEqual(Guide.lesson(state), "buy", `passage {turn} : il sait verser`)
					T.expectEqual(state.home.number, 2, `passage {turn} : sa page`)
					T.expectEqual(state.home.big, "roirat")
					T.expectEqual(Talk.of(state, "sket").id, "sketSkates")
					T.expect(Talk.of(state, "sket").isAccepted, `passage {turn} : sa quête`)
					T.expectEqual(Talk.of(state, "sket").count, 2)
					T.expectEqual(owed(state), 1)
					-- Relue au format d'aujourd'hui : les trois sont écrits, plus rien à déduire
					local written = SaveFormat.write(data, state)
					T.expectEqual(written.poured, true)
					T.expectEqual(written.pages[state.home.field.id].turned, 1)
					T.expectEqual(written.quests.sketSkates.accepted, true)
					progress, data, repairs = SaveFormat.read(written)
					T.expectEqual(#repairs, 0)
				end
			end
		)

		T.it("sauvegarde d'avant : qui a déjà acheté ne revoit rien, qui a déjà gagné sait verser", function()
			local cases = {
				{ raw = { version = 1, potTier = 2 }, lesson = "kiosk" },
				{ raw = { version = 1, scribbles = 3 }, lesson = "" },
				{ raw = { version = 1, coins = 60 }, lesson = "buy" },
				{ raw = { version = 1, ink = 40 }, lesson = "pour" },
				{ raw = {}, lesson = "pour" },
			}
			for index, case in cases do
				local sim, state = newPlayer()
				SaveFormat.restore(sim, state, (SaveFormat.read(case.raw)))
				T.expectEqual(Guide.lesson(state), case.lesson, `cas {index}`)
			end
		end)
	end)

	T.describe("Format de sauvegarde", function()
		T.it("feuilles de Buvard et doublon en attente : l'encre au-dessus des pots n'est pas perdue", function()
			local _, player = newPlayer()
			player.wallet.PotTier, player.wallet.Sheets = 3, 2
			player.wallet.Ink = Wallet.capacity(player.wallet)
			player.collection.doubles = 1
			local progress, _, repairs = SaveFormat.read(SaveFormat.write({ scenery = {} }, player))
			T.expectEqual(#repairs, 0, repairs[1])
			local other, after = newPlayer()
			SaveFormat.restore(other, after, progress)
			T.expectEqual(after.wallet.Sheets, 2)
			T.expectEqual(after.wallet.Ink, player.wallet.Ink)
			T.expectEqual(after.collection.doubles, 1)
			-- Sans feuilles, une encre trop haute reste corrigée
			local _, _, wrong = SaveFormat.read({ version = SaveFormat.VERSION, potTier = 3, ink = 1240 })
			T.expect(table.find(wrong, "ink"))
		end)

		T.it("aller-retour : tout ce qui est acquis revient, la page repart à neuf au même niveau", function()
			local _, before = newPlayer()
			local wallet = before.wallet
			wallet.Ink, wallet.Coins = 321, 98765
			wallet.PotTier, wallet.BrushTier, wallet.BrushNotch, wallet.Slots = 3, 2, 3, 4
			before.pagesTurned, before.page.number = 6, 7
			Collection.fill(before.collection, wallet.Slots)
			before.page.items[1].painted = 5
			local bus, hoop = find(before, "bus"), find(before, "hoop")
			bus.spent, bus.fill = 150, 150 / Balance.scenery.bus.ink
			hoop.fill, hoop.spent = 1, Balance.scenery.hoop.ink

			local progress, data, repairs = SaveFormat.read(SaveFormat.write({ scenery = {} }, before))
			T.expectEqual(#repairs, 0)
			T.expectEqual(data.version, SaveFormat.VERSION)
			local sim, after = newPlayer()
			SaveFormat.restore(sim, after, progress)
			for name, value in Wallet.new() do
				T.expectEqual(after.wallet[name], if wallet[name] ~= nil then wallet[name] else value, name)
			end
			T.expectEqual(after.pagesTurned, 6)
			T.expectEqual(#after.scribbles, 4, "la troupe est au complet")
			T.expectEqual(find(after, "bus").spent, 150)
			T.expectEqual(find(after, "bus").fill, bus.fill)
			T.expectEqual(find(after, "hoop").fill, 1)
			T.expectEqual(find(after, "ramp1").fill, 0)
			T.expectEqual(after.page.number, 7, "ses dessins valent ceux de la page 7")
			T.expectEqual(after.page.items[1].work, after.page:workOf(after.page.items[1].class))
			T.expectEqual(after.page.items[1].painted, 0)
		end)

		T.it(
			"sauvegarde du prototype (5 pots, pont mérité à 2 pages) : rien n'est perdu avec les nouveaux paliers",
			function()
				local raw = {
					version = 1,
					ink = 5000,
					coins = 1234567,
					pagesTurned = 3,
					potTier = 5,
					brushTier = 3,
					brushNotch = 4,
					scribbles = 4,
					scenery = { bus = { spent = 600, fill = 1 }, bridge = { spent = 0, fill = 0.375 } },
				}
				local progress, data, repairs = SaveFormat.read(raw)
				T.expectEqual(#repairs, 0)
				local sim, state = newPlayer()
				SaveFormat.restore(sim, state, progress)
				local saved = SaveFormat.write(data, state)
				for _, name in { "ink", "coins", "pagesTurned", "potTier", "brushTier", "brushNotch", "scribbles" } do
					T.expectEqual(saved[name], raw[name], name)
				end
				T.expectEqual(saved.scenery.bus.fill, 1)
				T.expectEqual(
					saved.scenery.bridge.fill,
					0.375,
					"commencé avant les 4 pages : il attend, sans se défaire"
				)
				T.expectEqual(Wallet.capacity(state.wallet), 5000)
				state.wallet.Coins = Balance.pots[6].price
				T.expect(Wallet.buy(state.wallet, "pot"), "les nouveaux pots prolongent les anciens")
			end
		)

		T.it("encre de chaque gribouillis : aller-retour, en unités entières", function()
			local _, before = newPlayer()
			before.collection.earned.blot = 1234.6
			local progress, _, repairs = SaveFormat.read(SaveFormat.write({ scenery = {} }, before))
			T.expectEqual(#repairs, 0)
			T.expectEqual(progress.collection.earned.blot, 1234)
		end)

		T.it("sauvegarde d'avant le compte de l'encre : rien n'est perdu ni signalé, chacun part de zéro", function()
			local raw = {
				version = 1,
				coins = 900,
				scribbles = 2,
				collection = {
					owned = { blot = { copies = 3 }, zippy = { copies = 1 }, futur = { copies = 2, ink = 7 } },
					team = { "zippy", "blot" },
					pity = 4,
					bought = 2,
					gifts = { "feutre" },
				},
			}
			local progress, data, repairs = SaveFormat.read(raw)
			T.expectEqual(#repairs, 0)
			T.expectEqual(progress.collection.earned.blot, 0)
			local sim, state = newPlayer()
			SaveFormat.restore(sim, state, progress)
			local saved = SaveFormat.write(data, state)
			T.expectEqual(saved.coins, 900)
			T.expectEqual(saved.collection.owned.blot.copies, 3)
			T.expectEqual(saved.collection.owned.blot.ink, 0)
			T.expectEqual(saved.collection.owned.futur.ink, 7, "un inconnu garde son encre")
			T.expectEqual(table.concat(saved.collection.team, ","), "zippy,blot")
			T.expectEqual(saved.collection.pity, 4)
			T.expectEqual(saved.collection.gifts[1], "feutre")
		end)

		T.it("encre abîmée : remise à zéro et signalée, l'exemplaire reste", function()
			local raw = { version = 1, collection = { owned = { blot = { copies = 2, ink = "?" } } } }
			local progress, _, repairs = SaveFormat.read(raw)
			T.expectEqual(progress.collection.earned.blot, 0)
			T.expectEqual(progress.collection.copies.blot, 2)
			T.expect(table.find(repairs, "collection.owned.blot"))
		end)

		T.it("sauvegarde vide : partie neuve, sans correction signalée", function()
			local progress, data, repairs = SaveFormat.read({})
			expectFields(progress, START)
			T.expectEqual(data.version, SaveFormat.VERSION)
			T.expectEqual(#repairs, 0)
			local sim, state = newPlayer()
			SaveFormat.restore(sim, state, progress)
			T.expectEqual(state.wallet.Coins, 0)
			T.expectEqual(state.page.number, 1)
		end)

		T.it("migration : chaque étape s'applique une fois, dans l'ordre, depuis la version enregistrée", function()
			local steps = {
				function(data)
					data.coins = data.gold
					data.gold = nil
				end,
				function(data)
					data.coins *= 10
				end,
			}
			local old = { version = 1, gold = 5 }
			SaveFormat.migrate(old, steps, 3)
			T.expectEqual(old.version, 3)
			T.expectEqual(old.coins, 50)
			T.expectEqual(old.gold, nil)
			local recent = { version = 2, coins = 7 }
			SaveFormat.migrate(recent, steps, 3)
			T.expectEqual(recent.coins, 70)
			SaveFormat.migrate(recent, steps, 3)
			T.expectEqual(recent.coins, 70, "déjà à jour")
		end)

		T.it(
			"version 3 : les quêtes de Rocky allongées gardent leur avancement, une quête prête le reste",
			function()
				local Quests = loader:require("src/server/Quests")
				local cases = {
					{ id = "rockyNest", old = 15, half = 6, kept = 16, before = {} },
					{ id = "rockySharp", old = 2, half = 1, kept = 2, before = { "rockyNest" } },
					{ id = "rockyPage", old = 1, half = 0, kept = 0, before = { "rockyNest", "rockySharp" } },
				}
				for _, case in cases do
					for _, isReady in { true, false } do
						local quests = {}
						for _, id in case.before do
							quests[id] = { done = true, count = 0 }
						end
						quests[case.id] =
							{ done = false, count = if isReady then case.old else case.half, accepted = true }
						local progress, data, repairs = SaveFormat.read({ version = 3, coins = 5, quests = quests })
						T.expectEqual(#repairs, 0)
						T.expectEqual(data.version, SaveFormat.VERSION)
						local sim, state = newPlayer()
						SaveFormat.restore(sim, state, progress)
						local quest, entry = Quests.current(state.quests, "rocky")
						T.expectEqual(quest.id, case.id)
						T.expectEqual(entry.isReady, isReady, case.id)
						T.expectEqual(entry.count, if isReady then Quests.target(quest) else case.kept, case.id)
						-- Relue une deuxième fois, elle n'avance plus
						local again = SaveFormat.read(SaveFormat.write(data, state))
						T.expectEqual(again.quests[case.id].count, entry.count, case.id)
					end
				end
				-- Abîmées, elles ne font rien planter
				T.expect(SaveFormat.read({
					version = 3,
					quests = { rockyNest = 4, rockyPage = { count = "x" } },
					collection = 7,
				}))
			end
		)

		T.it(
			"prix de la boulette : une sauvegarde relue garde le sien, quels que soient les achats et les doublons",
			function()
				local Upgrades = loader:require("src/shared/Upgrades")
				for _, version in { 3, SaveFormat.VERSION } do
					for found = 1, 14 do
						local owned = {}
						for index = 1, found do
							owned[loader:require("src/shared/Characters").LIST[index].id] =
								{ copies = 1 + index % 3, ink = 0 }
						end
						local raw =
							{ version = version, collection = { owned = owned, bought = found * 2, doubles = 1 } }
						local progress, data = SaveFormat.read(raw)
						local sim, state = newPlayer()
						SaveFormat.restore(sim, state, progress)
						local price = Upgrades.boulettePrice(state.collection.copies)
						T.expectEqual(price, Balance.boulettes.prices[math.min(found, #Balance.boulettes.prices)])
						local again = SaveFormat.read(SaveFormat.write(data, state))
						T.expectEqual(Upgrades.boulettePrice(again.collection.copies), price, `{found} trouvés, relue`)
					end
				end
			end
		)

		T.it("version 3 : deux doublons de suite n'en comptent plus qu'un, sans être signalés", function()
			local raw = { version = 3, collection = { owned = { blot = { copies = 3, ink = 0 } }, doubles = 2 } }
			local progress, _, repairs = SaveFormat.read(raw)
			T.expectEqual(#repairs, 0)
			T.expectEqual(progress.collection.doubles, 1)
		end)

		T.it("migration : une étape existe pour chaque ancienne version", function()
			T.expectEqual(#SaveFormat.MIGRATIONS, SaveFormat.VERSION - 1)
		end)

		T.it("sauvegarde d'une version plus récente, marquée ou d'un autre type : on n'y touche pas", function()
			local _, newer = SaveFormat.read({ version = SaveFormat.VERSION + 1, coins = 5 })
			T.expectEqual(newer, "newer")
			local _, marked = SaveFormat.read({ unreadable = true })
			T.expectEqual(marked, "unreadable")
			local _, text = SaveFormat.read("abc")
			T.expectEqual(text, "unreadable")
		end)

		T.it("valeurs abîmées : bornées et signalées, le reste de la sauvegarde est gardé", function()
			local raw = {
				version = 1,
				ink = 1e9,
				coins = 1234,
				potTier = 2,
				brushTier = 99,
				brushNotch = -3,
				scribbles = "four",
				pagesTurned = 0 / 0,
				scenery = {
					ramp1 = "red",
					ramp2 = { fill = 7 },
					bus = { spent = -5, fill = 0.2 },
					bridge = { fill = 0.5 },
				},
			}
			local progress, _, repairs = SaveFormat.read(raw)
			expectFields(progress, {
				ink = Balance.pots[2].capacity,
				coins = 1234,
				potTier = 2,
				brushTier = #Balance.brushes,
				brushNotch = 0,
				scribbles = 1,
				pagesTurned = 0,
			})
			T.expectEqual(progress.scenery.ramp1, nil)
			T.expectEqual(progress.scenery.ramp2.fill, 1)
			T.expectEqual(progress.scenery.ramp2.spent, Balance.scenery.ramp2.ink)
			T.expectEqual(progress.scenery.bus.fill, 0)
			T.expectEqual(progress.scenery.bridge, nil, "le pont ne se colorie plus")
			for _, name in { "ink", "brushTier", "brushNotch", "scribbles", "pagesTurned", "scenery.ramp1" } do
				T.expect(table.find(repairs, name), `{name} doit être signalé`)
			end
			T.expect(not table.find(repairs, "coins"))
			T.expectEqual(raw.brushTier, 99, "la lecture ne modifie pas l'original")
			for _, value in { -1, math.huge, -math.huge, 0 / 0, "12", true, {} } do
				T.expectEqual(SaveFormat.read({ version = 1, coins = value }).coins, 0, tostring(value))
			end
			T.expectEqual(SaveFormat.read({ version = 1, scenery = 3 }).coins, 0)
		end)

		T.it("ce que cette version ne connaît pas est conservé : champ, décor retiré, palier plus haut", function()
			local raw = {
				version = 1,
				coins = 10,
				quests = { daily = 3 },
				potTier = #Balance.pots + 2,
				scenery = { fountain = { fill = 1, color = "blue" }, bus = { spent = 60, fill = 0.1, note = "x" } },
			}
			local progress, data = SaveFormat.read(raw)
			local sim, state = newPlayer()
			SaveFormat.restore(sim, state, progress)
			T.expectEqual(state.wallet.PotTier, #Balance.pots)
			state.wallet.Coins += 5
			local saved = SaveFormat.write(data, state)
			T.expectEqual(saved.coins, 15)
			T.expectEqual(saved.quests.daily, 3)
			T.expectEqual(saved.potTier, #Balance.pots + 2)
			T.expectEqual(saved.scenery.fountain.color, "blue")
			T.expectEqual(saved.scenery.bus.note, "x")
			T.expectEqual(saved.scenery.bus.spent, 60)
		end)

		T.it("sauvegarde d'un carnet complet à dix-huit : tout revient, et trois cases s'ajoutent, vides", function()
			-- Le même jeu, The Deep End ouverte
			local deep = require("../lib/Deep").new()
			local Rules, Format = deep:require("src/server/Sim"), deep:require("src/server/SaveFormat")
			local List = deep:require("src/shared/Characters")
			local later = { vrill = true, ouate = true, bizou = true }
			local owned, team = {}, {}
			for _, character in List.LIST do
				if not later[character.id] then
					owned[character.id] = { copies = 2, ink = 100 }
					table.insert(team, character.id)
				end
			end
			T.expectEqual(#team, 18)
			local progress, data, repairs = Format.read({
				version = Format.VERSION,
				scribbles = 18,
				collection = { owned = owned, team = table.clone(team), pity = 2, bought = 30, gifts = {} },
			})
			T.expectEqual(#repairs, 0, table.concat(repairs, ", "))
			local sim = Rules.new(function()
				return 0.5
			end)
			local state = sim:addPlayer(1)
			Format.restore(sim, state, progress)
			T.expectEqual(table.concat(state.collection.team, ","), table.concat(team, ","))
			T.expectEqual(deep:require("src/server/Collection").found(state.collection), 18)
			local summary = deep:require("src/server/Collection").describe(state.collection)
			for id in later do
				T.expectEqual(state.collection.copies[id], nil, id)
				T.expect(not string.find(summary.Carnet, id, 1, true), `{id} : encore à trouver`)
			end
			T.expectEqual(#List.LIST, 21, "cases du carnet")
			T.expectEqual(Format.write(data, state).collection.owned.splaf.copies, 2)
		end)

		T.it(
			"décor : retrouvé par son nom même si la liste change d'ordre ; un prix qui change ne défait rien",
			function()
				local progress = SaveFormat.read({
					version = 1,
					scenery = { ramp1 = { spent = 20, fill = 1 }, ramp4 = { spent = 150, fill = 0.9 } },
				})
				local sim, state = newPlayer()
				state.scenery[1], state.scenery[3] = state.scenery[3], state.scenery[1]
				SaveFormat.restore(sim, state, progress)
				T.expectEqual(find(state, "ramp1").fill, 1, "fini à l'ancien prix, il le reste")
				T.expectEqual(find(state, "ramp4").spent, 150)
				T.expectEqual(find(state, "ramp4").fill, 150 / Balance.scenery.ramp4.ink, "l'encre versée fait foi")
			end
		)
	end)

	T.describe("Version 3 : une sauvegarde d'aujourd'hui passe au monde ouvert", function()
		-- Un joueur avancé de la carte à une page : tout ce qu'il peut avoir
		local OLD = {
			version = 2,
			ink = 900,
			coins = 12345,
			pagesTurned = 14,
			potTier = 5,
			brushTier = 2,
			brushNotch = 3,
			scribbles = 6,
			slices = 2,
			welcomed = true,
			poured = true,
			posters = { dragon = true, roirat = true },
			pages = { first = { turned = 14, big = "gorille" } },
			scenery = {
				ramp1 = { spent = 50, fill = 1 },
				ramp3 = { spent = 0, fill = 1 },
				ramp4 = { spent = 400, fill = 1 },
				bridge = { spent = 0, fill = 1 },
				bus = { spent = 600, fill = 1 },
				hoop = { spent = 700, fill = 700 / 2200 },
			},
			collection = {
				owned = {
					blot = { copies = 4, ink = 5000 },
					zippy = { copies = 1, ink = 10 },
					grumpf = { copies = 2, ink = 20 },
					plume = { copies = 1, ink = 30 },
					krok = { copies = 1, ink = 40 },
					volt = { copies = 1, ink = 50 },
				},
				team = { "blot", "zippy", "grumpf", "plume", "krok", "volt" },
				pity = 3,
				bought = 5,
				gifts = { "any" },
			},
			quests = {
				sketRamp = { done = true },
				sketSkates = { done = true },
				sketPages = { done = true },
				pigeonBridge = { done = true },
				pigeonGum = { done = true },
				mamieBus = { done = true },
				mamieReds = { done = true },
				mamieDoubles = { count = 7, accepted = true },
			},
		}

		T.it(
			"rien n'est perdu : pièces, équipement, gribouillis, pages, décor, quêtes ; ses zones sont ouvertes",
			function()
				local progress, data, repairs = SaveFormat.read(OLD)
				T.expectEqual(#repairs, 0, repairs[1])
				local sim, player = newPlayer()
				SaveFormat.restore(sim, player, progress)
				local wallet = player.wallet
				for name, value in
					{ Ink = 900, Coins = 12345, PotTier = 5, BrushTier = 2, BrushNotch = 3, Slots = 6, ShoeTier = 0 }
				do
					T.expectEqual(wallet[name], value, name)
				end
				T.expectEqual(table.concat(player.collection.team, ","), "blot,zippy,grumpf,plume,krok,volt")
				T.expectEqual(player.collection.copies.blot, 4)
				T.expectEqual(#player.collection.gifts, 1)
				T.expectEqual(player.home.number, 15)
				T.expectEqual(player.home.big, "gorille")
				T.expectEqual(
					Zones.describe(player.zones),
					"downtown,docks",
					"six gribouillis : la fête en demande huit"
				)
				for _, id in { "ramp1", "ramp3", "ramp4", "bus" } do
					T.expectEqual(find(player, id).fill, 1, id)
				end
				T.expectEqual(find(player, "hoop").spent, 700)
				T.expectEqual(Talk.of(player, "pigeon").id, "pigeonCrabs", "« trouver 3 » ne lui est pas demandée")
				T.expectEqual(Talk.of(player, "sket").id, "sketBoombox")
				T.expect(Talk.of(player, "mamie").isAccepted, "la sienne continue")
				sim:step(1 / 30)
				T.expectEqual(player.wallet.Coins, 12345, "ni perdu, ni donné deux fois")
				-- Réécrite puis relue : la même chose, et l'ancien reste noté
				local saved = SaveFormat.write(data, player)
				T.expectEqual(saved.version, SaveFormat.VERSION)
				T.expectEqual(saved.scenery.bridge.fill, 1)
				T.expect(saved.quests.pigeonThree.done and saved.quests.pigeonBridge.done)
				local again, _, wrong = SaveFormat.read(saved)
				T.expectEqual(#wrong, 0)
				T.expectEqual(again.coins, 12345)
				T.expectEqual(OLD.version, 2, "l'original n'est pas touché")
			end
		)

		T.it("pont commencé, abîmé ou absent : la migration ne plante pas et n'ouvre rien", function()
			for _, scenery in { { bridge = { fill = 0.5 } }, { bridge = 3 }, { bridge = { fill = "1" } }, 7 } :: { any } do
				local progress = SaveFormat.read({ version = 2, scenery = scenery, quests = { pigeonBridge = 4 } })
				T.expectEqual(progress.zones.docks, nil)
			end
			local progress =
				SaveFormat.read({ version = 2, quests = { pigeonBridge = { count = 0, accepted = true } } })
			T.expect(progress.quests.pigeonThree.accepted and not progress.quests.pigeonThree.done)
		end)

		T.it("planeur et queue se gardent ; une sauvegarde d'avant eux ne perd rien, et les trouve en vente", function()
			local Upgrades = loader:require("src/shared/Upgrades")
			-- Il avait déjà passé la colline, et tout acheté au Fossil Shop d'alors
			local old = {
				version = 4,
				coins = 90000,
				ink = 12000,
				potTier = 7,
				brushTier = 3,
				shoeTier = 3,
				scribbles = 9,
				zones = { downtown = true, docks = true, fair = true, hill = true },
			}
			local progress, data, repairs = SaveFormat.read(old)
			T.expectEqual(#repairs, 0, table.concat(repairs, ", "))
			local sim, player = newPlayer()
			SaveFormat.restore(sim, player, progress)
			local wallet = player.wallet
			T.expect(wallet.GliderTier == 0 and wallet.TailTier == 0)
			T.expect(wallet.Coins == 90000 and wallet.Ink == 12000 and wallet.PotTier == 7 and wallet.ShoeTier == 3)
			T.expect(player.zones.hill)
			local states = {}
			for _, article in
				Upgrades.shelf("fossil", function(kind)
					return wallet[Upgrades.FIELDS[kind]]
				end)
			do
				states[article.kind] = article.state
			end
			T.expect(states.glider == "next" and states.tail == "next" and states.pot == "used")
			-- Il les achète, une seule fois chacun
			local counter = loader:require("src/shared/Layout").SHOPS.fossil.counter
			player.x, player.z = counter.x, counter.z
			T.expect(sim:buy(1, "glider", 1) and sim:buy(1, "tail", 1))
			T.expectEqual(wallet.Coins, 90000 - 15000 - 40000)
			T.expect(not sim:buy(1, "glider"))
			T.expectEqual(wallet.Coins, 90000 - 15000 - 40000)
			local saved = SaveFormat.write(data, player)
			T.expect(saved.gliderTier == 1 and saved.tailTier == 1)
			local sim2, back = newPlayer()
			SaveFormat.restore(sim2, back, (SaveFormat.read(saved)))
			T.expect(back.wallet.GliderTier == 1 and back.wallet.TailTier == 1)
			T.expectNear(Wallet.sellBonus(back.wallet), 0.12, 1e-9)
		end)

		T.it("les chaussures se gardent, et un palier inconnu est conservé", function()
			local sim, player = newPlayer()
			local progress, data = SaveFormat.read({ version = 3, shoeTier = 2 })
			SaveFormat.restore(sim, player, progress)
			T.expectEqual(player.wallet.ShoeTier, 2)
			T.expectEqual(SaveFormat.write(data, player).shoeTier, 2)
			progress, data = SaveFormat.read({ version = 3, shoeTier = 9 })
			SaveFormat.restore(sim, player, progress)
			T.expectEqual(player.wallet.ShoeTier, 3)
			T.expectEqual(SaveFormat.write(data, player).shoeTier, 9)
		end)
	end)

	T.describe("Sauvegarde des quêtes, des affiches et de l'accueil", function()
		-- Cette méthode permet de quitter puis de revenir : renvoie le joueur rendu par sa sauvegarde, et celle-ci.
		local function rejoin(before, old)
			local saved = SaveFormat.write(old or { scenery = {} }, before)
			local progress, data, repairs = SaveFormat.read(saved)
			T.expectEqual(#repairs, 0, repairs[1])
			local sim, after = newPlayer()
			SaveFormat.restore(sim, after, progress)
			return after, data
		end

		T.it("quête en cours, avancée et quêtes rendues reviennent", function()
			local _, before = newPlayer()
			before.quests.done.sketRamp = true
			Quests.restore(before.quests, { sketRamp = { done = true, count = 0 }, sketSkates = { count = 2 } })
			local after, data = rejoin(before)
			T.expectEqual(Talk.of(after, "sket").id, "sketSkates")
			T.expectEqual(Talk.of(after, "sket").count, 2)
			T.expect(not Talk.of(after, "sket").isReady)
			T.expectEqual(owed(after), 1, "la page lui doit encore un skate")
			-- Cochée en entier mais pas encore rendue : elle attend toujours
			Quests.notify(after.quests, { type = "pop", kind = "skate" })
			after = rejoin(after, data)
			T.expectEqual(Talk.of(after, "sket").id, "sketSkates")
			T.expect(Talk.of(after, "sket").isReady)
		end)

		T.it("acceptée ou non : la sauvegarde le retient, même sans une case cochée", function()
			local _, before = newPlayer()
			before.quests.done.sketRamp = true
			Quests.restore(before.quests, {})
			local after = rejoin(before)
			T.expect(not Talk.of(after, "sket").isAccepted, "jamais acceptée")
			T.expectEqual(owed(after), 0)
			T.expect(Quests.accept(after.quests, "sket", after))
			local back, data = rejoin(after)
			T.expect(Talk.of(back, "sket").isAccepted)
			T.expectEqual(Talk.of(back, "sket").count, 0)
			T.expectEqual(owed(back), 3)
			-- Rendue, il ne reste d'elle que « rendue »
			for _ = 1, 3 do
				Quests.notify(back.quests, { type = "pop", kind = "skate" })
			end
			T.expectEqual(Quests.finish(back.quests, "sket").id, "sketSkates")
			local entry = SaveFormat.write(data, back).quests.sketSkates
			T.expect(entry.done and entry.accepted == nil and entry.count == nil)
		end)

		T.it("sauvegarde d'avant les dialogues : une quête commencée revient acceptée, avec ses cases", function()
			for _, case in
				{
					{
						quests = { sketRamp = { done = true }, sketSkates = { count = 2 } },
						id = "sketSkates",
						count = 2,
					},
					-- Cochée en entier, pas encore rendue
					{ quests = { sketRamp = { count = 1 } }, id = "sketRamp", count = 1, isReady = true },
					-- Commencée, puis décochée par la page tournée ou le silence : elle était bien en cours
					{ quests = { sketRamp = { count = 0 } }, id = "sketRamp", count = 0 },
					{ quests = { sketRamp = { done = true } }, id = "sketSkates", count = 0, isNew = true },
				}
			do
				-- D'avant les pages multiples (1), ou juste après elles (2) : ni l'une ni l'autre ne connaît `accepted`
				for version = 1, SaveFormat.VERSION do
					local raw =
						{ version = version, coins = 700, pagesTurned = 1, welcomed = true, quests = case.quests }
					local progress, data, repairs = SaveFormat.read(raw)
					T.expectEqual(#repairs, 0, "rien à réparer")
					local sim, state = newPlayer()
					SaveFormat.restore(sim, state, progress)
					T.expectEqual(Talk.of(state, "sket").id, case.id)
					T.expectEqual(Talk.of(state, "sket").isAccepted, not case.isNew, `{case.id}, version {version}`)
					T.expectEqual(Talk.of(state, "sket").count, case.count)
					T.expectEqual(Talk.of(state, "sket").isReady, case.isReady == true)
					T.expectEqual(state.wallet.Coins, 700)
					T.expectEqual(state.pagesTurned, 1)
					-- Réécrite, elle le reste
					local again = SaveFormat.read(SaveFormat.write(data, state))
					local entry = again.quests[case.id]
					T.expectEqual(entry ~= nil and entry.accepted, not case.isNew, `{case.id}, réécrite`)
				end
			end
			local progress, _, repairs =
				SaveFormat.read({ version = 1, quests = { sketRamp = { count = 0, accepted = 3 } } })
			T.expect(progress.quests.sketRamp.accepted, "abîmée : gardée")
			T.expectEqual(repairs[1], "quests.sketRamp.accepted")
		end)

		T.it("tout rendu : plus de quête au retour, aucune récompense deux fois", function()
			local _, before = newPlayer()
			for _, quest in QuestList do
				before.quests.done[quest.id] = true
			end
			Quests.restore(before.quests, {})
			local after = rejoin(before)
			for _, npc in { "sket", "pigeon", "mamie", "zaza", "rocky", "smudge" } do
				T.expectEqual(Quests.current(after.quests, npc), nil)
			end
		end)

		T.it("retrouvée par son nom : une quête ajoutée avant ou après ne décale rien", function()
			local list = table.clone(QuestList)
			table.insert(list, { id = "new", npc = "sket", goal = { stat = "pagesTurned", count = 9 } })
			local state = Quests.new(list)
			local saved = {}
			for _, quest in QuestList do
				saved[quest.id] = { done = true, count = 0 }
			end
			Quests.restore(state, saved)
			T.expectEqual(Quests.current(state, "sket").id, "new", "la nouvelle seulement")
			T.expectEqual(Quests.current(state, "mamie"), nil)
		end)

		T.it("une quête à faire sur une seule page repart de zéro avec la page, sauf si elle est gagnée", function()
			local list = { { id = "ten", npc = "sket", goal = { on = "pop", count = 10, samePage = true } } }
			for saved, expected in { [7] = 0, [10] = 10 } do
				local state = Quests.new(list)
				Quests.restore(state, { ten = { count = saved } })
				T.expectEqual(state.active.ten.count, expected)
			end
		end)

		T.it(
			"affiches : gardées ; une sauvegarde d'avant le mur a déjà le dragon si une page y est tournée",
			function()
				local _, before = newPlayer()
				before.posters.dragon = true
				T.expectEqual(rejoin(before).posters.dragon, true)
				T.expectEqual(SaveFormat.read({ version = 1, pagesTurned = 3 }).posters.dragon, true)
				T.expectEqual(SaveFormat.read({ version = 1, pagesTurned = 0 }).posters.dragon, nil)
			end
		)

		T.it("l'accueil n'est montré qu'à qui n'a jamais peint", function()
			local _, state = newPlayer()
			T.expect(rejoin(state).welcome ~= nil, "parti sans rien toucher : il le revoit")
			state.welcome = nil
			T.expectEqual(rejoin(state).welcome, nil)
			-- Sauvegardes d'avant l'accueil : déduit de ce qu'il possède
			T.expect(not SaveFormat.read({}).welcomed)
			T.expect(not SaveFormat.read({ version = 1, ink = 0, coins = 0 }).welcomed)
			for _, raw in
				{
					{ ink = 4 },
					{ coins = 9 },
					{ pagesTurned = 1 },
					{ potTier = 2 },
					{ scenery = { ramp1 = { spent = 6 } } },
				}
			do
				raw.version = 1
				T.expect(SaveFormat.read(raw).welcomed, next(raw))
			end
		end)

		T.it(
			"valeurs abîmées : signalées, le reste est gardé ; quêtes et affiches inconnues conservées",
			function()
				local raw = {
					version = 1,
					coins = 50,
					welcomed = "yes",
					quests = { sketRamp = "ok", sketSkates = { count = 1e9 }, later = { count = 2, note = "x" } },
					posters = { dragon = 3, gorilla = true },
				}
				local progress, data, repairs = SaveFormat.read(raw)
				T.expectEqual(progress.coins, 50)
				T.expectEqual(progress.quests.sketRamp, nil)
				T.expectEqual(progress.quests.sketSkates.count, 3)
				T.expectEqual(progress.posters.dragon, nil)
				T.expect(progress.welcomed)
				for _, name in { "quests.sketRamp", "quests.sketSkates.count" } do
					T.expect(table.find(repairs, name), `{name} doit être signalé`)
				end
				local sim, state = newPlayer()
				SaveFormat.restore(sim, state, progress)
				local saved = SaveFormat.write(data, state)
				T.expectEqual(saved.quests.later.note, "x")
				T.expectEqual(saved.posters.gorilla, true)
				local _, _, wrong = SaveFormat.read({ version = 1, quests = 4, posters = "none" })
				T.expect(table.find(wrong, "quests") and table.find(wrong, "posters"))
			end
		)
	end)

	T.describe("Sauvegarde de la collection", function()
		local TEAMS = { "blot", "blot,zippy", "blot,zippy,grumpf", "blot,zippy,grumpf,plume" }

		-- Cette méthode permet de relire une sauvegarde puis de la réécrire aussitôt ; renvoie le joueur, l'écrit et les champs
		-- corrigés. Rien de ce qui est écrit ne mêle clés texte et numéros : le DataStore le refuserait.
		local function reload(raw)
			local progress, data, repairs = SaveFormat.read(raw)
			local sim, state = newPlayer()
			SaveFormat.restore(sim, state, progress)
			local saved = SaveFormat.write(data, state)
			local function check(value, path: string)
				local kind
				for key, child in value do
					T.expect(kind == nil or kind == type(key), `{path} mêle textes et numéros`)
					kind = type(key)
					if type(child) == "table" then
						check(child, `{path}.{key}`)
					end
				end
			end
			check(saved, "sauvegarde")
			return state, saved, repairs
		end

		T.it(
			"chaque sauvegarde d'aujourd'hui, de 1 à 4 gribouillis : les mêmes, l'équipement et le décor aussi",
			function()
				for count = 1, 4 do
					local raw = {
						version = 1,
						ink = 40,
						coins = 777,
						pagesTurned = 2,
						potTier = 3,
						brushTier = 2,
						brushNotch = 1,
						scribbles = count,
						big = "roirat",
						welcomed = true,
						posters = { dragon = true },
						quests = { sketRamp = { done = true }, sketSkates = { count = 1 } },
						scenery = { ramp1 = { spent = 50, fill = 1 }, bus = { spent = 60, fill = 0.1 } },
					}
					local state, saved, repairs = reload(raw)
					T.expectEqual(#repairs, 0, repairs[1])
					T.expectEqual(table.concat(state.collection.team, ","), TEAMS[count])
					T.expectEqual(#state.scribbles, count)
					for slot, scribble in state.scribbles do
						T.expectEqual(scribble.id, state.collection.team[slot])
						T.expectEqual(scribble.power, 1)
					end
					for _, name in { "ink", "coins", "pagesTurned", "potTier", "brushTier", "brushNotch", "scribbles" } do
						T.expectEqual(saved[name], raw[name], name)
					end
					T.expectEqual(saved.pages.first.turned, 2)
					T.expectEqual(saved.pages.first.big, "roirat")
					T.expectEqual(saved.scenery.ramp1.fill, 1)
					T.expectEqual(saved.scenery.bus.spent, 60)
					T.expectEqual(saved.quests.sketSkates.count, 1)
					T.expectEqual(saved.posters.dragon, true)
					-- Relue une seconde fois, avec la collection écrite : rien ne bouge
					state, _, repairs = reload(saved)
					T.expectEqual(#repairs, 0, repairs[1])
					T.expectEqual(table.concat(state.collection.team, ","), TEAMS[count])
				end
			end
		)

		T.it("aller-retour : exemplaires, équipe, case vide, compteur, achats et boulettes offertes", function()
			local sim, before = newPlayer()
			before.wallet.Slots = 6
			sim:syncTroop(before)
			local collection = before.collection
			collection.copies.krok, collection.copies.volt = 4, 1
			Collection.equip(collection, 1, "volt")
			Collection.equip(collection, 6, "krok")
			collection.pity, collection.bought = 7, 9
			Collection.give(collection, "feutre")
			Collection.give(collection)
			local after, _, repairs = reload(SaveFormat.write({ scenery = {} }, before))
			T.expectEqual(#repairs, 0, repairs[1])
			local restored = after.collection
			T.expectEqual(table.concat(restored.team, ","), "volt,zippy,grumpf,plume,,krok")
			T.expectEqual(restored.copies.krok, 4)
			T.expectEqual(restored.copies.blot, 1, "Blot attend dans le carnet")
			T.expectEqual(restored.copies.tako, nil)
			T.expectEqual(restored.pity, 7)
			T.expectEqual(restored.bought, 9)
			T.expectEqual(table.concat(restored.gifts, ","), "feutre,any")
			T.expectEqual(after.wallet.Slots, 6)
			T.expectEqual(#after.scribbles, 5)
			T.expectNear(after.scribbles[5].power, 1.2)
			T.expectEqual(after.scribbles[5].index, 6)
		end)

		T.it(
			"gribouillis inconnu : conservé dans le carnet et dans sa case, tant que le joueur n'y met personne",
			function()
				local raw = {
					version = 1,
					scribbles = 5,
					collection = {
						owned = {
							blot = { copies = 1 },
							zippy = { copies = 1 },
							grumpf = { copies = 1 },
							plume = { copies = 1 },
							later = { copies = 3, note = "x" },
						},
						team = { "later", "zippy", "grumpf", "plume", "future" },
						album = "bleu",
					},
				}
				local state, saved, repairs = reload(raw)
				T.expectEqual(#repairs, 0, repairs[1])
				T.expectEqual(
					table.concat(state.collection.team, ","),
					"blot,zippy,grumpf,plume,",
					"Blot le remplace ici"
				)
				T.expectEqual(saved.collection.owned.later.copies, 3)
				T.expectEqual(saved.collection.owned.later.note, "x")
				T.expectEqual(saved.collection.album, "bleu")
				T.expectEqual(table.concat(saved.collection.team, ","), "later,zippy,grumpf,plume,future")
				state.collection.copies.volt = 1
				Collection.equip(state.collection, 5, "volt")
				saved = SaveFormat.write(saved, state)
				T.expectEqual(table.concat(saved.collection.team, ","), "later,zippy,grumpf,plume,volt")
			end
		)

		T.it(
			"passage par un ancien serveur, qui ne connaît que 4 cases : rien ne se perd, une case achetée là-bas compte",
			function()
				local state, saved = reload({ version = 1, scribbles = 2 })
				state.collection.copies.krok = 2
				saved = SaveFormat.write(saved, state)
				-- L'ancien serveur ne touche qu'à ce nombre
				saved.scribbles = 3
				state = reload(saved)
				T.expectEqual(table.concat(state.collection.team, ","), "blot,zippy,grumpf")
				T.expectEqual(state.collection.copies.krok, 2)
			end
		)

		T.it("champs abîmés : jamais d'erreur, tout est signalé, et le reste est gardé", function()
			local nan = 0 / 0
			for _, broken in { 3, "x", true, {}, { 1, 2 }, { owned = 4, team = "blot", gifts = 9 } } :: { any } do
				local state, saved = reload({ version = 1, coins = 55, scribbles = 3, collection = broken })
				T.expectEqual(state.wallet.Coins, 55)
				T.expectEqual(table.concat(state.collection.team, ","), TEAMS[3])
				T.expectEqual(saved.collection.pity, 0)
			end
			local state, _, repairs = reload({
				version = 1,
				coins = 55,
				scribbles = 5,
				collection = {
					owned = {
						krok = "yes",
						volt = { copies = -4 },
						tako = { copies = nan },
						piko = { copies = 2.5 },
						"blot",
					},
					team = { "zippy", "zippy", 12, "megalo", "krok" },
					pity = 80,
					bought = -2,
					gifts = { "feutre", 5, "later" },
				},
			})
			local collection = state.collection
			T.expectEqual(state.wallet.Coins, 55)
			T.expectEqual(collection.copies.krok, 1, "abîmé, mais trouvé")
			T.expectEqual(collection.copies.volt, 1)
			T.expectEqual(collection.copies.tako, 1)
			T.expectEqual(collection.copies.piko, 2)
			T.expectEqual(collection.copies.megalo, nil, "dans l'équipe sans être possédé : refusé")
			T.expectEqual(collection.team[5], "krok")
			local seen = {}
			for slot, id in collection.team do
				T.expect(id ~= "" and not seen[id], `case {slot} : {id}`)
				seen[id] = true
			end
			T.expectEqual(collection.pity, Balance.boulettes.sureAfter - 1)
			T.expectEqual(collection.bought, 0)
			T.expectEqual(table.concat(collection.gifts, ","), "feutre,any,later")
			for _, name in
				{
					"collection.owned",
					"collection.owned.krok",
					"collection.owned.volt",
					"collection.team.3",
					"collection.team.4",
					"collection.pity",
					"collection.bought",
					"collection.gifts",
				}
			do
				T.expect(table.find(repairs, name), `{name} doit être signalé`)
			end
		end)

		T.it("nombre de cases abîmé : celui de l'équipe fait foi", function()
			local team = { "blot", "zippy", "grumpf", "plume", "", "krok" }
			local owned = { blot = { copies = 1 }, krok = { copies = 1 } }
			for _, count in { "four", -1, 2 } :: { any } do
				local state, _, repairs =
					reload({ version = 1, scribbles = count, collection = { team = team, owned = owned } })
				T.expectEqual(state.wallet.Slots, 6)
				T.expectEqual(table.concat(state.collection.team, ","), table.concat(team, ","))
				T.expect(table.find(repairs, "scribbles"))
			end
			local _, saved = reload({ version = 1, scribbles = 40 })
			T.expectEqual(saved.scribbles, 40, "plus de cases qu'ici : conservées")
		end)
	end)
end
