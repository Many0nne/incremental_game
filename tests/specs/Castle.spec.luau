-- Le château du ciel en volume (shared/Castle) : rien ne se dresse entre la caméra et le joueur, rien ne clignote en montant ni en descendant, et l'on ne
-- passe ni les murs, ni un étage pas encore peint.
local fs = require("@lune/fs")
local roblox = require("@lune/roblox")
local serde = require("@lune/serde")

local Deep = require("../lib/Deep")

return function(T, _Loader)
	local V = roblox.Vector3.new
	local STEP = 1 / 60

	-- Cette méthode permet de charger le château d'un jeu où le ciel est installé.
	local function setup()
		local loader = Deep.sky()
		return loader:require("src/shared/Castle"),
			loader:require("src/shared/Sky"),
			loader:require("src/shared/Layout"),
			loader
	end

	-- Cette méthode permet de savoir si une pièce coupe la vue de `eye` à `at` : une pièce de biais, d'après sa boîte de biais. Le tour est refait ici,
	-- sans celui de Castle : une erreur de sens se verrait.
	local function blocks(Castle, piece, eye, at): boolean
		local slant = piece.slant
		if not slant then
			return Castle.cuts(piece.box, eye, at, 0)
		end
		local place = roblox.CFrame.new(slant.x, 0, slant.z)
		local back = place * (place * roblox.CFrame.Angles(0, math.rad(slant.turn), 0)):Inverse()
		return Castle.cuts(slant.box, back * eye, back * at, 0)
	end

	-- Cette méthode permet de suivre le trajet d'un joueur, du vestibule au dernier étage par les escaliers : une liste de points { x, z }.
	local function climb(Sky, to: number)
		local path = { { 0, -790 }, { 0, Sky.gradin(0).z } }
		for storey = 1, to do
			local stair = Sky.CASTLE[storey]
			local side = math.sign(stair.x)
			for _, point in { { side * 7, stair.z }, { side * 40.5, stair.z }, { side * 40.5, stair.z - 8 } } do
				table.insert(path, point)
			end
		end
		return path
	end

	T.describe("La caméra dans le château", function()
		T.it(
			"partout, à tout angle et à tout zoom : ce qui cache le joueur s'efface, sauf le sol qui le porte",
			function()
				local Castle, Sky, Layout = setup()
				local seen, hidden = 0, {}
				for storey = 0, 6 do
					local ground = Sky.gradin(storey)
					for x = -39, 39, 13 do
						for z = ground.z - ground.halfZ + 2, ground.z + ground.halfZ - 2, 5.5 do
							local body = V(x, Layout.groundAt(x, z) + 3, z)
							for _, zoom in { 10, 27, 60 } do
								for _, tilt in { 0.2, 0.52, 1 } do
									for turn = 0, 11 do
										local angle = turn * math.pi / 6
										local flat = math.cos(tilt) * zoom
										local eye = body
											+ V(
												math.sin(angle) * flat,
												1.5 + math.sin(tilt) * zoom,
												math.cos(angle) * flat
											)
										for _, piece in Castle.PIECES do
											if not Castle.isAway(piece, eye, body, false) then
												seen += 1
												if blocks(Castle, piece, eye, body + V(0, 2, 0)) then
													-- Seul son propre escalier, vu comme une boîte pleine, peut le contenir
													hidden[piece.kind] = (hidden[piece.kind] or 0) + 1
												end
											end
										end
									end
								end
							end
						end
					end
				end
				T.expect(seen > 1000)
				for kind, count in hidden do
					T.expect(kind == "stair", `{kind} cache le joueur {count} fois`)
				end
			end
		)

		T.it("la marche où il se tient, et celles d'en dessous, ne s'effacent jamais sous lui", function()
			local Castle, Sky = setup()
			for storey = 1, 6 do
				local ground = Sky.gradin(storey)
				local body = V(0, ground.y + 3, ground.z)
				for below = 1, 6 do
					local piece = Castle.BY_ID[`step{below}`]
					T.expectEqual(Castle.isUnder(piece, body), below <= storey)
					if below <= storey then
						T.expect(not Castle.isAway(piece, body + V(0, -10, 24), body, false))
					end
				end
			end
		end)

		T.it("devant la Cloud Shop, l'étal se voit ; passé derrière lui, il s'efface", function()
			local Castle, _, Layout, loader = setup()
			local shop = loader:require("src/shared/CloudShop").PLACE
			local stall = Castle.BY_ID.goods3
			local turn, south = math.rad(shop.turn), V(0, 13.5, 24.5)
			-- Cette fonction situe le corps d'un joueur à `front` studs devant l'étal, et à `side` studs de son milieu.
			local function standing(front: number, side: number)
				local x = shop.x + math.sin(turn) * front + math.cos(turn) * side
				local z = shop.z + math.cos(turn) * front - math.sin(turn) * side
				return V(x, Layout.groundAt(x, z) + 3, z)
			end
			local counter = shop.counter
			local buyer = V(counter.x, Layout.groundAt(counter.x, counter.z) + 3, counter.z)
			T.expect(not Castle.isAway(stall, buyer + south, buyer, false), "au comptoir")
			T.expect(not Castle.isAway(stall, buyer + south, buyer, true), "au comptoir, déjà effacé")
			-- À 4 studs, puis au contact : le comptoir l'arrête, le milieu de son corps à 0,6 stud du bord (mesuré dans Studio)
			local board = loader:require("src/shared/Shelves").BOARDS.cloud[1]
			local touching = board.z + board.deep / 2 + 0.6
			for _, front in { 8.5, 4, touching } do
				for side = -8, 8, 2 do
					local body = standing(front, side)
					for _, wasAway in { false, true } do
						local isAway = Castle.isAway(stall, body + south, body, wasAway)
						T.expect(not isAway, `à {front} studs, de côté {side}, déjà effacé : {wasAway}`)
					end
				end
			end
			for side = -3, 3 do
				local body = standing(-6, side)
				T.expect(Castle.isAway(stall, body + south, body, false), `derrière, à {side}`)
			end
		end)

		T.it("entré, la façade s'efface ; du dehors, tout le château se voit", function()
			local Castle = setup()
			local front = Castle.BY_ID.front
			local inside = V(0, 83, Castle.SOUTH - 6)
			T.expect(Castle.isAway(front, inside + V(0, 13.5, 24.5), inside, false))
			local outside = V(0, 83, Castle.SOUTH + 14)
			for _, piece in Castle.PIECES do
				T.expect(not Castle.isAway(piece, outside + V(0, 13.5, 24.5), outside, true), piece.id)
			end
		end)

		T.it(
			"en montant puis en descendant, caméra derrière lui : chaque pièce change au plus deux fois par gradin",
			function()
				local Castle, Sky, Layout = setup()
				local path = climb(Sky, 6)
				for _, isDown in { false, true } do
					local points = {}
					for index = 1, #path do
						points[index] = path[if isDown then #path + 1 - index else index]
					end
					local away, turns, last = {}, {}, {}
					local x, z = points[1][1], points[1][2]
					local yaw = 0
					for index = 2, #points do
						local goal = points[index]
						while (goal[1] - x) ^ 2 + (goal[2] - z) ^ 2 > 0.5 do
							local dx, dz = goal[1] - x, goal[2] - z
							local far = math.sqrt(dx * dx + dz * dz)
							local step = math.min(24 * STEP, far)
							x, z = x + dx / far * step, z + dz / far * step
							-- En montant, elle reste au sud ; en descendant, au nord
							yaw = if isDown then math.pi else 0
							local body = V(x, Layout.groundAt(x, z) + 3, z)
							local eye = body + V(math.sin(yaw) * 24.5, 13.5, math.cos(yaw) * 24.5)
							for _, piece in Castle.PIECES do
								local now = Castle.isAway(piece, eye, body, away[piece.id] == true)
								if last[piece.id] ~= nil and last[piece.id] ~= now then
									turns[piece.id] = (turns[piece.id] or 0) + 1
								end
								away[piece.id], last[piece.id] = now, now
							end
						end
					end
					for id, count in turns do
						T.expect(count <= 4, `{id} change {count} fois`)
					end
				end
			end
		)
	end)

	T.describe("Ce qui arrête", function()
		T.it("aucun recoin où se coincer : un escalier va jusqu'au mur, et laisse passer devant lui", function()
			local Castle, Sky = setup()
			for storey = 1, 6 do
				local stair, room = Castle.BY_ID[`stair{storey}`].box, Sky.gradin(storey - 1)
				T.expectNear(math.max(math.abs(stair.minX), math.abs(stair.maxX)), room.halfX, 1e-6)
				T.expectNear(stair.minZ, room.z - room.halfZ, 1e-6, "contre la marche")
				T.expect(room.z + room.halfZ - stair.maxZ > 12, "la salle reste large")
			end
		end)

		T.it("des murs tout autour, une seule ouverture : la porte", function()
			local Castle, Sky = setup()
			-- Cette méthode permet de savoir si un mur occupe un point.
			local function isWall(x: number, y: number, z: number): boolean
				for _, own in Castle.solids() do
					if
						x > own.minX
						and x < own.maxX
						and y > own.minY
						and y < own.maxY
						and z > own.minZ
						and z < own.maxZ
					then
						return true
					end
				end
				return false
			end
			for storey = 0, 6 do
				local ground = Sky.gradin(storey)
				for z = ground.z - ground.halfZ + 0.1, ground.z + ground.halfZ - 0.1, 1 do
					for _, x in { -43, 43 } do
						-- Même d'un saut depuis le haut de l'escalier
						T.expect(isWall(x, ground.y + 1, z) and isWall(x, ground.y + 24, z), `trou en {x}, {z}`)
					end
				end
			end
			for x = -41, 41 do
				local isDoor = math.abs(x) <= Castle.DOOR
				T.expectEqual(isWall(x, Sky.Y + 3, Castle.SOUTH + 1), not isDoor, `façade en {x}`)
				T.expect(isWall(x, Sky.Y + 152, Castle.NORTH - 1) or isWall(x, Sky.gradin(6).y + 5, Castle.NORTH - 1))
			end
		end)

		T.it("rien ne dépasse 4 studs au milieu d'une salle, et chaque escalier est libre", function()
			local Castle, Sky = setup()
			for storey = 1, 6 do
				local goods = Castle.BY_ID[`goods{storey}`].box
				T.expect(math.min(math.abs(goods.minX), math.abs(goods.maxX)) >= 20, "au milieu")
				for _, stair in { Sky.CASTLE[storey], Sky.CASTLE[storey + 1] } do
					if not stair.isStep then
						local isApart = goods.maxX < stair.x - stair.halfX
							or goods.minX > stair.x + stair.halfX
							or goods.minZ > stair.z + stair.halfZ + 4
							or goods.maxZ < stair.z - stair.halfZ
						T.expect(isApart, `étage {storey} : devant l'escalier`)
					end
				end
			end
		end)
	end)

	T.describe("Vu de loin", function()
		T.it("deux fois plus grand en ville, sa vraie taille partout dans la cité, à tout zoom", function()
			local Castle, Sky, Layout = setup()
			for _, shop in Layout.WORKSHOPS do
				T.expectNear(Castle.swell(shop.x, shop.spawn + 24.5), 2, 0.02)
			end
			for _, island in Sky.ISLANDS do
				for _, side in { { -1, -1 }, { -1, 1 }, { 1, -1 }, { 1, 1 } } do
					for turn = 0, 7 do
						-- Au bord de l'île, caméra au plus loin
						local x = island.x + side[1] * island.halfX + math.cos(turn * math.pi / 4) * 60
						local z = island.z + side[2] * island.halfZ + math.sin(turn * math.pi / 4) * 60
						T.expectEqual(Castle.swell(x, z), 1, `{island.id}, caméra en {x}, {z}`)
					end
				end
			end
		end)

		T.it(
			"de la place, aucun étage n'est caché par les nuages de l'île d'arrivée, ni par la barre du haut",
			function()
				local Castle, Sky, Layout = setup()
				local shop = Layout.WORKSHOPS[1]
				local eye = V(0, 16, shop.spawn + 24.5)
				-- Le haut des touffes, au bord sud de l'île
				local clouds = (Sky.Y + 3.2 - eye.Y) / (eye.Z - (-560 + 64))
				for storey = 1, 6 do
					local ground = Sky.gradin(storey)
					local at = Castle.place(V(0, ground.y, ground.z + ground.halfZ), Castle.swell(eye.X, eye.Z))
					local slope = (at.Y - eye.Y) / (eye.Z - at.Z)
					T.expect(slope > clouds, `étage {storey} : derrière les nuages`)
					T.expect(slope < math.tan(math.rad(12.3)), `étage {storey} : sous la barre du haut`)
				end
				T.expectNear(
					(Castle.place(V(5, 90, -900), 1) - V(5, 90, -900)).Magnitude,
					0,
					1e-6,
					"au ciel, à sa place"
				)
			end
		)

		T.it("au ciel, ses couleurs sont les siennes ; de la ville, la brume les lui rend", function()
			local Castle = setup()
			local haze = roblox.Color3.fromRGB(214, 234, 247)
			for _, tint in Castle.TINTS do
				local wall = tint:Lerp(roblox.Color3.new(1, 1, 1), 0.3)
				T.expectNear(Castle.vivid(wall, 1).R, wall.R, 1e-6)
				local seen, plain = Castle.vivid(wall, 2):Lerp(haze, 0.55), wall:Lerp(haze, 0.55)
				-- Cette méthode permet de mesurer l'écart entre deux couleurs.
				local function gap(a: any): number
					return math.abs(a.R - wall.R) + math.abs(a.G - wall.G) + math.abs(a.B - wall.B)
				end
				T.expect(gap(seen) < gap(plain) * 0.75, `{gap(seen)} au lieu de {gap(plain)}`)
			end
			T.expectNear(Castle.warm(1).B, 1, 1e-6)
		end)

		T.it("pendant la feuille et le toboggan, il ne saute ni ne rapetisse jamais quand on s'approche", function()
			local Castle, Sky, Layout, loader = setup()
			local Lift = loader:require("src/shared/Lift")
			for _, way in { "up", "down" } do
				local spot = Lift.spot(way)
				local from, to = V(spot.x, Layout.floorAt(spot.x, spot.z), spot.z), Lift.landing(way, 1)
				local last = nil
				for step = 0, 180 do
					local at = Lift.at(way, from, to, step / 180)
					local eye = at + V(0, 13.5, 24.5)
					local size = Castle.swell(eye.X, eye.Z)
					local far = (eye - Castle.PIVOT).Magnitude
					local seen = size / far
					if last then
						local change = seen / last - 1
						T.expect(math.abs(change) < 0.045, `{way} : {change * 100} % en une image`)
						if way == "up" then
							T.expect(change > -0.012, `{way} : il rapetisse de {-change * 100} % en une image`)
						end
					end
					last = seen
				end
			end
		end)
	end)

	T.describe("Ce qu'on montre d'un étage", function()
		T.it("peint, ou blanc et au trait : tous les étages sont en volume dès le début", function()
			local Castle = setup()
			local expected = {
				[0] = { "paper", "paper", "paper", "paper", "paper", "paper" },
				[2] = { "real", "real", "paper", "paper", "paper", "paper" },
				[5] = { "real", "real", "real", "real", "real", "paper" },
				[6] = { "real", "real", "real", "real", "real", "real" },
			}
			for floors, looks in expected do
				for storey, look in looks do
					T.expectEqual(Castle.look(storey, floors), look, `{floors} peints, étage {storey}`)
				end
			end
		end)

		T.it(
			"à chaque voyage de 18 000, du neuf : une marche de plus en couleur, et deux paliers en chemin",
			function()
				local Castle, _, _, loader = setup()
				for storey = 1, 3 do
					local ink = loader:require("src/shared/Balance").city.buildings.castle.floors[storey].ink
					local last, stages = 0, {}
					for poured = 18000, ink - 1, 18000 do
						local treads = Castle.treads(poured / ink, 12)
						-- Au plus cher des trois, un voyage peut ne montrer que la couleur qui monte
						T.expect(treads > last or storey == 3, `étage {storey}, {poured} versés : {treads}`)
						last = treads
						stages[Castle.stage(poured / ink)] = true
					end
					T.expect(last <= 11, "la dernière attend que l'étage soit plein")
					T.expect(stages[0] and stages[1] and (stages[2] or storey == 1), `étage {storey}`)
				end
				T.expectEqual(Castle.stage(0.3333), 0)
				T.expectEqual(Castle.stage(0.34), 1)
				T.expectEqual(Castle.stage(0.67), 2)
			end
		)

		T.it("de la cour, on voit la marche en cours sous le linteau, et celle d'au-dessus", function()
			local Castle, Sky = setup()
			local own = Castle.BY_ID.front.box
			-- La caméra d'un joueur au milieu de la cour
			local eye = V(0, 97, -729)
			for storey = 1, 2 do
				local step = Sky.gradin(storey)
				local at = V(0, step.y - 6, step.z + step.halfZ)
				local part = (eye.Z - own.maxZ) / (eye.Z - at.Z)
				local high = eye.Y + (at.Y - eye.Y) * part
				T.expect(high < own.minY + Castle.LINTEL, `marche {storey} : cachée, à {high}`)
			end
		end)

		T.it(
			"la pancarte est à l'opposé de l'escalier vue d'en face, et plus loin que le joueur vue de côté",
			function()
				local Castle = setup()
				for storey = 1, 6 do
					local body = V(0, 83, -815)
					T.expectEqual(Castle.signAt(storey, body + V(0, 11, 24), body), Castle.signX(storey))
					for _, side in { -1, 1 } do
						for x = -35, 35, 7 do
							local at = V(x, 83, -815)
							local sign = Castle.signAt(storey, at + V(side * 24, 11, 4), at)
							T.expect(math.abs(sign) <= 33)
							local isBeyond = (sign - x) * side < 0
							T.expect(isBeyond or math.abs(x) > 30, `joueur en {x}, pancarte en {sign}`)
						end
					end
				end
			end
		)

		T.it("chaque morceau d'image est celui du manifeste, à ses proportions", function()
			local Castle = setup()
			local images = serde.decode("json", fs.readFile("assets/art/manifest.json")).images
			local rooms = { "hangar", "tresor", "nuages", "chambre", "observatoire", "terrasse" }
			for storey, wall in Castle.WALLS do
				for _, version in { "_trait", "_rempli" } do
					local marks = images[wall.image .. version].reperes
					T.expectEqual(table.concat(wall.rect, " "), table.concat(marks[rooms[storey]], " "), rooms[storey])
				end
				-- Trois dessins de 28 studs sur 12 par marche de 84
				T.expectNear(84 / Castle.TIMES / 12, wall.rect[3] / wall.rect[4], 0.01)
			end
			local names = {
				asleep = "oeil_ferme",
				awake = "oeil_ouvert",
				cheek = "joue",
				asleepTeeth = "dents_endormi",
				awakeTeeth = "dents_eveille",
			}
			for own, name in names do
				local piece = Castle.FACE[own]
				local marks = images["chateau/visage"].reperes
				T.expectEqual(table.concat(piece.rect, " "), table.concat(marks[name], " "), name)
				T.expectNear(piece.size[1] / piece.size[2], piece.rect[3] / piece.rect[4], 0.2, name)
				-- Entre la tour et la porte, et sur la façade
				if piece.x > 0 then
					T.expect(piece.x - piece.size[1] / 2 > Castle.DOOR and piece.x + piece.size[1] / 2 < 39.4, name)
				end
				T.expect(piece.y <= Castle.FRONT, name)
			end
			for _, goods in Castle.GOODS do
				T.expect(images[goods.image .. "_trait"] and images[goods.image .. "_rempli"], goods.image)
			end
		end)

		T.it("la plaque d'un étage peint reste basse, à l'écart de l'escalier et des meubles", function()
			local Castle = setup()
			local plate = Castle.PLATE
			T.expect(plate.up + plate.tall / 2 <= 4, "elle dépasse 4 studs")
			for storey = 1, 6 do
				local x, goods, stair =
					Castle.signX(storey), Castle.BY_ID[`goods{storey}`].box, Castle.BY_ID[`stair{storey}`].box
				T.expect(x + plate.wide / 2 <= goods.minX + 0.5 or x - plate.wide / 2 >= goods.maxX - 0.5)
				T.expect(x + plate.wide / 2 < stair.minX or x - plate.wide / 2 > stair.maxX, `étage {storey}`)
			end
		end)

		T.it("au réveil, la caméra voit tout le château, du sol au bonnet, sous la barre du haut", function()
			local Castle, Sky = setup()
			-- Elle regarde droit vers le nord, un peu relevée. (CFrame.lookAt de Lune est à l'envers de celui de Roblox)
			local eye, look = Castle.WAKE.eye, (Castle.WAKE.look - Castle.WAKE.eye).Unit
			T.expectEqual(look.X, 0)
			local slope = math.tan(math.rad(35))
			-- Cette méthode permet de situer un point à l'écran, de -1 (bas, gauche) à 1.
			local function seen(at: any): (number, number)
				local way = at - eye
				local deep, high = way.Y * look.Y + way.Z * look.Z, -way.Y * look.Z + way.Z * look.Y
				T.expect(deep > 0, "derrière la caméra")
				return way.X / deep / slope, high / deep / slope
			end
			local hat = Castle.HAT
			for _, at in
				{
					V(hat.x, Sky.Y + hat.y + hat.tall, Castle.NORTH - 2),
					V(-52, Sky.Y, Castle.SOUTH),
					V(52, 133, Castle.SOUTH),
					V(0, Sky.Y, Castle.SOUTH + 30),
				}
			do
				local x, y = seen(at)
				-- Sur l'écran le plus étroit, la largeur fait deux fois la hauteur ; la barre en couvre le haut
				T.expect(math.abs(x) < 1.95 and y > -0.98 and y < 0.76, `{at} : {x}, {y}`)
			end
			T.expectEqual(Castle.swell(Castle.WAKE.eye.X, Castle.WAKE.eye.Z), 1)
		end)

		T.it("un saut ne suffit pas pour l'étagère du lit ; un rebond, si", function()
			local Castle, _, _, loader = setup()
			local Clips = loader:require("src/shared/Clips")
			local bed, spot = Castle.BED, Clips.BY_ID.bedShelf
			local floor = Castle.bed().Y
			-- Un saut de Roblox monte de 7,2 studs ; le trombone se prend à moins de `step` studs
			T.expect(floor + 7.2 < spot.y - Clips.step, "on l'attrape sans rebondir")
			T.expect(floor + bed.lift ^ 2 / (2 * 196.2) > spot.y - Clips.step + 2, "on ne l'attrape jamais")
			T.expect(math.abs(spot.x - Castle.bed().X) < bed.halfX + Clips.take, "trop loin du lit")
		end)

		T.it("la troupe s'étale sur toute la marche", function()
			local Castle = setup()
			for _, count in { 1, 6, 13, 21 } do
				local last = -40
				for index = 1, count do
					local x = Castle.perch(index, count)
					T.expect(x > last and x < 40, `rang {index} en {x}`)
					last = x
				end
			end
		end)
	end)
end
