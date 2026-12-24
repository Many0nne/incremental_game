-- Étagères, fiche et écran de l'équipe, construits et affichés pour de vrai sans Studio (Stage) : un champ oublié arrêterait tout le client.
return function(T)
	local Stage = require("../lib/Stage")
	local roblox = require("@lune/roblox")
	local MUTES = { "Audio", "Effects", "TroopView" }

	-- Cette méthode permet de monter une scène avec un joueur déjà un peu équipé.
	local function setup(changes: { [string]: any }?, width: number?, height: number?)
		local attributes = {
			Coins = 1000,
			PotTier = 2,
			BrushTier = 1,
			BrushNotch = 1,
			Slots = 4,
			ShoeTier = 0,
			Team = "blot,zippy,grumpf,plume",
			Carnet = "blot=1,zippy=2,grumpf=1,plume=1,krok=4",
			Workshop = 3,
		}
		for name, value in changes or {} do
			attributes[name] = value
		end
		local stage: any = Stage.new(attributes, width or 1280, height or 720, MUTES)
		local character, root, humanoid = Stage.instance("Model"), Stage.instance("Part"), Stage.instance("Humanoid")
		root.Name, humanoid.Health = "HumanoidRootPart", 100
		root.Parent, humanoid.Parent = character, character
		stage.player.Character, stage.root = character, root
		return stage
	end

	-- Cette méthode permet de trouver un élément de l'écran par son nom.
	local function find(root, name: string): any
		for _, item in root:GetDescendants() do
			if item.Name == name then
				return item
			end
		end
		return nil
	end

	-- Cette méthode permet de lire tous les textes visibles sous un élément.
	local function words(root): string
		local list = {}
		local function visit(item)
			if item.Visible == false or item.Enabled == false then
				return
			end
			if item.Text and item.Text ~= "" then
				table.insert(list, item.Text)
			end
			for _, child in item:GetChildren() do
				visit(child)
			end
		end
		visit(root)
		return table.concat(list, " | ")
	end

	T.describe("Boutique à l'écran", function()
		T.it("toutes les étagères se garnissent, et chaque article s'y tient sur sa planche", function()
			local stage = setup()
			local ShopView = stage.loader:require("src/client/ShopView")
			local Upgrades = stage.loader:require("src/shared/Upgrades")
			local Shelves = stage.loader:require("src/shared/Shelves")
			local Layout = stage.loader:require("src/shared/Layout")
			-- L'épave de The Deep End aussi, comme si sa zone n'était plus en chantier
			stage.loader:require("src/shared/Zones").BY_ID.deep.need = 14
			ShopView.start(function() end, function() end)
			local shelves = stage.world:FindFirstChild("Shelves")
			local lowest = 0
			for shop in Layout.SHOPS do
				local count = 0
				for _, article in Upgrades.shelf(shop, Upgrades.reader(stage.player)) do
					if article.kind == "ball" then
						continue
					end
					count += 1
					local place = Shelves.place(shop, article.kind, article.tier)
					local name = if article.kind == "notch"
						then `{shop}_notch`
						else `{shop}_{article.kind}{article.tier}`
					local model = shelves:FindFirstChild(name)
					T.expect(model, name)
					local inverse = Shelves.stand(shop, article.kind, article.tier):Inverse()
					local low, high, wide = math.huge, -math.huge, 0
					for _, part in model:GetChildren() do
						-- Les images ont une marge vide, sous la planche
						if part.Name ~= "Cutout" then
							local at = inverse * part.CFrame
							local half = part.Size / 2
							local tall = math.abs(at.RightVector.Y) * half.X
								+ math.abs(at.UpVector.Y) * half.Y
								+ math.abs(at.LookVector.Y) * half.Z
							local across = math.abs(at.RightVector.X) * half.X
								+ math.abs(at.UpVector.X) * half.Y
								+ math.abs(at.LookVector.X) * half.Z
							low, high = math.min(low, at.Y - tall), math.max(high, at.Y + tall)
							wide = math.max(wide, math.abs(at.X) + across)
						end
					end
					if low < math.huge then
						lowest = math.min(lowest, low)
						T.expect(math.abs(low) < 0.25, `{name} : pied à {low}`)
						T.expect(high <= place.tall + 0.35, `{name} : {high} de haut, {place.tall} prévus`)
						T.expect(wide * 2 <= place.wide + 0.5, `{name} : {wide * 2} de large, {place.wide} prévus`)
					end
				end
				T.expect(count >= 3, shop)
			end
		end)

		T.it("une boutique en chantier ne montre rien : ni étagères, ni articles, ni invite", function()
			local stage = setup()
			local Zones = stage.loader:require("src/shared/Zones")
			Zones.BY_ID.deep.need = Zones.NEVER
			stage.loader:require("src/client/ShopView").start(function() end, function() end)
			T.expect(stage.world:FindFirstChild("Counter_art"))
			T.expect(not stage.world:FindFirstChild("Counter_wreck"))
			local count = 0
			for _, model in stage.world:FindFirstChild("Shelves"):GetChildren() do
				T.expect(not string.find(model.Name, "^wreck"), model.Name)
				count += 1
			end
			T.expect(count > 20, `{count}`)
		end)

		T.it("ouvrir, parcourir, trop cher, acheter, sortir : la fiche suit, sur PC comme sur téléphone", function()
			for _, size in { { 1280, 720 }, { 839, 378 } } do
				local stage = setup(nil, size[1], size[2])
				local ShopView = stage.loader:require("src/client/ShopView")
				local Layout = stage.loader:require("src/shared/Layout")
				stage.loader:require("src/shared/Zones").BY_ID.deep.need = 14
				local asked = {}
				ShopView.start(function(...)
					table.insert(asked, table.concat({ ... }, " "))
					return true
				end, function() end)
				local function pass(seconds: number)
					for _ = 1, math.ceil(seconds * 60) do
						ShopView.step(
							1 / 60,
							{ pity = 3, doubles = 1, copies = {} },
							stage.player:GetAttribute("Coins"),
							0,
							false,
							60
						)
					end
				end
				pass(1)
				local panel = stage.gui:FindFirstChild("Shop")
				for shop, place in Layout.SHOPS do
					stage.root.Position = roblox.Vector3.new(place.counter.x, 3, place.counter.z)
					ShopView.open(shop)
					pass(0.6)
					T.expect(panel.Enabled, shop)
					for _ = 1, 6 do
						ShopView.turn(1)
						pass(0.35)
						T.expect(#words(find(panel, "Card")) > 8, shop)
					end
					ShopView.leave()
					pass(0.6)
					T.expect(not panel.Enabled, shop)
				end
				local art = Layout.SHOPS.art.counter
				stage.root.Position = roblox.Vector3.new(art.x, 3, art.z)
				ShopView.open("art")
				pass(0.6)
				T.expect(string.find(words(panel), "Twin Jars", 1, true), words(panel))
				T.expect(string.find(words(panel), "400 → 1,000 ink", 1, true), words(panel))
				find(panel, "Buy").Activated.fire()
				T.expectEqual(asked[1], "buy pot 3")
				stage.player:SetAttribute("PotTier", 3)
				stage.player:SetAttribute("Coins", 550)
				ShopView.confirm("pot", 3)
				pass(1.2)
				T.expect(string.find(words(panel), "In use", 1, true), words(panel))
				find(panel, "Next").Activated.fire()
				pass(0.4)
				T.expect(string.find(words(panel), "Too expensive", 1, true), words(panel))
				ShopView.refuse("closed")
				pass(0.05)
				T.expect(string.find(words(panel), "still closed", 1, true), words(panel))
				find(panel, "Leave").Activated.fire()
				pass(0.5)
				T.expect(not ShopView.isOpen)
				T.expectEqual(stage.camera.CameraType, stage.enum.CameraType.Custom)
			end
		end)

		T.it("sur téléphone, les boutons vont au pouce ; à la manette, ils disent leurs touches", function()
			local stage = setup(nil, 839, 378)
			stage.input.PreferredInput = stage.enum.PreferredInput.Touch
			local ShopView = stage.loader:require("src/client/ShopView")
			ShopView.start(function() end, function() end)
			local panel = stage.gui:FindFirstChild("Shop")
			-- Fermé, il n'aurait rien à lire
			panel.Enabled = true
			local scale = find(panel, "UIScale").Scale
			for _, name in { "Previous", "Next", "Buy", "Leave" } do
				local size = find(panel, name).Size
				T.expect(size.X.Offset * scale >= 44 and size.Y.Offset * scale >= 44, name)
			end
			for _, item in find(panel, "Bar"):GetDescendants() do
				T.expect(not (item.Text == "Enter" and item.Visible), "aucune touche au doigt")
			end
			stage.input.PreferredInput = stage.enum.PreferredInput.Gamepad
			T.expect(string.find(words(find(panel, "Buy")), "A", 1, true))
			T.expect(string.find(words(find(panel, "Leave")), "X", 1, true))
		end)
	end)

	T.describe("Équipe à l'écran", function()
		T.it("s'ouvre chez soi, montre les cases fermées, échange, et ne vend rien", function()
			for _, size in { { 1280, 720 }, { 839, 320 } } do
				local stage = setup(nil, size[1], size[2])
				local Album = stage.loader:require("src/shared/Album")
				local CrewView = stage.loader:require("src/client/CrewView")
				local asked = {}
				CrewView.start(function(...)
					table.insert(asked, table.concat({ ... }, " "))
					return true
				end, function() end)
				local album = Album.read(function(name)
					return stage.player:GetAttribute(name)
				end)
				CrewView.step(1 / 60, album, true)
				CrewView.open()
				CrewView.step(1 / 60, album, true)
				local panel = stage.gui:FindFirstChild("Crew")
				T.expect(panel.Enabled)
				local most = stage.loader:require("src/shared/Upgrades").MAX_SLOTS
				T.expect(string.find(words(panel), `4 / {most} slots`, 1, true), words(panel))
				T.expect(not string.find(words(panel), "coins", 1, true) and not find(panel, "Buy"), "rien à acheter")
				local locks = 0
				for _, item in panel:GetDescendants() do
					locks += if item.Name == "atelier/case_verrou" then 1 else 0
				end
				T.expectEqual(locks, most - 4)
				-- Krok attend : il est déjà choisi, une case suffit
				find(panel, "Slot2").Activated.fire()
				T.expectEqual(asked[1], "equip 2 krok")
				CrewView.confirm({ type = "equip", slot = 2, id = "krok" })
				CrewView.step(1 / 60, album, true)
				find(panel, "Slot9").Activated.fire()
				CrewView.step(1 / 60, album, true)
				T.expect(string.find(words(panel), "at the kiosk", 1, true), words(panel))
				T.expectEqual(#asked, 1)
				CrewView.step(1 / 60, album, false)
				T.expect(not CrewView.isOpen, "s'éloigner ferme")
			end
		end)

		T.it("un appui sur le papier, entre deux cases, ne ferme ni l'équipe, ni l'album ; dehors, si", function()
			for name, panel in { CrewView = "Crew", NotebookView = "Notebook" } do
				local stage = setup()
				local Album = stage.loader:require("src/shared/Album")
				local view = stage.loader:require(`src/client/{name}`)
				view.start(function()
					return true
				end, function() end)
				local album = Album.read(function(attribute)
					return stage.player:GetAttribute(attribute)
				end)
				view.step(1 / 60, album, true)
				view.open()
				local gui = stage.gui:FindFirstChild(panel)
				-- Dans Roblox, seul un bouton arrête l'appui destiné au voile dessous : il couvre tout le livre, sous ses pages
				local floor = find(gui, "Book"):FindFirstChild("Floor")
				T.expectEqual(floor.ClassName, "TextButton", panel)
				T.expect(floor.Size.X.Scale == 1 and floor.Size.Y.Scale == 1 and floor.ZIndex == 0, panel)
				floor.Activated.fire()
				T.expect(view.isOpen, `{panel} : fermé par son papier`)
				find(gui, "Veil").Activated.fire()
				T.expect(not view.isOpen, `{panel} : dehors`)
			end
		end)

		T.it("une case vide, un seul gribouillis, tous les gribouillis", function()
			local all = {}
			for _, id in
				{
					"blot",
					"zippy",
					"grumpf",
					"plume",
					"mine",
					"krok",
					"skwiz",
					"radin",
					"boucan",
					"tako",
					"buvard",
					"piko",
					"volt",
					"megalo",
					"kado",
					"plouf",
				}
			do
				table.insert(all, `{id}=1`)
			end
			for _, case in
				{
					{ Slots = 1, Team = "blot", Carnet = "blot=1" },
					{ Slots = 6, Team = "blot,zippy,grumpf,plume,,", Carnet = "blot=1,zippy=1,grumpf=1,plume=1" },
					{ Slots = 16, Team = "blot,,,,,,,,,,,,,,,", Carnet = table.concat(all, ",") },
				}
			do
				local stage = setup(case)
				local Album = stage.loader:require("src/shared/Album")
				local CrewView = stage.loader:require("src/client/CrewView")
				CrewView.start(function()
					return true
				end, function() end)
				local album = Album.read(function(name)
					return stage.player:GetAttribute(name)
				end)
				CrewView.step(1 / 60, album, true)
				CrewView.open()
				for slot = 1, 16 do
					CrewView.step(1 / 60, album, true)
					find(stage.gui, `Slot{slot}`).Activated.fire()
				end
				CrewView.step(3, album, true)
			end
		end)
	end)

	T.describe("Kiosque et bocaux", function()
		T.it("le distributeur et celui qui attend se construisent et vivent sans invite", function()
			local stage = setup()
			local DispenserView = stage.loader:require("src/client/DispenserView")
			local WaitingView = stage.loader:require("src/client/WaitingView")
			local Album = stage.loader:require("src/shared/Album")
			local album = Album.read(function(name)
				return stage.player:GetAttribute(name)
			end)
			DispenserView.start()
			WaitingView.start()
			for _ = 1, 3 do
				DispenserView.step(1 / 60, album, stage.root.Position)
				WaitingView.step(1 / 60, album, true, stage.root.Position)
			end
			DispenserView.shake()
			DispenserView.step(1 / 60, album, nil)
			for _, item in stage.world:GetDescendants() do
				T.expect(item.ClassName ~= "ProximityPrompt" and item.ClassName ~= "BillboardGui", item.Name)
			end
		end)

		T.it("le compte au dos se lit à 14 px au moins sur un petit téléphone, et ne bouge pas sur PC", function()
			for _, case in { { 1920, 1080, 1 }, { 839, 378, 1.3 } } do
				local stage = setup({ Ink = 90, Capacity = 400 }, case[1], case[2])
				local GearView = stage.loader:require("src/client/GearView")
				-- La caméra du jeu : 27 studs derrière
				stage.camera.CFrame = roblox.CFrame.new(0, 12, 26)
				GearView.step(1 / 60)
				GearView.step(1 / 60)
				local count = GearView.gears[stage.player].count
				T.expectEqual(count.text, "90/400")
				T.expect(count.grown >= case[3] and (case[3] > 1 or count.grown == 1), `{case[1]} : {count.grown}`)
				local distance = (stage.camera.CFrame.Position - count.part.Position).Magnitude
				local pixels = 1.2 * count.grown * case[2] / (2 * math.tan(math.rad(35)) * distance)
				T.expect(pixels >= 14, `{pixels} px`)
			end
		end)
	end)
end
