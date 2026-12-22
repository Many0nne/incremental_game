local Bot = require("../lib/Bot")

-- Garde-fou du rythme : si un réglage de Balance casse l'accroche des deux premières minutes, ce test le dit.
return function(T, Loader)
	T.describe("Rythme (joueur simulé, 4 s d'hésitation par étape)", function()
		local log = Bot.play(Loader.new(), 20, { seed = 2, hesitation = 4 })

		T.it("premier retour à l'atelier avant 1 min, mais pas immédiat", function()
			T.expect(log.stats.firstReturnAt < 60, `{log.stats.firstReturnAt} s`)
			T.expect(log.stats.firstReturnAt > 15, `{log.stats.firstReturnAt} s`)
		end)

		T.it("premier achat avant 2 min", function()
			T.expect(log.stats.firstBuyAt < 120, `{log.stats.firstBuyAt} s`)
		end)

		T.it("jamais plus de 3 min entre deux achats avant le rouleau, obtenu en moins de 15 min", function()
			local last, roller = 0, nil
			for _, purchase in log.purchases do
				T.expect(purchase.at - last < 180, `{purchase.at - last} s avant {purchase.name}`)
				last = purchase.at
				if purchase.name == "Paint Roller" then
					roller = purchase.at
					break
				end
			end
			T.expect(roller ~= nil and roller < 900, `rouleau : {roller}`)
		end)

		T.it("la troupe pèse, le pinceau aussi", function()
			T.expect(log.troopShare > 0.3 and log.troopShare < 0.85, `{log.troopShare}`)
		end)
	end)
end
