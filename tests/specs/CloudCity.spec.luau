-- La cité du ciel au complet (docs/design/ciel.md) : les petites maisons, la Cloud Shop, les cachettes de la chambre, le toboggan géant, l'orage à l'écran et le
-- panneau d'essai du haut du château.
local roblox = require("@lune/roblox")

local Client = require("../lib/Client")
local Deep = require("../lib/Deep")

return function(T, _Loader)
	local V = roblox.Vector3.new

	-- Cette méthode permet de créer une partie avec la cité, et un joueur dont le château a `floors` étages.
	local function setup(floors: number)
		local loader = Deep.sky()
		local sim = loader:require("src/server/Sim").new(function()
			return 0.5
		end)
		local player = sim:addPlayer(1)
		player.zones.sky = true
		player.city.bean = { floors = 3, spent = 0 }
		player.city.castle = { floors = floors, spent = 0 }
		return loader, sim, player
	end

	T.describe("Les petites maisons", function()
		T.it("vingt-six, chacune sur une île, loin des pages, des murs et des chemins", function()
			local loader = Deep.sky()
			local Sky, Layout = loader:require("src/shared/Sky"), loader:require("src/shared/Layout")
			local Castle = loader:require("src/shared/Castle")
			T.expectEqual(#Sky.HOUSES, 26)
			local counts = {}
			for _, house in Sky.HOUSES do
				local name = `{house.by} {house.floor} en {house.x}, {house.z}`
				counts[`{house.by}{house.floor}`] = (counts[`{house.by}{house.floor}`] or 0) + 1
				T.expectEqual(Layout.floorAt(house.x, house.z), Sky.Y, name)
				local isOnIsland = false
				for _, island in Sky.ISLANDS do
					isOnIsland = isOnIsland
						or math.abs(house.x - island.x) <= island.halfX - 3
							and math.abs(house.z - island.z) <= island.halfZ - 3
				end
				T.expect(isOnIsland, name .. " : au bord du vide")
				for _, page in Sky.PAGES do
					local isApart = math.abs(house.x - page.x) > page.halfX + 4.5
						or math.abs(house.z - page.z) > page.halfZ + 2
					T.expect(isApart, `{name} : sur la page {page.id}`)
				end
				for _, own in Castle.solids() do
					local isApart = house.x + 4.5 < own.minX
						or house.x - 4.5 > own.maxX
						or house.z < own.minZ - 1
						or house.z > own.maxZ + 1
					T.expect(isApart, name .. " : dans un mur")
				end
				for id, spot in
					{ vat = Sky.VAT, slide = Sky.SLIDE, plane = Sky.PLANE, start = { x = 12, z = -518, radius = 4 } }
				do
					local far = math.sqrt((house.x - spot.x) ^ 2 + (house.z - spot.z) ^ 2)
					T.expect(far > spot.radius + 4.5, `{name} : sur {id}`)
				end
				for id, site in Sky.SITES do
					local far = math.sqrt((house.x - site.x) ^ 2 + (house.z - site.z) ^ 2)
					T.expect(far > site.body + 6, `{name} : contre {id}`)
				end
			end
			-- Cinq par étage du moulin, deux par étage du château, une par étage du phare et du beffroi
			T.expectEqual(counts.mill1, 5)
			T.expectEqual(counts.mill2, 5)
			for storey = 1, 6 do
				T.expectEqual(counts[`castle{storey}`], 2)
			end
			T.expect(counts.light1 == 1 and counts.light2 == 1 and counts.bell1 == 1 and counts.bell2 == 1)
		end)
	end)

	T.describe("La Cloud Shop", function()
		T.it("elle n'existe qu'avec la cité ; hors d'elle, aucun article ni prix ne change", function()
			local plain, sky = Deep.new(), Deep.sky()
			local before, after = plain:require("src/shared/Balance"), sky:require("src/shared/Balance")
			T.expectEqual(#after.pots, #before.pots + 2)
			T.expectEqual(#after.brushes, #before.brushes + 1)
			T.expectEqual(plain:require("src/shared/Layout").SHOPS.cloud, nil)
			local old, new = plain:require("src/shared/Upgrades"), sky:require("src/shared/Upgrades")
			-- Les crans de chaque pinceau d'avant gardent leur prix
			for brush = 1, #before.brushes do
				for notch = 0, before.notches.count - 1 do
					-- Cette méthode permet d'imiter un joueur qui tient ce pinceau, à ce cran.
					local function tierOf(kind: string): number
						return if kind == "brush" then brush elseif kind == "notch" then notch else 1
					end
					T.expectEqual(new.next("notch", tierOf).price, old.next("notch", tierOf).price)
				end
			end
		end)

		T.it("on y achète à l'étage 3, une fois peint, et jamais avant", function()
			for _, floors in { 2, 3 } do
				local loader, sim, player = setup(floors)
				local shop = loader:require("src/shared/CloudShop").PLACE
				player.wallet.PotTier, player.wallet.BrushTier, player.wallet.Coins = 9, 4, 1e7
				player.x, player.z = shop.counter.x, shop.counter.z
				local ok, reason = sim:buy(1, "pot", 10)
				if floors == 3 then
					T.expect(ok, reason)
					T.expect(sim:buy(1, "brush", 5))
					T.expect(sim:buy(1, "pot", 11))
					T.expectEqual(player.wallet.PotTier, 11)
					-- Le rouleau n'a pas de crans : rien d'autre à vendre
					T.expect(not sim:buy(1, "notch"))
				else
					T.expectEqual(reason, "closed")
				end
			end
		end)

		T.it("ses articles tiennent sur leur planche, dans la salle, et la caméra ne sort pas du château", function()
			local loader = Deep.sky()
			local Shelves, Sky = loader:require("src/shared/Shelves"), loader:require("src/shared/Sky")
			local last = -math.huge
			for _, article in { { "pot", 10 }, { "brush", 5 }, { "pot", 11 } } do
				local place = Shelves.place("cloud", article[1], article[2])
				local board = Shelves.BOARDS.cloud[1]
				T.expect(math.abs(place.x) + place.wide / 2 <= board.wide / 2 + 0.6, `{article[1]} dépasse`)
				T.expect(place.x - place.wide / 2 > last - 0.3, `{article[1]} sur son voisin`)
				last = place.x + place.wide / 2
				local eye = Shelves.view("cloud", article[1], article[2], 70, 2).Position
				T.expectEqual(Sky.storeyAt(eye.X, eye.Z), 3)
				T.expect(eye.Y > 117)
			end
		end)
	end)

	T.describe("Les cachettes de la chambre", function()
		T.it("aucune avant l'étage 4, les trois ensuite, et leur prix est celui du ciel", function()
			for _, floors in { 3, 4 } do
				local loader, sim, player = setup(floors)
				local Clips = loader:require("src/shared/Clips")
				T.expectEqual(Clips.coins.sky, 2000)
				-- Un joueur au loin, vingt minutes : tout se garnit, une place à la fois
				player.x, player.z = 0, 90
				player.zones = { sky = true }
				local seen = {}
				local Rules = loader:require("src/server/Clips")
				for _ = 1, 1200 do
					Rules.step(sim, player, 1)
					for id, left in player.clips.spots do
						if left <= 0 and Clips.BY_ID[id].zone == "sky" then
							seen[id] = true
						end
					end
				end
				local count = 0
				for id in seen do
					count += 1
					T.expectEqual(Clips.BY_ID[id].storey, 4)
				end
				T.expectEqual(count, if floors == 4 then 3 else 0)
			end
		end)
	end)

	T.describe("Le toboggan géant", function()
		T.it("fermé tant que le château n'est pas fini ; ensuite, il mène à côté de la cuve", function()
			for _, floors in { 5, 6 } do
				local loader, sim, player = setup(floors)
				local Sky, Lift = loader:require("src/shared/Sky"), loader:require("src/shared/Lift")
				player.x, player.z, player.y = Sky.TOP.x, Sky.TOP.z, nil
				local ok, reason = loader:require("src/server/City").lift(sim, 1, "top")
				T.expectEqual(ok, floors == 6, reason)
				local to = Lift.landing("top", 1)
				T.expectEqual(loader:require("src/shared/Layout").floorAt(to.X, to.Z), Sky.Y)
				local far = math.sqrt((to.X - Sky.VAT.x) ^ 2 + (to.Z - Sky.VAT.z) ^ 2)
				T.expect(far > Sky.VAT.radius and far < Sky.VAT.radius + 10, `à {far} studs de la cuve`)
			end
		end)

		T.it("il passe au-dessus des murs, jamais dedans, et ne fait aucun saut", function()
			local loader = Deep.sky()
			local Lift, Castle = loader:require("src/shared/Lift"), loader:require("src/shared/Castle")
			local last = nil
			for step = 0, 400 do
				local at = Lift.slide(step / 400)
				for _, piece in Castle.PIECES do
					local own = piece.box
					if piece.kind == "wall" or piece.kind == "tower" or piece.kind == "step" then
						-- Demi-largeur de la rigole
						local isIn = at.X + 5.5 > own.minX
							and at.X - 5.5 < own.maxX
							and at.Z > own.minZ
							and at.Z < own.maxZ
							and at.Y < own.maxY + (if piece.kind == "tower" then 6 else 0)
						T.expect(not isIn or step < 4, `{piece.id} : traversé en {at}`)
					end
				end
				if last then
					T.expect((at - last).Magnitude < 4, `saut en {at}`)
				end
				last = at
			end
			local from = V(33, 155, -958)
			local to = Lift.landing("top", 1) + V(0, 3, 0)
			T.expectNear((Lift.at("top", from, to, 0) - from).Magnitude, 0, 1e-3)
			T.expectNear((Lift.at("top", from, to, 1) - to).Magnitude, 0, 1e-2)
		end)
	end)

	T.describe("L'orage à l'écran", function()
		T.it("en approchant sur la route, ses yeux et sa bouche passent sous la barre du haut", function()
			local player = Client.newPlayer(1, "Moi", {})
			local loader = Client.world({ player })
			loader:require("src/shared/Sky").install()
			local size = loader:require("src/client/StormView").SIZE
			-- Sur la route, la caméra est à 24,5 studs derrière son joueur et 28,5 au-dessus d'elle ; elle plonge de 16 degrés, et la barre cache tout ce qui est
			-- à plus de 28 degrés au-dessus de l'axe du regard
			local eye, edge = 28.5, math.rad(28 - 16)
			for far = 34, 60, 2 do
				local distance = far + 24.5
				local top = eye + distance * math.tan(edge)
				-- Dans son image, les yeux sont à 35 % du haut, la bouche à 60 %
				local eyes, mouth = size.high + size.tall * (0.5 - 0.35), size.high + size.tall * (0.5 - 0.6)
				T.expect(eyes < top, `à {far} studs : les yeux sont {eyes - top} studs trop haut`)
				T.expect(mouth < top - 3, `à {far} studs : la bouche`)
			end
			-- Et il reste au-dessus de la tête de qui passe dessous
			T.expect(size.high - size.tall / 2 > 20)
		end)
	end)

	T.describe("Big Grumble en visite", function()
		T.it("le nuage quitte la route, puis sa pluie s'arrête ; de la ville, il n'y est jamais", function()
			local loader, workspace = Client.world({ Client.newPlayer(1, "Moi", {}) })
			loader:require("src/shared/Sky").install()
			-- Lune n'a pas ce déplacement groupé
			local world = { CurrentCamera = workspace.CurrentCamera }
			function world.BulkMoveTo(_, parts, frames)
				for index, part in parts do
					part.CFrame = frames[index]
				end
			end
			loader.globals.workspace = world
			local StormView = loader:require("src/client/StormView")
			StormView.start(workspace)
			local storm = workspace.Storm
			-- Cette méthode permet de vivre une image ; renvoie si l'on voit le nuage, et combien de traits tombent encore sur la route.
			local function look(): (boolean, number)
				StormView.step(1 / 60, 24, -669)
				local isSeen, drops = false, 0
				for _, part in storm:GetChildren() do
					if part.Name == "Grumble" then
						for _, face in part:GetChildren() do
							isSeen = isSeen or face.Transparency < 1
						end
					elseif part.Name == "Rain" and part.CFrame.Position.Y > 70 then
						drops += 1
					end
				end
				return isSeen, drops
			end
			world.CurrentCamera.CFrame = roblox.CFrame.new(16, 104, -590)
			local isSeen, drops = look()
			T.expect(isSeen and drops > 15, `{drops} traits`)
			StormView.isAway = true
			isSeen, drops = look()
			T.expect(not isSeen and drops > 15, "parti, il pleut encore")
			StormView.isDry = true
			isSeen, drops = look()
			T.expect(not isSeen and drops == 0, "posé, il ne pleut plus")
			StormView.isAway, StormView.isDry = false, false
			T.expect((look()), "il revient")
			world.CurrentCamera.CFrame = roblox.CFrame.new(7, 17, 121)
			look()
			T.expectEqual(storm.Parent, nil, "vu de la ville")
			T.expectEqual(StormView.at().Z, -669, "sa place se sait toujours")
		end)
	end)

	T.describe("De l'orage à Big Grumble", function()
		T.it("l'un prend la place de l'autre à la même largeur", function()
			local loader = Client.world({ Client.newPlayer(1, "Moi", {}) })
			loader:require("src/shared/Sky").install()
			local Art = loader:require("src/shared/Art")
			local storm = loader:require("src/client/StormView").SIZE
			local style = loader:require("src/client/MonsterStyles").grumble
			-- Largeur dessinée : l'image de chacun, moins ses marges ; celle du monstre fait `side` studs de haut
			local pixels = Art.size("monstres/grumble_repos")
			local size = loader:require("src/client/GrumbleView").CLOUD
			local boss = style.side * pixels.X / pixels.Y * size * Art.box("monstres/grumble_repos").width
			T.expectNear(boss, storm.wide * Art.box("cite/orage_guet").width, 0.6)
		end)
	end)

	T.describe("Le panneau « THE TOP »", function()
		-- Cette méthode permet de charger le jeu avec la cité, comme dans Studio.
		local function studio()
			return Deep.sky({
				RunService = {
					IsStudio = function()
						return true
					end,
				},
			})
		end

		T.it(
			"il est sur la parcelle de son joueur, hors du disque où l'on verse, sans toucher aucun autre panneau",
			function()
				local loader = studio()
				local TrialStart, Layout = loader:require("src/server/TrialStart"), loader:require("src/shared/Layout")
				-- Demi-largeur et épaisseur d'un panneau (buildSign)
				local HALF, DEEP = 4, 1
				local top, shops = TrialStart.TOP_BESIDE, Layout.WORKSHOPS
				local gap = shops[2].x - shops[1].x
				T.expect(math.abs(top.x) + HALF <= gap / 2, `à {top.x} studs, il est chez le voisin`)
				local near = math.sqrt((math.abs(top.x) - HALF) ^ 2 + top.z ^ 2)
				T.expect(near > shops[1].radius, `à {near} studs du milieu du disque`)
				for _, other in { TrialStart.BESIDE, TrialStart.SKY_BESIDE } do
					for shift = -1, 1 do
						local isApart = math.abs(other.x + shift * gap - top.x) >= HALF * 2
							or math.abs(other.z - top.z) >= DEEP
						T.expect(isApart, `sur un panneau de l'atelier voisin ({shift})`)
					end
				end
			end
		)

		T.it("trois étages peints, la boutique abordable, et deux voyages par étage jusqu'en haut", function()
			local loader = studio()
			local TrialStart = loader:require("src/server/TrialStart")
			local Balance = loader:require("src/shared/Balance")
			local floors = Balance.city.buildings.castle.floors
			for floor = 4, 6 do
				local left = TrialStart.TOP_LEFT.castle[floor]
				T.expect(left > 0 and left < floors[floor].ink and left <= Balance.pots[9].capacity * 2)
			end
			T.expect(TrialStart.TOP_COINS >= Balance.pots[10].price + Balance.brushes[5].price)
		end)
	end)
end
