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
			for _, name in { "init.client", "ClipView", "CoatView", "TraceTag", "DialogueView" } do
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
					T.expect(part.Position.Y > 1 and part.Position.Y < 1.6, `debout au sol : {part.Position.Y}`)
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
				for _, size in { { 1280, 720 }, { 839, 378 } } do
					local stage = setup(nil, size[1], size[2])
					local Layout = stage.loader:require("src/shared/Layout")
					local ShopView = stage.loader:require("src/client/ShopView")
					local CoatView = stage.loader:require("src/client/CoatView")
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
						string.find(text, "Tracing Paper", 1, true) and string.find(text, "4 / 10 clips", 1, true),
						text
					)
					T.expect(not find(panel, "Next").Visible, "un seul objet : pas de flèches")
					T.expect(find(panel, "page/banane_rempli") or find(panel, "butin/trombone"), "payé en trombones")
					find(panel, "Buy").Activated.fire()
					T.expectEqual(#asked, 0, "il lui en manque")
					stage.player:SetAttribute("Clips", 12)
					pass(0.1)
					find(panel, "Buy").Activated.fire()
					T.expectEqual(asked[1], "clips buy sheet")
					T.expectEqual(#shops, 0, "la boutique n'a rien reçu")
					CoatView.answer({ ok = false, reason = "clips" })
					pass(0.05)
					T.expect(string.find(words(panel), "Not enough clips", 1, true), words(panel))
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
						ShopView.step(STEP, { pity = 3 }, 1000, 0, false)
					end
					ShopView.open("art")
					for _ = 1, 40 do
						ShopView.step(STEP, { pity = 3 }, 1000, 0, false)
					end
					T.expect(find(panel, "Next").Visible)
					T.expect(find(panel, "interface/piece"), "payé en pièces")
					find(panel, "Buy").Activated.fire()
					T.expectEqual(#shops, 1)
				end
			end
		)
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
			stage.player:SetAttribute("Trace", "blot:12")
			look()
			T.expect(not tag.Visible)
			find(stage.gui, "Slot1").Activated.fire()
			T.expect(string.find(look(), "12 / 40 to a copy", 1, true), look())
			tag.Activated.fire()
			T.expectEqual(#asked, 1, "déjà collé : l'étiquette n'est plus un bouton")
		end)
	end)

	T.describe("Parler à Smudge, à l'écran", function()
		T.it(
			"« Show me » quand il parle, « Another one » pendant une commande, rien de tel chez les autres",
			function()
				for _, size in { { 1280, 720 }, { 839, 378 } } do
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
					-- Les deux boutons et le nom tiennent côte à côte sur la boîte
					local wide = find(gui, "Box").Size.X.Offset
					local shop, drop = find(gui, "shop"), find(gui, "drop")
					T.expect(
						wide + drop.Position.X.Offset - drop.Size.X.Offset > wide + shop.Position.X.Offset,
						"se touchent"
					)
					T.expect(
						wide + shop.Position.X.Offset - shop.Size.X.Offset > 128 + 28 + 100,
						`couvre le nom : {wide}`
					)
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
