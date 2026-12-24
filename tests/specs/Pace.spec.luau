local Bot = require("../lib/Bot")

-- Garde-fou du rythme : si un réglage de Balance casse l'accroche des premières minutes, sort des cibles du vrai jeu
-- (docs/design/equilibrage.md) ou laisse le joueur sans rien à peindre, ce test le dit. Le joueur simulé ne rate aucun
-- coup : il va plus vite qu'un humain, les durées visées sont donc des plafonds.
return function(T, Loader)
	T.describe("Rythme (joueur simulé, 4 s d'hésitation par étape)", function()
		local loader = Loader.new()
		local Balance = loader:require("src/shared/Balance")
		-- Temps passé à peindre sur chaque page : ni dialogues, ni boutiques, ni marche entre les lieux du monde
		local painting: { number } = { 0 }
		local log = Bot.play(loader, 40, {
			seed = 2,
			hesitation = 4,
			-- Le Rouleau se vend à la fête, qui demande neuf gribouillis : il ouvre des boulettes
			collect = true,
			onStep = function(_, player, mode, dt)
				local page = player.pagesTurned + 1
				-- Sur une page qui se tourne : au retour des quais, il peint un moment sur le quai, qui ne se tourne pas
				local counts = mode == "paint" and player.page.field.big ~= nil
				painting[page] = (painting[page] or 0) + (if counts then dt else 0)
			end,
		})
		local stats = log.stats
		-- Les mêmes joueurs sur cinq graines, pour ce qu'une seule partie ne dit pas
		local games = {}
		for seed = 1, 5 do
			games[seed] = if seed == 2
				then log
				else Bot.play(Loader.new(), 26, { seed = seed, hesitation = 4, collect = true })
		end

		T.it("le vrai jeu : aucun multiplicateur de test", function()
			T.expectEqual(Balance.testCoinMultiplier, 1)
		end)

		T.it("premier retour à l'atelier avant 1 min, mais pas immédiat", function()
			T.expect(stats.firstReturnAt < 60, `{stats.firstReturnAt} s`)
			T.expect(stats.firstReturnAt > 15, `{stats.firstReturnAt} s`)
		end)

		T.it("premier achat avant 2 min", function()
			T.expect(stats.firstBuyAt < 120, `{stats.firstBuyAt} s`)
		end)

		-- Une partie sur dix environ dépasse 5 min juste avant le rouleau, quel que soit le réglage : c'est la médiane qui juge
		T.it("jamais plus de 5 min entre deux achats avant le rouleau, dans une partie ordinaire", function()
			local waits = {}
			for _, game in games do
				local last, longest = 0, 0
				for _, purchase in game.purchases do
					longest = math.max(longest, purchase.at - last)
					last = purchase.at
					if purchase.name == "Paint Roller" then
						break
					end
				end
				table.insert(waits, longest)
			end
			table.sort(waits)
			T.expect(waits[3] < 300, `{waits[3]} s`)
			T.expect(waits[5] < 400, `{waits[5]} s au pire`)
		end)

		T.it("pinceau large avant 16 min, rouleau avant 40 min", function()
			local at = {}
			for _, purchase in log.purchases do
				at[purchase.name] = at[purchase.name] or purchase.at
			end
			local wide, roller = at["Wide Brush"], at["Paint Roller"]
			T.expect(wide ~= nil and wide < 16 * 60, `pinceau large : {wide}`)
			T.expect(roller ~= nil and roller < 40 * 60, `rouleau : {roller}`)
		end)

		T.it("la troupe pèse, le pinceau aussi", function()
			T.expect(log.troopShare > 0.3 and log.troopShare < 0.85, `{log.troopShare}`)
		end)

		-- Un joueur moyen est environ une fois et demie plus lent. Seule la peinture compte : dans un monde ouvert, la durée d'une page dépend surtout
		-- de ce qu'on fait entre-temps (jusqu'à 374 s pour la 2e, dont 168 à peindre)
		T.it("première page tournée avant 4 min, puis jamais plus de 200 s à peindre par page", function()
			-- Une partie sur dix environ, il part acheter juste avant de la finir, et la reprend après un tour ailleurs (430 s) : la médiane juge
			local first = {}
			for _, game in games do
				table.insert(first, game.stats.pageTurns[1] or math.huge)
			end
			table.sort(first)
			T.expect(first[3] < 240, `{first[3]} s`)
			for index = 1, #stats.pageTurns do
				T.expect(painting[index] < 200, `page {index} : {painting[index]} s`)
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
