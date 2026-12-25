-- La cité vue de la ville (shared/Loft, client/LoftView) : le petit château se voit en entier depuis les quatre ateliers, sur ordinateur et sur Galaxy A06,
-- son nuage le porte et reçoit la tige, et l'on ne voit jamais les deux châteaux à la fois.
local roblox = require("@lune/roblox")

local Client = require("../lib/Client")
local Deep = require("../lib/Deep")

return function(T, _Loader)
	local V = roblox.Vector3.new

	-- Cette méthode permet de charger la place du nuage dans un jeu où le ciel est installé.
	local function setup()
		local loader = Deep.sky(nil, { Vector2 = roblox.Vector2 })
		return loader:require("src/shared/Loft"),
			loader:require("src/shared/Sky"),
			loader:require("src/shared/Layout"),
			loader
	end

	-- La caméra d'arrivée (client/init, frameCamera) : 14° à droite, un cinquième vers le bas, à 32 studs d'un point 7 studs au-dessus du joueur
	local TURN, LOOK = math.rad(14), V(math.sin(math.rad(14)), -0.2, -math.cos(math.rad(14))).Unit
	local RIGHT = V(math.cos(TURN), 0, math.sin(TURN))
	local UP = RIGHT:Cross(LOOK)
	-- Écrans relevés sur des captures : taille, puis ce qui couvre le haut { gauche, droite, bas } : la barre d'encre, et sept chiffres de pièces
	local SCREENS = {
		PC = { wide = 1913, high = 685, bars = { { 630, 1090, 76 }, { 1115, 1320, 60 } } },
		A06 = { wide = 839, high = 378, bars = { { 278, 573, 56 }, { 588, 718, 46 } } },
	}

	-- Cette méthode permet de situer un point à l'écran, en pixels, vu de l'arrivée devant un atelier.
	local function seen(screen, shop, at): (number, number)
		local way = at - (V(shop.x, 11.5, shop.spawn) - LOOK * 32)
		local per = screen.high / 2 / math.tan(math.rad(35)) / way:Dot(LOOK)
		return screen.wide / 2 + way:Dot(RIGHT) * per, screen.high / 2 - way:Dot(UP) * per
	end

	-- Cette méthode permet de lister ce qui fait le petit château : ses étages, ses tours et leur toit, son bonnet.
	local function partsOf(Loft)
		local list, own, first = {}, Loft.CASTLE, Loft.tier(1)
		for storey = 1, Loft.COUNT do
			table.insert(list, Loft.tier(storey))
		end
		for _, tower in Loft.TOWERS do
			local high = tower[4] + Loft.ROOF * 20.8 / 18
			table.insert(list, {
				at = V(tower[2] * first.size.X / 2, high / 2, tower[3] * first.size.Z / 2),
				size = V(Loft.ROOF, high, 0),
			})
		end
		local wide = Loft.HAT * 46 / 35.5
		table.insert(list, { at = V(0, own.tall - Loft.HAT / 2, 0), size = V(wide, Loft.HAT, 0) })
		return list
	end

	-- Cette méthode permet de mesurer des pièces du petit château à l'écran : { gauche, droite, haut, bas }.
	local function frameOf(Loft, screen, shop, parts)
		local box = { math.huge, -math.huge, math.huge, -math.huge }
		for _, tier in parts do
			for corner = 0, 7 do
				local half = tier.size / 2
				local x, y = seen(
					screen,
					shop,
					(Loft.frame() * roblox.CFrame.new(
						tier.at
							+ V(
								if corner % 2 == 0 then half.X else -half.X,
								if corner // 2 % 2 == 0 then half.Y else -half.Y,
								if corner // 4 == 0 then half.Z else -half.Z
							)
					)).Position
				)
				box = { math.min(box[1], x), math.max(box[2], x), math.min(box[3], y), math.max(box[4], y) }
			end
		end
		return box
	end

	T.describe("Vu des ateliers", function()
		T.it(
			"le château entier, à droite de la tige et tout près d'elle, ni sous la barre ni sous les pièces",
			function()
				local Loft, Sky, Layout = setup()
				for name, screen in SCREENS do
					for index, shop in Layout.WORKSHOPS do
						local where = `{name}, atelier {index}`
						local box = frameOf(Loft, screen, shop, partsOf(Loft))
						local wide = box[2] - box[1]
						local stem = seen(screen, shop, V(Sky.SITES.bean.x, Loft.TOP, Sky.SITES.bean.z))
						T.expect(box[1] > stem, `{where} : à gauche de la tige`)
						T.expect(
							box[1] - stem < wide,
							`{where} : à {box[1] - stem} pixels de la tige, large de {wide}`
						)
						T.expect(box[2] < screen.wide, `{where} : il sort de l'écran`)
						for _, part in partsOf(Loft) do
							local own = frameOf(Loft, screen, shop, { part })
							for _, bar in screen.bars do
								T.expect(
									own[2] < bar[1] or own[1] > bar[2] or own[3] > bar[3],
									`{where} : de {own[1]} à {own[2]}, à {own[3]} pour {bar[3]}`
								)
							end
						end
						if name == "PC" then
							-- Le prototype, trop petit pour qu'on lise ses étages, faisait 110 pixels
							T.expect(wide > 160, `{where} : large de {wide} pixels`)
						end
					end
				end
			end
		)

		T.it("il laisse voir le visage du volcan", function()
			local Loft, _, Layout = setup()
			local at
			for _, mark in Layout.LANDMARKS do
				at = if mark.id == "volcano" then mark else at
			end
			for name, screen in SCREENS do
				for index, shop in Layout.WORKSHOPS do
					local box = frameOf(Loft, screen, shop, partsOf(Loft))
					local right = seen(screen, shop, V(at.x + 35, 36, at.z))
					T.expect(right < box[1], `{name}, atelier {index} : {right} pour {box[1]}`)
				end
			end
		end)
	end)

	T.describe("Ce que le nuage ne cache pas", function()
		-- Cette méthode permet de savoir si une touffe du nuage, parallèle à l'écran, trait compris, passe devant `at` vu de `eye`.
		local function isHidden(puffs, eye, at): boolean
			for _, puff in puffs do
				local part = (puff.at - eye):Dot(LOOK) / (at - eye):Dot(LOOK)
				local gap = eye + (at - eye) * part - puff.at
				local x, y = gap:Dot(RIGHT) / (puff.size.X / 2 + 0.45), gap:Dot(UP) / (puff.size.Y / 2 + 0.45)
				if part > 0 and part < 1 and x * x + y * y < 1 then
					return true
				end
			end
			return false
		end

		T.it("des quatre ateliers : la porte et le visage du château, les yeux et la bouche du volcan", function()
			local Loft, _, Layout = setup()
			local puffs, first = Loft.puffs(), Loft.tier(1)
			local volcano
			for _, mark in Layout.LANDMARKS do
				volcano = if mark.id == "volcano" then mark else volcano
			end
			for index, shop in Layout.WORKSHOPS do
				local eye = V(shop.x, 11.5, shop.spawn) - LOOK * 32
				for _, x in { -11.2, -9.8, -4.7, 0, 4.7, 9.8, 11.2 } do
					for _, y in { Loft.SILL + 0.1, Loft.SILL + 2.7, Loft.SILL + 4 } do
						local at = (Loft.frame() * roblox.CFrame.new(x, y, first.size.Z / 2 + 0.1)).Position
						-- Entre la porte et les yeux, un bas de mur peut se noyer
						local isWall = math.abs(x) > 4.7 and y < Loft.SILL + 1
						T.expect(isWall or not isHidden(puffs, eye, at), `atelier {index} : façade en {x}, {y}`)
					end
				end
				for _, x in { -12, 0, 12 } do
					for _, y in { 50, 60, 70 } do
						T.expect(
							not isHidden(puffs, eye, V(volcano.x + x, y, volcano.z)),
							`atelier {index} : volcan en {x}, {y}`
						)
					end
				end
			end
		end)
	end)

	T.describe("Le nuage", function()
		T.it("la tige finie y entre, celle d'avant la dernière poussée s'arrête bien plus bas", function()
			local Loft, Sky = setup()
			local bean = Sky.SITES.bean
			local isIn, low = false, math.huge
			for _, puff in Loft.puffs() do
				local way = (V(bean.x, Loft.TOP, bean.z) - puff.at) / (puff.size / 2)
				isIn = isIn or way.Magnitude < 1
				low = math.min(low, puff.at.Y - puff.size.Y / 2)
			end
			T.expect(isIn, "le bout de la tige est hors du nuage")
			-- On marche et l'on saute dessous, caméra au-dessus de soi
			T.expect(low > 17.5, `le nuage descend à {low}`)
		end)

		T.it("il porte le château : sous chaque coin de sa façade, il y a du nuage", function()
			local Loft = setup()
			local own, puffs = Loft.CASTLE, Loft.puffs()
			for _, x in { -0.42, 0, 0.42 } do
				for _, z in { -0.42, 0, 0.42 } do
					local at = (Loft.frame() * roblox.CFrame.new(own.wide * x, -2.2, own.deep * z)).Position
					local isHeld = false
					for _, puff in puffs do
						isHeld = isHeld or ((at - puff.at) / (puff.size / 2)).Magnitude < 1
					end
					T.expect(isHeld, `rien sous {x}, {z}`)
				end
			end
		end)

		T.it("il s'efface pour une caméra qui y entre, ou qu'il sépare de son joueur, et pas du départ", function()
			local Loft, _, Layout = setup()
			local puffs, own = Loft.puffs(), Loft.CASTLE
			for _, shop in Layout.WORKSHOPS do
				local body = V(shop.x, 3, shop.spawn)
				T.expect(not Loft.isInside(puffs, body + V(-8, 15, 30), body, false))
			end
			T.expect(Loft.isInside(puffs, V(own.x, own.y - 3, own.z), V(own.x, 3, own.z - 10), false), "dedans")
			T.expect(Loft.isInside(puffs, V(own.x, 60, own.z), V(own.x, 3, own.z - 6), false), "au-dessus de lui")
			T.expect(not Loft.isInside(puffs, V(own.x, 14, own.z + 20), V(own.x, 3, own.z), false), "en dessous")
		end)
	end)

	T.describe("Un seul château à la fois", function()
		T.it("d'en bas on ne voit que le petit, de la cité que le vrai, à tout zoom", function()
			local Loft, Sky, Layout = setup()
			for turn = 0, 15 do
				for _, up in { 0, 15, 30, 45, 55 } do
					local angle, flat = turn * math.pi / 8, math.sqrt(60 ^ 2 - up ^ 2)
					local away = V(math.cos(angle) * flat, up, math.sin(angle) * flat)
					for _, island in Sky.ISLANDS do
						for _, side in { -1, 1 } do
							local eye = V(island.x, island.y + 4, island.z + side * island.halfZ) + away
							T.expect(Loft.isAloft(eye), `{island.id} : {eye}`)
						end
					end
					-- Le fond de la mer et la colline vont jusqu'au bord nord du monde
					-- Et en planeur, un peu plus haut que la colline
					for _, spot in
						{
							V(0, -8, Layout.EDGE.minZ),
							V(300, 40, Layout.EDGE.minZ),
							V(300, 54, Layout.EDGE.minZ),
							V(0, 4, 92),
						}
					do
						T.expect(not Loft.isAloft(spot + away), `en ville, caméra en {spot + away}`)
					end
				end
			end
		end)

		T.it("à l'écran : il prend les couleurs du vrai, s'en va là-haut et à la longue-vue", function()
			local player = Client.newPlayer(1, "Moi", { City = "bean=3:0,castle=0:0", Zones = "downtown,sky" })
			local loader, workspace = Client.world({ player })
			loader:require("src/shared/Sky").install()
			local spy = { isOn = false }
			loader.cache["src/client/CastleToys.luau"] = {
				isSpying = function(): boolean
					return spy.isOn
				end,
			}
			local view = loader:require("src/client/LoftView")
			local Castle, Loft = loader:require("src/shared/Castle"), loader:require("src/shared/Loft")
			workspace.CurrentCamera.CFrame = roblox.CFrame.new(7, 18, 122)
			view.start()
			view.step()

			-- Cette méthode permet de compter les étages en couleur, et ceux dont la couleur monte.
			local function count(): (number, number)
				local painted, rising = 0, 0
				for _, part in workspace.Loft:GetDescendants() do
					if part.Name == "Tier" and part.Color.R + part.Color.G + part.Color.B < 2.6 then
						painted += 1
					elseif part.Name == "Fill" and part.Transparency == 0 then
						rising += 1
					end
				end
				return painted, rising
			end
			T.expectEqual((count()), 0)
			-- Chaque touffe est parallèle à l'écran ; son contour, derrière elle, a le même milieu à l'image et la dépasse d'autant de tous côtés
			local camera, clouds, rims = workspace.CurrentCamera.CFrame, {}, {}
			for _, part in workspace.Loft.Cloud:GetChildren() do
				T.expect(part.CFrame.LookVector:Dot(camera.LookVector) > 0.9999)
				if part.Name ~= "Core" then
					table.insert(if part.Name == "Cloud" then clouds else rims, part)
				end
			end
			-- Celles du milieu n'ont pas de contour
			for index, puff in Loft.puffs() do
				if puff.isInner then
					table.insert(rims, index, false)
				end
			end
			T.expectEqual(#clouds, #rims)
			for index, cloud in clouds do
				if not rims[index] then
					continue
				end
				local front, back =
					camera:PointToObjectSpace(cloud.CFrame.Position),
					camera:PointToObjectSpace(rims[index].CFrame.Position)
				T.expect(back.Z < front.Z - 5, "le contour est devant")
				T.expectNear(back.X / back.Z, front.X / front.Z, 1e-3)
				T.expectNear(back.Y / back.Z, front.Y / front.Z, 1e-3)
				local more = rims[index].Size.X / -back.Z - cloud.Size.X / -front.Z
				T.expect(more * -front.Z > 0.4 and more * -front.Z < 1.4, `contour de {more * -front.Z} studs`)
			end
			player.set("City", "bean=3:0,castle=3:200000")
			view.step()
			local painted, rising = count()
			T.expectEqual(painted, 3)
			T.expectEqual(rising, 1)
			player.set("City", `bean=3:0,castle={Castle.COUNT}:0`)
			view.step()
			T.expectEqual((count()), Castle.COUNT)
			workspace.CurrentCamera.CFrame = roblox.CFrame.new(0, 100, -500)
			view.step()
			T.expectEqual(workspace:FindFirstChild("Loft"), nil, "là-haut")
			workspace.CurrentCamera.CFrame = roblox.CFrame.new(0, 150, -300)
			view.step()
			T.expect(workspace:FindFirstChild("Loft") ~= nil, "de retour en ville")
			spy.isOn = true
			view.step()
			T.expectEqual(workspace:FindFirstChild("Loft"), nil, "à la longue-vue")
		end)
	end)
end
