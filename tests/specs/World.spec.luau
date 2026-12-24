-- Le décor commun, bâti pour de vrai (tests/lib/Built) : le sol solide est là où Layout.groundAt le dit, rien ne flotte, rien de solide ne traîne sur une
-- page, un disque ou un passage, et l'on arrive toujours quelque part. Puis les lance-pierres et les portes.
-- `deep` : le chiffre à donner à la porte de The Deep End, pour juger la zone avant qu'elle n'ouvre (WorldDeep.spec).
return function(T, _Loader, deep: number?)
	local roblox = require("@lune/roblox")
	local Built = require("../lib/Built")
	local loader, folder = Built.world(deep)
	local Fields = loader:require("src/shared/Fields")
	local Gate = loader:require("src/shared/Gate")
	local Layout = loader:require("src/shared/Layout")
	local Roofs = loader:require("src/shared/Roofs")
	local Shelves = loader:require("src/shared/Shelves")
	local Sling = loader:require("src/shared/Sling")
	local Sim = loader:require("src/server/Sim")
	local Zones = loader:require("src/shared/Zones")
	local solids = Built.solids(folder)
	local Walk = require("../lib/Walk")
	local V = roblox.Vector3.new

	-- Cette méthode permet de garder ce qui est bâti : une zone en chantier (Zones.isComing) n'a encore ni sol ni décor. Le jour où son chiffre
	-- change, tout ce qui suit l'exige.
	local function built(list, zoneOf: (any, any) -> string?)
		local kept = {}
		for key, item in list do
			if not Zones.isComing(zoneOf(item, key)) then
				kept[key] = item
			end
		end
		return kept
	end
	local function ownZone(item): string?
		return item.zone
	end
	local function placeZone(item): string?
		return Layout.zoneAt(item.x, item.z)
	end
	local FIELDS, TERRACES = built(Fields.LIST, ownZone), built(Layout.TERRACES, ownZone)
	local SHOPS, CHARACTERS = built(Layout.SHOPS, placeZone), built(Layout.CHARACTERS, placeZone)
	local LANDMARKS = built(Layout.LANDMARKS, ownZone)
	local ZONES = built(Zones.LIST, function(zone)
		return zone.id
	end)

	-- Boutiques à toit : toutes, sauf le kiosque
	local ROOFED = if Zones.isShopComing("wreck") then 3 else 4

	-- Pas du quadrillage, et ce qu'un joueur franchit sans sauter
	local GRID, STEP_UP = 3, 0.6

	-- Cette méthode permet de parcourir en quadrillage un rectangle du sol.
	local function sweep(minX: number, maxX: number, minZ: number, maxZ: number, visit: (number, number) -> ())
		for x = minX + 0.7, maxX - 0.7, GRID do
			for z = minZ + 0.7, maxZ - 0.7, GRID do
				visit(x, z)
			end
		end
	end

	-- Cette méthode permet de vérifier qu'un point est dégagé : on y marche au niveau du sol, rien ne dépasse au-dessus.
	local function expectClear(x: number, z: number, name: string)
		local ground = Layout.groundAt(x, z)
		for _, hit in Built.drill(solids, x, z) do
			-- Une arche ou un auvent, bien au-dessus de la tête, ne gêne personne
			local isAbove = hit.low > ground + 9
			T.expect(
				isAbove or hit.top < ground + STEP_UP,
				`{name} : {hit.solid.model}/{hit.solid.name} dépasse de {hit.top - ground} en {x}, {z}`
			)
		end
	end

	-- Cette méthode permet de savoir si un point est sous un pilier d'arche.
	local function isUnderPillar(x: number, z: number): boolean
		for _, zone in ZONES do
			if zone.need > 0 then
				local gate = Gate.describe(zone.id)
				local seen = gate.at:PointToObjectSpace(V(x, gate.at.Y, z))
				if math.abs(seen.Z) < 4 and math.abs(seen.X) > gate.half - 1 then
					return true
				end
			end
		end
		return false
	end

	T.describe("Sol du monde", function()
		T.it(
			"le sol solide est partout là où Layout le dit, dans les quatre zones, sur les rampes et sur le pont",
			function()
				local areas = {}
				for _, zone in ZONES do
					local area = Layout.ZONES[zone.id]
					table.insert(areas, { zone.id, area.minX, area.maxX, area.minZ, area.maxZ })
				end
				table.insert(areas, { "rampe de la colline", 308, 332, -130, -60 })
				local jetty = Layout.JETTY
				for _, area in areas do
					sweep(area[2], area[3], area[4], area[5], function(x, z)
						-- Le bassin des quais est fermé par des murs ; seule la jetée s'y avance, et pas plus loin que son bout tant que la vanne est murée
						local isAside = math.abs(x - jetty.x) > jetty.halfWidth
							or z < jetty.north and Zones.isComing("deep")
						if area[1] == "docks" and z < Layout.QUAY.north and isAside then
							return
						end
						local ground = Layout.groundAt(x, z)
						local best = -math.huge
						for _, hit in Built.drill(solids, x, z) do
							if hit.top <= ground + STEP_UP then
								best = math.max(best, hit.top)
							end
						end
						T.expect(
							math.abs(best - ground) < 0.35,
							`{area[1]} : solide à {best}, attendu {ground}, en {x}, {z}`
						)
					end)
				end
			end
		)

		T.it("rien ne flotte : sous chaque terrasse et chaque rampe, du plein jusqu'au terrain", function()
			for _, ground in TERRACES do
				local minX, maxX = ground.x - ground.halfX, ground.x + ground.halfX
				sweep(minX, maxX, ground.z - ground.halfZ, ground.z + ground.halfZ, function(x, z)
					local bottom = Layout.floorAt(x, z)
					for _, hit in Built.drill(solids, x, z) do
						if
							hit.top >= bottom - 0.6
							and hit.low < bottom
							and hit.top < Layout.floorAt(x, z) + STEP_UP
						then
							bottom = hit.low
						end
					end
					T.expect(bottom < 0, `{ground.id} : du vide sous {bottom} en {x}, {z}`)
				end)
			end
		end)

		T.it(
			"rien de solide sur une page, un disque, un passage de porte, une rampe ou un point d'apparition",
			function()
				for _, field in FIELDS do
					sweep(
						field.x - field.halfX - 3,
						field.x + field.halfX + 3,
						field.z - field.halfZ - 3,
						field.z + field.halfZ + 3,
						function(x, z)
							if Fields.covers(field, x, z) then
								expectClear(x, z, field.id)
							end
						end
					)
				end
				for index, shop in Layout.WORKSHOPS do
					sweep(shop.x - 6, shop.x + 6, shop.spawn - 6, shop.z + 7, function(x, z)
						expectClear(x, z, `atelier {index}`)
					end)
				end
				for _, sling in Layout.SLINGS do
					local spots = { sling, Sling.landing(sling) }
					for _, spot in spots do
						local cx, cz = (spot :: any).x or (spot :: any).X, (spot :: any).z or (spot :: any).Z
						sweep(cx - 3, cx + 3, cz - 3, cz + 3, function(x, z)
							expectClear(x, z, sling.id)
						end)
					end
				end
				for _, ground in TERRACES do
					if ground.climbX or ground.climbZ then
						local minX, maxX = ground.x - ground.halfX, ground.x + ground.halfX
						sweep(minX, maxX, ground.z - ground.halfZ, ground.z + ground.halfZ, function(x, z)
							-- Les pieds d'une arche mordent sur les deux rives de sa rampe
							if not isUnderPillar(x, z) then
								expectClear(x, z, ground.id)
							end
						end)
					end
				end
			end
		)

		T.it("les raccourcis à colorier montent sans buter : pente ou échelle", function()
			for _, spot in Layout.SCENERY do
				if spot.kind == "ladder" then
					-- Une vraie échelle : rien au pied de la falaise, et le sol d'en haut commence juste derrière
					local topX, topZ, high = Layout.slopeTop(spot)
					for side = -3, 3 do
						for _, back in { 0.6, 1.5, 3 } do
							expectClear(topX - back, topZ + side, spot.id)
						end
					end
					T.expect(high - Layout.floorAt(topX - 0.2, topZ) > 10, "elle est au bord")
				elseif spot.flat then
					local topX, topZ, high = Layout.slopeTop(spot)
					local low = Layout.floorAt(spot.x, spot.z)
					for step = 0, 20 do
						local t = step / 20
						local x, z = spot.x + (topX - spot.x) * t, spot.z + (topZ - spot.z) * t
						for _, side in { -spot.width / 2 + 0.5, 0, spot.width / 2 - 0.5 } do
							for _, hit in Built.drill(solids, x, z + side) do
								T.expect(
									hit.top < low + (high - low) * t + STEP_UP,
									`{spot.id} : {hit.solid.name} dépasse à {t}`
								)
							end
						end
					end
				end
			end
		end)
	end)

	T.describe("Habillage des zones hautes", function()
		T.it("personnages, comptoirs, décors à colorier et bus : rien de solide à leur pied", function()
			local spots = {}
			for id, npc in CHARACTERS do
				table.insert(spots, { id, npc.x, npc.z, 3 })
			end
			for _, spot in Layout.SCENERY do
				table.insert(spots, { spot.id, spot.x, spot.z, 3 })
			end
			table.insert(spots, { "BUS_POUR", Layout.BUS_POUR.x, Layout.BUS_POUR.z, 6 })
			for _, spot in spots do
				for dx = -spot[4], spot[4], 1.5 do
					for dz = -spot[4], spot[4], 1.5 do
						expectClear(spot[2] + dx, spot[3] + dz, spot[1])
					end
				end
			end
		end)

		T.it(
			"les boutiques où l'on entre : une porte, 24 × 20 studs dégagés, autour de leurs étagères",
			function()
				for _, id in
					if Zones.isShopComing("wreck") then { "prize", "fossil" } else { "prize", "fossil", "wreck" }
				do
					local floor = folder:FindFirstChild("Shop_" .. id, true):FindFirstChild("Floor")
					-- Cette méthode permet de vérifier qu'aucun mur n'est à cette place, comptée depuis le milieu de la boutique.
					local function expectNoWall(at: any, name: string)
						for _, hit in Built.drill(solids, at.X, at.Z) do
							local isWall = hit.solid.name == "Wall" and hit.low < floor.CFrame.Y + 6
							T.expect(not isWall, `{id} : un mur {name} en {at.X}, {at.Z}`)
						end
					end
					T.expect(floor.Size.X == 24 and floor.Size.Z == 20, id)
					for x = -11.5, 11.5, 1 do
						for z = -9.5, 9, 1 do
							expectNoWall(floor.CFrame * V(x, 0, z), "dedans")
						end
					end
					for x = -2.5, 2.5, 0.5 do
						for z = 9, 13, 0.5 do
							expectNoWall(floor.CFrame * V(x, 0, z), "dans la porte")
						end
					end
					-- Les étagères du client (Shelves) se rangent dans le repère de Layout.SHOPS : la salle doit y être au stud près
					local shop = Layout.SHOPS[id]
					T.expect(
						math.abs(floor.CFrame.X - shop.x) < 0.01 and math.abs(floor.CFrame.Z - shop.z) < 0.01,
						`{id} : la salle est décalée de ses étagères`
					)
				end
			end
		)

		T.it(
			"chaque boutique a son toit, et sa façade si l'on y entre par une porte : tout tient dans la boîte qui les fait s'effacer",
			function()
				local count = 0
				for _, model in folder:GetDescendants() do
					if not model:HasTag(Roofs.TAG) then
						continue
					end
					count += 1
					local id = model:GetAttribute(Roofs.SHOP)
					local box, inverse = Roofs.BOX[id], Shelves.frame(id):Inverse()
					local covered = 0
					for _, part in model:GetDescendants() do
						if not part:IsA("BasePart") then
							continue
						end
						-- Seuls les murs de façade sont solides : effacés, ils ne comptent plus pour la caméra (CameraGuard)
						local isFront = part.Name == "Wall" or part.Name == "Card" or part.Name == "Sign"
						if part.Name ~= "Wall" then
							T.expect(not part.CanCollide and not part.CanQuery, `{id}/{part.Name} arrête la caméra`)
						end
						covered += if part.Name == "Slope" then part.Size.X * part.Size.Z else 0
						for corner = 0, 7 do
							-- Le bord d'une image est vide : 12 % de chaque côté pour l'enseigne de l'Art Shop
							local half = part.Size / (if part.Name == "Card" then 2.6 else 2)
							local at = inverse
								* part.CFrame
								* V(
									if corner % 2 == 0 then half.X else -half.X,
									if corner // 2 % 2 == 0 then half.Y else -half.Y,
									if corner // 4 == 0 then half.Z else -half.Z
								)
							T.expect(
								math.abs(at.X) <= box.wide
									and at.Y >= (if isFront and id ~= "art" then -0.1 else box.low)
									and at.Y <= box.top
									and at.Z >= box.back
									and at.Z <= box.front,
								`{id}/{part.Name} sort de Roofs.BOX : {at.X}, {at.Y}, {at.Z}`
							)
						end
					end
					T.expect(covered > 24 * 20, `{id} : le toit ne couvre que {covered} studs carrés`)
					-- Entré par une porte, rien de la façade ne doit rester devant les étagères (#120) ; ses trois murs arrêtent toujours
					if id ~= "art" then
						local walls = 0
						for _, part in model:GetChildren() do
							walls += if part.Name == "Wall" and part.CanCollide then 1 else 0
						end
						T.expect(walls == 3, `{id} : {walls} murs de façade s'effacent`)
						T.expect(model:FindFirstChild("Card") ~= nil, `{id} : l'image reste`)
						T.expect(model:FindFirstChild("Sign") ~= nil, `{id} : le nom reste`)
						T.expect(model.Parent:FindFirstChild("Card") == nil, `{id} : une image ne s'efface pas`)
					end
				end
				T.expectEqual(count, ROOFED, "toits")
			end
		)

		T.it("dès la porte de la fête, on voit le moyeu de la grande roue à travers le chapiteau", function()
			local hub = folder:FindFirstChild("Axle", true).CFrame.Position
			-- La caméra de qui a fait trois pas dans la fête, au milieu de l'allée
			local eye = V(256 - 24.5, 16 + 16.5, 62)
			for along = 3, (hub - eye).Magnitude - 8 do
				local at = eye:Lerp(hub, along / (hub - eye).Magnitude)
				for _, hit in Built.drill(solids, at.X, at.Z) do
					T.expect(
						not hit.solid.isSeen or hit.top < at.Y or hit.low > at.Y,
						`{hit.solid.model}/{hit.solid.name} la cache en {at.X}, {at.Z}`
					)
				end
			end
		end)

		T.it("sur les pages des zones hautes, presque rien ne coupe la caméra du joueur", function()
			-- Ce qui fait bondir la caméra de Roblox : le visible et solide. Recul et plongée de l'arrivée en jeu (init.client, frameCamera)
			local BACK, UP, HEAD = 24.5, 11.3, 5
			for _, field in FIELDS do
				if field.zone == "downtown" then
					continue
				end
				local total, cut, last = 0, 0, ""
				for x = field.x - field.halfX + 2, field.x + field.halfX - 2, 14 do
					for z = field.z - field.halfZ + 2, field.z + field.halfZ - 2, 14 do
						for turn = 0, 3 do
							local angle = turn * math.pi / 2
							total += 1
							for step = 1, 8 do
								local t = step / 10
								local y = field.y + HEAD + UP * t
								local isCut = false
								local atX, atZ = x + math.sin(angle) * BACK * t, z + math.cos(angle) * BACK * t
								for _, hit in Built.drill(solids, atX, atZ) do
									if hit.solid.isSeen and hit.top > y and hit.low < y then
										isCut, last = true, hit.solid.name
									end
								end
								if isCut then
									cut += 1
									break
								end
							end
						end
					end
				end
				T.expect(cut / total < 0.05, `{field.id} : {cut} vues sur {total} coupées, dont {last}`)
			end
		end)

		T.it("dans l'allée des fantômes et devant Zaza, rien ne se dessine entre la caméra et le joueur", function()
			-- Solide ou non : un poteau ou un arbre mort cachait le joueur sans faire bondir la caméra. Caméra de l'arrivée, au sud
			local ghosts, zaza = Fields.find("ghosts"), Layout.CHARACTERS.zaza
			local spots = {}
			for x = ghosts.x - ghosts.halfX + 3, ghosts.x + ghosts.halfX - 3, 7 do
				for z = ghosts.z - ghosts.halfZ + 1, ghosts.z + ghosts.halfZ - 1, 7.6 do
					table.insert(spots, { x = x, z = z, y = ghosts.y, name = "ghosts" })
				end
			end
			for x = zaza.x - 6, zaza.x + 6, 3 do
				for z = zaza.z + 4, zaza.z + zaza.radius + 5, 3 do
					table.insert(spots, { x = x, z = z, y = Layout.groundAt(x, z), name = "Zaza" })
				end
			end
			for _, spot in spots do
				local eye = V(spot.x, spot.y + 16.3, spot.z + 24.5)
				-- Ses pieds, puis sa tête
				for _, high in { 1, 5 } do
					local cut = {}
					-- Le Prize Booth, au coin sud-ouest : son toit et sa façade s'effacent quand ils cacheraient le joueur (#99)
					local isAway = Roofs.isAway("prize", eye, V(spot.x, spot.y + 3, spot.z), false)
					for _, name in Built.between(folder, eye, V(spot.x, spot.y + high, spot.z)) do
						if not (isAway and string.find(name, "^Shop_prizeRoof/")) then
							table.insert(cut, name)
						end
					end
					T.expect(#cut == 0, `{spot.name}, en {spot.x}, {spot.z} : {table.concat(cut, ", ")}`)
				end
			end
		end)

		T.it("la roue fait un tour complet, et chaque nacelle reste droite, à la même distance de l'axe", function()
			local Motion = loader:require("src/shared/Motion")
			local count = { spin = 0, ride = 0, sail = 0, smoke = 0 }
			for _, part in folder:GetDescendants() do
				if not (part:IsA("BasePart") and part:HasTag(Motion.TAG)) then
					continue
				end
				local kind, pivot = part:GetAttribute(Motion.KIND), part:GetAttribute(Motion.PIVOT)
				local phase = part:GetAttribute(Motion.PHASE)
				local home = part.CFrame
				count[kind] += 1
				for step = 0, 12 do
					local at = Motion.pose(kind, pivot, home, Motion.TURN_SECONDS * step / 12, phase)
					local far = (at.Position - pivot.Position).Magnitude - (home.Position - pivot.Position).Magnitude
					if kind == "ride" then
						T.expect(math.abs(far) < 0.01 and at.UpVector.Y > 0.999, "nacelle penchée ou décrochée")
					elseif kind ~= "spin" then
						T.expect((at.Position - home.Position).Magnitude < 3, `{kind} : mouvement trop ample`)
					end
				end
				if kind == "spin" then
					local back = Motion.pose(kind, pivot, home, Motion.TURN_SECONDS, phase)
					T.expect((back.RightVector - home.RightVector).Magnitude < 1e-3)
				end
			end
			T.expectEqual(count.spin, 2)
			T.expectEqual(count.ride, 16)
			T.expect(count.sail > 0 and count.smoke > 0)
		end)
	end)

	T.describe("Parcours automatique", function()
		T.it(
			"partout où l'on va, chutes comprises, on revient à son atelier ; chaque lieu utile s'atteint à pied",
			function()
				local map = Walk.survey(solids, Layout.EDGE, Zones.walls(), Layout.groundAt)
				local home = Walk.cellAt(map, 15, 92)
				local lifts = {}
				for _, sling in Layout.SLINGS do
					local to = Sling.landing(sling)
					table.insert(lifts, { Walk.cellAt(map, sling.x, sling.z), Walk.cellAt(map, to.X, to.Z) })
				end
				local there, count = Walk.flood(map, { home }, false, lifts)
				local back = Walk.flood(map, { home }, true, lifts)
				local stuck = 0
				local first
				for cell in there do
					if not back[cell] then
						stuck += 1
						local x, z = Walk.place(map, cell)
						first = first or `{x}, {z}`
					end
				end
				T.expectEqual(stuck, 0, `{stuck} cases sans retour sur {count}, dont {first}`)
				-- Sans lance-pierres, tout à pied
				local walked = Walk.flood(map, { home }, false, {})
				-- Cette méthode permet de vérifier qu'on arrive quelque part à pied.
				local function expectReached(x: number, z: number, name: string)
					-- À un pas près : un présentoir peut occuper le milieu même d'un comptoir
					local isNear = false
					for _, shift in { { 0, 0 }, { -3, 0 }, { 3, 0 }, { 0, -3 }, { 0, 3 } } do
						isNear = isNear or walked[Walk.cellAt(map, x + shift[1], z + shift[2])] == true
					end
					T.expect(isNear, `{name} hors d'atteinte en {x}, {z}`)
				end
				for _, field in FIELDS do
					expectReached(field.x, field.z, field.id)
					for _, side in { { -1, -1 }, { -1, 1 }, { 1, -1 }, { 1, 1 } } do
						expectReached(
							field.x + side[1] * (field.halfX - 2),
							field.z + side[2] * (field.halfZ - 2),
							field.id
						)
					end
				end
				for index, shop in Layout.WORKSHOPS do
					expectReached(shop.x, shop.z, `atelier {index}`)
				end
				for id, shop in SHOPS do
					expectReached(shop.counter.x, shop.counter.z, id)
				end
				for _, sling in Layout.SLINGS do
					expectReached(sling.x, sling.z, sling.id)
				end
				for id, npc in CHARACTERS do
					expectReached(npc.x, npc.z, id)
				end
				-- Derrière un décor : jamais
				for _, spot in
					{ { 0, 131 }, { -165, 0 }, { -145, 120 }, { 170, 130 }, { 215, 105 }, { 215, -75 }, { 20, 149 } }
				do
					T.expect(
						not there[Walk.cellAt(map, spot[1], spot[2])],
						`on passe derrière en {spot[1]}, {spot[2]}`
					)
				end
			end
		)
	end)

	T.describe("La vue depuis les ateliers", function()
		T.it("à l'arrivée, rien ne cache Sket, les portes, la grande roue ni le volcan", function()
			local cards = {}
			for _, part in folder:GetDescendants() do
				-- Les grands repères ne se cachent pas eux-mêmes
				local isMark = table.find({ "fairGround", "hillGround", "Whale" }, part.Parent.Name) ~= nil
				if part.Name == "Card" and not isMark then
					table.insert(cards, part)
				end
			end
			local roofs = {}
			for _, model in folder:GetDescendants() do
				if model:HasTag(Roofs.TAG) then
					table.insert(roofs, model)
				end
			end
			T.expectEqual(#roofs, ROOFED, "toits")
			-- { nom, point visé }
			local goals: { { any } } = { { "Sket", V(Layout.CHARACTERS.sket.x, 5, Layout.CHARACTERS.sket.z) } }
			for _, zone in ZONES do
				-- Une porte nue n'a pas d'arche : la vanne, au client, dépasse de tout
				if zone.need > 0 and not Layout.ZONES[zone.id].gate.isBare then
					local gate = Gate.describe(zone.id)
					table.insert(goals, { "porte " .. zone.id, gate.at.Position + V(0, gate.tall * 0.55, 0) })
				end
			end
			for _, mark in LANDMARKS do
				if mark.id == "wheel" then
					-- Son moyeu à tête de mort, là où il est vraiment bâti
					table.insert(goals, { mark.id, folder:FindFirstChild("Axle", true).CFrame.Position })
				elseif mark.id ~= "crane" then
					table.insert(goals, { mark.id, V(mark.x, Layout.floorAt(mark.x, mark.z) + 34, mark.z) })
				end
			end
			for index, shop in Layout.WORKSHOPS do
				-- La caméra de l'arrivée (init.client, frameCamera) : 32 studs derrière lui, tournée de 14 degrés, visée relevée de 7
				local eye = V(shop.x - 7.6, 17.8, shop.spawn + 30.4)
				for _, goal in goals do
					local to = goal[2]
					local length = (to - eye).Magnitude
					local hidden
					for along = 4, length - 12, 1.5 do
						local at = eye:Lerp(to, along / length)
						for _, hit in Built.drill(solids, at.X, at.Z) do
							local isSeen = not table.find({ "Collider", "Workshop", "Fill" }, hit.solid.name)
							if isSeen and at.Y < hit.top and at.Y > hit.low then
								hidden = `{hit.solid.model}/{hit.solid.name} en {hit.solid.x}, {hit.solid.z}`
							end
						end
						for _, card in cards do
							local gap = math.sqrt((card.CFrame.X - at.X) ^ 2 + (card.CFrame.Z - at.Z) ^ 2)
							local isAcross = gap < math.max(card.Size.X * 0.4, 1)
							if isAcross and math.abs(at.Y - card.CFrame.Y) < card.Size.Y * 0.45 then
								hidden = `{card.Parent.Name} en {card.CFrame.X}, {card.CFrame.Z}`
							end
						end
					end
					-- Les toits des boutiques ne sont pas solides : Built.drill ne les voit pas
					for _, roof in roofs do
						hidden = hidden or Built.between(roof, eye, to)[1]
					end
					T.expect(not hidden, `atelier {index} : {goal[1]} caché par {hidden}`)
				end
			end
		end)
	end)

	T.describe("Portes", function()
		T.it(
			"un passage dégagé, à plat, plus large que haut est l'arche ; le chiffre tient dans la vitre",
			function()
				for _, zone in ZONES do
					if zone.need == 0 then
						continue
					end
					local gate = Gate.describe(zone.id)
					T.expect(gate.half * 2 >= 9, `{zone.id} : passage de {gate.half * 2}`)
					T.expect(gate.half * 2 <= Layout.ZONES[zone.id].gate.width + 0.5, zone.id)
					for side = -1, 1, 0.25 do
						for deep = -6, 1, 1 do
							local at = gate.at * roblox.CFrame.new(side * (gate.half - 1.2), 0, deep)
							expectClear(at.X, at.Z, `porte {zone.id}`)
						end
					end
					for _, number in { zone.need, 12 } do
						for _, digit in Gate.digits(gate, number) do
							T.expect(
								math.abs(digit.x) + digit.width * 0.4 <= gate.half,
								`{zone.id} : {number} déborde`
							)
							T.expect(digit.y - digit.height / 2 > 0 and digit.y + digit.height / 2 < gate.tall, zone.id)
						end
					end
					T.expect(Gate.isCrossing(gate, gate.at.Position + V(0, 1, 0) * 3, 2), zone.id)
					T.expect(not Gate.isCrossing(gate, gate.at.Position + V(0, 1, 0) * 60, 2), "au-dessus : non")
				end
			end
		)
	end)

	T.describe("Lance-pierres", function()
		-- Cette méthode permet d'installer un joueur dont ces zones sont ouvertes.
		local function setup(open: { string })
			local sim = Sim.new(function()
				return 0.4
			end)
			local player = sim:addPlayer(1)
			player.welcome = nil
			for _, id in open do
				player.zones[id] = true
			end
			sim:step(1 / 30)
			sim:drainEvents()
			return sim, player
		end

		T.it("ne ramène jamais en ville : il arrive exactement où il le dit, au sol, dans la bonne zone", function()
			for _, sling in Layout.SLINGS do
				local to = Sling.landing(sling)
				T.expect(sling.zone == "downtown" and sling.to ~= "downtown", `{sling.id} : on rentre à pied`)
				T.expectEqual(Layout.zoneAt(to.X, to.Z), sling.to, sling.id)
				T.expectNear(to.Y, Layout.groundAt(to.X, to.Z), 1e-6)
				local from = V(sling.x, Layout.groundAt(sling.x, sling.z), sling.z)
				T.expect((Sling.at(from, to, 0) - from).Magnitude < 1e-3)
				T.expect((Sling.at(from, to, 1) - to).Magnitude < 1e-3)
				T.expect((Sling.at(from, to, 3) - to).Magnitude < 1e-3, "jamais plus loin")
			end
			T.expect(Sling.PULL + Sling.FLIGHT >= 2 and Sling.PULL + Sling.FLIGHT <= 3)
		end)

		T.it("en vol, rien de solide sur sa route : ni arche, ni immeuble, ni falaise", function()
			for _, sling in Layout.SLINGS do
				local from = V(sling.x, Layout.groundAt(sling.x, sling.z), sling.z)
				local to = Sling.landing(sling)
				for step = 1, 59 do
					local at = Sling.at(from, to, step / 60)
					for _, hit in Built.drill(solids, at.X, at.Z) do
						T.expect(
							hit.top < at.Y + STEP_UP or hit.low > at.Y + 6,
							`{sling.id} : {hit.solid.model}/{hit.solid.name} à {step / 60}`
						)
					end
				end
			end
		end)

		T.it("sur son disque seulement, et vers une zone ouverte ; un refus laisse le joueur où il est", function()
			local sim, player = setup({ "docks" })
			local sling = Sling.find("toFair")
			T.expectEqual(select(2, sim:sling(1, "toFair")), "far")
			player.x, player.z = sling.x, sling.z
			T.expectEqual(select(2, sim:sling(1, "toFair")), "closed")
			T.expectEqual(select(2, sim:sling(1, "nulle part")), "unknown")
			T.expectEqual(select(2, sim:sling(1, nil)), "unknown")
			T.expectEqual(#sim:drainEvents(), 0)
			player.zones.fair = true
			T.expect(sim:sling(1, "toFair"))
			local event = sim:drainEvents()[1]
			T.expectEqual(event.type, "sling")
			T.expect(event.toX == sling.land.x and event.toZ == sling.land.z)
			T.expectEqual(select(2, sim:sling(1, "toFair")), "unknown", "pas deux vols à la fois")
			-- En plein saut au-dessus du disque, trop haut pour s'y asseoir
			sim, player = setup({ "fair" })
			player.x, player.z, player.y = sling.x, sling.z, 16
			T.expectEqual(select(2, sim:sling(1, "toFair")), "far")
			player.y = 0
			T.expect(sim:sling(1, "toFair"))
		end)

		T.it(
			"les pages survolées ne deviennent pas la sienne ; il la reprend à l'arrivée, et la troupe est là",
			function()
				local sim, player = setup({ "fair", "hill" })
				local sling = Sling.find("toHill")
				player.x, player.z = 0, 30
				sim:step(1 / 30)
				T.expectEqual(player.page.field.id, "first")
				player.x, player.z = sling.x, sling.z
				sim:step(1 / 30)
				T.expect(sim:sling(1, "toHill"))
				local from, to = V(sling.x, 0, sling.z), Sling.landing(sling)
				for step = 1, 90 do
					local at = Sling.at(from, to, step / 81)
					player.x, player.z, player.y = at.X, at.Z, at.Y
					sim:step(1 / 30)
					T.expectEqual(player.page.field.id, "first", "en vol")
				end
				player.y = nil
				for _ = 1, 60 do
					sim:step(1 / 30)
				end
				for _, scribble in player.scribbles do
					local gap = math.sqrt((scribble.x - player.x) ^ 2 + (scribble.z - player.z) ^ 2)
					T.expect(gap < 20, `{scribble.id} à {gap} studs`)
				end
				player.x, player.z = 0, 30
				sim:step(1 / 30)
				T.expectEqual(player.page.field.id, "first")
			end
		)
	end)
end
