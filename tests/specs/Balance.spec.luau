-- Vérifie les règles du simulateur d'équilibrage (tools/balance/) sur des cas calculables à la main.
return function(T, Loader)
	local loader = Loader.new()
	local config = loader:require("tools/balance/config")
	local sim = loader:require("tools/balance/sim")
	local plain = { aim = 1, bubble = { 0, 0, 0 }, quest = 1, glitter = 0, stop = 0 }

	T.describe("Simulateur d'équilibrage", function()
		T.it("double les fleurs touchées puis finies par la troupe", function()
			-- 2,5 fleurs touchées/s, 1 couche chacune ; la troupe finit 1 fleur de 2 couches par seconde
			local state = { count = 1, power = 1, brush = 1, notch = 0, pot = 1 }
			T.expectNear(sim.rates(config, state, plain).ink, 2.5 + 1 + 2)
		end)

		T.it("ne double rien quand le pinceau finit seul la fleur", function()
			local state = { count = 1, power = 1, brush = 6, notch = 0, pot = 1 }
			T.expectEqual(sim.rates(config, state, plain).freshShare, 0)
		end)

		T.it("ouvre la page au bon nombre de gribouillis", function()
			T.expectEqual(sim.pageFor(config, 4).name, "Brouillon")
			T.expectEqual(sim.pageFor(config, 5).name, "Cahier à carreaux")
		end)

		T.it("augmente toujours le prix des cases", function()
			for n = 3, config.troopMax do
				T.expect(sim.slotCost(config, n) > sim.slotCost(config, n - 1), "case " .. n)
			end
		end)

		T.it("rejoue la même partie avec la même graine", function()
			local a = sim.play(config, "actif", 2, 3)
			local b = sim.play(config, "actif", 2, 3)
			T.expectEqual(#a.log, #b.log)
			T.expectEqual(a.coins, b.coins)
		end)
	end)
end
