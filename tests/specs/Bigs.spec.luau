-- Les grands dessins : lequel arrive, à travail égal, partout où on les voit, et leur moment.
return function(T, Loader)
	local loader = Loader.new()
	local ArtIds = loader:require("src/shared/ArtIds")
	local ArtMasks = loader:require("src/shared/ArtMasks")
	local Balance = loader:require("src/shared/Balance")
	local Drawings = loader:require("src/shared/Drawings")
	local Fields = loader:require("src/shared/Fields")
	local Layout = loader:require("src/shared/Layout")
	local Brush = loader:require("src/server/Brush")
	local Page = loader:require("src/server/Page")
	local SaveFormat = loader:require("src/server/SaveFormat")
	local Sim = loader:require("src/server/Sim")

	-- Ceux du Parc : le tyrannosaure n'y vient jamais
	local TOWN = Fields.LIST[1].bigs

	-- Cette méthode permet d'obtenir un hasard reproductible.
	local function dice(seed: number)
		return function(): number
			seed = (seed * 1103515245 + 12345) % 2147483648
			return seed / 2147483648
		end
	end

	-- Cette méthode permet de finir le grand dessin ; `wait` : jusqu'à l'arrivée de la page suivante.
	local function turnPage(sim, player, wait: boolean?)
		for index = Page.SLOTS + 1, Page.SLOTS + Drawings.BIG_ZONES do
			sim:paint(player, index, 1e6, "brush")
		end
		for _ = 1, if wait then 150 else 0 do
			sim:step(1 / 30)
		end
	end

	-- Cette méthode permet d'enregistrer un joueur puis de le faire revenir dans une partie neuve.
	local function rejoin(data, seed: number)
		local progress, _, repairs = SaveFormat.read(data)
		local sim = Sim.new(dice(seed))
		local player = sim:addPlayer(1)
		SaveFormat.restore(sim, player, progress)
		return player, repairs
	end

	T.describe("Choix du grand dessin", function()
		T.it("page 1 : le dragon ; puis les jamais finis d'abord ; puis jamais deux fois le même de suite", function()
			for seed = 1, 20 do
				local sim = Sim.new(dice(seed))
				local player = sim:addPlayer(1)
				T.expectEqual(player.page.big, "dragon")
				local seen, count = {}, {}
				for page = 1, 30 do
					local big = player.page.big
					T.expect(big ~= seen[page - 1], `graine {seed}, page {page} : {big} deux fois de suite`)
					T.expectEqual(player.page.items[Page.SLOTS + 1].kind, big)
					seen[page] = big
					count[big] = (count[big] or 0) + 1
					if page == #TOWN then
						for _, id in TOWN do
							T.expectEqual(count[id], 1, `graine {seed} : {id} dans les {page} premières pages`)
						end
					end
					turnPage(sim, player, true)
				end
				T.expectEqual(count.tyranno, nil, "le tyrannosaure ne quitte pas sa colline")
				for _, id in TOWN do
					T.expect(count[id] >= 5, `graine {seed} : {id} vu {count[id]} fois sur 30`)
				end
			end
		end)

		T.it("un joueur qui a déjà des affiches voit d'abord celui qui lui manque", function()
			for seed = 1, 20 do
				local random = dice(seed)
				T.expectEqual(Page.pickBig({ dragon = true, gorille = true }, "dragon", random), "roirat")
				T.expectEqual(Page.pickBig({ dragon = true, roirat = true }, "roirat", random), "gorille")
			end
		end)

		T.it("chaque nouveau grand dessin colle son affiche, une seule fois", function()
			local sim = Sim.new(dice(3))
			local player = sim:addPlayer(1)
			local posters, turns = {}, {}
			for _ = 1, 7 do
				turnPage(sim, player, true)
				for _, event in sim:drainEvents() do
					if event.type == "poster" then
						table.insert(posters, event.id)
					elseif event.type == "turn" then
						table.insert(turns, event.big)
					end
				end
			end
			T.expectEqual(#posters, #TOWN)
			T.expectEqual(table.concat(posters, ","), table.concat(turns, ",", 1, #TOWN))
		end)
	end)

	T.describe("Le léviathan du récif", function()
		T.it("chez lui d'abord, et nulle part ailleurs ; sa page se peint et se tourne", function()
			local reef = Fields.find("reef")
			T.expectEqual(Page.pickBig({}, "gorille", dice(3), reef), "leviathan")
			T.expectEqual(Drawings.BIG_ART.leviathan.title, "LEVIATHAN")
			for _, field in Fields.LIST do
				T.expectEqual(field.big ~= nil and Page.offers(field, "leviathan"), field.id == "reef", field.id)
			end
			for _, id in reef.bigs do
				T.expect(Drawings.BIG_ART[id], id)
			end
			local page = Page.new(dice(4), reef)
			T.expectEqual(page.big, "leviathan")
			local x, z = loader:require("src/server/Doodles").find(page, function()
				return 100
			end, reef.x, reef.z, true)
			T.expectEqual(x, nil, "aucune zone finie : pas de griffonnage")
			T.expectEqual(z, nil)
		end)
	end)

	T.describe("Le tyrannosaure de la Grande Prairie", function()
		local hill = Fields.find("hill")

		T.it(
			"il n'est qu'à elle ; il y est d'abord, puis presque toujours, et les autres y passent parfois",
			function()
				for _, field in Fields.LIST do
					T.expectEqual(field.big ~= nil and Page.offers(field, "tyranno"), field.id == "hill", field.id)
				end
				local random, count, total = dice(11), {}, 3000
				local finished, big = {}, Page.pickBig({}, "gorille", dice(3), hill)
				T.expectEqual(big, "tyranno")
				for _ = 1, total do
					local after = Page.pickBig(finished, big, random, hill)
					T.expect(big == "tyranno" or after == "tyranno", "un invité ne reste jamais")
					finished[big] = true
					big = after
					count[big] = (count[big] or 0) + 1
				end
				local share = count.tyranno / total
				print(string.format("  Grande Prairie : tyrannosaure %.0f %% des pages", share * 100))
				T.expect(share > 0.68 and share < 0.82, `{share}`)
				for _, id in TOWN do
					T.expect(count[id] / total > 0.05, `{id} : {count[id]}`)
				end
			end
		)

		T.it("dans une partie : il attend sur la colline, son affiche se garde, et on le retrouve au retour", function()
			local sim = Sim.new(dice(5))
			local player = sim:addPlayer(1)
			for _ = 1, 30 * 20 do
				sim:step(1 / 30)
			end
			T.expect(player.isWorldOpen)
			T.expectEqual(player.pages.hill.big, "tyranno")
			T.expect(player.pages.bigtop.big ~= "tyranno")
			player.posters.tyranno = true
			local back, repairs = rejoin(SaveFormat.write({ scenery = {} }, player), 9)
			T.expectEqual(#repairs, 0)
			T.expect(back.posters.tyranno)
			T.expectEqual(back.savedPages.hill.big, "tyranno")
		end)

		T.it("une sauvegarde qui le mettrait au Parc n'y pose que ceux du Parc", function()
			local data = { version = 3, pagesTurned = 2, pages = { first = { turned = 2, big = "tyranno" } } }
			local back = rejoin(data, 4)
			T.expect(table.find(TOWN, back.page.big) ~= nil, back.page.big)
		end)

		T.it(
			"fond de la mer fermé : aucune page ouverte ne sort le léviathan, même à qui a fini tous les autres",
			function()
				for _, field in Fields.LIST do
					-- Sans liste, une page puiserait dans tout le catalogue
					T.expect(
						not field.big or field.bigs ~= nil,
						`{field.id} ne dit pas quels grands dessins elle propose`
					)
					if field.big and field.zone ~= "deep" then
						local random, finished, big =
							dice(7), { dragon = true, roirat = true, gorille = true, tyranno = true }, "dragon"
						for _ = 1, 500 do
							big = Page.pickBig(finished, big, random, field)
							T.expect(big ~= "leviathan", field.id)
						end
					end
				end
				-- Dans une partie, toutes les autres zones ouvertes ; puis d'une sauvegarde qui le mettrait partout
				local pages = {}
				for _, field in Fields.LIST do
					pages[field.id] = { turned = 2, big = "leviathan" }
				end
				for seed = 1, 5 do
					local data = { version = 3, pagesTurned = 2, pages = pages }
					local progress = SaveFormat.read(data)
					for _, isBack in { false, true } do
						local sim = Sim.new(dice(seed))
						local player = sim:addPlayer(1)
						for _, id in { "dragon", "roirat", "gorille", "tyranno" } do
							player.posters[id] = true
						end
						if isBack then
							SaveFormat.restore(sim, player, progress)
						end
						for _, id in { "docks", "fair", "hill" } do
							player.zones[id] = true
						end
						for _ = 1, 30 * 20 do
							sim:step(1 / 30)
						end
						T.expect(player.isWorldOpen and player.pages.hill ~= nil)
						for id, page in player.pages do
							T.expect(page.field.zone == "deep" or page.big ~= "leviathan", `{id}, graine {seed}`)
						end
					end
				end
			end
		)

		T.it("le mur a un cadre pour chacun", function()
			T.expect(Layout.WALL.slots >= #Drawings.BIGS)
		end)

		T.it("quatre cadres tant que le fond de la mer est fermé, cinq ensuite, sur le même mur", function()
			local Stage = require("../lib/Stage")
			local stage: any = Stage.new({ Zones = "downtown,hill" }, 1280, 720, { "Audio", "Effects" })
			local WallView = stage.loader:require("src/client/WallView")
			WallView.start()
			local wall = stage.world:FindFirstChild("Wall")
			-- Cette méthode permet de relever ce qui est accroché : cadres vides et affiches, du bord gauche au bord droit.
			local function hung()
				local list = {}
				for _, part in wall:GetChildren() do
					if part.Name == "Empty" or string.find(part.Name, "^Poster_") then
						table.insert(list, part)
					end
				end
				table.sort(list, function(a, b)
					return a.Position.X < b.Position.X
				end)
				local first, last = list[1], list[#list]
				return list, first.Position.X - first.Size.X / 2, last.Position.X + last.Size.X / 2
			end
			local list, left, right = hung()
			T.expectEqual(#list, 4)
			T.expectNear(list[1].Size.X, 10.2, 0.01, "la taille d'avant")
			stage.player:SetAttribute("Posters", "dragon,leviathan")
			WallView.refresh()
			list = hung()
			T.expectEqual(list[1].Name, "Poster_dragon")
			T.expectNear(list[1].Size.X, 11, 0.01, "la taille d'avant")
			T.expectEqual(list[4].Name, "Empty")

			stage.player:SetAttribute("Zones", "downtown,hill,deep")
			WallView.refresh()
			for _ = 1, 60 * 5 do
				WallView.step(1 / 60)
			end
			local after, from, to = hung()
			T.expectEqual(#after, 5)
			T.expectEqual(after[1].Name, "Poster_dragon")
			T.expectEqual(after[5].Name, "Poster_leviathan")
			T.expect(from >= left - 0.5 and to <= right + 0.5, `{from} à {to}, contre {left} à {right}`)
			for index = 2, 5 do
				local gap = after[index].Position.X - after[index - 1].Position.X
				T.expect(gap > (after[index].Size.X + after[index - 1].Size.X) / 2, `{index} sur son voisin`)
			end
		end)
	end)

	T.describe("Sauvegarde du grand dessin", function()
		T.it("on revient devant le même, et la suite s'enchaîne", function()
			local sim = Sim.new(dice(5))
			local player = sim:addPlayer(1)
			turnPage(sim, player, true)
			local big = player.page.big
			T.expect(big ~= "dragon")
			local back, repairs = rejoin(SaveFormat.write({ scenery = {} }, player), 9)
			T.expectEqual(#repairs, 0)
			T.expectEqual(back.page.big, big)
			T.expectEqual(back.page.items[Page.SLOTS + 1].kind, big)
		end)

		T.it("parti pendant que la page se tourne : il ne refait pas celui qu'il vient de finir", function()
			local sim = Sim.new(dice(5))
			local player = sim:addPlayer(1)
			turnPage(sim, player)
			T.expect(player.page.turnAt ~= nil)
			local back = rejoin(SaveFormat.write({ scenery = {} }, player), 9)
			T.expect(back.page.big ~= "dragon")
			T.expectEqual(back.page.big, player.page.nextBig)
		end)

		T.it("sauvegarde d'avant : rien n'est perdu, l'affiche du dragon reste, un nouveau dessin l'attend", function()
			local old =
				{ version = 1, coins = 740, ink = 12, pagesTurned = 9, posters = { dragon = true }, scenery = {} }
			for _, posters in { old.posters, false } do
				old.posters = posters or nil
				local back, repairs = rejoin(old, 4)
				T.expectEqual(#repairs, 0)
				T.expectEqual(back.wallet.Coins, 740)
				T.expectEqual(back.pagesTurned, 9)
				T.expect(back.posters.dragon)
				T.expectEqual(back.page.big, "roirat")
			end
		end)

		T.it("un grand dessin inconnu ou abîmé ne bloque pas le joueur", function()
			local back, repairs = rejoin({ version = 1, pagesTurned = 2, big = "kraken" }, 4)
			T.expectEqual(#repairs, 0)
			T.expect(Drawings.BIG_ART[back.page.big] ~= nil)
			back, repairs = rejoin({ version = 1, pagesTurned = 2, big = 7 }, 4)
			T.expectEqual(repairs[1], "pages.first.big")
			T.expect(Drawings.BIG_ART[back.page.big] ~= nil)
		end)
	end)

	T.describe("Grands dessins, à égalité", function()
		T.it("même nombre de zones, mêmes tailles d'image, tout est relevé", function()
			T.expect(table.find(Drawings.BIGS, Drawings.FIRST_BIG) ~= nil)
			for _, id in Drawings.BIGS do
				local art = Drawings.BIG_ART[id]
				T.expectEqual(#art.zones, Drawings.BIG_ZONES, id)
				for _, image in { art.line, art.fill } do
					T.expectEqual(ArtIds[image].width / ArtIds[image].height, 2, image)
				end
				T.expect(ArtMasks[art.fill] ~= nil, art.fill)
				for _, zone in art.zones do
					T.expect(ArtMasks[zone.image] ~= nil, zone.image)
				end
			end
		end)

		T.it("le petit pinceau peint une zone presque partout où elle est dessinée", function()
			for _, id in Drawings.BIGS do
				local page = Page.new(dice(1))
				page.big = id
				page:layout(0, 0, 0)
				for zone, spot in Drawings.BIG_ART[id].zones do
					local cells, item = ArtMasks[spot.image].cells, page.items[Page.SLOTS + zone]
					local grid, reached, total = math.sqrt(#cells), 0, 0
					for cell = 1, #cells do
						local weight = tonumber(string.sub(cells, cell, cell), 16) :: number
						local x = Layout.BIG.x + spot.x + (((cell - 1) % grid + 0.5) / grid - 0.5) * spot.width
						local z = Layout.BIG.z + spot.z + (((cell - 1) // grid + 0.5) / grid - 0.5) * spot.depth
						total += weight
						reached += if Page.distance(item, x, z) <= Balance.brushes[1].reach then weight else 0
					end
					T.expect(reached / total >= 0.85, `{id} zone {zone} : {reached / total}`)
				end
			end
		end)

		T.it("le rouleau touche aussi une zone par ses points ajoutés", function()
			local page = Page.new(dice(1))
			page.big = "roirat"
			page:layout(0, 0, 0)
			local tested = 0
			for zone, spot in Drawings.BIG_ART.roirat.zones do
				for _, touch in spot.touch do
					local x, z = Layout.BIG.x + touch.x, Layout.BIG.z + touch.z + Balance.stroke.offset
					T.expect(table.find(Brush.targets(page, 3, x, z, 0, -1), Page.SLOTS + zone), `zone {zone}`)
					tested += 1
				end
			end
			T.expect(tested > 0)
		end)
	end)

	T.describe("Moment des grands dessins", function()
		local BigMoves = loader:require("src/client/BigMoves")

		T.it("chacun a le sien, il tient dans le lever de la page et reste sous 2 s", function()
			T.expect(Balance.page.riseSeconds + 0.25 <= 2)
			for _, id in Drawings.BIGS do
				local move = BigMoves.MOVES[id]
				T.expect(move ~= nil, id)
				local last = 0
				for _, cue in move.cues do
					T.expect(cue.at > last, `{id} : temps forts dans l'ordre`)
					last = cue.at
				end
				T.expect(BigMoves.START + last < Balance.page.riseSeconds, id)
			end
		end)

		T.it("chaque membre a sa pose à tout instant, et ne quitte pas le corps", function()
			for id, move in BigMoves.MOVES do
				local moved = 0
				for step = 0, 40 do
					local act = move.pose(step / 30)
					T.expect(math.abs(act.roll) < 0.25 and act.lift >= 0 and act.lift < 4, `{id} à {step}`)
					T.expect(math.abs(act.slide or 0) <= 6, `{id} à {step} : il glisse hors du cadre`)
					for zone, pivot in move.pieces do
						local own = act.zones[zone]
						T.expect(own ~= nil, `{id} zone {zone}`)
						-- Le pivot est l'attache : c'est lui qui dit de combien le membre se décolle
						local x, y = BigMoves.place(pivot, pivot, own)
						T.expect(math.abs(x - pivot.x) <= 20 and math.abs(y - pivot.y) <= 75, `{id} zone {zone}`)
						moved = math.max(moved, math.abs(own.turn), math.abs(y - pivot.y))
					end
				end
				T.expect(moved > 10, `{id} ne bouge presque pas`)
			end
		end)
	end)

	T.describe("Banane et chat", function()
		T.it("tirés comme les autres, sans changer la part des dessins à effet", function()
			local count, effects, total = {}, 0, 0
			local redrawn, redraws = 0, 0
			for seed = 1, 200 do
				local page = Page.new(dice(seed * 31))
				for index = 1, Page.SLOTS do
					local kind = page.items[index].kind
					count[kind] = (count[kind] or 0) + 1
					effects += if Drawings.KINDS[kind].effect then 1 else 0
					total += 1
				end
				-- Puis au fil du jeu : le crayon retrace des emplacements au hasard
				for _ = 1, 60 do
					local item = page.items[math.floor(page.random() * Page.SLOTS) + 1]
					item.state = "rest"
					item.kind = page:pickKind(item.class, item.kind)
					item.state = "alive"
					redrawn += if Drawings.KINDS[item.kind].effect then 1 else 0
					redraws += 1
				end
			end
			print(
				string.format(
					"  part des dessins à effet : %.1f %% | par page : banane %.2f, chat %.2f, boombox %.2f, bombe %.2f, skate %.2f",
					effects / total * 100,
					count.banana / 200,
					count.cat / 200,
					count.boombox / 200,
					count.spray / 200,
					count.skate / 200
				)
			)
			T.expect(count.banana > 200 and count.cat > 200)
			-- 24,9 % avant l'arrivée de la banane et du chat, à l'arrivée d'une page comme au fil du jeu
			T.expectNear(effects / total, 0.249, 0.015, "à l'arrivée")
			T.expectNear(redrawn / redraws, 0.249, 0.015, "au fil du jeu")
		end)
	end)
end
