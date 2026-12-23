-- Les griffonnages : de quoi peindre au milieu d'un grand dessin presque fini, sans rien cacher ni rien changer d'autre.
return function(T, Loader)
	local loader = Loader.new()
	local ArtMasks = loader:require("src/shared/ArtMasks")
	local Balance = loader:require("src/shared/Balance")
	local Drawings = loader:require("src/shared/Drawings")
	local Layout = loader:require("src/shared/Layout")
	local Page = loader:require("src/server/Page")
	local Sim = loader:require("src/server/Sim")

	local SIDE = Drawings.CLASS_SIZE.doodle

	-- Cette méthode permet d'obtenir un hasard reproductible.
	local function dice(seed: number)
		return function(): number
			seed = (seed * 1103515245 + 12345) % 2147483648
			return seed / 2147483648
		end
	end

	-- Cette méthode permet de préparer une page où seules les zones `open` du grand dessin restent à peindre, sans troupe.
	local function almostDone(id: string, open: { number }, seed: number)
		local sim = Sim.new(dice(seed))
		local player = sim:addPlayer(1)
		player.welcome = nil
		player.scribbles = {}
		player.wallet.PotTier = #Balance.pots
		player.page.big = id
		player.page:layout(0, 0, 0)
		for _ = 1, 90 do
			sim:step(1 / 30)
		end
		for zone = 1, Drawings.BIG_ZONES do
			if not table.find(open, zone) then
				sim:paint(player, Page.SLOTS + zone, 1e6, "brush")
			end
		end
		return sim, player
	end

	-- Cette méthode permet de lister les griffonnages visibles d'une page.
	local function doodles(page)
		local list = {}
		for index = Page.FIRST_DOODLE, #page.items do
			local item = page.items[index]
			if item.state == "alive" or item.state == "draw" then
				table.insert(list, item)
			end
		end
		return list
	end

	-- Cette méthode permet de vérifier qu'aucune vignette ne couvre une zone à peindre, ni une autre vignette, ni le bord.
	local function checkPlaces(page, label: string)
		local list = doodles(page)
		for at, item in list do
			local x, z = item.x - Layout.BIG.x, item.z - Layout.BIG.z
			local angle = math.rad(item.angle)
			T.expect(math.abs(x) + SIDE / 2 <= Drawings.BIG_SIZE.x / 2, `{label} : hors du grand dessin`)
			T.expect(math.abs(z) + SIDE / 2 <= Drawings.BIG_SIZE.z / 2, `{label} : hors du grand dessin`)
			for zone, spot in Drawings.BIG_ART[page.big].zones do
				local cells = ArtMasks[spot.image].cells
				local grid = math.sqrt(#cells)
				local isOpen = page.items[Page.SLOTS + zone].state == "alive"
				for cell = 1, if isOpen then #cells else 0 do
					if string.sub(cells, cell, cell) ~= "0" then
						local dx = spot.x + (((cell - 1) % grid + 0.5) / grid - 0.5) * spot.width - x
						local dz = spot.z + (((cell - 1) // grid + 0.5) / grid - 0.5) * spot.depth - z
						-- Dans le repère de la vignette, penchée
						local across = dx * math.cos(angle) - dz * math.sin(angle)
						local down = dx * math.sin(angle) + dz * math.cos(angle)
						T.expect(
							math.max(math.abs(across), math.abs(down)) > SIDE / 2,
							`{label} : une vignette couvre la zone {zone}`
						)
					end
				end
			end
			for other = at + 1, #list do
				local apart = math.max(math.abs(list[other].x - item.x), math.abs(list[other].z - item.z))
				T.expect(apart >= SIDE, `{label} : deux vignettes se recouvrent`)
			end
		end
		return #list
	end

	T.describe("Griffonnages", function()
		T.it("au milieu d'un grand dessin presque fini, il y a toujours de quoi peindre à portée", function()
			local worst = 0
			for _, id in Drawings.BIGS do
				for last = 1, Drawings.BIG_ZONES do
					local sim, player = almostDone(id, { last }, last)
					local stride, random = 0, dice(last * 7)
					local goalX, goalZ, run = 0, Layout.BIG.z, 0
					player.x, player.z = goalX, goalZ
					-- Le temps que le crayon arrive
					for _ = 1, 45 do
						sim:step(1 / 30)
					end
					-- Il erre sur le grand dessin 30 s et finit tout ce qu'il touche, sauf la dernière zone
					for step = 1, 900 do
						if stride == 0 then
							goalX = (random() * 2 - 1) * 24
							goalZ = Layout.BIG.z + (random() * 2 - 1) * 9
							stride = 60
						end
						stride -= 1
						player.x += math.clamp(goalX - player.x, -0.5, 0.5)
						player.z += math.clamp(goalZ - player.z, -0.5, 0.5)
						if step % 14 == 0 then
							for _, near in player.page:near(player.x, player.z - Balance.stroke.offset, 2.5) do
								if not player.page.items[near.index].zone then
									sim:paint(player, near.index, 4, "brush")
									break
								end
							end
						end
						sim:step(1 / 30)
						local isBlank = #player.page:near(player.x, player.z, Balance.page.handyDistance) == 0
						run = if isBlank then run + 1 / 30 else 0
						worst = math.max(worst, run)
						T.expect(run < 3, `{id}, zone {last} : {run} s en ({player.x}, {player.z})`)
					end
				end
			end
			print(string.format("  grand dessin presque fini : %.1f s au plus sans rien à portée", worst))
		end)

		T.it("jamais devant une zone à peindre, ni l'un sur l'autre, quel que soit l'ordre des zones", function()
			for _, id in Drawings.BIGS do
				local most = 0
				for seed = 1, 12 do
					local random = dice(seed * 13)
					local open = {}
					for zone = 1, Drawings.BIG_ZONES do
						open[zone] = zone
					end
					local sim, player = almostDone(id, open, seed)
					T.expectEqual(#doodles(player.page), 0, "aucune zone peinte")
					while #open > 1 do
						local zone = table.remove(open, math.floor(random() * #open) + 1) :: number
						sim:paint(player, Page.SLOTS + zone, 1e6, "brush")
						-- Une vignette posée ne bouge plus : une zone finie ne redevient jamais à peindre
						player.x = Layout.BIG.x + (random() * 2 - 1) * 25
						player.z = Layout.BIG.z + (random() * 2 - 1) * 12
						for _ = 1, 60 do
							sim:step(1 / 30)
						end
						most = math.max(most, checkPlaces(player.page, `{id}, graine {seed}, {#open} zones`))
					end
				end
				T.expect(most >= 3, `{id} : {most} griffonnages au plus`)
				T.expect(most <= Balance.page.doodle.most + 1, `{id} : {most} griffonnages`)
			end
		end)

		T.it("le visage reste dégagé tant que le joueur a autre chose à portée", function()
			for _, id in Drawings.BIGS do
				local face = Drawings.BIG_ART[id].face
				local spot = Drawings.BIG_ART[id].zones[face]
				for seed = 1, 8 do
					local last = if face == 1 then 3 else 1
					local sim, player = almostDone(id, { last }, seed)
					-- Tout en bas de la page, au milieu des petits dessins
					player.x, player.z = 0, 30
					for _ = 1, 300 do
						sim:step(1 / 30)
					end
					local list = doodles(player.page)
					T.expect(#list > 0, id)
					for _, item in list do
						local dx = math.abs(item.x - Layout.BIG.x - spot.x)
						local dz = math.abs(item.z - Layout.BIG.z - spot.z)
						T.expect(dx > SIDE / 2 or dz > SIDE / 2, `{id} : un griffonnage au milieu du visage`)
					end
				end
			end
		end)

		T.it("page tournée : leur encre est rendue, et la page suivante repart sans eux", function()
			local sim, player = almostDone("dragon", { 1 }, 3)
			player.x, player.z = 0, Layout.BIG.z
			for _ = 1, 150 do
				sim:step(1 / 30)
			end
			local list = doodles(player.page)
			T.expect(#list > 0)
			local item = list[1]
			sim:paint(player, item.index, 4, "brush")
			local before = player.wallet.Ink
			local zone = player.page.items[Page.SLOTS + 1]
			sim:paint(player, zone.index, 1e6, "brush")
			T.expectEqual(player.wallet.Ink - before, zone.work + 4)
			T.expectEqual(item.state, "gone")
			for _ = 1, 150 do
				sim:step(1 / 30)
			end
			T.expectEqual(player.page.number, 2)
			T.expectEqual(#player.page.items, Page.SLOTS + Drawings.BIG_ZONES)
		end)

		T.it("ni dessin à effet, ni dessin demandé par la quête en cours, qui reste servie", function()
			local seen = {}
			for seed = 1, 20 do
				local sim, player = almostDone("gorille", { 2 }, seed)
				-- La quête des skates
				player.quests.done = { sketRamp = true }
				player.quests.quest, player.quests.isAccepted = player.quests.list[2], true
				player.x, player.z = 0, Layout.BIG.z
				for _ = 1, 20 do
					for _ = 1, 45 do
						sim:step(1 / 30)
					end
					for _, item in doodles(player.page) do
						seen[item.kind] = (seen[item.kind] or 0) + 1
						T.expect(not Drawings.KINDS[item.kind].effect, item.kind)
						T.expect(item.kind ~= "skate", "skate")
						if item.state == "alive" then
							sim:paint(player, item.index, 1e6, "brush")
						end
					end
					T.expect((player.page:countKinds().skate or 0) >= 3, "les skates demandés sont sur la page")
				end
			end
			T.expect((seen.skull or 0) > 20 and (seen.eye or 0) > 20 and (seen.banana or 0) > 20)
		end)

		T.it("sous la pointe du pinceau, il passe devant les zones voisines", function()
			local sim, player = almostDone("roirat", { 8 }, 5)
			player.x, player.z = 0, Layout.BIG.z
			for _ = 1, 150 do
				sim:step(1 / 30)
			end
			for _, item in doodles(player.page) do
				if item.state == "alive" then
					T.expectEqual(player.page:near(item.x, item.z, 5)[1].index, item.index)
				end
			end
		end)
	end)
end
