local Bot = require("../lib/Bot")

-- Garde-fou du rythme : si un réglage de Balance casse l'accroche des premières minutes, ou laisse le joueur sans rien à
-- peindre, ce test le dit.
return function(T, Loader)
	T.describe("Rythme (joueur simulé, 4 s d'hésitation par étape)", function()
		local log = Bot.play(Loader.new(), 15, { seed = 2, hesitation = 4 })
		local stats = log.stats

		T.it("premier retour à l'atelier avant 1 min, mais pas immédiat", function()
			T.expect(stats.firstReturnAt < 60, `{stats.firstReturnAt} s`)
			T.expect(stats.firstReturnAt > 15, `{stats.firstReturnAt} s`)
		end)

		T.it("premier achat avant 2 min", function()
			T.expect(stats.firstBuyAt < 120, `{stats.firstBuyAt} s`)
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

		T.it("première page tournée avant 4 min, puis jamais plus de 3 min par page", function()
			T.expect(stats.pageTurns[1] ~= nil and stats.pageTurns[1] < 240, `{stats.pageTurns[1]} s`)
			for index = 2, #stats.pageTurns do
				local wait = stats.pageTurns[index] - stats.pageTurns[index - 1]
				T.expect(wait < 180, `page {index} : {wait} s`)
			end
		end)

		T.it(
			"toujours assez à peindre : hors page qui tourne, moins de 6 % du temps sans dessin à portée",
			function()
				local share = (stats.blank - stats.turning) / stats.onPage
				T.expect(share < 0.06, `{share * 100} %`)
				T.expect(stats.blankLongest < 5, `{stats.blankLongest} s d'affilée`)
			end
		)
	end)

	T.describe("Rythme (tout l'équipement, sans trajets)", function()
		T.it("la meilleure troupe du prototype ne vide pas la page", function()
			local stats = Bot.play(Loader.new(), 10, { seed = 4, maxed = true }).stats
			local share = (stats.blank - stats.turning) / stats.onPage
			T.expect(share < 0.08, `{share * 100} %`)
			T.expect(stats.blankLongest < 5, `{stats.blankLongest} s d'affilée`)
		end)
	end)
end
