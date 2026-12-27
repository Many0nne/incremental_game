-- Boutiques : ce qui est sur les étagères, où, ce qu'on en lit, ce que la caméra en voit, et ce que le serveur refuse.
local Deep = require("../lib/Deep")

return function(T, Loader)
	-- `CFrame.lookAt` de Lune tourne le dos à sa cible, à l'inverse de Roblox : refait ici, comme dans Framing.spec
	local roblox = require("@lune/roblox")
	local RealCFrame, Vector3 = roblox.CFrame, roblox.Vector3
	local CFrame = setmetatable({
		lookAt = function(at, target)
			local back = (at - target).Unit
			local right = Vector3.new(0, 1, 0):Cross(back).Unit
			return RealCFrame.fromMatrix(at, right, back:Cross(right), back)
		end,
	}, { __index = RealCFrame })
	-- The Deep End ouverte : son épave est jugée comme les autres boutiques
	local loader = Deep.new(nil, { CFrame = CFrame })
	local Layout = loader:require("src/shared/Layout")
	local Balance = loader:require("src/shared/Balance")
	local Upgrades = loader:require("src/shared/Upgrades")
	local Shelves = loader:require("src/shared/Shelves")
	local ShopCard = loader:require("src/shared/ShopCard")
	local CrewLayout = loader:require("src/shared/CrewLayout")
	local HudLayout = loader:require("src/shared/HudLayout")
	local Format = loader:require("src/shared/Format")
	local Fields = loader:require("src/shared/Fields")
	local Sim = loader:require("src/server/Sim")

	local ROOMS = { "art", "prize", "fossil", "wreck" }
	-- PC large, PC ancien, Galaxy A06 couché, téléphone debout
	local SCREENS = { 16 / 9, 4 / 3, 839 / 378, 9 / 19 }

	local function reader(tiers)
		return function(kind: string): number
			return tiers[kind] or Upgrades.START[kind]
		end
	end
	local function byName(shelf)
		local list = {}
		for _, article in shelf do
			list[article.name] = article
		end
		return list
	end

	T.describe("Étagères", function()
		T.it("chaque boutique montre toujours tous ses articles, dans leur état", function()
			local counts = { art = 7, prize = 4, fossil = 4, wreck = 4, kiosk = 5 }
			for shop, count in counts do
				for _, tiers in { {}, { pot = 8, brush = 3, notch = 4, scribble = 18, shoes = 3 } } do
					T.expectEqual(#Upgrades.shelf(shop, reader(tiers)), count, shop)
				end
			end
			local art = byName(Upgrades.shelf("art", reader({ pot = 3 })))
			T.expectEqual(art["Big Jar"].state, "owned")
			T.expectEqual(art["Twin Jars"].state, "used")
			T.expectEqual(art["Triple Jars"].state, "next")
			T.expectEqual(art["Wide Brush"].state, "next")
			T.expectEqual(art["Brush Speed +1"].state, "next")
			T.expectEqual(art["Jam Jar"], nil, "ce qu'on a en arrivant ne se vend pas")
			local early = byName(Upgrades.shelf("art", reader({})))
			T.expectEqual(early["Triple Jars"].state, "later")
			T.expectEqual(early["Triple Jars"].before, "Twin Jars")
		end)

		T.it("tout ce que vend Balance est sur une étagère, à son prix, et une seule fois", function()
			local seen = {}
			for shop in Layout.SHOPS do
				for _, article in Upgrades.shelf(shop, reader({})) do
					local key = `{article.kind} {article.tier} {if article.kind == "notch" then shop else ""}`
					T.expect(not seen[key], key)
					seen[key] = article
				end
			end
			for _, kind in { "pot", "brush", "shoes", "glider", "tail" } do
				for tier, item in Upgrades.LISTS[kind] do
					local article = seen[`{kind} {tier} `]
					T.expectEqual(article ~= nil, tier > Upgrades.START[kind], item.name)
					T.expect(not article or article.price == item.price, item.name)
				end
			end
		end)

		T.it("ce qui est « à vendre » est exactement ce que le serveur vendrait", function()
			for _, tiers in
				{
					{},
					{ pot = 4, brush = 2, notch = 2 },
					{ pot = 5, brush = 2, notch = 4, shoes = 1 },
					{ pot = 7, brush = 3, notch = 3, scribble = 9, shoes = 2 },
					{ pot = 8, brush = 3, notch = 4, scribble = 18, shoes = 3 },
					{ pot = 9, brush = 4, notch = 2, scribble = 18, shoes = 3 },
				}
			do
				local tierOf = reader(tiers)
				for shop in Layout.SHOPS do
					for _, article in Upgrades.shelf(shop, tierOf) do
						if article.kind == "ball" then
							continue
						end
						local following = if article.kind == "scribble"
							then { price = Upgrades.slotPrice(tierOf("scribble") + 1), shop = "kiosk" }
							else Upgrades.next(article.kind, tierOf)
						local isSold = following ~= nil
							and following.price ~= nil
							and following.shop == shop
							and article.tier == tierOf(article.kind) + 1
						T.expectEqual(article.state == "next", isSold, `{shop}, {article.name}`)
						T.expect(not isSold or article.price == following.price, `prix de {article.name}`)
					end
				end
			end
		end)

		T.it("la vitesse du pinceau : à venir, à vendre, complète, puis d'un ancien pinceau", function()
			local function notchOf(shop, tiers)
				for _, article in Upgrades.shelf(shop, reader(tiers)) do
					if article.kind == "notch" then
						return article
					end
				end
				return nil
			end
			T.expectEqual(notchOf("prize", { brush = 1 }).state, "later")
			T.expectEqual(notchOf("prize", { brush = 1 }).before, "Paint Roller")
			T.expectEqual(notchOf("prize", { brush = 3, notch = 1 }).tier, 2)
			T.expectEqual(notchOf("prize", { brush = 3, notch = 4 }).state, "used")
			T.expectEqual(notchOf("prize", { brush = 4, notch = 1 }).state, "past")
			-- L'Art Shop accélère les deux premiers pinceaux, l'un après l'autre, sur la même étagère
			local small, wide = notchOf("art", { brush = 1, notch = 1 }), notchOf("art", { brush = 2 })
			T.expect(small.state == "next" and small.tier == 2)
			T.expect(wide.state == "next" and wide.tier == 1 and wide.price > small.price)
			T.expectEqual(notchOf("art", { brush = 3 }).state, "past")
			T.expectEqual(notchOf("fossil", { brush = 3 }), nil)
		end)

		T.it("rien ne se chevauche sur une planche, rien ne dépasse de la salle", function()
			for _, shop in ROOMS do
				local shelf = Upgrades.shelf(shop, reader({}))
				local boxes = {}
				for _, article in shelf do
					local place = Shelves.place(shop, article.kind, article.tier)
					T.expect(place.x and place.y and place.z, article.name)
					T.expect(place.y + place.tall <= Shelves.ROOM.tall, `{article.name} touche le plafond`)
					local turn = math.rad(place.turn)
					local halfX = place.wide / 2 * math.abs(math.cos(turn))
					local halfZ = place.wide / 2 * math.abs(math.sin(turn))
					T.expect(math.abs(place.x) + halfX <= Shelves.ROOM.halfX, `{article.name} dans le mur`)
					T.expect(math.abs(place.z) + halfZ <= Shelves.ROOM.halfZ, `{article.name} dans le mur du fond`)
					table.insert(boxes, { name = article.name, x = place.x, z = place.z, halfX = halfX, halfZ = halfZ })
				end
				for index, one in boxes do
					for other = index + 1, #boxes do
						local two = boxes[other]
						local isApart = math.abs(one.x - two.x) >= one.halfX + two.halfX
							or math.abs(one.z - two.z) >= one.halfZ + two.halfZ
						T.expect(isApart, `{shop} : {one.name} et {two.name}`)
					end
				end
			end
		end)

		T.it("de la rue, on voit l'article vedette en entier par la porte des deux boutiques hautes", function()
			-- Percée de la façade (assets/art : prizebooth_devanture, fossilshop_devanture) : 27,6 studs pour 1 024 px, dans le mur à z = 10
			local DOOR = { left = -3.05, right = 3, top = 10, z = 10 }
			for _, shop in { "prize", "fossil" } do
				local kind = Shelves.STARS[shop]
				local star = nil
				for _, article in Upgrades.shelf(shop, reader({})) do
					star = if article.kind == kind then article else star
				end
				local place = Shelves.place(shop, kind, star.tier)
				-- La caméra du joueur, à 27 studs derrière lui, 12 de haut ; il est à 10 studs de la porte, en face ou un pas de côté
				for _, side in { -2, 0, 2 } do
					local eye = Vector3.new(side, 12, 47)
					for _, corner in { { -0.5, 0 }, { 0.5, 0 }, { -0.5, 1 }, { 0.5, 1 } } do
						local at =
							Vector3.new(place.x + corner[1] * place.wide, place.y + corner[2] * place.tall, place.z)
						local seen = eye:Lerp(at, (eye.Z - DOOR.z) / (eye.Z - at.Z))
						T.expect(
							seen.X >= DOOR.left - 0.3 and seen.X <= DOOR.right + 0.3,
							`{shop} : {seen.X} de {side}`
						)
						T.expect(seen.Y <= DOOR.top and seen.Y > 0, `{shop} : {seen.Y} de haut`)
					end
				end
			end
		end)

		T.it("le panneau encadre la vedette, sans passer derrière les bocaux ni toucher le plafond", function()
			for shop, panel in Shelves.PANELS do
				for _, article in Upgrades.shelf(shop, reader({})) do
					local place = Shelves.place(shop, article.kind, article.tier)
					if article.kind == Shelves.STARS[shop] then
						T.expect(panel.wide > place.wide and panel.high > place.y + place.tall, article.name)
					elseif article.kind == "pot" then
						T.expect(math.abs(place.x) - place.wide / 2 >= panel.wide / 2, article.name)
					end
				end
				T.expect(panel.high < Shelves.ROOM.tall, shop)
			end
		end)

		T.it("chaque article repose sur une planche", function()
			for shop in Layout.SHOPS do
				for _, article in Upgrades.shelf(shop, reader({})) do
					if article.kind == "ball" then
						continue
					end
					local place = Shelves.place(shop, article.kind, article.tier)
					local boards = if shop == "kiosk" then { Shelves.STALL } else Shelves.BOARDS[shop]
					local isHeld = false
					for _, board in boards do
						isHeld = isHeld
							or math.abs(place.x - board.x) <= board.wide / 2
								and math.abs(place.z - board.z) <= board.deep / 2
								and place.y == board.top
					end
					T.expect(isHeld, `{shop}, {article.name}`)
				end
			end
		end)
	end)

	T.describe("Caméra des boutiques", function()
		T.it("elle voit l'article en entier, de face, sans sortir de la salle, sur tous les écrans", function()
			for shop in Layout.SHOPS do
				for _, article in Upgrades.shelf(shop, reader({})) do
					local place = Shelves.place(shop, article.kind, article.tier)
					local stand = Shelves.stand(shop, article.kind, article.tier)
					for _, aspect in SCREENS do
						local view = Shelves.view(shop, article.kind, article.tier, 70, aspect)
						local slope = math.tan(math.rad(35))
						for _, corner in { { -1, 0 }, { 1, 0 }, { -1, 1 }, { 1, 1 } } do
							local at = stand * CFrame.new(corner[1] * place.wide / 2, corner[2] * place.tall, 0)
							local seen = view:Inverse() * at.Position
							T.expect(seen.Z < -1, `{article.name} derrière la caméra`)
							local y = math.abs(seen.Y / -seen.Z / slope)
							local x = math.abs(seen.X / -seen.Z / slope / aspect)
							-- Debout, un téléphone coupe les plus larges : la caméra ne peut pas reculer dans le mur
							T.expect(y <= 0.9 and (x <= 0.9 or aspect < 1), `{shop} {article.name} {aspect} : {x}, {y}`)
						end
						if shop ~= "kiosk" then
							local eye = (Shelves.frame(shop):Inverse() * view).Position
							T.expect(math.abs(eye.X) < Shelves.ROOM.halfX - 1, `{article.name} : mur en x {eye.X}`)
							T.expect(math.abs(eye.Z) < Shelves.ROOM.halfZ - 1, `{article.name} : mur en z {eye.Z}`)
							T.expect(eye.Y > 4 and eye.Y < Shelves.ROOM.tall - 0.5, `{article.name} : hauteur {eye.Y}`)
						end
					end
				end
			end
		end)

		T.it("elle glisse de gauche à droite, et commence par ce qu'on peut vouloir", function()
			for _, shop in ROOMS do
				local list = Shelves.sort(shop, Upgrades.shelf(shop, reader({ pot = 3 })))
				local last = { wreck = "pot", fossil = "tail" }
				T.expectEqual(list[#list].kind, last[shop] or "shoes", shop)
				T.expectEqual(list[1].kind, if shop == "fossil" then "pot" else "notch", shop)
			end
			local art = Shelves.sort("art", Upgrades.shelf("art", reader({ pot = 2 })))
			T.expectEqual(art[Shelves.first(art)].name, "Twin Jars")
			-- Au Fossil Shop, ce qui ne se vend que là ; puis le reste
			for name, tiers in
				{
					["Paper Glider"] = { pot = 6, shoes = 2 },
					["Dino Tail"] = { pot = 6, shoes = 2, glider = 1 },
					["Giga Tanks"] = { pot = 6, shoes = 2, glider = 1, tail = 1 },
				}
			do
				local fossil = Shelves.sort("fossil", Upgrades.shelf("fossil", reader(tiers)))
				T.expectEqual(fossil[Shelves.first(fossil)].name, name)
			end
			local kiosk = Shelves.sort("kiosk", Upgrades.shelf("kiosk", reader({})))
			T.expectEqual(kiosk[1].kind, "ball")
			T.expectEqual(kiosk[#kiosk].name, "Empty slot 5")
			T.expectEqual(Shelves.first(kiosk), 1)
		end)

		T.it("pendant la leçon du kiosque, il s'ouvre sur ce qu'on peut payer : la case, sinon la boulette", function()
			local kiosk = Shelves.sort("kiosk", Upgrades.shelf("kiosk", reader({})))
			local slot, ball = Upgrades.slotPrice(2), Upgrades.boulettePrice({})
			-- Cette méthode permet de nommer l'article montré d'abord avec `coins` pièces.
			local function seen(coins: number): string
				local article = kiosk[Shelves.first(kiosk, coins)]
				return `{article.kind} {article.tier}`
			end
			T.expectEqual(seen(slot), "scribble 2")
			T.expectEqual(seen(math.max(slot, ball) * 4), "scribble 2")
			T.expectEqual(seen(0), "ball 0", "rien à sa portée : comme hors leçon")
			if ball < slot then
				T.expectEqual(seen(ball), "ball 0")
			end
		end)
	end)

	T.describe("Comptoirs", function()
		T.it("au milieu de la salle, loin des pages, et l'on y est dès l'entrée", function()
			for shop, place in Layout.SHOPS do
				local counter = place.counter
				T.expectEqual(Layout.shopAt(counter.x, counter.z), shop)
				T.expect(not Fields.onAny(counter.x, counter.z, 12), shop)
				if shop ~= "kiosk" then
					T.expect((counter.x - place.x) ^ 2 + (counter.z - place.z) ^ 2 < 1, shop)
					-- Le seuil : 10 studs devant le milieu ; l'invite porte à 11, trois pas suffisent
					local door = (Shelves.frame(shop) * CFrame.new(0, 0, 10)).Position
					T.expect(Shelves.isNear(shop, door.X, door.Z, Shelves.LEAVE), `{shop} : le seuil`)
					T.expect((door.X - counter.x) ^ 2 + (door.Z - counter.z) ^ 2 < 11 ^ 2, `{shop} : l'invite`)
				end
				-- Du trottoir (5 studs avant l'invite) au premier article : la marche, puis la caméra (0,45 s)
				T.expect((5 + 0.01) / Balance.walk + 0.45 < 3, "moins de 3 s")
			end
		end)

		T.it("tant qu'on regarde une étagère, le serveur accepte l'achat", function()
			for shop, place in Layout.SHOPS do
				local reach = place.counter.radius - Shelves.LEAVE
				for angle = 0, 345, 15 do
					local x = place.counter.x + math.cos(math.rad(angle)) * reach * 0.99
					local z = place.counter.z + math.sin(math.rad(angle)) * reach * 0.99
					T.expect(Shelves.isNear(shop, x, z, Shelves.LEAVE), shop)
					T.expectEqual(Layout.shopAt(x, z), shop)
				end
			end
		end)
	end)

	T.describe("Fiche", function()
		local function card(shop, name, tiers, coins)
			local tierOf = reader(tiers)
			local article = byName(Upgrades.shelf(shop, tierOf))[name]
			local words, mood = ShopCard.button(article, coins or 0)
			return ShopCard.effect(article, tierOf), words, mood
		end

		T.it("compare toujours à ce qu'on a", function()
			T.expectEqual(card("art", "Triple Jars", { pot = 3 }), "1,000 → 2,500 ink")
			T.expectEqual(card("art", "Twin Jars", { pot = 3 }), "1,000 ink")
			T.expectEqual(card("art", "Wide Brush", {}), "1 drawing → 2 drawings")
			T.expectEqual(card("prize", "Paint Roller", { brush = 2 }), "2 drawings → a whole band")
			T.expectEqual(card("wreck", "Airbrush", { brush = 3 }), "a whole band → a long band")
			T.expectEqual(card("art", "Brush Speed +2", { notch = 1 }), "+12% → +24% paint speed")
			T.expectEqual(card("prize", "Roller Skates", { shoes = 1 }), "+12% → +25% walk speed")
			T.expectEqual(card("kiosk", "Empty slot 6", { scribble = 5 }), "5 → 6 in your crew")
			-- Un seul exemplaire de chacun : on dit ce qu'il fait, avant comme après
			for _, owned in { 0, 1 } do
				T.expectEqual(card("fossil", "Dino Tail", { tail = owned }), "Ink sells for 12% more")
			end
			T.expectEqual(card("fossil", "Paper Glider", {}), "Glide home from the hill")
			T.expectEqual(card("fossil", "Paper Glider", { glider = 1 }), "Up high, jump twice to fly!")
			T.expectEqual(select(2, card("fossil", "Dino Tail", {}, 39999)), "Too expensive")
			T.expectEqual(select(2, card("fossil", "Dino Tail", {}, 40000)), "Buy")
			T.expectEqual(select(2, card("fossil", "Dino Tail", { tail = 1 }, 99999)), "In use")
		end)

		T.it(
			"une case dit ce qu'elle apporte avant l'achat, et après : son gribouillis, ou une étoile s'il est déjà là",
			function()
				for copies, words in
					{
						[0] = { "Slot + Plume", "Plume joins you!" },
						[1] = { "Slot + star for Plume", "+1 star for Plume!" },
						[2] = { "Slot + 1 more Plume", "+1 Plume!" },
					}
				do
					local article =
						byName(Upgrades.shelf("kiosk", reader({ scribble = 3 }), { plume = copies }))["Slot 4: Plume"]
					T.expectEqual(ShopCard.effect(article, reader({ scribble = 3 })), words[1])
					T.expectEqual(ShopCard.slotNews(article.gift, "plume"), words[2])
				end
				T.expectEqual(ShopCard.slotNews(Upgrades.slotGift(5, 0), nil), "Empty slot: fill it!")
			end
		)

		T.it("la contenance écrite est celle qu'on aura, grands bocaux compris", function()
			local own = Loader.new()
			local Card, Wallet = own:require("src/shared/ShopCard"), own:require("src/server/Wallet")
			local share = own:require("src/shared/Premium").jars.share
			local wallet = Wallet.new()
			-- Cette méthode permet d'écrire une contenance comme la fiche.
			local function written(tier: number): string
				wallet.PotTier = tier
				return own:require("src/shared/Format").number(Wallet.capacity(wallet))
			end
			for _, jars in { 0, share } do
				wallet.JarShare = jars
				for tier = 2, #own:require("src/shared/Balance").pots do
					local article = { kind = "pot", tier = tier, state = "next" }
					local words = Card.effect(article, function()
						return tier - 1
					end, jars)
					T.expectEqual(words, `{written(tier - 1)} → {written(tier)} ink`)
				end
			end
		end)

		T.it("un bouton dit l'état, et rien d'autre", function()
			local function button(...)
				local _, words, mood = card(...)
				return `{words}, {mood}`
			end
			T.expectEqual(button("art", "Big Jar", {}, 150), "Buy, buy")
			T.expectEqual(button("art", "Big Jar", {}, 149), "Too expensive, poor")
			T.expectEqual(button("art", "Big Jar", { pot = 2 }, 1e6), "In use, mine")
			T.expectEqual(button("art", "Big Jar", { pot = 3 }, 1e6), "Yours, mine")
			T.expectEqual(button("art", "Triple Jars", {}, 1e6), "Twin Jars first, wait")
			T.expectEqual(button("kiosk", "Paper Ball", {}, 1e6), "Open one, buy")
			T.expectEqual(button("kiosk", "Slot 3: Grumpf", {}, 1e6), "Slot 2 first, wait")
			local last = Upgrades.MAX_SLOTS
			T.expectEqual(button("kiosk", `Empty slot {last}`, { scribble = last }, 1e9), "Yours, mine")
		end)

		T.it("tout ce qu'affiche une fiche reste court", function()
			for _, tiers in { {}, { pot = 7, brush = 2, notch = 3, scribble = 13, shoes = 2 }, { pot = 8, brush = 3 } } do
				local tierOf = reader(tiers)
				for shop in Layout.SHOPS do
					for _, article in Upgrades.shelf(shop, tierOf) do
						T.expect(utf8.len(article.name) <= 16, article.name)
						T.expect(utf8.len(ShopCard.effect(article, tierOf)) <= 26, ShopCard.effect(article, tierOf))
						T.expect(#(ShopCard.button(article, 0)) <= 20, ShopCard.button(article, 0))
					end
				end
			end
		end)
	end)

	T.describe("Achat au comptoir", function()
		local function setup()
			local sim = Sim.new(function()
				return 0.5
			end)
			local player = sim:addPlayer(1)
			player.wallet.Coins = 1e6
			player.x, player.z = Layout.SHOPS.art.counter.x, Layout.SHOPS.art.counter.z
			return sim, player
		end
		local function lastBuy(sim)
			local told = nil
			for _, event in sim:drainEvents() do
				told = if event.type == "buy" then event else told
			end
			return told
		end

		T.it("un double appui n'achète pas l'article d'après", function()
			local sim, player = setup()
			T.expect(sim:request(1, "buy", "pot", 2))
			T.expectEqual(lastBuy(sim).tier, 2, "l'écran sait quel article fêter")
			sim:step(1)
			local coins = player.wallet.Coins
			local ok, reason = sim:request(1, "buy", "pot", 2)
			T.expect(not ok)
			T.expectEqual(reason, "order")
			T.expectEqual(lastBuy(sim).reason, "order")
			T.expectEqual(player.wallet.PotTier, 2)
			T.expectEqual(player.wallet.Coins, coins)
		end)

		T.it("ni palier inventé, ni article d'une autre boutique, ni de trop loin", function()
			local sim, player = setup()
			for _, tier in { 3, 0, -1, 2.5, 0 / 0, "2", true } do
				T.expectEqual(select(2, sim:buy(1, "pot", tier)), "order", tostring(tier))
			end
			player.wallet.PotTier = 5
			T.expectEqual(select(2, sim:buy(1, "pot", 6)), "far")
			player.wallet.PotTier = 1
			player.x += Layout.SHOPS.art.counter.radius + 1
			T.expectEqual(select(2, sim:buy(1, "pot", 2)), "far")
			T.expectEqual(player.wallet.Coins, 1e6)
		end)

		T.it("zone fermée : même devant l'étagère, rien ne se vend", function()
			local sim, player = setup()
			player.wallet.PotTier = 4
			for _, shop in { "prize", "fossil" } do
				player.x, player.z = Layout.SHOPS[shop].counter.x, Layout.SHOPS[shop].counter.z
				player.wallet.PotTier = if shop == "prize" then 5 else 6
				T.expectEqual(select(2, sim:buy(1, "pot", player.wallet.PotTier + 1)), "closed", shop)
			end
			T.expectEqual(player.wallet.Coins, 1e6)
		end)

		T.it("deux joueurs au même comptoir : chacun paie et porte le sien", function()
			local sim, first = setup()
			local second = sim:addPlayer(2)
			second.wallet.Coins = 200
			second.x, second.z = first.x + 1, first.z
			T.expect(sim:buy(1, "pot", 2))
			T.expect(sim:buy(2, "pot", 2))
			T.expectEqual(second.wallet.Coins, 200 - Balance.pots[2].price)
			T.expectEqual(select(2, sim:buy(2, "pot", 3)), "poor")
			T.expectEqual(first.wallet.PotTier, 2)
			T.expectEqual(second.wallet.PotTier, 2)
		end)
	end)

	T.describe("Écran de l'équipe et compte des bocaux", function()
		T.it("cases et autocollants tiennent dans leur page, et sous un pouce", function()
			-- Galaxy A06 couché, sous le bandeau de Roblox : même calcul que CrewView
			local scale = math.min(320 / 710, 839 / 1220)
			local inner = math.clamp(839 / scale - 40, 1180, 1420) - 24 - 46
			local leftWide, rightWide = math.floor(inner * 0.49) - 20, inner - math.floor(inner * 0.49) - 16
			for _, case in
				{
					{ count = Upgrades.MAX_SLOTS, wide = leftWide, tall = 656 - 72, under = CrewLayout.SLOT_NAME },
					{ count = 1, wide = rightWide, tall = 656 - 272, under = CrewLayout.NAME },
					{ count = 7, wide = rightWide, tall = 656 - 272, under = CrewLayout.NAME },
					{ count = 18, wide = rightWide, tall = 656 - 272, under = CrewLayout.NAME },
					{ count = 21, wide = rightWide, tall = 656 - 272, under = CrewLayout.NAME },
				}
			do
				local side, cells = CrewLayout.grid(case.count, case.wide, case.tall, case.under, 150)
				T.expectEqual(#cells, case.count)
				T.expect(side * scale >= HudLayout.THUMB - 6, `{case.count} : {side * scale} px`)
				for index, cell in cells do
					T.expect(cell.x - side / 2 >= 0 and cell.x + side / 2 <= case.wide, `{case.count}, {index} en x`)
					T.expect(cell.y - side / 2 >= 0, `{case.count}, {index} en haut`)
					T.expect(cell.y + side / 2 + case.under <= case.tall + 0.5, `{case.count}, {index} en bas`)
				end
			end
		end)

		T.it("le compte au dos tient en cinq signes de chaque côté", function()
			for value, words in
				{
					[0] = "0",
					[150] = "150",
					[9999] = "9999",
					[10000] = "10k",
					[12549] = "12.5k",
					[29999] = "29.9k",
					[30000] = "30k",
				}
			do
				T.expectEqual(Format.short(value), words)
			end
		end)
	end)
end
