-- Trombones, manteau de Smudge, calque et commandes à l'écran (#77), construits et animés pour de vrai sans Studio (Stage).
return function(T)
	local Stage = require("../lib/Stage")
	local fs = require("@lune/fs")
	local luau = require("@lune/luau")
	local roblox = require("@lune/roblox")
	local V = roblox.Vector3.new
	local STEP = 1 / 60

	-- Cette méthode permet de monter une scène avec un joueur chez lui ; `changes` : ses attributs, `width` et `height` : son écran.
	local function setup(changes: { [string]: any }?, width: number?, height: number?)
		local attributes = {
			Coins = 1000,
			PotTier = 2,
			BrushTier = 1,
			BrushNotch = 0,
			ShoeTier = 0,
			Slots = 4,
			Team = "blot,zippy,grumpf,plume",
			Carnet = "blot=1,zippy=2,grumpf=1,plume=16",
			Workshop = 3,
			Clips = 4,
			ClipsFound = 9,
			ClipSpots = "busStop,couch",
			Sheets = 0,
			Trace = "",
			Order = "",
		}
		for name, value in changes or {} do
			attributes[name] = value
		end
		return Stage.new(attributes, width or 1280, height or 720, { "Audio", "Effects", "TroopView" }) :: any
	end

	-- Cette méthode permet de trouver un élément par son nom.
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

	-- Cette méthode permet de lire les trombones du joueur de la scène, comme le client.
	local function clipsOf(stage)
		return stage.loader:require("src/shared/Clips").read(function(name: string)
			return stage.player:GetAttribute(name)
		end)
	end

	T.describe("Le client", function()
		T.it("son point d'entrée compile : Luau refuse au-delà de 200 variables locales", function()
			for _, name in
				{
					"init.client",
					"ClipView",
					"CoatView",
					"TraceTag",
					"DialogueView",
					"PocketView",
					"SignView",
					"MonsterView",
				}
			do
				local ok, problem = pcall(luau.compile, fs.readFile(`src/client/{name}.luau`))
				T.expect(ok, `{name} : {problem}`)
			end
		end)
	end)

	T.describe("Les trombones dans le monde", function()
		T.it("debout dans leur coin quand le joueur est là ; pris, ils filent à lui et ne reviennent pas", function()
			local stage = setup()
			local ClipView = stage.loader:require("src/client/ClipView")
			local Clips = stage.loader:require("src/shared/Clips")
			ClipView.start()
			local folder = stage.world:FindFirstChild("Clips")
			-- Cette méthode permet de compter les trombones dessinés.
			local function count(): number
				local total = 0
				for _, part in folder:GetChildren() do
					total += if part.Name == "Clip" then 1 else 0
				end
				return total
			end
			local bus = Clips.BY_ID.busStop
			ClipView.step(STEP, clipsOf(stage).spots, nil)
			T.expectEqual(count(), 0, "pas de corps, pas de trombone")
			ClipView.step(STEP, clipsOf(stage).spots, V(bus.x, 3, bus.z + 20))
			T.expectEqual(count(), 2)
			for _, part in folder:GetChildren() do
				if part.Name == "Clip" then
					local foot = part.Position.Y - part.Size.Y / 2
					T.expect(foot > 0 and foot < 0.4, `debout au sol : {foot}`)
				end
			end
			stage.player:SetAttribute("ClipSpots", "couch")
			ClipView.onTake({ spot = "busStop", x = bus.x, z = bus.z }, function()
				return V(bus.x, 3, bus.z)
			end)
			ClipView.step(STEP, clipsOf(stage).spots, V(bus.x, 3, bus.z))
			T.expectEqual(count(), 2, "l'un vole, l'autre attend")
			for _ = 1, 40 do
				ClipView.step(STEP, clipsOf(stage).spots, V(bus.x, 3, bus.z))
			end
			T.expectEqual(count(), 1)
			ClipView.onDrop({ id = 1, x = 10, z = 10, seconds = 2 })
			ClipView.step(STEP, {}, V(0, 3, 0))
			T.expectEqual(count(), 1, "celui du monstre")
			for _ = 1, 150 do
				ClipView.step(STEP, {}, V(0, 3, 0))
			end
			T.expectEqual(count(), 0, "son temps est passé")
			ClipView.pay(V(0, 5, 0), 3, 1, function()
				return V(0, 3, 0)
			end)
			ClipView.step(STEP, {}, V(0, 3, 0))
			T.expectEqual(count(), 3)
			for _ = 1, 60 do
				ClipView.step(STEP, {}, V(0, 3, 0))
			end
			T.expectEqual(count(), 0)
		end)
	end)

	T.describe("Le manteau de Smudge", function()
		T.it(
			"montre le calque et son prix en trombones, achète, refuse, se ferme, et rend la fiche aux boutiques",
			function()
				for _, size in { { 1280, 720 }, { 839, 378 }, { 705, 338 } } do
					local stage = setup(nil, size[1], size[2])
					local Layout = stage.loader:require("src/shared/Layout")
					local ShopView = stage.loader:require("src/client/ShopView")
					local CoatView = stage.loader:require("src/client/CoatView")
					local price = stage.loader:require("src/shared/Clips").sheet.price
					local asked, shops = {}, {}
					local function ask(...)
						table.insert(asked, table.concat({ ... }, " "))
						return true
					end
					ShopView.start(function(...)
						table.insert(shops, table.concat({ ... }, " "))
						return true
					end, function() end)
					CoatView.start(ask)
					local panel = stage.gui:FindFirstChild("Shop")
					local root = { Position = V(Layout.CHARACTERS.smudge.x + 3, 3, Layout.CHARACTERS.smudge.z - 3) }
					-- Cette méthode permet de laisser passer un peu de temps devant lui.
					local function pass(seconds: number)
						for _ = 1, math.ceil(seconds * 60) do
							CoatView.step(STEP, clipsOf(stage), root)
						end
					end
					pass(0.1)
					T.expect(not panel.Enabled)
					CoatView.open()
					pass(0.5)
					T.expect(panel.Enabled)
					local text = words(panel)
					T.expect(
						string.find(text, "Tracing Paper", 1, true) and string.find(text, `4 / {price} clips`, 1, true),
						text
					)
					T.expect(find(panel, "Next").Visible, "quatre objets : les flèches passent de l'un à l'autre")
					T.expect(find(panel, "butin/trombone"), "payé en trombones")
					find(panel, "Buy").Activated.fire()
					T.expectEqual(#asked, 0, "il lui en manque")
					stage.player:SetAttribute("Clips", price + 2)
					pass(0.1)
					find(panel, "Buy").Activated.fire()
					T.expectEqual(asked[1], "clips buy sheet")
					T.expectEqual(#shops, 0, "la boutique n'a rien reçu")
					CoatView.answer({ ok = false, reason = "clips" })
					pass(0.05)
					T.expect(string.find(words(panel), "Not enough clips", 1, true), words(panel))
					-- Le panneau, la poche pleine : il faut d'abord s'en servir
					find(panel, "Next").Activated.fire()
					stage.player:SetAttribute("Pocket", "sign=3,stencil=0,mustache=1")
					pass(2)
					T.expect(string.find(words(panel), "Wet Paint Sign", 1, true), words(panel))
					T.expect(string.find(words(panel), "use one!", 1, true), words(panel))
					find(panel, "Buy").Activated.fire()
					T.expectEqual(#asked, 1)
					find(panel, "Next").Activated.fire()
					pass(0.1)
					find(panel, "Buy").Activated.fire()
					T.expectEqual(asked[2], "clips buy stencil")
					CoatView.answer({ ok = true })
					find(panel, "Leave").Activated.fire()
					T.expect(not CoatView.isOpen and not panel.Enabled)
					CoatView.open()
					root.Position = V(0, 3, 0)
					pass(0.05)
					T.expect(not CoatView.isOpen, "s'éloigner ferme")
					-- La fiche est rendue : l'Art Shop s'en sert comme avant, flèches et pièces comprises
					local character, body, humanoid =
						Stage.instance("Model"), Stage.instance("Part"), Stage.instance("Humanoid")
					body.Name, humanoid.Health = "HumanoidRootPart", 100
					body.Parent, humanoid.Parent = character, character
					stage.player.Character = character
					local art = Layout.SHOPS.art.counter
					body.Position = V(art.x, 3, art.z)
					for _ = 1, 60 do
						ShopView.step(STEP, { pity = 3, doubles = 1, copies = {} }, 1000, 0, false)
					end
					ShopView.open("art")
					for _ = 1, 40 do
						ShopView.step(STEP, { pity = 3, doubles = 1, copies = {} }, 1000, 0, false)
					end
					T.expect(find(panel, "Next").Visible)
					T.expect(find(panel, "interface/piece"), "payé en pièces")
					find(panel, "Buy").Activated.fire()
					T.expectEqual(#shops, 1)
				end
			end
		)
	end)

	T.describe("La poche à l'écran", function()
		T.it(
			"vide, elle n'existe pas ; ouverte, chaque ligne dit ce que fait l'objet ; un appui s'en sert et referme",
			function()
				for _, size in { { 1280, 720 }, { 839, 378 }, { 705, 338 } } do
					local stage = setup(nil, size[1], size[2])
					local PocketView = stage.loader:require("src/client/PocketView")
					local root, used = Stage.instance("Frame"), {}
					PocketView.start(root, function(id)
						table.insert(used, id)
					end)
					PocketView.layout(12, 200)
					local function get(name: string): any
						return stage.player:GetAttribute(name)
					end
					T.expectEqual(PocketView.step(get, false), 0)
					PocketView.toggle()
					PocketView.use("sign")
					T.expect(not PocketView.isOpen and #used == 0, "rien dedans")
					stage.player:SetAttribute("Pocket", "sign=2,stencil=0,mustache=1")
					stage.player:SetAttribute("SignWait", 40)
					T.expectEqual(PocketView.step(get, false), 3)
					PocketView.toggle()
					PocketView.step(get, false)
					local text = words(root)
					T.expect(string.find(text, "Ready in 40 s", 1, true), text)
					T.expect(string.find(text, "x2", 1, true) and string.find(text, "it gets ANGRY", 1, true), text)
					-- Une ligne se touche au pouce sur le plus petit écran
					T.expect(find(root, "sign").Size.Y.Offset * 0.58 >= 46)
					find(root, "mustache").Activated.fire()
					T.expectEqual(table.concat(used, ","), "mustache")
					T.expect(not PocketView.isOpen and not find(root, "Pocket").Visible)
					PocketView.toggle()
					PocketView.step(get, true)
					T.expect(not PocketView.isOpen, "un écran s'ouvre : elle se referme")
				end
			end
		)

		T.it(
			"sa liste ne couvre ni le carnet, ni la musique, et tient dans l'écran, sur PC comme sur Galaxy A06",
			function()
				for _, case in
					{
						{ 1280, 720, "KeyboardAndMouse" },
						{ 1920, 1080, "KeyboardAndMouse" },
						{ 839, 378, "Touch" },
						{ 705, 338, "Touch" },
					}
				do
					local stage = setup({ Pocket = "sign=1,stencil=1,mustache=1", Health = 100 }, case[1], case[2])
					stage.input.PreferredInput = stage.enum.PreferredInput[case[3]]
					local starter = Stage.instance("StarterGui")
					starter.SetCoreGuiEnabled = function() end
					stage.loader.services.StarterGui = starter
					local screen = stage.loader.services.GuiService
					screen.TopbarInset = { Min = { X = 200, Y = 0 }, Width = case[1] - 400, Height = 58 }
					screen.GetGuiInset = function()
						return roblox.Vector2.new(0, 36)
					end
					local Hud = stage.loader:require("src/client/Hud")
					Hud.start({
						notebook = function() end,
						quests = function() end,
						gift = function() end,
						pocket = function() end,
						use = function() end,
					}, function() end)
					-- Cette méthode permet de lire le rectangle d'un élément, en unités de l'interface.
					local function box(name: string)
						local item = find(stage.gui, name)
						T.expect(item, name)
						local at, size = item.Position, item.Size
						return {
							left = at.X.Offset,
							top = at.Y.Offset,
							right = at.X.Offset + size.X.Offset,
							bottom = at.Y.Offset + size.Y.Offset,
						}
					end
					local tray = box("Pocket")
					for _, name in { "NotebookButton", "QuestsButton", "PocketButton", "MusicButton" } do
						local other = box(name)
						local isApart = tray.left >= other.right
							or tray.right <= other.left
							or tray.top >= other.bottom
							or tray.bottom <= other.top
						T.expect(isApart, `{case[1]} : la liste couvre {name}`)
					end
					local scale = math.clamp(math.min(case[2] / 720, case[1] / 1060), 0.58, 1.25)
					T.expect(tray.right * scale < case[1] * 0.6 and tray.bottom * scale < case[2] - 73, "dans l'écran")
				end
			end
		)

		T.it("le panneau se plante au sol avec son cercle, puis s'en va avec son temps", function()
			local stage = setup()
			local SignView = stage.loader:require("src/client/SignView")
			local Pocket = stage.loader:require("src/shared/Pocket")
			SignView.step(STEP)
			SignView.place({ x = 10, z = -5, seconds = 1 })
			for _ = 1, 30 do
				SignView.step(STEP)
			end
			local board, ring = find(stage.world, "WetPaintSign"), find(stage.world, "WetPaintRing")
			T.expectEqual(ring.Size.X, Pocket.sign.radius * 2)
			T.expect(math.abs(board.Position.X - 10) < 0.01 and board.Position.Y > 2, "debout sur la page")
			for _ = 1, 60 do
				SignView.step(STEP)
			end
			T.expect(not find(stage.world, "WetPaintSign") and not find(stage.world, "WetPaintRing"))
		end)

		T.it("la moustache se colle sur chaque monstre, du bon côté, avec sa vie et son niveau", function()
			local stage = setup()
			local Fields = stage.loader:require("src/shared/Fields")
			local Framing = stage.loader:require("src/shared/Framing")
			local Species = stage.loader:require("src/shared/Species")
			stage.loader.cache["src/client/DrawingView.luau"] = { here = { field = Fields.LIST[1] } }
			local MonsterView = stage.loader:require("src/client/MonsterView")
			local MonsterStyles = stage.loader:require("src/client/MonsterStyles")
			for id, species in Species.LIST do
				for _, side in { -20, 20 } do
					MonsterView.onEvent({
						act = "appear",
						id = id,
						species = species.id,
						level = 3,
						health = 40,
						x = 0,
						z = 0,
						seconds = 0.1,
					}, function() end)
					local function pass(seconds: number)
						for _ = 1, math.ceil(seconds * 60) do
							local camera = stage.camera
							MonsterView.step(STEP, Framing.view(camera.CFrame, camera.FieldOfView, 1.7, V(side, 3, 0)))
						end
					end
					pass(0.6)
					MonsterView.anger({ monster = id, level = 5, health = 60, most = 68 })
					pass(0.2)
					local folder = stage.world:FindFirstChild("Monsters")
					local mustache, face =
						find(folder, "objets/moustache"), find(folder, `{MonsterStyles[species.id].art}_attaque`)
					T.expect(mustache, species.id)
					T.expect(face.Visible, `{species.id} montre les dents`)
					local place = MonsterStyles[species.id].mustache
					local x = mustache.Position.X.Scale * 512
					T.expect(math.abs(x - place.x) < 0.01 or math.abs(x - (512 - place.x)) < 0.01, `{x}`)
					T.expect(string.find(words(stage.gui), "5", 1, true), "son niveau")
					MonsterView.onEvent({ act = "left", id = id, x = 0, z = 0 }, function() end)
					pass(3)
					T.expect(not find(folder, "objets/moustache"), "partie avec lui")
				end
			end
			MonsterView.anger({ monster = 9, level = 5, health = 60, most = 68 })
		end)
	end)

	T.describe("Le calque dans l'écran de l'équipe", function()
		T.it("rien sans calque ; un bouton avec ; puis où il en est, sur le bon gribouillis seulement", function()
			local stage = setup()
			local Album = stage.loader:require("src/shared/Album")
			local CrewView = stage.loader:require("src/client/CrewView")
			local asked = {}
			CrewView.start(function(...)
				table.insert(asked, table.concat({ ... }, " "))
				return true
			end, function() end)
			-- Cette méthode permet de rafraîchir l'écran et de lire ce qu'il dit.
			local function look(): string
				local album = Album.read(function(name)
					return stage.player:GetAttribute(name)
				end)
				CrewView.step(STEP, album, true)
				return words(stage.gui:FindFirstChild("Crew"))
			end
			look()
			CrewView.open()
			local tag = find(stage.gui, "Trace")
			look()
			T.expect(not tag.Visible)
			stage.player:SetAttribute("Sheets", 1)
			T.expect(string.find(look(), "Trace me!", 1, true))
			tag.Activated.fire()
			T.expectEqual(asked[1], "clips stick blot")
			find(stage.gui, "Slot4").Activated.fire()
			look()
			T.expect(not tag.Visible, "Plume a toutes ses étoiles")
			stage.player:SetAttribute("Sheets", 1)
			stage.player:SetAttribute("Trace", "blot:12:40")
			look()
			T.expect(not tag.Visible)
			find(stage.gui, "Slot1").Activated.fire()
			T.expect(string.find(look(), "12 / 40", 1, true), look())
			tag.Activated.fire()
			T.expectEqual(#asked, 1, "déjà collé : l'étiquette n'est plus un bouton")
		end)
	end)

	T.describe("Parler à Smudge, à l'écran", function()
		T.it(
			"« Show me » quand il parle, « Another one » pendant une commande, rien de tel chez les autres",
			function()
				for _, size in { { 1280, 720 }, { 839, 378 }, { 705, 338 } } do
					local stage = setup({ Order = "going:quay:60:12:0:" }, size[1], size[2])
					-- Ses touches se rangent dans ReplicatedStorage, et il demande la hauteur du bandeau de Roblox
					local storage = stage.loader.game:GetService("ReplicatedStorage")
					storage.adopt = function() end
					stage.loader.services.ReplicatedStorage = storage
					stage.loader.services.GuiService = {
						GetGuiInset = function()
							return roblox.Vector2.new(0, 36)
						end,
					}
					local DialogueView = stage.loader:require("src/client/DialogueView")
					local Orders = stage.loader:require("src/shared/Orders")
					local QuestBook = stage.loader:require("src/shared/QuestBook")
					local sent, chosen = {}, {}
					DialogueView.start(function(order, id)
						table.insert(sent, `{order} {id}`)
					end, function(name)
						table.insert(chosen, name)
					end)
					local text = "smudgeClips=done;smudgeCopy=done;smudgeCoat=done;sketRamp=offer"
					local book, accepted = QuestBook.read(text), {}
					Orders.join(stage.player:GetAttribute("Order"), book, accepted)
					-- Cette méthode permet de laisser vivre la conversation.
					local function pass(seconds: number)
						for _ = 1, math.ceil(seconds * 60) do
							DialogueView.step(STEP, book, true, nil, nil, 0)
						end
					end
					pass(1)
					DialogueView.open("smudge", book, 1)
					pass(0.4)
					local gui = stage.gui:FindFirstChild("Dialogue")
					T.expect(find(gui, "shop").Visible and find(gui, "drop").Visible)
					-- Les deux boutons tiennent côte à côte sur la boîte ; le nom aussi, ou bien il s'efface (petit téléphone)
					local wide = find(gui, "Box").Size.X.Offset
					local shop, drop = find(gui, "shop"), find(gui, "drop")
					local shopRight = wide + shop.Position.X.Offset
					T.expect(wide + drop.Position.X.Offset - drop.Size.X.Offset > shopRight, "se touchent")
					local isCovered = shopRight - shop.Size.X.Offset < 128 + 28 + 110
					T.expectEqual(find(gui, "Who").Visible, not isCovered, `nom : {wide}`)
					find(gui, "drop").Activated.fire()
					T.expectEqual(table.concat(chosen, ","), "drop")
					T.expect(not DialogueView.isOpen(), "la boîte se ferme")
					pass(0.6)
					DialogueView.open("smudge", book, 2)
					pass(0.4)
					find(gui, "shop").Activated.fire()
					T.expectEqual(table.concat(chosen, ","), "drop,shop")
					pass(0.6)
					DialogueView.open("sket", book, 1)
					pass(0.4)
					T.expect(not find(gui, "shop").Visible and not find(gui, "drop").Visible)
					find(gui, "shop").Activated.fire()
					T.expectEqual(#chosen, 2)
					T.expectEqual(#sent, 0)
				end
			end
		)
	end)

	T.describe("L'onglet des quêtes", function()
		T.it("premier trombone : où aller, et le compte ; puis la commande, et ses mots quand elle change", function()
			local stage = setup()
			local Orders = stage.loader:require("src/shared/Orders")
			local QuestBook = stage.loader:require("src/shared/QuestBook")
			local QuestPanel = stage.loader:require("src/client/QuestPanel")
			QuestPanel.start(function()
				return { image = "personnages/zaza", rect = { 0, 0, 10, 10 } }
			end)
			QuestPanel.open()
			-- Cette méthode permet d'afficher l'onglet d'un joueur, et de lire ce qu'il dit.
			local function look(quests: string, order: string, found: number): string
				local book = QuestBook.read(quests)
				local accepted = QuestBook.accepted(book)
				Orders.join(order, book, accepted)
				Orders.hint(found, book, accepted)
				QuestPanel.step(accepted, if found > 0 then 7 else nil)
				return words(stage.gui:FindFirstChild("Quests"))
			end
			T.expect(string.find(look("smudgeClips=offer", "", 0), "No quest yet", 1, true))
			local text = look("smudgeClips=offer", "", 1)
			T.expect(string.find(text, "someone in the alley wants these", 1, true), text)
			T.expect(string.find(text, "1 / 3", 1, true) and string.find(text, "7", 1, true), text)
			text = look("smudgeClips=going:1", "", 1)
			T.expect(not string.find(text, "alley", 1, true), "il lui a parlé : la vraie quête la remplace")
			text = look("smudgeClips=done", "going:quay:60:0:0:", 4)
			T.expect(string.find(text, "Finish 60 drawings on the quay", 1, true), text)
			text = look("smudgeClips=done", "going:deck:80:0:1:", 4)
			T.expect(string.find(text, "Finish 80 drawings on the containers", 1, true), text)
			text = look("smudgeClips=done", "going:riddle:1:0:2:nestBack", 4)
			T.expect(string.find(text, "biggest nest you ever saw", 1, true), text)
			T.expect(string.find(look("smudgeClips=done", "n'importe quoi", 4), "No quest yet", 1, true))
		end)
	end)
end
