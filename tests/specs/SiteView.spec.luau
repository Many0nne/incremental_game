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
			T.expect(state.bean > 5 and state.bean < 12, "elle pousse, elle n'y est pas encore")
			T.expectNear(kit.run(1.5).bean, 12, 1e-6)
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
				T.expectEqual(state.bean, 20, `annonce d'abord : {isEarly}`)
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
		T.it("elle reste sous la barre du haut, descend un peu s'il le faut, puis s'efface", function()
			local loader = Client.world({ Client.newPlayer(1, "Moi", {}) })
			local InkSign = loader:require("src/client/InkSign")
			local fov, high, top = 70, 685, 110
			local eye = roblox.CFrame.new(0, 96, 24) * roblox.CFrame.Angles(math.rad(-24), 0, 0)
			-- Cette méthode permet de situer le haut de la pancarte à l'écran, en pixels.
			local function edge(at: any): number
				local place = eye:PointToObjectSpace(at)
				local per = high / (2 * -place.Z * math.tan(math.rad(fov) / 2))
				return high / 2 - place.Y * per - (4.4 * per + 14) / 2
			end
			local kept, moved, gone = 0, 0, 0
			for y = 84, 130, 0.5 do
				local at = V(0, y, -16)
				local place = InkSign.under(at, eye, fov, high, top)
				if not place then
					gone += 1
				else
					T.expect(edge(place) > top - 6, `à {y} : son haut est à {edge(place)} pixels`)
					T.expect(at.Y - place.Y <= 3.6)
					if place == at then
						kept += 1
					else
						moved += 1
					end
				end
			end
			T.expect(kept > 10 and moved > 3 and gone > 10, `{kept} en place, {moved} descendues, {gone} effacées`)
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
