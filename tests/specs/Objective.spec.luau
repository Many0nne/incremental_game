return function(T, Loader)
	local Objective = Loader.new():require("src/shared/Objective")

	-- Cette méthode permet de partir d'un joueur en pleine page et de ne changer que ce que le test regarde.
	local function pick(changes)
		local state = {
			ink = 10,
			capacity = 180,
			coins = 0,
			nextPrice = 150,
			nextName = "Big Jar",
			nextKind = "pot",
			hasBought = false,
			inWorkshop = false,
			inPour = false,
			onPage = true,
			nearAsker = false,
			asker = "sket",
			askerName = "Sket",
			wish = "Sket wants his ramp in color!",
			pops = 50,
			doubles = 50,
			pages = 3,
			zones = 0,
			gifts = 0,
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
		T.it("première gomme laissée tranquille : trois mots, seulement sur la page", function()
			expectPick({ gumIgnored = true, ink = 180 }, "Paint the eraser!", nil)
			T.expect(pick({ gumIgnored = true, onPage = false }) ~= "Paint the eraser!")
			T.expect(pick({}) ~= "Paint the eraser!")
			expectPick({ gumIgnored = true, turning = true }, "", nil)
		end)

		T.it("pots pleins : envoie à la cuve, avec les mêmes mots une fois à l'atelier", function()
			expectPick({ ink = 180 }, "Pour your ink", "pour")
			T.expectEqual(pick({ ink = 180 }), pick({ ink = 40, inWorkshop = true, onPage = false }))
		end)

		T.it("bus colorié : pots pleins, la cuve la plus proche ; de quoi acheter, l'atelier", function()
			expectPick({ ink = 180, vat = "bus", worth = 149 }, "Pour your ink", "bus")
			expectPick({ ink = 180, vat = "bus", worth = 150 }, "Pour your ink", "pour")
			expectPick({ ink = 180, vat = "bus", worth = 1e6, nextPrice = false }, "Pour your ink", "bus")
			expectPick({ ink = 90, vat = "bus", inPour = true, onPage = false }, "", nil)
		end)

		T.it(
			"personne de la couleur demandée : dit pourquoi au moment où rien ne se coche, puis à l'atelier",
			function()
				local state = { crew = { name = "Krok", isOwned = true } }
				expectPick(state, "", nil)
				state.missed = true
				expectPick(state, "Only reds count: put Krok", "pour")
				state.newQuay = true
				expectPick(state, "Only reds count: put Krok", "pour")
				state.newQuay, state.ink = nil, 180
				expectPick(state, "Pour your ink", "pour")
				state.missed, state.inWorkshop, state.onPage, state.ink = false, true, false, 0
				expectPick(state, "Only reds count: put Krok", nil)
				state.crew = { name = "Grumpf", isOwned = false }
				expectPick(state, "Only reds count: get Grumpf", "scribble")
			end
		)

		T.it("à l'atelier : verser, puis acheter, sans revenir en arrière pour un fond d'encre", function()
			local here = { inWorkshop = true, onPage = false, coins = 150, ink = 120 }
			expectPick(here, "Pour your ink", "pour")
			here.inPour = true
			expectPick(here, "", nil)
			-- La troupe peint toujours : quelques gouttes arrivent encore
			for _, drops in { 0, 4, 20 } do
				here.ink = drops
				here.inPour = drops > 10
				expectPick(here, "Big Jar", "pot")
			end
			here.coins = 0
			expectPick(here, "", nil)
		end)

		T.it("assez de pièces à l'atelier : envoie au bon présentoir", function()
			expectPick({ coins = 150, inWorkshop = true, ink = 0 }, "Big Jar", "pot")
		end)

		T.it("accueil : rien, puis une flèche vers le crâne, puis une phrase", function()
			expectPick({ isNew = true, help = 0 }, "", nil)
			expectPick({ isNew = true, help = 1 }, "", "skull")
			expectPick({ isNew = true, help = 3 }, "Walk on the skull", "skull")
			expectPick({ isNew = true, help = 3, onPage = false }, "", "skull")
		end)

		T.it("une quête à rendre ou à colorier passe avant les pots pleins", function()
			expectPick({ ink = 180, questReady = true }, "Sket has something", "sket")
			expectPick({ ink = 180, questColor = "ramp1" }, "ramp in color", "ramp1")
		end)

		T.it("devant Sket, sa bulle suffit : plus de texte, mais toujours le chemin", function()
			local here = { onPage = false, nearAsker = true, pages = 0, zones = 1, doubles = 0 }
			expectPick(here, "", nil)
			-- Le bord de la page est à deux pas de lui
			here.onPage = true
			expectPick(here, "", nil)
			here.questColor = "ramp1"
			expectPick(here, "", "ramp1")
			here.questReady = true
			expectPick(here, "", "sket")
		end)

		T.it("les consignes de la page se taisent dès qu'on la quitte", function()
			for _, changes in { { doubles = 0 }, { pages = 0 } } do
				T.expect(pick(changes) ~= "", "sur la page")
				changes.onPage = false
				expectPick(changes, "", nil)
				changes.inWorkshop, changes.ink = true, 0
				expectPick(changes, "", nil)
			end
		end)

		T.it("une boulette offerte se rappelle au joueur, après les pots pleins", function()
			expectPick({ gifts = 1 }, "paper ball", nil)
			expectPick({ gifts = 1, ink = 180 }, "Pour your ink", "pour")
		end)

		T.it("à l'atelier : qui attend une case vide, puis la machine, une seule fois, puis le silence", function()
			local state = { inWorkshop = true, onPage = false, ink = 0, coins = 600, nextPrice = 900 }
			-- Le bouton « Back to the page » dit déjà comment repartir
			expectPick(state, "", nil)
			state.canTryBall = true
			expectPick(state, "Try a paper ball", "dispenser")
			state.recruit = "Krok"
			expectPick(state, "Krok", nil)
		end)

		T.it("ce qui se voit ne s'écrit pas : page qui tourne, encre qui coule", function()
			expectPick({ turning = true, pages = 0 }, "", nil)
			expectPick({ inWorkshop = true, inPour = true, ink = 50, coins = 500 }, "", nil)
		end)

		T.it("se tait une fois les gestes appris", function()
			expectPick({}, "", nil)
		end)

		T.it("ne propose plus d'achat quand tout est possédé", function()
			expectPick({ coins = 1e6, inWorkshop = true, ink = 0, nextPrice = false }, "", nil)
		end)

		T.it(
			"avant la première page tournée, montre le grand dessin ; le chemin s'arrête quand il s'y est mis",
			function()
				expectPick({ pages = 0, big = "the big dragon" }, "Finish the big dragon!", "big")
				expectPick({ pages = 0, big = "the big dragon", zones = 2 }, "Finish the big dragon!", nil)
			end
		)

		T.it("le pont passe devant le reste dès qu'il est mérité", function()
			expectPick({ ink = 180, questReady = true, bridgeReady = true }, "bridge", "bridge")
		end)

		T.it("devant Pigeon, sa bulle montre déjà le pont ; devant Sket, la consigne reste", function()
			expectPick({ bridgeReady = true, nearAsker = true, wantsBridge = true }, "", "bridge")
			expectPick({ bridgeReady = true, nearAsker = true, wantsBridge = false }, "bridge", "bridge")
		end)

		T.it("une quête à rendre nomme celui qui l'a demandée", function()
			expectPick({ questReady = true, asker = "pigeon", askerName = "Pigeon" }, "Pigeon has something", "pigeon")
		end)

		T.it("pont ouvert : le chemin mène au quai, sans un mot, après la quête à rendre", function()
			expectPick({ newQuay = true, ink = 180 }, "", "quay")
			expectPick({ newQuay = true, questReady = true }, "Sket has something", "sket")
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
