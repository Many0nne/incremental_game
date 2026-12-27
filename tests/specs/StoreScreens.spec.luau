-- La boutique en Robux et les chances des boulettes, construites et affichées pour de vrai sans Studio (Stage) ; et leur place sur un petit téléphone.
return function(T, Loader)
	local Stage = require("../lib/Stage")

	-- Cette méthode permet de monter la boutique d'un joueur ; `isStudio` : les achats se simulent.
	local function setup(attributes: { [string]: any }, isStudio: boolean, width: number?, height: number?)
		local stage: any = Stage.new(attributes, width or 1280, height or 720, { "Audio" })
		local services = stage.loader.services
		services.RunService.IsStudio = function()
			return isStudio
		end
		services.MarketplaceService = {}
		-- Sans identifiants : l'écran ne demande aucun prix à Roblox
		for _, item in stage.loader:require("src/shared/Premium").LIST do
			item.robloxId = 0
		end
		local StoreView = stage.loader:require("src/client/StoreView")
		local asked = {}
		StoreView.start({
			read = function(name)
				return stage.player:GetAttribute(name)
			end,
			buy = function(id)
				table.insert(asked, "buy " .. id)
			end,
			use = function(id)
				table.insert(asked, "use " .. id)
			end,
			seen = function()
				table.insert(asked, "seen")
			end,
		})
		local list = stage.gui:FindFirstChild("Store")
		-- Cette méthode permet de trouver un élément par son nom, où qu'il soit dans l'écran.
		local function find(name: string)
			for _, item in list:GetDescendants() do
				if item.Name == name then
					return item
				end
			end
			return nil
		end
		-- Cette méthode permet de lire tout ce qui est écrit sur un article.
		local function words(id: string): string
			local texts = {}
			for _, item in find(id):GetDescendants() do
				if item.ClassName == "TextLabel" then
					table.insert(texts, item.Text)
				end
			end
			return table.concat(texts, " | ")
		end
		return StoreView, find, words, asked, stage, list
	end

	-- Cette méthode permet de savoir si un texte en contient un autre.
	local function has(text: string, part: string): boolean
		return string.find(text, part, 1, true) ~= nil
	end

	T.describe("Boutique en Robux à l'écran", function()
		T.it("fermée au départ ; ouverte, chaque article dit son nom, son effet et son prix", function()
			local StoreView, find, words, asked, _, gui = setup({ StoreOpen = true }, true)
			T.expect(not gui.Enabled, "elle ne s'ouvre jamais seule")
			StoreView.open()
			T.expect(gui.Enabled)
			T.expectEqual(asked[1], "seen")
			local Premium = Loader.new():require("src/shared/Premium")
			for _, item in Premium.LIST do
				T.expect(find(item.id).Visible, item.id)
				for _, part in { item.name, item.words, tostring(item.price) } do
					T.expect(has(words(item.id), part), `{item.id} : {words(item.id)}`)
				end
				T.expect(#item.words <= 30 or item.id == "pack", `{item.id} : une ligne, pas plus`)
			end
			find("pay").Activated.fire()
			T.expectEqual(asked[2], "buy pay")
		end)

		T.it("en jeu publié sans identifiants : « Soon », et l'appui ne demande rien", function()
			local StoreView, find, words, asked = setup({ StoreOpen = true }, false)
			StoreView.open()
			for _, id in { "pack", "pay", "party", "shower", "vat", "pour", "jars" } do
				T.expect(has(words(id), "Soon"), words(id))
				find(id).Activated.fire()
			end
			T.expectEqual(#asked, 1, "seulement « seen »")
		end)

		T.it(
			"pays où c'est interdit, ou sans réponse : ni pack, ni double paie, ni fête, ni cuve volante",
			function()
				for _, isOpen in { false, "?" } do
					local StoreView, find = setup({ StoreOpen = if isOpen == false then false else nil }, true)
					StoreView.open()
					for _, id in { "pack", "pay", "party", "vat" } do
						T.expect(not find(id).Visible, id)
					end
					for _, id in { "shower", "pour", "jars" } do
						T.expect(find(id).Visible, id)
					end
				end
			end
		)

		T.it("temps restant, réserve, passes ; le pack acheté disparaît, un refus se lit sur son bouton", function()
			local StoreView, find, words, asked, stage = setup({
				StoreOpen = true,
				StoreLeft = "pay=872",
				StoreCharges = "pay=2,shower=3",
				StoreOwned = "pack=1,jars=1",
			}, true)
			StoreView.open()
			T.expect(not find("pack").Visible)
			T.expect(has(words("pay"), "14:32 left"), words("pay"))
			T.expect(has(words("pay"), "Use (2 left)"), words("pay"))
			T.expect(has(words("jars"), "Yours!"), words("jars"))
			find("pay").Activated.fire()
			find("jars").Activated.fire()
			T.expectEqual(table.concat(asked, ","), "seen,use pay", "un pass à soi ne se rachète pas")
			StoreView.refuse("vat", "policy")
			StoreView.step(0.1)
			T.expect(has(words("vat"), "Not available here"), words("vat"))
			StoreView.step(2)
			T.expect(not has(words("vat"), "Not available here"), words("vat"))
			stage.player:SetAttribute("StoreCharges", "")
			StoreView.step(0.1)
			T.expect(not has(words("pay"), "Use"), words("pay"))
		end)

		T.it("la phrase d'un article finit au-dessus de son bouton", function()
			local StoreView, find = setup({ StoreOpen = true }, true, 705, 280)
			StoreView.open()
			for _, card in find("List"):GetChildren() do
				local line, button = card:FindFirstChild("Words"), card:FindFirstChild("Button")
				if line and button then
					local top = card.Size.Y.Offset + button.Position.Y.Offset - button.Size.Y.Offset
					local bottom = line.Position.Y.Offset + line.Size.Y.Offset
					-- Le contour du bouton déborde de trois unités
					T.expect(bottom <= top - 3, `{card.Name} : phrase jusqu'à {bottom}, bouton dès {top - 3}`)
				end
			end
		end)

		T.it("tient dans l'écran, du Galaxy A06 au PC ; chaque article sous un pouce", function()
			local loader = Loader.new()
			local StoreLayout = loader:require("src/shared/StoreLayout")
			-- Écran utile en pixels, bandeau de Roblox déduit : PC, tablette, Galaxy A06 couché (705 x 338 en tout), petit téléphone couché, téléphone debout
			for _, size in { { 1280, 662 }, { 1024, 710 }, { 705, 280 }, { 667, 317 }, { 360, 700 } } do
				local scale = math.clamp(math.min(size[2] / 720, size[1] / 1060), 0.58, 1.25)
				-- Trois articles là où c'est interdit, six une fois le pack acheté, sept au plus
				for _, count in { 3, 6, 7 } do
					local fit = StoreLayout.fit(count, count == 7, size[1] / scale, size[2] / scale, scale)
					local label = `{size[1]}x{size[2]}, {count} articles`
					T.expect(fit.wide * scale <= size[1], `{label} : large de {fit.wide * scale}`)
					T.expect(fit.tall * scale <= size[2], `{label} : haut de {fit.tall * scale}`)
					local isWide = size[1] > size[2]
					T.expect(
						not isWide or fit.list <= fit.shown,
						`{label} : {fit.list - fit.shown} unités à défiler`
					)
					T.expect(fit.shown * scale >= 100, `{label} : {fit.shown * scale} px de liste`)
					for index, place in fit.places do
						T.expect(place.tall * scale >= 44, label)
						T.expect(place.x + place.wide <= fit.wide, label)
						for other = index + 1, #fit.places do
							local next = fit.places[other]
							local isApart = next.y >= place.y + place.tall or next.x >= place.x + place.wide
							T.expect(isApart, `{label} : {index} et {other} se chevauchent`)
						end
					end
				end
			end
		end)
	end)

	T.describe("Chances à l'écran", function()
		T.it("tous les gribouillis possibles, leur chance, la garantie, et rien une fois fermées", function()
			local stage: any = Stage.new({}, 705, 280, { "Audio" })
			local OddsView = stage.loader:require("src/client/OddsView")
			OddsView.start()
			local gui = stage.gui:FindFirstChild("Odds")
			T.expect(not gui.Enabled)
			OddsView.toggle()
			local album = { copies = { blot = 1 }, pity = 11, doubles = 0, zones = { downtown = true }, neon = 0 }
			OddsView.step(album)
			local texts = {}
			for _, item in gui:GetDescendants() do
				if item.ClassName == "TextLabel" then
					table.insert(texts, item.Text)
				end
			end
			local all = table.concat(texts, " | ")
			T.expect(has(all, "Watercolor or better for sure"), all)
			T.expect(has(all, "Pencil: 0%") and has(all, "Watercolor: 99%") and has(all, "Neon: 1%"), all)
			T.expect(has(all, "Total: 100%"), all)
			OddsView.toggle()
			T.expect(not gui.Enabled)
		end)

		T.it(
			"sur Galaxy A06 : le total reste sous la liste ; une longue liste montre qu'elle défile, au doigt aussi",
			function()
				local stage: any = Stage.new({}, 705, 280, { "Audio" })
				stage.input.PreferredInput = stage.enum.PreferredInput.Touch
				local OddsView = stage.loader:require("src/client/OddsView")
				local Characters = stage.loader:require("src/shared/Characters")
				OddsView.start()
				local panel = stage.gui:FindFirstChild("Odds"):FindFirstChild("Frame"):FindFirstChild("Panel")
				local list, total, cue =
					panel:FindFirstChild("List"), panel:FindFirstChild("Total"), panel:FindFirstChild("ScrollCue")
				OddsView.toggle()
				local copies = {}
				for _, character in Characters.LIST do
					copies[character.id] = if character.rarity == "aquarelle" or character.rarity == "neon"
						then nil
						else 1
				end
				-- Après un doublon, crayons et feutres tous trouvés : quatre raretés, peu de gribouillis
				local album = { copies = copies, pity = 1, doubles = 1, zones = { downtown = true }, neon = 0 }
				OddsView.step(album)
				T.expect(list.Position.Y.Offset + list.Size.Y.Offset <= panel.Size.Y.Offset - total.Size.Y.Offset)
				T.expect(has(total.Text, "Total: 100%"), total.Text)
				-- Tout peut sortir : la liste dépasse
				OddsView.step({ copies = {}, pity = 0, doubles = 0, zones = { downtown = true }, neon = 0 })
				T.expect(list.CanvasSize.Y.Offset > list.Size.Y.Offset, "la liste dépasse")
				T.expect(cue.Visible, "et cela se voit")
				T.expect(list.Position.Y.Offset + list.Size.Y.Offset <= panel.Size.Y.Offset - total.Size.Y.Offset)
			end
		)
	end)
end
