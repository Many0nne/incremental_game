-- Le monde ouvert : le plan (chaque chose dans sa zone, posée à plat, sans marcher sur une autre), les portes, les ateliers personnels, et tout ce que
-- le serveur refuse dans une zone fermée.
return function(T, Loader)
	local loader = Loader.new()
	local Balance = loader:require("src/shared/Balance")
	local Fields = loader:require("src/shared/Fields")
	local Layout = loader:require("src/shared/Layout")
	local QuestList = loader:require("src/shared/QuestList")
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
		T.it("quatre zones sans se chevaucher ; chaque page est dans la sienne, posée à plat sur son sol", function()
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
			T.expectEqual(#Fields.LIST, 9)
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
			for _, zone in Layout.ZONES do
				if zone.gate then
					table.insert(spots, { x = zone.gate.x, z = zone.gate.z, halfX = 2, halfZ = 2, name = "porte" })
				end
			end
			for _, wall in Layout.WALLS do
				for _, spot in spots do
					local isApart = wall.maxX <= spot.x - spot.halfX
						or wall.minX >= spot.x + spot.halfX
						or wall.maxZ <= spot.z - spot.halfZ
						or wall.minZ >= spot.z + spot.halfZ
					-- Les murs longent le bord des deux grandes terrasses, un pas dedans tout au plus
					T.expect(
						isApart or spot.name == "fair",
						`mur {wall.name} en {wall.minX}, {wall.minZ} sur {spot.name}`
					)
				end
			end
		end)
	end)

	T.describe("Portes", function()
		T.it("trois, cinq et huit gribouillis différents, annoncés une seule fois", function()
			local sim, player = setup(1)
			T.expectEqual(Zones.describe(player.zones), "downtown")
			local Characters = loader:require("src/shared/Characters")
			local opened = {}
			for count = 2, 9 do
				player.collection.copies[Characters.LIST[count].id] = 3
				run(sim, 0.1)
				for _, event in sim:drainEvents() do
					if event.type == "zone" then
						table.insert(opened, `{event.id} à {count}`)
						T.expectEqual(event.need, count)
					end
				end
			end
			T.expectEqual(table.concat(opened, ", "), "docks à 3, fair à 5, hill à 8")
			T.expectEqual(player.found, 9)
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
			local quests = player.quests
			for _, quest in QuestList do
				if quest.npc == "mamie" then
					quests.quest, quests.isOpen, quests.isAccepted = quest, true, false
					break
				end
			end
			player.x, player.z = Layout.CHARACTERS.mamie.x, Layout.CHARACTERS.mamie.z
			T.expect(not sim:talk(1, "accept", quests.quest.id), "Mamie est derrière la porte")
			player.zones.docks = true
			T.expect(sim:talk(1, "accept", quests.quest.id))
		end)
	end)

	T.describe("Ateliers personnels", function()
		T.it("un chacun, du milieu vers les bords ; rendu au départ, repris par le suivant", function()
			local sim = Sim.new(dice(1))
			local seen = {}
			for id = 1, 6 do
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
			T.expectEqual(sim:addPlayer(7).workshop, freed)
		end)

		T.it(
			"au septième, la place commune : il joue comme les autres, et prend le premier atelier rendu à son retour",
			function()
				local sim = Sim.new(dice(2))
				for id = 1, 8 do
					sim:addPlayer(id)
				end
				for id = 7, 8 do
					local player = sim.players[id]
					T.expectEqual(player.workshop, 0)
					player.welcome, player.wallet.Ink = nil, 90
					player.x, player.z = Layout.SPARE.x, Layout.SPARE.z
					T.expect(sim:equip(id, 1, "blot") == false, "déjà dans l'équipe, mais pas trop loin")
				end
				run(sim, Balance.workshop.pourSeconds + 0.1)
				T.expectEqual(sim.players[7].wallet.Ink, 0)
				T.expectEqual(sim.players[8].wallet.Coins, 90 * Balance.testCoinMultiplier)
				sim:removePlayer(2)
				sim:removePlayer(7)
				T.expect(sim:addPlayer(7).workshop > 0)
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
