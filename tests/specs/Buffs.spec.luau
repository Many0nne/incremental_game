-- Les effets montrés au joueur : ce qui s'affiche selon ses attributs, et le contrat de chaque entrée (image, mots courts, attribut publié).
return function(T, Loader)
	local fs = require("@lune/fs")
	local loader = Loader.new()
	local ArtIds = loader:require("src/shared/ArtIds")
	local Balance = loader:require("src/shared/Balance")
	local Buffs = loader:require("src/shared/Buffs")
	local Layout = loader:require("src/shared/Layout")
	local Sim = loader:require("src/server/Sim")

	-- Cette méthode permet de lire les effets d'un joueur qui a ces attributs.
	local function read(attributes)
		return Buffs.read(function(name)
			return attributes[name]
		end)
	end

	T.describe("Effets du joueur", function()
		T.it("rien au départ, ni sauvegarde absente, ni effet fini", function()
			T.expectEqual(#read({}), 0)
			T.expectEqual(#read({ BeatLeft = 0, BeatStacks = 0, HasteLeft = 0, Loud = false }), 0)
		end)

		T.it("la boombox dit ses crans et son temps ; la pizza garde le même carré, avec son image", function()
			local party = read({ BeatLeft = 9, BeatStacks = 3 })
			T.expectEqual(#party, 1)
			T.expectEqual(party[1].stacks, 3)
			T.expectEqual(party[1].left, 9)
			T.expectEqual(party[1].lasts, Balance.beat.seconds)
			local pizza = read({ BeatLeft = 9, BeatStacks = 1, BeatSource = "truck" })
			T.expectEqual(#pizza, 1)
			T.expectEqual(pizza[1].id, party[1].id)
			T.expectEqual(pizza[1].name, "Pizza party")
			T.expectEqual(pizza[1].words, party[1].words)
			T.expect(pizza[1].icon ~= party[1].icon)
		end)

		T.it("le mur d'enceintes n'a pas de durée ; plusieurs effets gardent leur ordre", function()
			local list = read({ Loud = true, HasteLeft = 2, BeatLeft = 1, BeatStacks = 1 })
			T.expectEqual(#list, 3)
			local ranks = {}
			for rank, buff in Buffs.LIST do
				ranks[buff.id] = rank
			end
			for index = 2, #list do
				T.expect(ranks[list[index].id] > ranks[list[index - 1].id], list[index].id)
			end
			T.expectEqual(list[3].left, nil)
		end)

		T.it("les feuilles de Buvard : rien sans elles, puis combien il y en a", function()
			T.expectEqual(#read({ BuvardSheets = 0 }), 0)
			local list = read({ BuvardSheets = 3 })
			T.expectEqual(#list, 1)
			T.expectEqual(list[1].id, "sheets")
			T.expectEqual(list[1].stacks, 3)
		end)

		T.it("après un KO, le repos de la troupe se voit jusqu'à son réveil", function()
			local rest = read({ CrewRest = 8 })
			T.expectEqual(#rest, 1)
			T.expectEqual(rest[1].id, "rest")
			T.expectEqual(rest[1].lasts, Balance.health.rest)
			T.expectEqual(#read({ CrewRest = 0 }), 0)
		end)

		T.it("chaque entrée a son image, des mots courts, et un attribut que le serveur publie", function()
			-- Les achats en Robux ont leur propre liste d'attributs
			local server = fs.readFile("src/server/init.server.luau") .. fs.readFile("src/server/Purchases.luau")
			local seen = {}
			for _, buff in Buffs.LIST do
				T.expect(not seen[buff.id], buff.id)
				seen[buff.id] = true
				T.expect(buff.left or buff.on, `{buff.id} : aucun attribut ne l'allume`)
				T.expect((buff.left ~= nil) == (buff.lasts ~= nil), `{buff.id} : une durée va avec un temps restant`)
				for _, name in { buff.left or false, buff.on or false, buff.stacks or false, buff.from or false } do
					T.expect(
						not name or string.find(server, `\t{name} = `, 1, true),
						`{buff.id} : {name} n'est pas publié`
					)
				end
				local looks = { buff }
				for _, look in buff.looks or {} do
					table.insert(looks, look)
				end
				for _, look in looks do
					T.expect(not look.icon or ArtIds[look.icon], `{buff.id} : image {look.icon}`)
					T.expect(not look.name or #look.name <= 18, `{buff.id} : nom trop long`)
					T.expect(not look.words or #look.words <= 60, `{buff.id} : phrase trop longue`)
				end
			end
		end)

		T.it("le serveur dit d'où vient la fête, et si les enceintes portent jusqu'au joueur", function()
			local Perks = loader:require("src/server/Perks")
			local sim = Sim.new(function()
				return 0.5
			end)
			local player = sim:addPlayer(1)
			sim:addBeat(player, 0, 0, 1, "truck")
			T.expectEqual(player.beatSource, "truck")
			sim:addBeat(player, 0, 0, 1)
			T.expectEqual(player.beatSource, "")
			local wall = Layout.SCENERY[Layout.SCENERY_INDEX.speakers]
			T.expectEqual(Perks.isLoud(player, wall.x, wall.z), false, "au trait")
			player.scenery[Layout.SCENERY_INDEX.speakers].fill = 1
			T.expectEqual(Perks.isLoud(player, wall.x, wall.z), true)
			T.expectEqual(Perks.isLoud(player, 0, 0), false, "de la ville")
		end)
	end)
end
