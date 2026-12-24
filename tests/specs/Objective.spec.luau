return function(T, Loader)
	local Objective = Loader.new():require("src/shared/Objective")

	-- Cette méthode permet de partir d'un joueur en pleine page, qui a déjà tout appris, et de ne changer que ce que le test regarde.
	local function pick(changes)
		local state = {
			device = "mouse",
			isNew = false,
			isLearning = false,
			help = 0,
			lesson = "",
			ink = 10,
			capacity = 180,
			coins = 0,
			nextPrice = 150,
			nextName = "Big Jar",
			nextShop = "art",
			inWorkshop = false,
			inPour = false,
			onPage = true,
		}
		for key, value in changes do
			state[key] = value
		end
		return Objective.pick(state)
	end

	-- Cette méthode permet de vérifier la consigne et la destination d'un état.
	local function expectPick(changes, words: string, goal: string?)
		local text, found = pick(changes)
		if words == "" then
			T.expectEqual(text, "")
		else
			T.expect(string.find(text, words, 1, true) ~= nil, `« {text} » au lieu de « {words} »`)
		end
		T.expectEqual(found, goal)
	end

	T.describe("Objective.pick", function()
		T.it("accueil : le geste avec la commande de l'appareil, puis une flèche vers le crâne", function()
			for device, words in { mouse = "Hold click", pad = "Hold R2", touch = "Hold PAINT" } do
				expectPick({ isNew = true, isLearning = true, device = device }, words, nil)
			end
			expectPick({ isNew = true, isLearning = true, help = 1 }, "Hold click", "skull")
			expectPick({ isLearning = true, help = 1 }, "Hold click", nil)
			expectPick({}, "", nil)
		end)

		T.it("arrivé hors d'une page : la flèche mène tout de suite au premier dessin", function()
			expectPick({ isNew = true, isLearning = true, onPage = false }, "Follow the arrow!", "skull")
			-- Il a déjà peint une fois, ou il revient : plus de flèche
			expectPick({ isLearning = true, onPage = false }, "Hold click", nil)
		end)

		T.it("premiers pots pleins : la cuve, jusqu'à ce que l'encre coule", function()
			expectPick({ lesson = "pour", ink = 179 }, "", nil)
			expectPick({ lesson = "pour", ink = 180 }, "Pour your ink!", "pour")
			expectPick({ lesson = "pour", ink = 180, inWorkshop = true, onPage = false }, "Pour your ink!", "pour")
			expectPick({ lesson = "pour", ink = 180, inPour = true, onPage = false }, "", nil)
		end)

		T.it("premier achat payable : sa boutique, où que soit le joueur", function()
			for _, onPage in { true, false } do
				expectPick({ lesson = "buy", coins = 149, onPage = onPage }, "", nil)
				expectPick({ lesson = "buy", coins = 150, onPage = onPage }, "Get your Big Jar!", "art")
			end
			-- Payé par une quête avant d'avoir versé : l'atelier, pour l'un comme pour l'autre
			expectPick({ lesson = "pour", coins = 150 }, "Big Jar", "art")
			expectPick({ lesson = "pour", coins = 150, ink = 180 }, "Pour your ink!", "pour")
		end)

		T.it("le kiosque : montré seulement quand il peut y acheter quelque chose", function()
			expectPick({ lesson = "kiosk", kioskPrice = 80, coins = 79 }, "", nil)
			for _, onPage in { true, false } do
				expectPick({ lesson = "kiosk", kioskPrice = 80, coins = 80, onPage = onPage }, "at the kiosk", "kiosk")
			end
			-- Même riche, pas de « Get your … » : l'achat est appris
			expectPick({ lesson = "kiosk", kioskPrice = 1e9, coins = 500 }, "", nil)
		end)

		T.it("ensuite, plus jamais de flèche ni de rappel du quotidien", function()
			local daily = {
				{ ink = 180 },
				{ ink = 180, inWorkshop = true, onPage = false },
				{ coins = 1e6, inWorkshop = true, onPage = false },
				{ questReady = true, asker = "sket", askerName = "Sket" },
				{ gifts = 3 },
				{ inWorkshop = true, onPage = false, recruit = "Krok", canTryBall = true },
			}
			for index, state in daily do
				local text, goal = pick(state)
				T.expectEqual(text, "", `cas {index}`)
				T.expectEqual(goal, nil, `cas {index}`)
			end
		end)

		T.it("aucun ordre : ni page à finir, ni pont, ni gomme, ni couleur, ni conseil", function()
			local pushy = {
				{ pages = 0, zones = 0, big = "the big dragon" },
				{ pops = 9, doubles = 0 },
				{ bridgeReady = true, pages = 4 },
				{ gumIgnored = true },
				{ crew = { name = "Krok", isOwned = true }, missed = true },
				{ wantsBrush = true },
			}
			for index, state in pushy do
				for _, onPage in { true, false } do
					state.onPage = onPage
					local text, goal = pick(state)
					T.expectEqual(text, "", `cas {index}`)
					T.expectEqual(goal, nil, `cas {index}`)
				end
			end
		end)

		T.it("ce qui se voit ne s'écrit pas : page qui tourne, encre qui coule", function()
			expectPick({ turning = true, pages = 0 }, "", nil)
			expectPick({ inWorkshop = true, inPour = true, ink = 50, coins = 500, lesson = "buy" }, "", nil)
		end)
	end)

	T.describe("Objective.settle", function()
		-- Cette méthode permet de jouer une suite d'états { durée, consigne } et de relever ce qui s'est affiché, et combien de temps.
		local function play(steps)
			local memory, now, log = Objective.memory(), 0, {}
			for _, step in steps do
				for _ = 1, math.round(step[1] * 60) do
					now += 1 / 60
					local text = Objective.settle(memory, step[2], step[3], now)
					local last = log[#log]
					if not last or last.text ~= text then
						last = { text = text, seconds = 0 }
						table.insert(log, last)
					end
					last.seconds += 1 / 60
				end
			end
			return log
		end

		T.it("traverser une bordure n'affiche rien, et hésiter dessus ne fait pas clignoter", function()
			T.expectEqual(#play({ { 3, "" }, { 0.3, "A" }, { 3, "" } }), 1)
			local steps = { { 3, "A" } }
			for _ = 1, 20 do
				table.insert(steps, { 0.2, "" })
				table.insert(steps, { 0.2, "A" })
			end
			local log = play(steps)
			T.expectEqual(#log, 2)
			T.expectEqual(log[2].text, "A")
		end)

		T.it("une consigne reste au moins 2 s, puis cède la place à la bonne", function()
			local log = play({ { 1, "A" }, { 0.8, "B" }, { 5, "C" } })
			T.expectEqual(log[2].text, "A")
			T.expect(log[2].seconds >= 1.9, `{log[2].seconds} s`)
			T.expectEqual(log[3].text, "C")
			T.expectEqual(#log, 3)
		end)

		T.it("une consigne qu'on vient de suivre s'efface sans attendre", function()
			local memory = Objective.memory()
			for step = 0, 40 do
				Objective.settle(memory, "Achète", "pot", step / 60)
			end
			T.expectEqual(memory.text, "Achète")
			Objective.done(memory)
			for step = 41, 75 do
				Objective.settle(memory, "", nil, step / 60)
			end
			T.expectEqual(memory.text, "")
		end)

		T.it("le chemin suit aussitôt quand les mots ne changent pas", function()
			local memory = Objective.memory()
			local _, goal = Objective.settle(memory, "", "ramp1", 0)
			T.expectEqual(goal, "ramp1")
			_, goal = Objective.settle(memory, "", nil, 0.1)
			T.expectEqual(goal, nil)
		end)
	end)
end
