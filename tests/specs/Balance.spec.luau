-- Vérifie le simulateur d'équilibrage (tools/balance/) sur des cas calculables à la main, et garde les cibles de la
-- première heure : un réglage qui les casse fait échouer ce test.
return function(T, Loader)
	local loader = Loader.new()
	local config = loader:require("tools/balance/config")
	local field = loader:require("tools/balance/field")
	local career = loader:require("tools/balance/career")

	-- Cette méthode permet de poser une page sans joueur ni crayon lorsqu'on veut peindre un dessin précis.
	local function newPage()
		local g = field.new(config, config.profiles.robot, 1)
		g.pot = #config.pots
		for _, item in g.items do
			item.state = "alive"
		end
		return g
	end

	-- Cette méthode permet de donner à un personnage un dessin frais à finir, et de renvoyer l'encre gagnée.
	local function finish(g, id: string, byPlayer: boolean): number
		for _, character in config.characters do
			if character.id == id then
				field.join(g, character, 0)
			end
		end
		local item = g.items[#config.kinds.terrain]
		if byPlayer then
			field.paint(g, item, item.work - 1, "brush")
		else
			field.paint(g, item, item.work - 1, "scribble", g.troop[1])
		end
		local before = g.stats.ink
		field.paint(g, item, 1, "scribble", g.troop[1])
		return (g.stats.ink - before) / item.work
	end

	T.describe("Simulateur d'équilibrage : la page", function()
		T.it("paie double un dessin commencé par le joueur et fini par la troupe", function()
			T.expectNear(finish(newPage(), "zippy", true), 2)
		end)

		T.it("paie simple, sans coup, un dessin que le joueur n'a pas touché", function()
			local g = newPage()
			T.expectNear(finish(g, "zippy", false), 1)
			T.expectEqual(g.stats.coups, 0)
		end)

		T.it("Radin ajoute sa part au double", function()
			T.expectNear(finish(newPage(), "radin", true), 2 + config.coups.radin.extra)
		end)

		T.it("un coup n'en déclenche pas un autre", function()
			local g = newPage()
			finish(g, "krok", true)
			T.expectEqual(g.stats.coups, 1)
			T.expect(g.stats.pops > 1, "Krok n'a rien croqué")
		end)

		T.it("la page noire garde toujours deux lanternes", function()
			local g = newPage()
			g.zone = 2
			for _ = 1, 20 do
				field.layout(g)
				local count = 0
				for _, item in g.items do
					if item.kind and item.kind.name == "lanterne" then
						count += 1
					end
				end
				T.expect(count >= 2, `{count} lanterne(s)`)
			end
		end)
	end)

	T.describe("Simulateur d'équilibrage : prix et tirages", function()
		T.it("augmente toujours le prix des cases et des boulettes", function()
			for n = 3, config.cases.max do
				T.expect(career.caseCost(config, n) > career.caseCost(config, n - 1), "case " .. n)
			end
			T.expect(career.boulettePrice(config, 1, 3) > career.boulettePrice(config, 1, 2), "boulette")
		end)

		T.it("donne une aquarelle au plus tard à la douzième boulette", function()
			local book = { owned = {}, count = 0, pity = config.collection.pity - 1, opened = 0, surplus = 0 }
			-- Un tirage à zéro donne toujours un crayon : seule la garantie peut faire mieux
			local character = career.draw(config, book, function()
				return 0
			end, 1)
			T.expectEqual(character.rarity, 3)
			T.expectEqual(book.pity, 0)
		end)

		T.it("une boulette offerte donne un nouveau tant qu'il en reste", function()
			local book = { owned = {}, count = 0, pity = 0, opened = 0, surplus = 0 }
			local random = field.random(4)
			for index = 1, 14 do
				local _, isNew = career.draw(config, book, random, 1, "nouveau")
				T.expect(isNew, `boulette {index}`)
			end
		end)
	end)

	T.describe("Équilibrage : cibles de la première heure (joueur moyen, médiane de 7 parties)", function()
		local runs = {}
		for seed = 1, 7 do
			runs[seed] = career.play(field, config, "moyen", 1.3, seed)
		end
		-- Cette méthode permet de prendre la valeur du milieu lorsqu'on lit un nombre dans chaque partie.
		local function median(read): number
			local values = {}
			for _, run in runs do
				table.insert(values, read(run))
			end
			table.sort(values)
			return values[4]
		end
		-- Cette méthode permet de retrouver l'heure médiane d'un jalon, en minutes.
		local function at(label: string): number
			return median(function(run)
				for _, entry in run.log do
					if entry.label == label then
						return entry.time / 60
					end
				end
				return math.huge
			end)
		end

		T.it("Rouleau vers 40 min, Abysses vers 47 min", function()
			T.expect(math.abs(at("Rouleau") - 40) < 6, `Rouleau : {at("Rouleau")}`)
			T.expect(math.abs(at("Les Abysses") - 47) < 6, `Abysses : {at("Les Abysses")}`)
		end)

		T.it("7 cases à 60 min, ni plus ni moins", function()
			T.expect(at("case 7") < 60, `7e case : {at("case 7")}`)
			T.expect(at("case 8") > 60, `8e case : {at("case 8")}`)
		end)

		T.it("environ 5 min au plus sans achat ni nouveauté pendant la première heure", function()
			local wait = median(function(run)
				local last, longest = 0, 0
				for _, entry in run.log do
					longest = math.max(longest, math.min(entry.time, 3600) - last)
					if entry.time >= 3600 then
						break
					end
					last = entry.time
				end
				return longest / 60
			end)
			T.expect(wait < 5.5, `{wait} min`)
		end)

		T.it("rejoue la même partie avec la même graine", function()
			local again = career.play(field, config, "moyen", 1.3, 2)
			T.expectEqual(#again.log, #runs[2].log)
			T.expectEqual(again.earned, runs[2].earned)
		end)
	end)
end
