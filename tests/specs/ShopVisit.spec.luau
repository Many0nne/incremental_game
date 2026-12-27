-- La visite d'une boutique vue du client : la caméra n'est jamais perdue, quoi qu'il arrive au joueur pendant qu'il regarde une étagère.
-- L'écran, les articles et les sons sont remplacés par des témoins ; la caméra, les places et les règles sont les vraies.
return function(T, Loader)
	local roblox = require("@lune/roblox")
	local Vector3 = roblox.Vector3
	local CFrame = setmetatable({
		-- Celui de Lune tourne le dos à sa cible (voir Framing.spec)
		lookAt = function(at, target)
			local back = (at - target).Unit
			local right = Vector3.new(0, 1, 0):Cross(back).Unit
			return roblox.CFrame.fromMatrix(at, right, back:Cross(right), back)
		end,
	}, { __index = roblox.CFrame })
	local STEP = 1 / 60

	-- Cette méthode permet de fabriquer un personnage : un corps, une vie, une pièce visible et le compte au dos des bocaux.
	local function newCharacter(x: number, z: number)
		local root = { Position = Vector3.new(x, 3, z), Parent = true, LocalTransparencyModifier = 0 }
		local humanoid = { Health = 100 }
		local count = { Enabled = true }
		function root.IsA(_, class)
			return class == "BasePart"
		end
		function count.IsA(_, class)
			return class == "SurfaceGui"
		end
		local character = { root = root, humanoid = humanoid, count = count }
		function character.FindFirstChildOfClass()
			return humanoid
		end
		function character.FindFirstChild()
			return root
		end
		function character.GetDescendants()
			return { root, count }
		end
		return character
	end

	-- Cette méthode permet d'installer un joueur au comptoir de l'Art Shop, et un voisin à côté de lui.
	local function setup()
		local camera = {
			CFrame = CFrame.lookAt(Vector3.new(80, 20, 96), Vector3.new(115, 3, 96)),
			CameraType = "?",
			FieldOfView = 70,
			ViewportSize = roblox.Vector2.new(1280, 720),
		}
		local attributes = { Coins = 200, PotTier = 1, BrushTier = 1, BrushNotch = 0, Slots = 1, ShoeTier = 0 }
		local player = { UserId = 1, Character = newCharacter(113, 96) }
		function player.GetAttribute(_, name)
			return attributes[name]
		end
		local neighbor = { UserId = 2, Character = newCharacter(116, 94) }
		local players = { player, neighbor }
		local Players = { LocalPlayer = player }
		function Players.GetPlayers()
			return players
		end
		local loader = Loader.new({ Players = Players }, {
			CFrame = CFrame,
			Vector2 = roblox.Vector2,
			workspace = { CurrentCamera = camera },
			-- Les invites du comptoir : Lune ne connaît pas leur signal
			Instance = {
				new = function()
					return { Triggered = { Connect = function() end } }
				end,
			},
		})
		loader.globals.script = { Parent = loader.game:GetService("StarterPlayer").StarterPlayerScripts.Client }
		camera.CameraType = loader.Enum.CameraType.Custom
		local told = { asked = {}, shown = false, refused = 0, taken = 0 }
		loader.cache["src/client/Audio.luau"] = { play = function() end }
		loader.cache["src/client/Effects.luau"] = { burst = function() end }
		loader.cache["src/client/TroopView.luau"] = { cheer = function() end }
		loader.cache["src/client/OddsView.luau"] =
			{ isOpen = false, start = function() end, close = function() end, step = function() end }
		loader.cache["src/client/ShelfView.luau"] = {
			step = function() end,
			middle = function()
				return Vector3.zero
			end,
			take = function()
				told.taken += 1
			end,
			start = function() end,
		}
		loader.cache["src/client/ShopPanel.luau"] = {
			setShown = function(isShown)
				told.shown = isShown
			end,
			step = function(_, view)
				told.view = view
			end,
			refuse = function()
				told.refused += 1
			end,
			cheer = function() end,
			start = function() end,
		}
		local ShopView = loader:require("src/client/ShopView")
		local ShopCamera = loader:require("src/client/ShopCamera")
		-- Cette méthode permet de laisser passer du temps ; `covered` : une boulette s'ouvre par-dessus.
		local function pass(seconds: number, covered: boolean?)
			for _ = 1, math.ceil(seconds / STEP) do
				ShopView.step(STEP, { pity = 0, doubles = 0, copies = {} }, attributes.Coins, covered == true, 60)
			end
		end
		pass(1)
		return {
			view = ShopView,
			lens = ShopCamera,
			camera = camera,
			player = player,
			neighbor = neighbor,
			players = players,
			attributes = attributes,
			told = told,
			pass = pass,
			custom = loader.Enum.CameraType.Custom,
			scriptable = loader.Enum.CameraType.Scriptable,
		}
	end

	-- Cette méthode permet de vérifier que tout est rendu : la caméra, l'écran, les corps.
	local function expectFree(shop, what: string)
		T.expectEqual(shop.camera.CameraType, shop.custom, what)
		T.expect(not shop.view.isOpen and not shop.lens.isOn() and not shop.told.shown, what)
		for _, one in { shop.player, shop.neighbor } do
			if one.Character then
				T.expectEqual(one.Character.root.LocalTransparencyModifier, 0, what)
				T.expect(one.Character.count.Enabled, what)
			end
		end
	end

	T.describe("Visite d'une boutique", function()
		T.it("la caméra se place, glisse, fait le tour, puis revient d'où elle était", function()
			local shop = setup()
			local before = shop.camera.CFrame
			shop.view.open("art")
			shop.pass(0.6)
			T.expectEqual(shop.camera.CameraType, shop.scriptable)
			T.expectEqual(shop.told.view.article.name, "Big Jar")
			T.expect(shop.camera.CFrame.Position.X > 105, "dans la boutique")
			local seen = {}
			for _ = 1, 7 do
				seen[shop.told.view.article.name] = true
				shop.view.turn(1)
				shop.pass(0.4)
			end
			T.expectEqual(shop.told.view.article.name, "Big Jar", "après le dernier, le premier")
			local count = 0
			for _ in seen do
				count += 1
			end
			T.expectEqual(count, 7)
			shop.view.leave()
			shop.pass(0.4)
			expectFree(shop, "sortie")
			T.expect((shop.camera.CFrame.Position - before.Position).Magnitude < 0.05, "à sa place")
			T.expect(shop.camera.CFrame.LookVector:Dot(before.LookVector) > 0.999, "dans le même sens")
		end)

		T.it(
			"sortie en moins d'une seconde, même en marchant : la caméra rejoint le joueur là où il est",
			function()
				local shop = setup()
				local offset = shop.camera.CFrame.Position - shop.player.Character.root.Position
				shop.view.open("art")
				shop.pass(0.6)
				local root = shop.player.Character.root
				root.Position = Vector3.new(100, 3, 96)
				shop.pass(0.02)
				T.expect(not shop.view.isOpen, "s'éloigner ferme")
				root.Position = Vector3.new(90, 3, 90)
				shop.pass(0.4)
				expectFree(shop, "éloigné")
				T.expect((shop.camera.CFrame.Position - root.Position - offset).Magnitude < 0.05, "autour de lui")
			end
		)

		T.it("mort devant l'étagère, ou pendant le retour : la caméra est rendue dans l'instant", function()
			for _, moment in { "entrée", "étagère", "retour" } do
				local shop = setup()
				shop.view.open("art")
				shop.pass(if moment == "entrée" then 0.1 else 0.6)
				if moment == "retour" then
					shop.view.leave()
					shop.pass(0.05)
				end
				shop.player.Character.humanoid.Health = 0
				shop.pass(0.01)
				expectFree(shop, moment)
				shop.view.open("art")
				T.expect(not shop.view.isOpen, "à terre, on n'entre pas")
			end
		end)

		T.it("personnage disparu : pareil", function()
			local shop = setup()
			shop.view.open("art")
			shop.pass(0.6)
			shop.player.Character = nil
			shop.pass(0.01)
			expectFree(shop, "disparu")
		end)

		T.it("Roblox reprend la caméra (réapparition) : la boutique ouverte la garde, la sortie la rend", function()
			local shop = setup()
			shop.view.open("art")
			shop.pass(0.6)
			shop.camera.CameraType = shop.custom
			shop.pass(0.02)
			T.expectEqual(shop.camera.CameraType, shop.scriptable)
			shop.view.leave()
			shop.pass(0.4)
			expectFree(shop, "rendue")
		end)

		T.it("à deux au comptoir, les corps s'effacent ; le voisin peut partir pendant ce temps", function()
			local shop = setup()
			shop.view.open("art")
			shop.pass(0.6)
			for _, one in { shop.player, shop.neighbor } do
				T.expectEqual(one.Character.root.LocalTransparencyModifier, 1)
				T.expect(not one.Character.count.Enabled)
			end
			table.remove(shop.players, 2)
			shop.pass(0.3)
			T.expect(shop.view.isOpen)
			shop.view.leave()
			shop.pass(0.4)
			expectFree(shop, "voisin parti")
		end)

		T.it("une boulette s'ouvre par-dessus : l'écran s'efface, puis revient au même article", function()
			local shop = setup()
			shop.view.open("art")
			shop.pass(0.6)
			shop.pass(1, true)
			T.expect(not shop.told.shown and shop.view.isOpen)
			shop.pass(0.1)
			T.expect(shop.told.shown)
			T.expectEqual(shop.told.view.article.name, "Big Jar")
		end)

		T.it("l'appui qui ouvre n'achète ni ne ferme, celui qui ferme ne rouvre pas", function()
			local shop = setup()
			shop.view.start(function(...)
				table.insert(shop.told.asked, { ... })
				return true
			end, function() end)
			shop.view.open("art")
			shop.view.leave()
			shop.view.buy()
			T.expect(shop.view.isOpen)
			T.expectEqual(#shop.told.asked, 0)
			shop.pass(0.6)
			shop.view.buy()
			T.expectEqual(table.concat(shop.told.asked[1], " "), "buy pot 2")
			shop.view.turn(1)
			shop.pass(0.4)
			T.expectEqual(shop.told.view.button, "Big Jar first")
			shop.view.buy()
			T.expectEqual(#shop.told.asked, 1, "ce n'est pas son tour : rien n'est demandé")
			T.expectEqual(shop.told.refused, 1)
			shop.view.leave()
			shop.view.open("art")
			T.expect(not shop.view.isOpen)
			shop.pass(0.5)
			shop.view.open("art")
			T.expect(shop.view.isOpen)
		end)

		T.it("acheté : l'article saute, le bouton change, et l'on regarde toujours le même", function()
			local shop = setup()
			shop.view.open("art")
			shop.pass(0.6)
			shop.attributes.PotTier, shop.attributes.Coins = 2, 50
			shop.view.confirm("pot", 2)
			shop.pass(0.1)
			T.expectEqual(shop.told.taken, 1)
			T.expectEqual(shop.told.view.article.name, "Big Jar")
			T.expectEqual(shop.told.view.button, "In use")
		end)
	end)
end
