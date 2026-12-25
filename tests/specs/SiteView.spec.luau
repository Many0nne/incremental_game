-- Le haricot, le moulin et la lumière de la cité à l'écran (client/SiteView, InkSign, SkyView), dans un monde simulé.
local roblox = require("@lune/roblox")

local Client = require("../lib/Client")

return function(T, _Loader)
	local V = roblox.Vector3.new
	local STEP = 1 / 60

	-- Cette méthode permet d'installer les bâtiments chez un joueur ; `city` : son attribut au départ.
	local function setup(city: string?)
		local player = Client.newPlayer(1, "Moi", { City = city, Zones = "downtown,sky" })
		local loader, workspace, lighting = Client.world({ player })
		loader:require("src/shared/Sky").install()
		local troop = { wall = nil :: any, cheers = 0 }
		troop.cheer = function()
			troop.cheers += 1
		end
		loader.cache["src/client/TroopView.luau"] = troop
		loader.cache["src/client/ZoneView.luau"] = {
			open = function()
				return { sky = true, downtown = true }
			end,
		}
		-- La pancarte a son propre test : ici, seulement ce qu'elle dit
		loader.cache["src/client/InkSign.luau"] = {
			new = function()
				return {}
			end,
			set = function(sign, _, _, left: number?)
				sign.left = left
			end,
		}
		local view = loader:require("src/client/SiteView")
		view.start()
		-- Devant son atelier : la caméra décide de ce qu'on voit, la ville ou la cité
		workspace.CurrentCamera.CFrame = roblox.CFrame.new(7, 18, 122)
		local kit =
			{ player = player, view = view, troop = troop, loader = loader, workspace = workspace, lighting = lighting }
		-- Cette méthode permet de vivre `seconds` secondes.
		function kit.run(seconds: number)
			for _ = 1, math.round(seconds / STEP) do
				view.step(STEP, player.root, 60)
			end
			return view.state()
		end
		return kit
	end

	T.describe("Le haricot à l'écran", function()
		T.it("une poussée finie se fête, et la plante grandit jusqu'à la suivante", function()
			local kit = setup("bean=0:19000")
			T.expectEqual(kit.run(0.2).bean, 5)
			kit.player.set("City", "bean=1:0")
			local state = kit.run(0.4)
			T.expect(state.bean > 5 and state.bean < 11, "elle pousse, elle n'y est pas encore")
			T.expectNear(kit.run(1.5).bean, 11, 1e-6)
			T.expectEqual(kit.troop.cheers, 1)
		end)

		T.it("la jeune plante se colore jusqu'en haut pendant sa première poussée", function()
			for _, part in { 0.25, 0.5, 0.95 } do
				local kit = setup(`bean=0:{20000 * part}`)
				kit.run(2)
				local Art = kit.loader:require("src/shared/Art")
				local tall = { rempli = 0, trait = 0 }
				for _, half in kit.workspace.Sites:GetDescendants() do
					for look in tall do
						if half:FindFirstChild("cite/haricot_plant_" .. look) then
							tall[look] = half.Size.Y
						end
					end
				end
				-- La couleur part du pied du dessin, au-dessus de la marge de l'image
				local box = Art.box("cite/haricot_plant_trait")
				local green = tall.rempli / (tall.rempli + tall.trait)
				T.expectNear((green - (1 - box.y - box.height)) / box.height, part, 0.02)
			end
		end)

		T.it("départ d'essai : dans les deux ordres d'arrivée, elle a sa hauteur, sans fête", function()
			for _, isEarly in { true, false } do
				local kit = setup("bean=0:0,mill=0:0")
				kit.run(1)
				if isEarly then
					kit.view.forget()
					-- L'ancienne cité est encore là quelques images
					kit.run(0.2)
					kit.player.set("City", "bean=2:34000,mill=0:21000")
				else
					kit.player.set("City", "bean=2:34000,mill=0:21000")
					kit.run(0.1)
					kit.view.forget()
				end
				local state = kit.run(0.1)
				T.expectEqual(state.bean, 17, `annonce d'abord : {isEarly}`)
				T.expectNear(state.beanShown, (2 + 34000 / 40000) / 3, 1e-6)
				T.expectNear(state.millShown, 0.35, 1e-6)
				T.expectEqual(kit.troop.cheers, 0)
				-- Ce que le joueur finit ensuite se fête bien
				kit.run(2.5)
				kit.player.set("City", "bean=3:0,mill=0:21000")
				kit.run(1.5)
				T.expectEqual(kit.troop.cheers, 1)
			end
		end)

		-- La sauvegarde elle-même : City.spec. Son attribut arrive quelques images après l'écran
		T.it("revenu dans sa partie, il retrouve la tige entière et ses deux étages, sans fête", function()
			local kit = setup(nil)
			kit.loader.cache["src/client/CastleToys.luau"] = {
				isSpying = function(): boolean
					return false
				end,
			}
			local loft = kit.loader:require("src/client/LoftView")
			loft.start()
			kit.run(0.5)
			loft.step()
			kit.player.set("City", "bean=3:0,mill=1:0,castle=2:5000")
			local state = kit.run(0.1)
			loft.step()
			T.expectEqual(state.beanFloors, 3)
			T.expectNear(state.beanShown, 1, 1e-6)
			T.expectEqual(state.bean, kit.loader:require("src/shared/Loft").TOP, "la tige n'entre pas dans le nuage")
			local painted = 0
			for _, part in kit.workspace.Loft:GetDescendants() do
				local isColored = part.Name == "Tier" and part.Color.R + part.Color.G + part.Color.B < 2.6
				painted += if isColored then 1 else 0
			end
			T.expectEqual(painted, 2, "étages en couleur du petit château")
			T.expectEqual(kit.troop.cheers, 0)
		end)

		T.it("la troupe grimpe autour de lui, jamais plus haut que l'écran", function()
			local kit = setup("bean=2:34000")
			local bean = kit.loader:require("src/shared/Sky").SITES.bean
			kit.player.root.Position = V(bean.x, 3, bean.z + 8)
			kit.run(0.1)
			kit.view.onCity({ id = "bean", floor = 3, ink = 500, result = "paint" })
			kit.run(0.1)
			for index = 1, 13 do
				local spot = kit.troop.wall.spot(index, 13)
				T.expect(spot.Y > 0 and spot.Y < 17, `rang {index} à {spot.Y}`)
				T.expect(math.sqrt((spot.X - bean.x) ^ 2 + (spot.Z - bean.z) ^ 2) < 4)
			end
			kit.run(1.2)
			T.expectEqual(kit.troop.wall, nil)
		end)
	end)

	T.describe("Les bâtiments à l'écran", function()
		-- Cette méthode permet de compter les maisons effacées après une seconde à regarder le joueur en `body`, caméra tournée de `turn` degrés autour de lui
		-- (0 : elle est au sud).
		local function watcher(kit)
			local roofs, camera = kit.loader:require("src/client/RoofView"), kit.workspace.CurrentCamera
			return function(body: any, turn: number): number
				kit.player.root.Position = body
				local way = roblox.CFrame.Angles(0, math.rad(turn), 0) * roblox.CFrame.Angles(math.rad(-10), 0, 0)
				camera.CFrame = way + (body - way.LookVector * 32)
				local count = 0
				for _ = 1, 60 do
					kit.view.step(STEP, kit.player.root, 60)
					roofs.step(STEP, body)
				end
				for _, part in kit.workspace.Sites:GetDescendants() do
					local print = part.Name == "House" and part:FindFirstChildOfClass("Decal")
					count += if print and print.LocalTransparencyModifier == 1 then 1 else 0
				end
				return count
			end
		end

		T.it("une petite maison s'efface quand elle cache son joueur, puis revient", function()
			local look = watcher(setup("bean=3:0,mill=0:21000"))
			-- Au pied du moulin, caméra au sud : une maison est entre les deux
			local body = V(-70, 83, -560)
			T.expectEqual(look(body, 0), 1, "elle le cache encore")
			T.expectEqual(look(body, 90), 0, "rien n'est devant lui")
		end)

		T.it("d'un étage du château, il voit les maisons de haut : aucune ne s'efface", function()
			local kit = setup("bean=3:0,castle=2:0")
			local look, Sky = watcher(kit), kit.loader:require("src/shared/Sky")
			local floor = Sky.gradin(1)
			for _, house in Sky.HOUSES do
				local x, z = math.sign(house.x) * 40, floor.z
				local far = math.sqrt((house.x - x) ^ 2 + (house.z - z) ^ 2)
				-- Celles qui se dressent entre lui et sa caméra
				if house.by == "castle" and far < 28 then
					local turn = math.deg(math.atan2(house.x - x, house.z - z))
					T.expectEqual(look(V(x, floor.y + 3, z), turn), 0, `étage 1, maison en {house.x}, {house.z}`)
					T.expect(look(V(x, Sky.Y + 3, z), turn) >= 1, `au sol, maison en {house.x}, {house.z}`)
					kit.seen = (kit.seen or 0) + 1
				end
			end
			T.expect(kit.seen and kit.seen >= 2, "aucune maison essayée")
		end)

		-- Cette méthode permet de trouver ce qui bouge sur le moulin : ses ailes sont plus larges que la cloche.
		local function sails(kit)
			for _, part in kit.workspace.Sites:GetDescendants() do
				if part.Name == "Rider" and part.Size.X > 20 then
					return part
				end
			end
			return nil
		end

		T.it("les ailes ne tournent, et ne prennent leur couleur, qu'une fois le moulin fini", function()
			local kit = setup("bean=3:0,mill=1:30000")
			kit.workspace.CurrentCamera.CFrame = roblox.CFrame.new(-74, 97, -540)
			kit.run(1)
			local part = sails(kit)
			local before = part.CFrame.RightVector
			kit.run(1)
			T.expectNear((part.CFrame.RightVector - before).Magnitude, 0, 1e-3, "elles tournent déjà")
			local line, fill =
				part:FindFirstChild("cite/moulin_ailes_trait"), part:FindFirstChild("cite/moulin_ailes_rempli")
			T.expect(line.Transparency == 0 and fill.Transparency > 0.9, "déjà en couleur")
			kit.player.set("City", "bean=3:0,mill=2:0")
			kit.run(1)
			T.expect((part.CFrame.RightVector - before).Magnitude > 0.3, "elles ne tournent pas")
			T.expect(line.Transparency == 1 and fill.Transparency == 0, "toujours au trait")
			T.expectEqual(kit.troop.cheers, 1)
		end)

		T.it("le faisceau ne s'allume qu'une fois le phare fini", function()
			local kit = setup("bean=3:0,light=1:0")
			kit.workspace.CurrentCamera.CFrame = roblox.CFrame.new(150, 97, -650)
			kit.run(0.2)
			T.expectEqual(kit.workspace.Sites:FindFirstChild("Beam", true), nil)
			kit.player.set("City", "bean=3:0,light=2:0")
			kit.run(0.2)
			T.expect(kit.workspace.Sites:FindFirstChild("Beam", true) ~= nil)
		end)

		T.it(
			"de la ville, la plante seule ; de la cité, ses bâtiments, et le bout de la tige une fois finie",
			function()
				local kit = setup("bean=2:34000")
				local sites = kit.workspace.Sites
				kit.run(0.1)
				T.expect(sites:FindFirstChild("Stalk", true) ~= nil and not sites:FindFirstChild("House", true))
				kit.workspace.CurrentCamera.CFrame = roblox.CFrame.new(12, 97, -490)
				kit.run(0.1)
				T.expect(not sites:FindFirstChild("Stalk", true) and sites:FindFirstChild("House", true) ~= nil)
				T.expectEqual(sites:FindFirstChild("Tip", true), nil)
				kit.player.set("City", "bean=3:0")
				kit.run(0.1)
				T.expect(sites:FindFirstChild("Tip", true) ~= nil, "par où est-on monté ?")
			end
		)

		T.it("la jeune plante laisse la place à la tige dès la première poussée", function()
			local kit = setup("bean=0:19000")
			kit.run(0.2)
			local folder = kit.workspace.Sites
			T.expect(folder:FindFirstChild("Stalk", true) == nil, "la tige est déjà là")
			kit.player.set("City", "bean=1:0")
			kit.run(2)
			T.expect(folder:FindFirstChild("Stalk", true) ~= nil, "pas de tige")
		end)
	end)

	T.describe("La pancarte", function()
		T.it("chaque étage dit à quoi il sert en 28 signes au plus, avec les chiffres de Balance", function()
			local loader = Client.world({ Client.newPlayer(1, "Moi", {}) })
			local City = loader:require("src/shared/City")
			local Balance = loader:require("src/shared/Balance")
			for id, building in Balance.city.buildings do
				for floor in building.floors do
					local line = City.gift(id, floor)
					T.expect(#line > 0 and #line <= 28, `{id} {floor} : « {line} »`)
				end
			end
			T.expectEqual(City.gift("mill", 1), "Your crew paints 15% faster")
			T.expectEqual(City.gift("bell", 2), "+0.5% neon in paper balls")
			T.expectEqual(City.gift("castle", 2), "+10% coins for your ink")
		end)

		T.it("c'est l'étiquette de la ville : elle suit le lieu, et dore quand les pots suffisent", function()
			local player = Client.newPlayer(1, "Moi", { Ink = 500 })
			local loader, workspace = Client.world({ player })
			local InkSign = loader:require("src/client/InkSign")
			local ModelKit = loader:require("src/shared/ModelKit")
			workspace.CurrentCamera.CFrame = roblox.CFrame.new(0, 0, 30)
			local sign = InkSign.new(workspace, "Hangar", "Loopy's plane flies you up")
			InkSign.set(sign, STEP, V(0, 0, 0), 60000, nil, 0)
			T.expect(sign.tag.gui.Enabled, "cachée")
			T.expectEqual(sign.tag.text.Text, "60,000")
			T.expect(sign.tag.card.BackgroundColor3 == ModelKit.PAPER, "dorée sans assez d'encre")
			InkSign.set(sign, STEP, V(0, 0, 0), 400, "Treasure Room", 0, "+10% coins for your ink")
			T.expectEqual(sign.tag.name.Text, "Treasure Room")
			T.expectEqual(sign.tag.does.Text, "+10% coins for your ink")
			T.expectEqual(sign.tag.text.Text, "400")
			T.expect(sign.tag.card.BackgroundColor3 == ModelKit.GOLD, "pas dorée")
			InkSign.set(sign, STEP, V(0, 0, 0), nil, nil, 0)
			T.expect(not sign.tag.gui.Enabled, "toujours là")
		end)

		T.it("elle reste sous la barre du haut, descend un peu s'il le faut, puis s'efface", function()
			local loader = Client.world({ Client.newPlayer(1, "Moi", {}) })
			local InkSign = loader:require("src/client/InkSign")
			local fov, high, top = 70, 685, 110
			local screen, size = roblox.Vector2.new(1280, high), roblox.Vector2.new(320, 116)
			local eye = roblox.CFrame.new(0, 96, 24) * roblox.CFrame.Angles(math.rad(-24), 0, 0)
			-- Cette méthode permet de situer le haut de la pancarte à l'écran, en pixels.
			local function edge(at: any): number
				local place = eye:PointToObjectSpace(at)
				local per = high / (2 * -place.Z * math.tan(math.rad(fov) / 2))
				return high / 2 - place.Y * per - size.Y / 2
			end
			local kept, moved, gone = 0, 0, 0
			for y = 84, 130, 0.5 do
				local at = V(0, y, -16)
				local place = InkSign.under(at, eye, fov, screen, top, size)
				if not place then
					gone += 1
				else
					T.expect(edge(place) > top - 6, `à {y} : son haut est à {edge(place)} pixels`)
					local per = high / (2 * -eye:PointToObjectSpace(at).Z * math.tan(math.rad(fov) / 2))
					T.expect(at.Y - place.Y <= 3.6 + math.max(size.Y - 4.4 * per - 14, 0) / 2 / (per * eye.UpVector.Y))
					if place == at then
						kept += 1
					else
						moved += 1
					end
				end
			end
			T.expect(kept > 10 and moved > 3 and gone > 10, `{kept} en place, {moved} descendues, {gone} effacées`)
		end)

		-- L'ancienne pancarte mesurait 4,4 studs et 14 pixels de haut, et descendait de 3,6 studs au plus : la nouvelle se voit partout où elle se voyait
		T.it("aux six étages, sur PC et sur A06, elle se voit partout où l'ancienne se voyait", function()
			local loader, workspace = Client.world({ Client.newPlayer(1, "Moi", {}) })
			loader:require("src/shared/Sky").install()
			local Sky = loader:require("src/shared/Sky")
			local Castle = loader:require("src/shared/Castle")
			local City = loader:require("src/shared/City")
			local Balance = loader:require("src/shared/Balance")
			local InkSign = loader:require("src/client/InkSign")
			local camera = workspace.CurrentCamera
			local fov = camera.FieldOfView
			local sign = InkSign.new(workspace, "Hangar", "-")
			local offsets = {
				V(0, 9, 14),
				V(0, 13.5, 24.5),
				V(0, 16, 30),
				V(0, 20, 36),
				V(0, 26, 30),
				V(0, 8, 30),
				V(18, 16, 24),
				V(-18, 16, 24),
			}
			local shared, wrong = 0, {}
			for storey = 1, #Castle.NAMES do
				local own = Castle.BY_ID[`step{storey}`].box
				local ground = Sky.gradin(storey - 1)
				local ink = Balance.city.buildings.castle.floors[storey].ink
				for _, screen in
					{ roblox.Vector2.new(705, 338), roblox.Vector2.new(1530, 548), roblox.Vector2.new(1920, 1080) }
				do
					camera.ViewportSize = screen
					for _, z in { ground.z, ground.z - 9 } do
						local body = V(0, ground.y + 3, z)
						for _, offset in offsets do
							-- Pas CFrame.lookAt : sous Lune, il renvoie une caméra retournée
							local way = (V(0, 1.5, 0) - offset).Unit
							local eye = roblox.CFrame.new(body + offset)
								* roblox.CFrame.Angles(0, math.atan2(-way.X, -way.Z), 0)
								* roblox.CFrame.Angles(math.asin(way.Y), 0, 0)
							local at = V(Castle.signAt(storey, eye.Position, body), own.maxY + 3.4, own.maxZ)
							camera.CFrame = eye
							InkSign.set(sign, STEP, at, ink, Castle.NAMES[storey], 0, City.gift("castle", storey))
							local size = roblox.Vector2.new(sign.tag.gui.Size.X.Offset, sign.tag.gui.Size.Y.Offset)
							for _, top in { 40, 60, 80 } do
								local place = eye:PointToObjectSpace(at)
								local per = screen.Y / (2 * -place.Z * math.tan(math.rad(fov) / 2))
								local edge = screen.Y / 2 - place.Y * per - (4.4 * per + 14) / 2
								local down = (top - edge) / (per * math.max(eye.UpVector.Y, 0.2))
								if place.Z <= -1 and down <= 3.59 then
									shared += 1
									if not InkSign.under(at, eye, fov, screen, top, size) then
										table.insert(wrong, `étage {storey}, {screen}, caméra {offset}, barre {top}`)
									end
								end
							end
						end
					end
				end
			end
			T.expect(shared > 500, `seulement {shared} vues où l'ancienne se voyait`)
			T.expectEqual(#wrong, 0, table.concat(wrong, " | ", 1, math.min(#wrong, 5)))
		end)

		T.it("de côté, elle glisse sans saut et reste à droite des boutons", function()
			local loader = Client.world({ Client.newPlayer(1, "Moi", {}) })
			local InkSign = loader:require("src/client/InkSign")
			local eye, screen = roblox.CFrame.new(0, 0, 0), roblox.Vector2.new(705, 338)
			local size = roblox.Vector2.new(281, 66)
			local per = screen.Y / (2 * 30 * math.tan(math.rad(35)))
			local last: number? = nil
			for x = -600, 1400 do
				local place = InkSign.under(V((x - screen.X / 2) / per, 0, -30), eye, 70, screen, 0, size, 150) :: any
				local seen = screen.X / 2 + place.X * per
				if last then
					T.expect(math.abs(seen - last) <= 2.01, `à {x} : un saut de {seen - last}`)
				end
				if x > 0 and x < screen.X then
					T.expect(
						seen - size.X / 2 >= 150 and seen + size.X / 2 <= screen.X,
						`à {x} : son milieu à {seen}`
					)
				end
				last = seen
			end
		end)

		T.it("vue de haut, elle glisse sans saut et reste au-dessus du bord du bas", function()
			local loader = Client.world({ Client.newPlayer(1, "Moi", {}) })
			local InkSign = loader:require("src/client/InkSign")
			local eye, screen = roblox.CFrame.new(0, 0, 0), roblox.Vector2.new(705, 338)
			local size = roblox.Vector2.new(281, 66)
			local per = screen.Y / (2 * 30 * math.tan(math.rad(35)))
			local last: number? = nil
			for y = 60, 600 do
				local place = InkSign.under(V(0, (screen.Y / 2 - y) / per, -30), eye, 70, screen, 0, size) :: any
				local seen = screen.Y / 2 - place.Y * per
				if last then
					T.expect(math.abs(seen - last) <= 2.01, `à {y} : un saut de {seen - last}`)
				end
				if y < screen.Y then
					T.expect(seen + size.Y / 2 <= screen.Y, `à {y} : son milieu à {seen}`)
				end
				if y < screen.Y - size.Y then
					T.expectNear(seen, y, 1e-3)
				end
				last = seen
			end
		end)

		-- Au moulin, au phare, au beffroi et aux six étages, caméra droite et tournée des deux côtés : aucun coin derrière le bâtiment, dans la marche ou
		-- hors de l'écran
		T.it("la carte entière se voit : devant les bâtiments et les marches, et dans l'écran", function()
			local loader, workspace = Client.world({ Client.newPlayer(1, "Moi", {}) })
			loader:require("src/shared/Sky").install()
			local Sky = loader:require("src/shared/Sky")
			local Castle = loader:require("src/shared/Castle")
			local City = loader:require("src/shared/City")
			local InkSign = loader:require("src/client/InkSign")
			local camera = workspace.CurrentCamera
			local fov, top, left = camera.FieldOfView, 58, 150
			local sign = InkSign.new(workspace, "Hangar", "-")
			local seen, wrong, covered = {}, {}, 0
			-- Cette méthode permet de juger la carte d'un lieu, le joueur en `body`, la caméra tournée de `turn` degrés autour de lui.
			local function judge(
				label: string,
				around: any,
				name: string,
				does: string,
				aim,
				body: Vector3,
				ahead: number
			)
				for _, screen in
					{ roblox.Vector2.new(705, 338), roblox.Vector2.new(1530, 548), roblox.Vector2.new(1920, 1080) }
				do
					camera.ViewportSize = screen
					for _, turn in { -50, -25, 0, 25, 50 } do
						for _, far in { { 13.5, 24.5 }, { 16, 30 } } do
							local yaw = ahead + math.rad(turn)
							local from = body + V(math.sin(yaw) * far[2], far[1], math.cos(yaw) * far[2])
							local way = (body + V(0, 1.5, 0) - from).Unit
							local eye = roblox.CFrame.new(from)
								* roblox.CFrame.Angles(0, math.atan2(-way.X, -way.Z), 0)
								* roblox.CFrame.Angles(math.asin(way.Y), 0, 0)
							local at = aim(eye)
							camera.CFrame = eye
							InkSign.set(sign, STEP, at, 1500000, name, 0, does)
							local size = roblox.Vector2.new(sign.tag.gui.Size.X.Offset, sign.tag.gui.Size.Y.Offset)
							local under = InkSign.under(at, eye, fov, screen, top, size, left)
							local start = eye:PointToObjectSpace(at)
							local per = screen.Y / (2 * -start.Z * math.tan(math.rad(fov) / 2))
							local x = screen.X / 2 + start.X * per
							if not under or start.Z > -1 or x <= 0 or x >= screen.X then
								continue
							end
							local walls = InkSign.walls(around, eye.Position)
							local place = InkSign.front(under, eye, fov, screen, size, walls, body)
							seen[label] = (seen[label] or 0) + 1
							local placed = eye:PointToObjectSpace(place)
							local unit = -placed.Z * 2 * math.tan(math.rad(fov) / 2) / screen.Y
							local him = eye:PointToObjectSpace(body)
							-- La carte recouvre-t-elle le joueur à l'écran ? Alors elle doit rester derrière lui
							local his = -him.Z * 2 * math.tan(math.rad(fov) / 2) / screen.Y
							local over = math.abs(placed.X / unit - him.X / his) < size.X / 2 + 2 / his
								and math.abs(placed.Y / unit - him.Y / his) < size.Y / 2 + 2.5 / his
							if over then
								covered += 1
								if -placed.Z < -him.Z - 0.01 then
									table.insert(wrong, `{label} {screen.X}, tour {turn}, {far[2]} : sur le joueur`)
								end
							end
							for _, side in { -1, 1 } do
								for _, rise in { -1, 1 } do
									local corner = place
										+ eye.RightVector * (side * size.X / 2 * unit)
										+ eye.UpVector * (rise * size.Y / 2 * unit)
									local own = eye:PointToObjectSpace(corner)
									local sx = screen.X / 2 + own.X / unit
									local sy = screen.Y / 2 - own.Y / unit
									local bad = if sx < left - 1 or sx > screen.X + 1
										then "de côté"
										elseif sy < top - 1 then "sous la barre"
										else nil
									for _, wall in walls do
										local hidden = (corner - wall.point):Dot(wall.normal) < -0.05
										-- Le joueur passe d'abord : il peut la tenir derrière le bâtiment, jamais la marche de devant
										if
											hidden
											and (not wall.height or corner.Y < wall.height - 0.05)
											and not over
										then
											bad = "dans un mur"
										end
									end
									if bad then
										table.insert(wrong, `{label} {screen.X}, tour {turn}, {far[2]} : {bad}`)
									end
								end
							end
						end
					end
				end
			end
			for _, id in { "mill", "light", "bell" } do
				local site = Sky.SITES[id]
				for _, dz in { 24, 40 } do
					local body = V(site.x, Sky.Y + 3, site.z + dz)
					judge(id, site, "Bell Tower", City.gift(id, 1), function(eye)
						local right = V(eye.RightVector.X, 0, eye.RightVector.Z).Unit
						local from = V(site.x, Sky.Y + 9.5, site.z) + right * (site.body + 2.5)
						local size = roblox.Vector2.new(sign.tag.gui.Size.X.Offset, sign.tag.gui.Size.Y.Offset)
						return InkSign.beyond(from, eye, fov, camera.ViewportSize, size)
					end, body, 0)
				end
			end
			for storey = 1, #Castle.NAMES do
				local own = Castle.BY_ID[`step{storey}`].box
				local ground = Sky.gradin(storey - 1)
				for _, z in { ground.z, ground.z - 9 } do
					local body = V(0, ground.y + 3, z)
					judge(`étage {storey}`, own, Castle.NAMES[storey], City.gift("castle", storey), function(eye)
						return V(Castle.signAt(storey, eye.Position, body), own.maxY + 3.4, own.maxZ)
					end, body, 0)
				end
			end
			print(`  cartes sur le joueur (il passe devant) : {covered}`)
			for _, label in { "mill", "light", "bell", "étage 1", "étage 6" } do
				T.expect((seen[label] or 0) > 10, `{label} : {seen[label] or 0} vues`)
			end
			T.expectEqual(#wrong, 0, `{#wrong} coins cachés : {table.concat(wrong, " | ", 1, math.min(#wrong, 6))}`)
		end)

		T.it("près d'un côté, elle rentre dans l'écran ; hors de vue, elle n'est pas retenue au bord", function()
			local loader = Client.world({ Client.newPlayer(1, "Moi", {}) })
			local InkSign = loader:require("src/client/InkSign")
			local eye, screen = roblox.CFrame.new(0, 0, 0), roblox.Vector2.new(800, 360)
			local size = roblox.Vector2.new(300, 80)
			local per = screen.Y / (2 * 30 * math.tan(math.rad(35)))
			for _, x in { -390, -300, 0, 300, 390 } do
				local place = InkSign.under(V(x / per, 0, -30), eye, 70, screen, 40, size) :: any
				local seen = screen.X / 2 + place.X * per
				T.expect(seen >= 150 and seen <= 650, `à {x} : son milieu à {seen}`)
			end
			local away = V(600 / per, 0, -30)
			T.expectEqual(InkSign.under(away, eye, 70, screen, 40, size), away)
		end)
	end)

	T.describe("La lumière de la cité", function()
		T.it("de la ville au ciel, elle fond : aucun saut, même si l'heure est la même", function()
			local kit = setup("bean=3:0")
			local SkyView = kit.loader:require("src/client/SkyView")
			local open = { downtown = true, sky = true }
			SkyView.start()
			for _ = 1, 600 do
				SkyView.step(STEP, V(0, 3, 90), open)
			end
			local last, first = kit.lighting.Brightness, kit.lighting.Brightness
			for _ = 1, 600 do
				SkyView.step(STEP, V(0, 83, -518), open)
				local now = kit.lighting.Brightness
				T.expect(math.abs(now - last) < 0.05, `un saut de {now - last}`)
				last = now
			end
			T.expectNear(first, 0.85, 0.01)
			T.expectNear(last, 1.5, 0.01)
			T.expectNear(kit.lighting.ExposureCompensation, 0.25, 0.01)
		end)
	end)
end
