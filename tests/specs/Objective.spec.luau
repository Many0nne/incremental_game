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
			pops = 50,
			doubles = 50,
			pages = 3,
			zones = 0,
			colored = 1,
			gifts = 0,
		}
		for key, value in changes do
			state[key] = value
		end
		return Objective.pick(state)
	end

	T.describe("Objective.pick", function()
		T.it("pots pleins : envoie à la cuve", function()
			local _, goal = pick({ ink = 180 })
			T.expectEqual(goal, "pour")
		end)

		T.it("assez de pièces à l'atelier : envoie au bon présentoir", function()
			local text, goal = pick({ coins = 150, inWorkshop = true, ink = 0 })
			T.expectEqual(goal, "pot")
			T.expect(string.find(text, "Big Jar", 1, true) ~= nil, text)
		end)

		T.it("accueil : rien, puis une flèche vers le crâne, puis une phrase", function()
			local text, goal = pick({ isNew = true, help = 0 })
			T.expectEqual(text, "")
			T.expectEqual(goal, nil)
			text, goal = pick({ isNew = true, help = 1 })
			T.expectEqual(text, "")
			T.expectEqual(goal, "skull")
			T.expect(pick({ isNew = true, help = 3 }) ~= "")
		end)

		T.it("une quête à rendre ou à colorier passe avant les pots pleins", function()
			local _, goal = pick({ ink = 180, questReady = true })
			T.expectEqual(goal, "sket")
			_, goal = pick({ ink = 180, questColor = "ramp1" })
			T.expectEqual(goal, "ramp1")
		end)

		T.it("une boulette offerte se rappelle au joueur, après les pots pleins", function()
			T.expect(string.find(pick({ gifts = 1 }), "paper ball", 1, true) ~= nil)
			local _, goal = pick({ gifts = 1, ink = 180 })
			T.expectEqual(goal, "pour")
		end)

		T.it("à l'atelier : qui attend une case vide, puis la machine, une seule fois", function()
			local state = { inWorkshop = true, ink = 0, coins = 600, nextPrice = 900 }
			local _, goal = pick(state)
			T.expectEqual(goal, nil)
			state.canTryBall = true
			_, goal = pick(state)
			T.expectEqual(goal, "dispenser")
			state.recruit = "Krok"
			T.expect(string.find(pick(state), "Krok", 1, true) ~= nil)
		end)

		T.it("se tait une fois les gestes appris", function()
			T.expectEqual(pick({}), "")
		end)

		T.it("ne propose plus d'achat quand tout est possédé", function()
			local _, goal = pick({ coins = 1e6, inWorkshop = true, ink = 0, nextPrice = false })
			T.expectEqual(goal, nil)
		end)

		T.it("avant la première page tournée, montre le grand dessin", function()
			local _, goal = pick({ pages = 0 })
			T.expectEqual(goal, "big")
		end)

		T.it(
			"ensuite, montre le premier élément du décor à colorier, puis le pont dès qu'il est mérité",
			function()
				local _, goal = pick({ colored = 0, canColor = "ramp1" })
				T.expectEqual(goal, "ramp1")
				_, goal = pick({ colored = 0, canColor = "ramp1", bridgeReady = true })
				T.expectEqual(goal, "bridge")
			end
		)
	end)
end
