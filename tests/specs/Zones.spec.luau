-- Le monde ouvert : le plan (chaque chose dans sa zone, posée à plat, sans marcher sur une autre), les portes, les ateliers personnels, et tout ce que
-- le serveur refuse dans une zone fermée.
local fs = require("@lune/fs")

local Bot = require("../lib/Bot")

return function(T, Loader)
	local loader = Loader.new()
	local Balance = loader:require("src/shared/Balance")
	local Sling = loader:require("src/shared/Sling")
	local Fields = loader:require("src/shared/Fields")
	local Layout = loader:require("src/shared/Layout")
	local Upgrades = loader:require("src/shared/Upgrades")
	local Zones = loader:require("src/shared/Zones")
	local SaveFormat = loader:require("src/server/SaveFormat")
	local Sim = loader:require("src/server/Sim")
	local Workshops = loader:require("src/server/Workshops")

	local STEP = 1 / 30
	-- Marche du joueur (default.project.json, CharacterWalkSpeed)
	local WALK = 20

	-- Cette méthode permet d'obtenir un hasard reproductible.
	local function dice(seed: number)
		return function(): number
			seed = (seed * 1103515245 + 12345) % 2147483648
			return seed / 2147483648
		end
	end

	-- Cette méthode permet de faire avancer la partie.
	local function run(sim, seconds: number)
		for _ = 1, math.round(seconds / STEP) do
			sim:step(STEP)
		end
	end

	-- Cette méthode permet d'accueillir un joueur qui a déjà peint, avec `found` gribouillis différents.
	local function setup(found: number?)
		local sim = Sim.new(dice(5))
		local player = sim:addPlayer(1)
		player.welcome = nil
		local Characters = loader:require("src/shared/Characters")
		for index = 1, found or 1 do
			player.collection.copies[Characters.LIST[index].id] = 1
		end
		sim:step(STEP)
		sim:drainEvents()
		return sim, player
	end

	-- Cette méthode permet de lister tout ce qui occupe le sol : { name, x, z, radius, zone }.
	local function things()
		local list = {}
		-- Cette méthode permet d'ajouter un lieu à la liste.
		local function add(name: string, spot, radius: number, zone: string?)
			table.insert(list, { name = name, x = spot.x, z = spot.z, radius = radius, zone = zone })
		end
		for index, shop in Layout.WORKSHOPS do
			add(`atelier {index}`, shop, shop.radius, "downtown")
		end
		for _, zone in Zones.LIST do
			local shop = zone.shop and Layout.SHOPS[zone.shop]
			if shop then
				add(`boutique {zone.shop}`, shop, 9, zone.id)
			end
		end
		add("kiosque", Layout.SHOPS.kiosk, 9, "downtown")
		for _, sling in Layout.SLINGS do
			add(`lance-pierres {sling.id}`, sling, sling.radius, sling.zone)
		end
		for id, npc in Layout.CHARACTERS do
			add(
				npc.name,
				npc,
				4,
				if id == "mamie"
					then "docks"
					elseif id == "zaza" then "fair"
					elseif id == "rocky" then "hill"
					elseif id == "bob" then "deep"
					else "downtown"
			)
		end
		for _, mark in Layout.LANDMARKS do
			add(mark.id, mark, mark.radius, mark.zone)
		end
		for _, spot in Layout.SCENERY do
			add(spot.id, spot, spot.radius, nil)
		end
		return list
	end

	T.describe("Plan du monde", function()
		T.it("cinq zones sans se chevaucher ; chaque page est dans la sienne, posée à plat sur son sol", function()
			for a, one in Zones.LIST do
				local area = Layout.ZONES[one.id]
				T.expect(area, one.id)
				for b = a + 1, #Zones.LIST do
					local other = Layout.ZONES[Zones.LIST[b].id]
					local isApart = area.maxX <= other.minX
						or other.maxX <= area.minX
						or area.maxZ <= other.minZ
						or other.maxZ <= area.minZ
					T.expect(isApart, `{one.id} et {Zones.LIST[b].id}`)
				end
			end
			T.expectEqual(#Zones.LIST, 5)
			T.expectEqual(#Fields.LIST, 11)
			for _, field in Fields.LIST do
				for _, side in { { -1, -1 }, { -1, 1 }, { 1, -1 }, { 1, 1 } } do
					local x, z = field.x + side[1] * field.halfX, field.z + side[2] * field.halfZ
					T.expectEqual(Layout.zoneAt(x, z), field.zone, field.id)
					T.expectNear(field.y - Layout.floorAt(x, z), Layout.PAGE_Y, 1e-6, `{field.id} flotte ou s'enfonce`)
				end
			end
		end)

		T.it("rien ne tombe sur une page, sur autre chose, hors de sa zone, ni sur un terrain réservé", function()
			local list = things()
			for index, thing in list do
				for _, field in Fields.LIST do
					local gap = Fields.distance(field, thing.x, thing.z)
					T.expect(gap >= thing.radius, `{thing.name} sur {field.id} : {gap}`)
				end
				if thing.zone then
					T.expectEqual(Layout.zoneAt(thing.x, thing.z), thing.zone, thing.name)
				end
				for _, block in Layout.BLOCKS do
					local isApart = thing.x + thing.radius <= block.minX
						or thing.x - thing.radius >= block.maxX
						or thing.z + thing.radius <= block.minZ
						or thing.z - thing.radius >= block.maxZ
					T.expect(isApart, `{thing.name} sur un terrain réservé en {block.minX}, {block.minZ}`)
				end
				for other = index + 1, #list do
					local b = list[other]
					local gap = math.sqrt((thing.x - b.x) ^ 2 + (thing.z - b.z) ^ 2)
					T.expect(gap >= thing.radius + b.radius, `{thing.name} et {b.name} : {gap}`)
				end
			end
		end)

		T.it("les terrains réservés ne touchent ni page, ni porte, ni rampe", function()
			for index, block in Layout.BLOCKS do
				local name = `terrain {index}`
				for _, rect in { Fields.LIST, Layout.TERRACES } do
					for _, ground in rect do
						local isWhole = ground.id == ground.zone
						local isApart = block.maxX <= ground.x - ground.halfX
							or block.minX >= ground.x + ground.halfX
							or block.maxZ <= ground.z - ground.halfZ
							or block.minZ >= ground.z + ground.halfZ
						T.expect(isWhole or isApart, `{name} sur {ground.id}`)
					end
				end
			end
		end)

		T.it(
			"on monte à pied : rampes et escaliers rejoignent leurs deux paliers, jamais plus raides qu'un tiers",
			function()
				-- { point du bas, point du haut }, juste avant et juste après chaque pente
				for name, ends in
					{
						fairRamp = { { 189.9, 60 }, { 250.1, 60 } },
						hillRamp = { { 320, -59.9 }, { 320, -130.1 } },
						nestWalk = { { 266.1, -150 }, { 235.9, -150 } },
						stairs = { { 65, -107.9 }, { 65, -150.1 } },
						-- Du bout de la jetée, sous la vanne
						deepRamp = { { 8, -240.1 }, { 8, -183 } },
					}
				do
					local steps, last = 400, nil
					for step = 0, steps do
						local x = ends[1][1] + (ends[2][1] - ends[1][1]) * step / steps
						local z = ends[1][2] + (ends[2][2] - ends[1][2]) * step / steps
						local y = Layout.floorAt(x, z)
						T.expect(
							not last or math.abs(y - last) < 0.35,
							`{name} : marche de {y - (last or y)} en {x}, {z}`
						)
						last = y
					end
					for _, ground in Layout.TERRACES do
						if ground.id == name then
							T.expect(math.abs(ground.climbX or ground.climbZ) <= 1 / 3, name)
						end
					end
				end
				T.expectNear(
					Layout.floorAt(65, -153),
					Layout.floorAt(75, -153),
					1e-6,
					"le palier est de plain-pied avec les conteneurs"
				)
			end
		)

		T.it(
			"chaque porte ferme le bout de son passage, et le premier dessin est à moins de 6 s de tout atelier",
			function()
				for _, zone in Zones.LIST do
					local area = Layout.ZONES[zone.id]
					T.expectEqual(area.gate ~= nil, zone.need > 0, zone.id)
					if area.gate then
						local out = math.rad(area.gate.turn)
						local x, z = area.gate.x + math.sin(out) * 2, area.gate.z + math.cos(out) * 2
						T.expect(Layout.zoneAt(x, z) ~= zone.id, `{zone.id} : on y arrive du dehors`)
						T.expectEqual(Layout.zoneAt(area.gate.x, area.gate.z), zone.id)
					end
				end
				for index, shop in Layout.WORKSHOPS do
					local goal = Layout.welcomeAt(index)
					local walk = math.sqrt((goal.x - shop.x) ^ 2 + (goal.z - shop.z) ^ 2) / WALK
					T.expect(walk < 6, `atelier {index} : {walk} s`)
				end
			end
		)

		T.it("rien n'enferme : aucun mur invisible sur une page, un atelier, une porte ou une rampe", function()
			local spots = {}
			for _, field in Fields.LIST do
				table.insert(
					spots,
					{ x = field.x, z = field.z, halfX = field.halfX, halfZ = field.halfZ, name = field.id }
				)
			end
			for _, ground in Layout.TERRACES do
				table.insert(
					spots,
					{ x = ground.x, z = ground.z, halfX = ground.halfX, halfZ = ground.halfZ, name = ground.id }
				)
			end
			for id, zone in Layout.ZONES do
				-- Celle d'une zone en chantier est murée
				if zone.gate and not Zones.isComing(id) then
					table.insert(spots, { x = zone.gate.x, z = zone.gate.z, halfX = 2, halfZ = 2, name = "porte" })
				end
			end
			for _, wall in Layout.WALLS do
				for _, spot in spots do
					-- Celui-là bouche l'entrée d'une zone en chantier, et tombe avec elle
					if wall.untilBuilt then
						continue
					end
					local isApart = wall.maxX <= spot.x - spot.halfX
						or wall.minX >= spot.x + spot.halfX
						or wall.maxZ <= spot.z - spot.halfZ
						or wall.minZ >= spot.z + spot.halfZ
					-- Les murs longent le bord des deux grandes terrasses, un pas dedans tout au plus
					-- Au fond de la mer, un mur ferme la bande qui passe derrière la baleine
					T.expect(
						isApart or spot.name == "fair" or spot.name == "deep",
						`mur {wall.name} en {wall.minX}, {wall.minZ} sur {spot.name}`
					)
				end
			end
		end)
	end)

	T.describe("Zone en chantier", function()
		-- Cette méthode permet de charger un jeu à part ; `need` : le chiffre de la porte de The Deep End, en chantier sinon.
		local function world(need: number?)
			local own = Loader.new()
			local list = own:require("src/shared/Zones")
			list.BY_ID.deep.need = need or list.NEVER
			local sim = own:require("src/server/Sim").new(dice(5))
			local player = sim:addPlayer(1)
			player.welcome = nil
			for _, character in own:require("src/shared/Characters").LIST do
				player.collection.copies[character.id] = 1
			end
			for _ = 1, 20 / STEP do
				sim:step(STEP)
			end
			return own, player, sim
		end

		T.it("une seule, The Deep End ; sa porte est nue, et personne n'aura jamais assez de gribouillis", function()
			local own = world()
			local list = own:require("src/shared/Zones")
			for _, zone in list.LIST do
				T.expectEqual(list.isComing(zone.id), zone.id == "deep", zone.id)
			end
			T.expect(not list.isComing(nil), "entre deux zones")
			for shop in Layout.SHOPS do
				T.expectEqual(list.isShopComing(shop), shop == "wreck", shop)
			end
			T.expect(Layout.ZONES.deep.gate.isBare)
			local Characters = own:require("src/shared/Characters")
			T.expect(#Characters.LIST + #Characters.COMING < list.NEVER)
		end)

		T.it("le mur qui bouche la jetée tombe quand elle est bâtie, et lui seul", function()
			local own = world()
			local list = own:require("src/shared/Zones")
			T.expectEqual(#list.walls(), #Layout.WALLS)
			list.BY_ID.deep.need = 14
			T.expectEqual(#list.walls(), #Layout.WALLS - 1)
			for _, wall in list.walls() do
				local isAcross = wall.minX < 8 and wall.maxX > 8 and wall.minZ > -240 and wall.maxZ < -104
				T.expect(not isAcross, `{wall.name} en travers du passage`)
			end
		end)

		T.it(
			"tous les gribouillis trouvés : elle reste fermée, ses pages ne se préparent pas, rien ne s'y vend",
			function()
				local own, player = world()
				T.expect(player.isWorldOpen, "les autres sont prêtes")
				T.expect(not player.zones.deep and player.zones.hill)
				T.expect(player.pages.nest and not player.pages.reef and not player.pages.tongue)
				-- Au bout de chaque famille, plus rien à annoncer ; et le dernier cran du Rouleau garde son prix
				local Up = own:require("src/shared/Upgrades")
				local tiers = { pot = 8, brush = 3, notch = 3, scribble = 14, shoes = 3, glider = 1, tail = 1 }
				local function tierOf(kind: string): number
					return tiers[kind]
				end
				T.expectEqual(Up.next("brush", tierOf), nil)
				T.expectEqual(Up.next("pot", tierOf), nil)
				T.expectEqual(Up.next("notch", tierOf).price, 31000)
				T.expectEqual(Up.next("notch", tierOf).shop, "prize")
				tiers.notch = 4
				T.expectEqual(Up.cheapest(tierOf), nil)
			end
		)

		T.it("un seul nombre l'ouvre : à 14, ses pages, ses monstres et sa boutique sont là", function()
			local own, player, sim = world(14)
			T.expect(player.zones.deep and player.pages.reef and player.pages.tongue)
			T.expectEqual(
				own:require("src/shared/Upgrades").next("brush", function()
					return 3
				end).name,
				"Airbrush"
			)
			for _, id in { "reef", "tongue" } do
				local field = own:require("src/shared/Fields").find(id)
				player.x, player.z = field.x, field.z
				for _ = 1, 3 / STEP do
					sim:step(STEP)
				end
				T.expectEqual(player.page.field.id, id)
			end
		end)
	end)

	T.describe("Portes", function()
		T.it("quatre, huit et onze gribouillis différents, annoncés une seule fois", function()
			local sim, player = setup(1)
			T.expectEqual(Zones.describe(player.zones), "downtown")
			local Characters = loader:require("src/shared/Characters")
			local opened = {}
			for count = 2, 13 do
				player.collection.copies[Characters.LIST[count].id] = 3
				run(sim, 0.1)
				for _, event in sim:drainEvents() do
					if event.type == "zone" then
						table.insert(opened, `{event.id} à {count}`)
						T.expectEqual(event.need, count)
					end
				end
			end
			T.expectEqual(table.concat(opened, ", "), "docks à 4, fair à 8, hill à 11")
			T.expectEqual(player.found, 13)
		end)

		T.it(
			"une zone ouverte le reste, même si le chiffre de sa porte monte ; une sauvegarde d'avant les ouvre selon ce qu'elle a",
			function()
				local owned =
					{ blot = { copies = 1 }, zippy = { copies = 1 }, grumpf = { copies = 1 }, plume = { copies = 2 } }
				-- Cette méthode permet de faire revenir un joueur avec ces zones notées.
				local function join(zones)
					local raw = { version = 2, scribbles = 4, collection = { owned = owned }, zones = zones }
					local progress, data, repairs = SaveFormat.read(raw)
					local sim = Sim.new(dice(3))
					local player = sim:addPlayer(1)
					SaveFormat.restore(sim, player, progress)
					sim:step(STEP)
					local told = 0
					for _, event in sim:drainEvents() do
						told += if event.type == "zone" then 1 else 0
					end
					T.expectEqual(told, 0, "rien à fêter au retour")
					return player, SaveFormat.write(data, player), repairs
				end
				local player, saved = join(nil)
				T.expectEqual(Zones.describe(player.zones), "downtown,docks")
				T.expectEqual(saved.zones.docks, true)
				player, saved = join({ hill = true, abyss = true })
				T.expectEqual(Zones.describe(player.zones), "downtown,docks,hill")
				T.expectEqual(saved.zones.abyss, true, "une zone inconnue est gardée")
				local _, _, repairs = join("?")
				T.expect(table.find(repairs, "zones"))
			end
		)

		T.it("scène d'ouverture vue : zone connue et ouverte seulement, et elle ne se rejoue pas au retour", function()
			local sim, player = setup(4)
			sim:step(STEP)
			T.expectEqual(Zones.describe(player.seen), "")
			for _, odd in { "abyss", 3, {}, true } do
				T.expectEqual(select(2, sim:request(1, "seen", odd)), "unknown")
			end
			T.expectEqual(select(2, sim:request(1, "seen", nil)), "unknown")
			T.expectEqual(select(2, sim:request(1, "seen", "hill")), "closed")
			-- Sans délai : une demande faite dans la foulée d'une autre n'est pas perdue
			T.expect(sim:request(1, "seen", "docks"))
			T.expect(sim:request(1, "seen", "docks"))
			T.expectEqual(Zones.describe(player.seen), "docks")

			local saved = SaveFormat.write({ scenery = {}, seen = { abyss = true } }, player)
			local progress, data, repairs = SaveFormat.read(saved)
			T.expectEqual(#repairs, 0, repairs[1])
			local other = Sim.new(dice(3))
			local after = other:addPlayer(1)
			SaveFormat.restore(other, after, progress)
			T.expectEqual(Zones.describe(after.seen), "docks")
			T.expectEqual(SaveFormat.write(data, after).seen.abyss, true, "une zone inconnue est gardée")
			-- Sauvegarde d'avant, ou abîmée : la scène se jouera
			T.expectEqual(next(SaveFormat.read({}).seen), nil)
			local empty, _, wrong = SaveFormat.read({ version = 3, seen = "?" })
			T.expectEqual(next(empty.seen), nil)
			T.expect(table.find(wrong, "seen"))
		end)

		T.it("lu par le client : la même chose que le serveur, et seulement la ville avant la sauvegarde", function()
			local open = { downtown = true, fair = true }
			T.expectEqual(Zones.describe(Zones.read(Zones.describe(open))), "downtown,fair")
			T.expectEqual(Zones.describe(Zones.read(nil)), "downtown")
		end)

		T.it("zone fermée : ni page, ni peinture, ni décor, ni achat, ni parole ; ouverte, tout marche", function()
			for _, zone in { "docks", "fair", "hill" } do
				local need = Zones.BY_ID[zone].need
				for _, field in Fields.LIST do
					if field.zone ~= zone then
						continue
					end
					for _, found in { need - 1, need } do
						local isOpen = found == need
						local name = `{field.id}, {found} trouvés`
						local sim, player = setup(found)
						player.x, player.z = field.x, field.z + 4
						run(sim, 3)
						-- Fermées aussi, les pages se préparent : on les voit de loin
						while not player.isWorldOpen do
							sim:step(STEP)
						end
						T.expectEqual(player.page.field.id, if isOpen then field.id else "first", name)
						local target = player.pages[field.id].items[1]
						player.x, player.z = target.x, target.z + Balance.stroke.offset
						sim:step(STEP)
						target = player.pages[field.id].items[1]
						local before = target.painted
						T.expectEqual(sim:stroke(1, player.x, player.z, 0, -1), isOpen, name)
						T.expectEqual(target.painted > before, isOpen, name)
					end
				end
			end
		end)

		T.it("ni par-dessus la vitre : un pied dehors, la pointe du pinceau dedans", function()
			local sim, player = setup(2)
			local ramp = Layout.SCENERY[Layout.SCENERY_INDEX.bus]
			player.wallet.Ink = 100
			player.x, player.z = 8, -103
			T.expect(not sim:stroke(1, 8, -106, 0, -1), "place annoncée dans la zone")
			run(sim, 1)
			-- Il ment d'un rien sur sa place : le serveur le voit sur la berge
			player.x, player.z = ramp.x, Layout.ZONES.docks.maxZ + 0.5
			sim:stroke(1, player.x, player.z, 0, -1)
			T.expectEqual(player.wallet.Ink, 100)
			T.expectEqual(player.scenery[Layout.SCENERY_INDEX.bus].fill, 0)
		end)

		T.it("boutique ou personnage d'une zone fermée : refusés, et l'écran le sait", function()
			local sim, player = setup(2)
			player.wallet.Coins = 1e6
			-- Une famille vendue à la fête, comme le seront les articles des zones hautes
			local spot = Layout.SHOPS.prize.counter
			player.x, player.z = spot.x, spot.z
			local _, reason = sim:atShop(1, "prize")
			T.expectEqual(reason, "closed")
			player.zones.fair = true
			T.expect(sim:atShop(1, "prize"))
			player.x, player.z = Layout.CHARACTERS.mamie.x, Layout.CHARACTERS.mamie.z
			T.expect(not sim:talk(1, "accept", "mamieBus"), "Mamie est derrière la porte")
			player.zones.docks = true
			-- Le temps de lire entre deux réponses (Sim:talk)
			player.nextTalkAt = 0
			T.expect(sim:talk(1, "accept", "mamieBus"))
		end)
	end)

	T.describe("Boutiques et chaussures", function()
		-- Cette méthode permet de poser un joueur riche au comptoir d'une boutique, toutes zones ouvertes sauf `closed`.
		local function shopper(shop: string, closed: string?)
			local sim, player = setup(12)
			player.wallet.Coins = 1e7
			for _, zone in Zones.LIST do
				player.zones[zone.id] = if zone.id == closed then nil else true
			end
			local spot = Layout.SHOPS[shop].counter
			player.x, player.z = spot.x, spot.z
			player.found = 12
			return sim, player
		end

		T.it("chaque article ne s'achète que dans sa boutique", function()
			for _, case in
				{
					{ kind = "pot", owned = 1, shop = "art" },
					{ kind = "pot", owned = 4, shop = "art" },
					{ kind = "pot", owned = 5, shop = "prize" },
					{ kind = "pot", owned = 6, shop = "fossil" },
					{ kind = "brush", owned = 1, shop = "art" },
					{ kind = "brush", owned = 2, shop = "prize" },
					{ kind = "shoes", owned = 0, shop = "art" },
					{ kind = "shoes", owned = 1, shop = "prize" },
					{ kind = "shoes", owned = 2, shop = "fossil" },
					{ kind = "scribble", owned = 1, shop = "kiosk" },
				}
			do
				for shop in Layout.SHOPS do
					local sim, player = shopper(shop)
					local field = Upgrades.FIELDS[case.kind]
					player.wallet[field] = case.owned
					local ok, reason = sim:buy(1, case.kind)
					local name = `{case.kind} {case.owned + 1} à {shop}`
					T.expectEqual(ok, shop == case.shop, name)
					T.expectEqual(reason, if ok then nil else "far", name)
					T.expectEqual(player.wallet[field], case.owned + (if ok then 1 else 0), name)
				end
			end
		end)

		T.it("les crans suivent le pinceau tenu, de boutique en boutique", function()
			for brush, shop in { "art", "art", "prize" } do
				local sim, player = shopper(shop)
				player.wallet.BrushTier = brush
				T.expect(sim:buy(1, "notch"), shop)
				T.expectEqual(player.wallet.BrushNotch, 1)
			end
		end)

		T.it("zone fermée : on n'y achète rien, même les poches pleines", function()
			local sim, player = shopper("prize", "fair")
			-- Seule la collection ouvre une porte : ici, elle est encore fermée
			player.wallet.PotTier = 5
			local ok, reason = sim:request(1, "buy", "pot")
			T.expect(not ok)
			T.expectEqual(reason, "closed")
			T.expectEqual(player.wallet.Coins, 1e7)
			local told = nil
			for _, event in sim:drainEvents() do
				told = if event.type == "buy" then event else told
			end
			T.expect(told and told.reason == "closed", "l'écran sait pourquoi")
		end)

		T.it("chaussures : 20, 22,4, 25 puis 28 studs/s ; la troupe ne se fait pas semer", function()
			local config = fs.readFile("default.project.json")
			T.expectEqual(tonumber(string.match(config, 'CharacterWalkSpeed"%s*:%s*(%d+)')), Balance.walk)
			for tier, speed in { [0] = 20, [1] = 22.4, [2] = 25, [3] = 28 } do
				T.expectNear(Upgrades.walkSpeed(tier), speed, 1e-6)
				local sim, player = setup(1)
				player.wallet.ShoeTier = tier
				-- Au sud du parc, assez loin de la page pour que Blot ne pense qu'à suivre
				player.x, player.z = -140, 68
				player.scribbles[1].x, player.scribbles[1].z = -140, 68
				local worst = 0
				for _ = 1, 30 * 12 do
					player.x += speed * STEP
					sim:step(STEP)
					local blot = player.scribbles[1]
					worst = math.max(worst, math.sqrt((blot.x - player.x) ^ 2 + (blot.z - player.z) ^ 2))
				end
				T.expect(worst < 12, `paire {tier} : {worst} studs derrière`)
			end
		end)

		T.it("mieux chaussé, ses coups de pinceau sont acceptés avec autant de retard qu'avant", function()
			for tier = 0, 3 do
				local sim, player = setup(1)
				player.wallet.ShoeTier = tier
				player.x, player.z = 0, 0
				-- Le serveur le voit 0,75 s en arrière
				T.expect(sim:stroke(1, 0.75 * Upgrades.walkSpeed(tier), 0, 0, -1), `paire {tier}`)
				run(sim, 1)
				T.expect(not sim:stroke(1, 1.2 * Upgrades.walkSpeed(tier), 0, 0, -1), `paire {tier} : téléporté`)
			end
		end)
	end)

	T.describe("Lance-pierres", function()
		T.it("aucun disque ne mord sur une page", function()
			for _, sling in Layout.SLINGS do
				T.expect(not Fields.onAny(sling.x, sling.z, sling.radius), sling.id)
			end
		end)

		T.it("le serveur vérifie la place et la porte, puis l'annonce ; pas deux vols à la fois", function()
			local sim, player = setup(8)
			local sling = Sling.find("toFair")
			T.expectEqual(select(2, sim:request(1, "sling", "toFair")), "far")
			player.x, player.z = sling.x + 4, sling.z
			run(sim, 0.3)
			sim:drainEvents()
			T.expect(sim:request(1, "sling", "toFair"))
			local told = nil
			for _, event in sim:drainEvents() do
				told = if event.type == "sling" then event else told
			end
			T.expect(told and told.ok and told.id == "toFair")
			run(sim, 0.3)
			T.expect(not sim:request(1, "sling", "toFair"), "déjà en l'air")
			local hill = Sling.find("toHill")
			run(sim, 4)
			player.x, player.z = hill.x, hill.z
			run(sim, 0.3)
			T.expectEqual(select(2, sim:request(1, "sling", "toHill")), "closed", "huit gribouillis : pas la colline")
			for _, id in { "moon", 3, {}, true } :: { any } do
				run(sim, 0.3)
				T.expectEqual(select(2, sim:request(1, "sling", id)), "unknown")
			end
		end)
	end)

	T.describe("Rythme du monde (joueur moyen simulé)", function()
		-- Relevé sur 9 parties (tools/rythme.luau) : portes à 11, 39 et 85 min au milieu, la colline entre 70 et 100.
		-- C'est donc la médiane de neuf parties qui juge, jamais une seule (#98)
		T.itSplit("chaque porte s'ouvre à son heure, et l'on peint plus qu'on ne marche", {
			1,
			2,
			3,
			4,
			5,
			6,
			7,
			8,
			9,
		}, function(seed)
			local log = Bot.play(Loader.new(), 110, { seed = seed * 97, hesitation = 3, lost = 0.7, collect = true })
			local walked = 0
			for minute = 1, 30 do
				walked += (log.walked[minute] or 0) / 30
			end
			local shops = 0
			for index, item in log.purchases do
				-- Deux achats à moins de 20 s : le même retour
				local before = log.purchases[index - 1]
				if before and item.at - before.at < 20 and item.shop ~= before.shop then
					shops += 1
				end
			end
			return {
				docks = log.zones.docks or 1e9,
				fair = log.zones.fair or 1e9,
				hill = log.zones.hill or 1e9,
				walked = walked,
				first = log.stats.firstReturnAt,
				shops = shops,
			}
		end, function(games)
			local limits = { docks = { 8, 14 }, fair = { 25, 48 }, hill = { 62, 105 } }
			for id, limit in limits do
				local minutes = {}
				for _, game in games do
					table.insert(minutes, game[id] / 60)
				end
				table.sort(minutes)
				local middle = minutes[math.ceil(#minutes / 2)]
				T.expect(middle > limit[1] and middle < limit[2], `{id} : {middle} min au milieu`)
			end
			-- Une partie très chanceuse arrive ; deux sur neuf, c'est que les portes sont trop basses
			local early = 0
			for _, game in games do
				early += if game.hill < 50 * 60 then 1 else 0
			end
			T.expect(early <= 1, `la colline avant 50 min dans {early} parties`)
			for seed, game in games do
				T.expect(game.walked < 1 / 3, `graine {seed} : {game.walked * 100} % du temps à marcher`)
				T.expectEqual(game.shops, 0, `graine {seed} : deux boutiques pour un seul retour`)
			end
		end)

		T.it("du milieu du parc, on est chez soi en 6 s, même dans l'atelier du bout", function()
			for index, shop in Layout.WORKSHOPS do
				local straight = math.sqrt(shop.x ^ 2 + (shop.z - shop.radius) ^ 2) / WALK
				T.expect(straight < 6.1, `atelier {index}, du milieu du parc : {straight} s`)
			end
		end)
	end)

	T.describe("Ateliers personnels", function()
		T.it("un chacun, du milieu vers les bords ; rendu au départ, repris par le suivant", function()
			local sim = Sim.new(dice(1))
			local seen = {}
			for id = 1, 4 do
				local player = sim:addPlayer(id)
				T.expect(player.workshop > 0 and not seen[player.workshop], `joueur {id}`)
				seen[player.workshop] = true
				local shop = Layout.WORKSHOPS[player.workshop]
				T.expect(player.x == shop.x and player.z == shop.spawn, "il apparaît devant")
				if id <= 2 then
					T.expectEqual(math.abs(shop.x), 15, "les plus proches de la page d'abord")
				end
			end
			local freed = sim.players[3].workshop
			sim:removePlayer(3)
			T.expectEqual(sim:addPlayer(5).workshop, freed)
		end)

		T.it(
			"au cinquième, la place commune : il joue comme les autres, et prend le premier atelier rendu à son retour",
			function()
				local sim = Sim.new(dice(2))
				for id = 1, 6 do
					sim:addPlayer(id)
				end
				for id = 5, 6 do
					local player = sim.players[id]
					T.expectEqual(player.workshop, 0)
					player.welcome, player.wallet.Ink = nil, 90
					player.x, player.z = Layout.SPARE.x, Layout.SPARE.z
					T.expect(sim:equip(id, 1, "blot") == false, "déjà dans l'équipe, mais pas trop loin")
				end
				run(sim, Balance.pots[1].pour + 0.1)
				T.expectEqual(sim.players[5].wallet.Ink, 0)
				T.expectEqual(sim.players[6].wallet.Coins, 90 * Balance.testCoinMultiplier)
				sim:removePlayer(2)
				sim:removePlayer(5)
				T.expect(sim:addPlayer(5).workshop > 0)
			end
		)

		T.it("on ne verse que chez soi, et l'encre s'arrête de couler quand on s'éloigne", function()
			local sim, player = setup()
			local own = Layout.WORKSHOPS[player.workshop]
			player.wallet.PotTier, player.wallet.Ink = 3, 800
			for index, shop in Layout.WORKSHOPS do
				if index ~= player.workshop then
					player.x, player.z = shop.x, shop.z
					run(sim, 0.5)
					T.expectEqual(player.wallet.Ink, 800, `chez le voisin {index}`)
				end
			end
			player.x, player.z = own.x, own.z
			run(sim, 1)
			local left = player.wallet.Ink
			T.expect(left > 0 and left < 800, `{left}`)
			player.z = own.spawn - 6
			run(sim, 1)
			T.expectEqual(player.wallet.Ink, left)
			T.expectEqual(player.wallet.Coins, (800 - left) * Balance.testCoinMultiplier)
		end)

		T.it(
			"réservé dès la connexion, gardé si le même joueur se déclare deux fois, libéré s'il part en chargeant",
			function()
				local taken = Workshops.new()
				local first = Workshops.claim(taken, 11)
				T.expectEqual(Workshops.claim(taken, 11), first)
				T.expectEqual(Workshops.of(taken, 11), first)
				Workshops.release(taken, 11)
				Workshops.release(taken, 11)
				T.expectEqual(Workshops.of(taken, 11), 0)
				T.expectEqual(Workshops.claim(taken, 12), first)
			end
		)
	end)
end
