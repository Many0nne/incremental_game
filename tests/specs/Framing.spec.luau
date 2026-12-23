-- Les vrais modules d'affichage, posés dans un monde simulé : on projette leurs pièces à l'écran du joueur.
return function(T, Loader)
	local roblox = require("@lune/roblox")

	-- Ordinateur, téléphone, et la fenêtre très large des captures Studio
	local ASPECTS = { 16 / 9, 2.16, 2.8 }
	local FOV, DISTANCE, PITCH = 70, 27, 0.46

	-- `CFrame.lookAt` de Lune tourne le dos à sa cible, à l'inverse de Roblox : refait ici
	local CFrame = setmetatable({
		lookAt = function(at: Vector3, target: Vector3)
			local back = (at - target).Unit
			local right = Vector3.yAxis:Cross(back).Unit
			return roblox.CFrame.fromMatrix(at, right, back:Cross(right), back)
		end,
	}, { __index = roblox.CFrame })

	-- Cette méthode permet de charger un module client avec les globales Roblox dont il a besoin.
	local function world()
		local globals = {
			CFrame = CFrame,
			workspace = roblox.Instance.new("Folder"),
			Random = {
				new = function()
					return {
						NextNumber = function(_, from: number, to: number)
							return ((from or 0) + (to or 1)) / 2
						end,
					}
				end,
			},
			script = {
				Parent = {
					WaitForChild = function(_, name: string)
						return "src/client/" .. name
					end,
				},
			},
		}
		for _, name in { "UDim2", "UDim", "Vector2", "NumberSequence", "NumberSequenceKeypoint" } do
			globals[name] = roblox[name]
		end
		return Loader.new(nil, globals), globals.workspace
	end

	-- Cette méthode permet de placer la caméra par défaut derrière le joueur, tournée de `turn` degrés.
	local function camera(player: Vector3, turn: number): CFrame
		local yaw = math.rad(turn)
		local look = Vector3.new(-math.sin(yaw), -PITCH, -math.cos(yaw)).Unit
		local head = player + Vector3.new(0, 1.5, 0)
		return CFrame.lookAt(head - look * DISTANCE, head)
	end

	-- Cette méthode permet de projeter un point à l'écran, en unités de demi-hauteur ; nil derrière la caméra.
	local function project(frame: CFrame, point: Vector3): (number?, number?)
		local seen = frame:PointToObjectSpace(point)
		if seen.Z > -0.2 then
			return nil, nil
		end
		local scale = 1 / (-seen.Z * math.tan(math.rad(FOV) / 2))
		return seen.X * scale, seen.Y * scale
	end

	-- Cette méthode permet de couper un polygone par un bord de l'écran lorsqu'il en dépasse.
	local function clip(points, axis: number, limit: number, sign: number)
		local out = {}
		for index, a in points do
			local b = points[index % #points + 1]
			local da, db = limit - a[axis] * sign, limit - b[axis] * sign
			if da >= 0 then
				table.insert(out, a)
			end
			if da * db < 0 then
				local t = da / (da - db)
				table.insert(out, { a[1] + (b[1] - a[1]) * t, a[2] + (b[2] - a[2]) * t })
			end
		end
		return out
	end

	-- Cette méthode permet d'entourer des points d'un contour convexe (parcours d'Andrew).
	local function hull(points)
		table.sort(points, function(a, b)
			return a[1] < b[1] or (a[1] == b[1] and a[2] < b[2])
		end)
		local out = {}
		for pass = 1, 2 do
			local base = #out
			for step = 1, #points do
				local point = points[if pass == 1 then step else #points + 1 - step]
				while #out >= base + 2 do
					local a, b = out[#out - 1], out[#out]
					if (b[1] - a[1]) * (point[2] - a[2]) - (b[2] - a[2]) * (point[1] - a[1]) > 0 then
						break
					end
					table.remove(out)
				end
				table.insert(out, point)
			end
			table.remove(out)
		end
		return out
	end

	-- Cette méthode permet de mesurer la part d'écran que couvre un volume, tranche comprise, limitée à l'écran.
	local function shareOf(frame: CFrame, aspect: number, parts): number
		local points = {}
		for _, part in parts do
			local corners = {}
			for index, corner in { { -1, -1 }, { 1, -1 }, { 1, 1 }, { -1, 1 } } do
				corners[index] = part.CFrame * Vector3.new(corner[1] * part.Size.X / 2, corner[2] * part.Size.Y / 2, 0)
			end
			for index, a in corners do
				local b = corners[index % 4 + 1]
				-- Un bord qui passe derrière la caméra est coupé juste devant elle
				local za, zb = frame:PointToObjectSpace(a).Z + 0.25, frame:PointToObjectSpace(b).Z + 0.25
				local x, y = project(frame, a)
				if x then
					table.insert(points, { x, y })
				end
				if za * zb < 0 then
					local cx, cy = project(frame, a:Lerp(b, za / (za - zb)))
					table.insert(points, { cx, cy })
				end
			end
		end
		if #points < 3 then
			return 0
		end
		points = hull(points)
		for _, edge in { { 1, aspect }, { 2, 1 } } do
			for _, sign in { 1, -1 } do
				points = clip(points, edge[1], edge[2], sign)
			end
		end
		local area = 0
		for index, a in points do
			local b = points[index % #points + 1]
			area += a[1] * b[2] - b[1] * a[2]
		end
		return math.abs(area) / 2 / (4 * aspect)
	end

	T.describe("Gomme : quand elle se laisse voir au travers", function()
		local Framing = world():require("src/shared/Framing")
		local Balance = Loader.new():require("src/shared/Balance")

		T.it("au combat, à portée de pinceau, seulement si elle est entre la caméra et le joueur", function()
			local player = Vector3.new(6, 3, -12)
			local reach, seen, hidden = Balance.stroke.offset, 0, 0
			for turn = 0, 330, 30 do
				local frame = camera(player, turn)
				local view = Framing.view(frame, FOV, ASPECTS[1], player)
				local ahead = Vector3.new(view.right.Z, 0, -view.right.X)
				for _, tall in { 7, 10, 13.5 } do
					-- Tout autour de lui ; 0 : derrière lui pour la caméra, 180 : entre les deux
					for around = 0, 345, 15 do
						local angle = math.rad(around)
						local out = ahead * math.cos(angle) + view.right * math.sin(angle)
						local foot = Vector3.new(player.X, 0.4, player.Z) + out * reach
						local isHiding = Framing.hides(view, foot, tall * 0.4, tall)
						if math.cos(angle) > -0.1 then
							seen += 1
							T.expect(
								not isHiding,
								`caméra {turn}, gomme à {around}, {tall} studs : voilée pour rien`
							)
						elseif around >= 150 and around <= 210 then
							hidden += 1
							T.expect(isHiding, `caméra {turn}, gomme à {around}, {tall} studs : elle cache le joueur`)
						end
					end
				end
			end
			T.expect(seen > 400 and hidden > 100)
		end)

		T.it("plus loin devant lui, elle ne le cache que sur la même ligne", function()
			local player = Vector3.new(0, 3, 0)
			local view = Framing.view(camera(player, 0), FOV, ASPECTS[1], player)
			T.expect(Framing.hides(view, Vector3.new(0, 0.4, 12), 5.4, 13.5))
			T.expect(not Framing.hides(view, Vector3.new(12, 0.4, 12), 5.4, 13.5), "à côté")
			T.expect(not Framing.hides(view, Vector3.new(0, 0.4, -20), 5.4, 13.5), "au fond")
			T.expect(not Framing.hides(Framing.view(camera(player, 0), FOV, 1, nil), player, 5, 13), "sans joueur")
		end)
	end)

	local loader, scene = world()
	local Coverage = loader:require("src/shared/Coverage")
	local Drawings = loader:require("src/shared/Drawings")
	local Framing = loader:require("src/shared/Framing")
	local PuffView = loader:require("src/client/PuffView")
	-- On mesure les couches entières : inutile d'y déplacer les membres des grands dessins, c'est lent
	for _, move in loader:require("src/client/BigMoves").MOVES do
		move.pieces = {}
	end

	-- Cette méthode permet de lever un dessin et de relever, image par image, sa part d'écran et s'il cache le joueur.
	local function play(name: string, options, player: Vector3, turn: number, aspect: number)
		local frame = camera(player, turn)
		local view = Framing.view(frame, FOV, aspect, player)
		local solid = Coverage.solid(name)
		PuffView.rise(name, options)
		local worst, hidden = 0, 0
		local age = 0
		while age < options.hold + 0.1 do
			PuffView.step(0.05, view)
			age += 0.05
			local layers = {}
			for _, part in scene.Puffs:GetChildren() do
				if part.Name == "Layer" then
					table.insert(layers, part)
				end
			end
			if #layers > 0 and age >= 0.15 then
				worst = math.max(worst, shareOf(frame, aspect, layers) * solid)
				-- Le joueur est-il derrière une des couches ?
				for index, layer in layers do
					-- Première, sixième et onzième couches : la face, le milieu et le dos
					if index % 5 == 1 then
						local eye = layer.CFrame:PointToObjectSpace(frame.Position)
						for _, up in { -2, 0, 2 } do
							local to = layer.CFrame:PointToObjectSpace(player + Vector3.new(0, up, 0))
							local t = eye.Z / (eye.Z - to.Z)
							local hit = eye:Lerp(to, t)
							if
								t > 0
								and t < 1
								and math.abs(hit.X) < layer.Size.X / 2
								and math.abs(hit.Y) < layer.Size.Y / 2
							then
								hidden += 1
							end
						end
					end
				end
			end
		end
		return worst, hidden
	end

	-- Cette méthode permet de lister les dessins levés du jeu, avec les mêmes options que init.client.
	local function puffs()
		local list = {}
		for _, kind in Drawings.KINDS do
			local size = Drawings.CLASS_SIZE[kind.class] * 0.85
			if kind.effect then
				table.insert(
					list,
					{ name = kind.fill, width = size * 0.85, height = size * 0.85, hold = 5, flyTo = 17 }
				)
			else
				table.insert(list, { name = kind.fill, width = size, height = size, hold = 0.95 })
			end
		end
		local big = Drawings.BIG_SIZE
		for id, art in Drawings.BIG_ART do
			table.insert(
				list,
				{ name = art.fill, width = big.x * 0.8, height = big.z * 0.8, hold = 1.55, noLegs = true, big = id }
			)
		end
		return list
	end

	T.describe("Dessins levés", function()
		local player = Vector3.new(0, 3.4, 0)

		-- Cette méthode permet de compter les images que joue `play` pour un dessin qui reste `hold` secondes.
		local function framesOf(hold: number): number
			local age, frames = 0, 0
			while age < hold + 0.1 do
				age += 0.05
				frames += 1
			end
			return frames
		end

		-- Un cas par dessin, format d'écran et angle, chacun dans son processus. `before` : les images jouées par les
		-- cas qui le précèdent ; l'horloge de PuffView, dont dépend le flottement des dessins en vol, en tient compte.
		local cases = {}
		local before = 0
		for _, puff in puffs() do
			for _, aspect in ASPECTS do
				for _, turn in { 0, 40 } do
					table.insert(cases, { puff = puff, aspect = aspect, turn = turn, before = before })
					before += 7 * 7 * framesOf(puff.hold)
				end
			end
		end

		-- Cette méthode permet de lever un même dessin à toutes les places autour du joueur.
		local function measure(case)
			local puff = case.puff
			local top, hiding = { share = 0 }, nil
			for _ = 1, case.before do
				PuffView.step(0.05)
			end
			for x = -24, 24, 8 do
				for z = -24, 24, 8 do
					local options = table.clone(puff)
					options.at = Vector3.new(x + 0.5, 0.4, z)
					local share, hidden = play(puff.name, options, player, case.turn, case.aspect)
					if share > top.share then
						top = { share = share, name = puff.name, x = x, z = z }
					end
					if hidden ~= 0 then
						hiding = hiding or `{puff.name} en {x}, {z} cache le joueur`
					end
				end
			end
			return { top = top, hiding = hiding }
		end

		-- Cette méthode permet de juger l'ensemble des mesures, dans l'ordre des cas.
		local function judge(results)
			local top = { share = 0 }
			for _, result in results do
				T.expect(not result.hiding, result.hiding)
				if result.top.share > top.share then
					top = result.top
				end
			end
			print(
				string.format(
					"  dessin levé le plus gros à l'écran : %.1f %% (%s en %d, %d)",
					top.share * 100,
					top.name,
					top.x,
					top.z
				)
			)
			T.expect(top.share < 0.15, `{top.name} en {top.x}, {top.z} : {top.share}`)
		end

		local title = "moins de 15 % de l'écran et jamais devant le joueur, où qu'ils soient autour de lui"
		T.itSplit(title, cases, measure, judge)

		T.it("garde sa taille quand il est loin de la caméra", function()
			local player = Vector3.new(0, 3.4, 0)
			local view = Framing.view(camera(player, 0), FOV, 16 / 9, player)
			T.expectEqual(Framing.fit(view, Vector3.new(0, 0.4, -20), 17 * 17 * 0.4, 17), 1)
		end)
	end)

	T.describe("Étiquettes du décor", function()
		local Layout = loader:require("src/shared/Layout")

		T.it("devant leur papier et devant le sol, à toute inclinaison et où qu'elles tombent à l'écran", function()
			for _, spot in Layout.SCENERY do
				for _, pitch in { 0.25, 0.45, PITCH, 1 } do
					for x = -70, 70, 14 do
						local look = Vector3.new(0, -pitch, -1).Unit
						local head = Vector3.new(x, 4.9, -50)
						local frame = CFrame.lookAt(head - look * DISTANCE, head)
						local foot = Vector3.new(spot.x, 2.6, spot.z)
						local middle = Vector3.new(spot.x, 7.8 * spot.scale, spot.z)
						local px, py = project(frame, foot)
						-- `down` : de combien l'interface du haut de l'écran la fait descendre
						for _, down in { 0, 0.15, 0.4 } do
							if px and py then
								local tangent = math.tan(math.rad(FOV) / 2)
								local through = (frame.Rotation * Vector3.new(px * tangent, (py - down) * tangent, -1)).Unit
								local low = (frame.Rotation * Vector3.new(
									px * tangent,
									(py - down - 0.07) * tangent,
									-1
								)).Unit
								local reach = Framing.reach(frame, through, low, foot, middle, 0.6)
								local depth = reach * through:Dot(frame.LookVector)
								local paper = (middle - frame.Position):Dot(frame.LookVector)
								T.expect(reach <= 1 or depth < paper - 1, `{spot.id} : derrière son papier`)
								local bottom = frame.Position + low * (depth / low:Dot(frame.LookVector))
								T.expect(bottom.Y > 0.4, `{spot.id} : dans le sol ({bottom.Y})`)
							end
						end
					end
				end
			end
		end)
	end)

	T.describe("Grand crayon", function()
		-- Cette méthode permet de mesurer la distance entre le corps du crayon et la ligne caméra-joueur.
		local function gapOf(from: Vector3, to: Vector3, eye: Vector3, player: Vector3): number
			local best = math.huge
			for step = 0, 40 do
				local point = from:Lerp(to, step / 40)
				local line = player - eye
				local along = math.clamp((point - eye):Dot(line) / line:Dot(line), 0, 1)
				best = math.min(best, (point - eye - line * along).Magnitude)
			end
			return best
		end

		T.it("ne coupe jamais la ligne caméra-joueur sans s'effacer", function()
			local player = Vector3.new(0, 3.4, 0)
			local crossings = { before = 0, after = 0, faded = 0, total = 0 }
			for _, turn in { 0, 40, 180 } do
				local frame = camera(player, turn)
				local view = Framing.view(frame, FOV, 16 / 9, player)
				for x = -30, 30, 2 do
					for z = -30, 30, 2 do
						local tip = Vector3.new(x + 0.3, 0.4, z)
						-- Avant l'issue #20 : toujours penché vers le nord-est
						local old = Vector3.new(0.504, 0.788, -0.353) * 17
						local body = Framing.lean(view, tip)
						local now = body * 17
						crossings.total += 1
						if gapOf(tip, tip + old, frame.Position, player) < 2 then
							crossings.before += 1
						end
						local fade = Framing.blocks(view, tip, tip + now)
						if gapOf(tip, tip + now, frame.Position, player) < 2 then
							crossings.after += 1
							crossings.faded += if fade > 0.9 then 1 else 0
						end
					end
				end
			end
			print(
				string.format(
					"  crayon à moins de 2 studs de la ligne : %d avant, %d après (dont %d effacés) sur %d places",
					crossings.before,
					crossings.after,
					crossings.faded,
					crossings.total
				)
			)
			T.expectEqual(crossings.faded, crossings.after)
			T.expect(crossings.after < crossings.before / 2, "se penche encore sur la ligne")
		end)

		local Layout = loader:require("src/shared/Layout")
		local LENGTH, THICK = 17, 2.4
		local NORTH_EAST = Vector3.new(58, 9.4, -44)
		local RESTS = { NORTH_EAST, Vector3.new(-58, 9.4, -44), Vector3.new(58, 9.4, 44), Vector3.new(-58, 9.4, 44) }

		-- Cette méthode permet de mesurer la part d'un écran 16/9 que couvre le crayon, d'une mine et d'un corps donnés.
		local function pencilShare(frame: CFrame, tip: Vector3, body: Vector3, scale: number): number
			local sum, lastX, lastY = 0, nil, nil
			for step = 0, 40 do
				local point = tip + body * (LENGTH * scale * step / 40)
				local x, y = project(frame, point)
				if x and lastX and math.abs(x) < 16 / 9 and math.abs(y) < 1 then
					local depth = -frame:PointToObjectSpace(point).Z
					local thick = THICK * scale / (depth * math.tan(math.rad(FOV) / 2))
					sum += math.sqrt((x - lastX) ^ 2 + (y - lastY) ^ 2) * math.min(thick, 2)
				end
				lastX, lastY = x, y
			end
			return sum / (4 * 16 / 9)
		end

		T.it("au bord de la page et chez Sket, il n'attend plus devant la caméra", function()
			local before, after = 0, 0
			local places = { Layout.CHARACTERS.sket, { x = 48, z = -60 } }
			for x = -72, 72, 8 do
				table.insert(places, { x = x, z = -58 })
				table.insert(places, { x = x, z = 58 })
			end
			for z = -54, 54, 9 do
				table.insert(places, { x = -72, z = z })
				table.insert(places, { x = 72, z = z })
			end
			for _, place in places do
				local player = Vector3.new(place.x, 3.4, place.z)
				local rest = nil
				for turn = 0, 330, 30 do
					local frame = camera(player, turn)
					local view = Framing.view(frame, FOV, 16 / 9, player)
					local body = Framing.lean(view, NORTH_EAST)
					before = math.max(before, pencilShare(frame, NORTH_EAST, body, 1))
					rest = Framing.rest(view, RESTS, rest)
					local tip = RESTS[rest]
					T.expect((tip - player).Magnitude >= 45, `attend à côté du joueur en {place.x}, {place.z}`)
					body = Framing.lean(view, tip)
					local scale = Framing.shrink(view, tip, tip + body * LENGTH)
					after = math.max(after, pencilShare(frame, tip, body, scale))
				end
			end
			print(
				string.format(
					"  crayon au repos, vu du bord de la page : %.1f %% de l'écran avant, %.1f %% après",
					before * 100,
					after * 100
				)
			)
			T.expect(before > 0.05, "le test doit voir la différence")
			T.expect(after < 0.02, `{after}`)
		end)

		T.it("quand il trace tout près de la caméra, il rapetisse au lieu de boucher la vue", function()
			local player = Vector3.new(0, 3.4, 0)
			local worst = 0
			for _, turn in { 0, 40, 180 } do
				local frame = camera(player, turn)
				local view = Framing.view(frame, FOV, 16 / 9, player)
				for x = -30, 30, 2 do
					for z = -30, 30, 2 do
						local tip = Vector3.new(x + 0.3, 0.4, z)
						local body = Framing.lean(view, tip)
						local scale = Framing.shrink(view, tip, tip + body * LENGTH)
						worst = math.max(worst, pencilShare(frame, tip, body, scale))
					end
				end
			end
			print(string.format("  crayon qui trace autour du joueur : %.1f %% de l'écran au plus", worst * 100))
			T.expect(worst < 0.06, `{worst}`)
		end)

		T.it("à l'arrivée, il trace le crâne couché à gauche : Sket, à droite, reste visible", function()
			local player = Vector3.new(0, 3.4, 46)
			local view = Framing.view(camera(player, 0), FOV, 16 / 9, player)
			-- Il arrive du coin nord-est, couché à droite
			local side = 1
			for step = 0, 10 do
				_, side = Framing.lean(view, NORTH_EAST:Lerp(Vector3.new(0, 0.4, 26), step / 10), side)
			end
			for step = 0, 40 do
				local body
				body, side = Framing.lean(view, Vector3.new((step / 20 - 1) * 5.9, 0.4, 26), side)
				T.expect(body.X < 0, `à droite à l'étape {step}`)
			end
		end)

		T.it("garde sa place tant qu'on n'en approche pas", function()
			local far = Vector3.new(0, 3.4, 46)
			local view = Framing.view(camera(far, 0), FOV, 16 / 9, far)
			T.expectEqual(Framing.rest(view, RESTS, nil), 1, "au nord-est, visible à l'arrivée")
			T.expectEqual(Framing.rest(view, RESTS, 2), 2)
			local near = Vector3.new(38, 3.4, -62)
			view = Framing.view(camera(near, 0), FOV, 16 / 9, near)
			T.expectEqual(Framing.rest(view, RESTS, 1), 2, "chez Sket : l'autre coin")
		end)
	end)

	T.describe("Bulle de Sket", function()
		local AREA = { left = 8, top = 56, right = 792, bottom = 352 }

		-- Cette méthode permet de savoir si une bulle placée en (x, y) recouvre un rectangle.
		local function covers(x: number, y: number, wide: number, tall: number, box): boolean
			return x + wide / 2 > box.left + 0.5
				and x - wide / 2 < box.right - 0.5
				and y + tall / 2 > box.top + 0.5
				and y - tall / 2 < box.bottom - 0.5
		end

		T.it("au-dessus de lui s'il y a la place, sinon du côté opposé à ce qu'il demande", function()
			local body = { left = 380, right = 420, top = 180, bottom = 240 }
			local x, y, side, place = Framing.bubble(body, 120, 60, AREA, {}, nil)
			T.expectEqual(side, "above")
			T.expectEqual(x, 400)
			T.expectEqual(place, 1)
			_, _, side = Framing.bubble(body, 120, 60, AREA, {}, 4)
			T.expectEqual(side, "above", "elle y revient dès qu'il y a la place")
			body.top, body.bottom = 80, 140
			local ramp = { left = 440, right = 560, top = 70, bottom = 140, weight = 3 }
			x, y, side = Framing.bubble(body, 120, 60, AREA, { ramp }, nil)
			T.expectEqual(side, "left")
			T.expect(not covers(x, y, 120, 60, ramp) and not covers(x, y, 120, 60, body))
			local wall = { left = 200, right = 370, top = 70, bottom = 140, weight = 3 }
			_, _, side = Framing.bubble(body, 120, 60, AREA, { wall }, nil)
			T.expectEqual(side, "right")
		end)

		T.it("serrée entre le joueur et la rampe, elle reste tout près de lui", function()
			-- Relevé en jeu, fenêtre de 1530 x 548
			local body = { left = 848, right = 876, top = 186, bottom = 232 }
			local ramp = { left = 896, right = 1015, top = 155, bottom = 232, weight = 3 }
			local player = { left = 735, right = 800, top = 255, bottom = 335, weight = 3 }
			local area = { left = 8, top = 62, right = 1522, bottom = 540 }
			local x, y = Framing.bubble(body, 135, 78, area, { ramp, player }, nil)
			T.expect(not covers(x, y, 135, 78, ramp) and not covers(x, y, 135, 78, player), `{x}, {y}`)
			T.expect(math.abs(y - body.top) <= 40, `à {body.top - y} px au-dessus`)
		end)

		T.it("reste dans l'écran, sous les jauges, et suit Sket hors de l'écran", function()
			for left = 10, 760, 30 do
				local body = { left = left, right = left + 30, top = 66, bottom = 120 }
				local x, y = Framing.bubble(body, 150, 60, AREA, {}, nil)
				T.expect(x - 75 >= AREA.left and x + 75 <= AREA.right and y - 30 >= AREA.top, `en {left}`)
				T.expect(not covers(x, y, 150, 60, body), `sur Sket en {left}`)
			end
			local x = Framing.bubble({ left = 1000, right = 1040, top = 200, bottom = 260 }, 150, 60, AREA, {}, nil)
			T.expect(x > AREA.right, "elle ne s'arrête pas au bord sans lui")
		end)

		T.it("passe au-dessus d'un bouton du bord de l'écran plutôt que dessous", function()
			-- Relevé devant Sket sur un Galaxy A06 : le carnet à gauche, la rampe à droite
			local body = { left = 257, right = 300, top = 118, bottom = 185 }
			local notebook = { left = 6, right = 57, top = 128, bottom = 179, weight = 2 }
			local ramp = { left = 325, right = 450, top = 75, bottom = 165, weight = 3 }
			local x, y = Framing.bubble(body, 210, 70, AREA, { notebook, ramp }, nil)
			T.expect(not covers(x, y, 210, 70, notebook) and not covers(x, y, 210, 70, ramp), `{x}, {y}`)
			T.expect(y + 35 <= body.top + 10, "elle ne mord que sur le haut de son bonnet")
		end)

		T.it("dessous, quand le haut de l'écran manque et qu'un voisin est de chaque côté", function()
			-- De l'arrivée sur un Galaxy A06 : Sket contre les jauges, Pigeon à sa gauche, la rampe à sa droite
			local body = { left = 380, right = 400, top = 62, bottom = 80 }
			local pigeon = { left = 340, right = 358, top = 62, bottom = 82, weight = 3 }
			local ramp = { left = 402, right = 450, top = 58, bottom = 80, weight = 3 }
			local x, y, side = Framing.bubble(body, 150, 60, AREA, { pigeon, ramp }, nil)
			T.expectEqual(side, "below")
			T.expect(not covers(x, y, 150, 60, pigeon) and not covers(x, y, 150, 60, ramp), `{x}, {y}`)
			T.expect(not covers(x, y, 150, 60, body))
		end)

		T.it(
			"ne cache pas un personnage minuscule à l'écran : l'arrivée sur Galaxy A06, Pigeon à gauche de Sket",
			function()
				-- Scène projetée : 705 x 338, caméra par défaut, joueur au point d'arrivée
				local body = { left = 401, top = 72, right = 413, bottom = 90 }
				local pigeon = { left = 351, top = 71, right = 363, bottom = 90, isWhole = true }
				local ramp = { left = 415, top = 59, right = 464, bottom = 89, weight = 3 }
				local player = { left = 328, top = 148, right = 377, bottom = 214, weight = 3 }
				local area = { left = 8, top = 53, right = 697, bottom = 330 }
				for last = 1, 12 do
					local x, y, side = Framing.bubble(body, 124, 69, area, { ramp, player, pigeon }, last)
					T.expect(not covers(x, y, 124, 69, pigeon), `venue de la place {last} : {side}, {x}, {y}`)
					T.expect(not covers(x, y, 124, 69, player), `sur le joueur, venue de {last}`)
				end
			end
		)

		T.it("ne change pas de côté pour un rien", function()
			local body = { left = 380, right = 420, top = 80, bottom = 140 }
			local near = { left = 260, right = 265, top = 60, bottom = 100 }
			local _, _, _, place = Framing.bubble(body, 120, 60, AREA, { near }, 4)
			T.expectEqual(place, 4)
		end)
	end)

	T.describe("Petits décors en carton", function()
		local Layout = loader:require("src/shared/Layout")
		local STEP, GROUPS = 7 / 30, 6

		-- Cette méthode permet de savoir si une découpe à l'écran montre ses tranches sombres : la face vue de la caméra n'est pas
		-- celle dont l'épaisseur en couleur est la plus proche le long du regard. nil : elle n'est pas à l'écran.
		local function isDark(frame: CFrame, foot: Vector3, turn: number, tangent: number, aspect: number): boolean?
			local isSeen = false
			for _, y in { 0, 4, 8 } do
				local seen = frame:PointToObjectSpace(foot + Vector3.new(0, y, 0))
				isSeen = isSeen
					or seen.Z < -1
						and math.abs(seen.X) < -seen.Z * tangent * aspect
						and math.abs(seen.Y) < -seen.Z * tangent
			end
			if not isSeen then
				return nil
			end
			local face = Vector3.new(math.sin(turn), 0, math.cos(turn))
			return ((frame.Position - foot):Dot(face) > 0) ~= (frame.LookVector:Dot(face) < 0)
		end

		-- Cette méthode permet de compter les images noires : d'un peu partout, un demi-tour brusque, un virage, puis une caméra qui file
		-- le long d'un saut, champ élargi. `swivel` : la règle jugée ; `first` : premier décor jugé, puis un sur `GROUPS`.
		local function count(swivel, first: number): (number, number)
			local dark, total = 0, 0
			local tangent = math.tan(math.rad(FOV + 13) / 2)
			for index = first, #Layout.PROPS, GROUPS do
				local spot = Layout.PROPS[index]
				local foot, home = Vector3.new(spot.x, 0, spot.z), math.rad(spot.turn)
				for x = -130, 130, 26 do
					for z = -84, 130, 26 do
						for start = 0, 315, 45 do
							for _, jump in { 180, 90, 60, 0 } do
								local player = Vector3.new(x, 3.4, z)
								local turn = swivel(camera(player, start), foot, home, nil, STEP)
								for image = 1, 6 do
									local moved = player + Vector3.new(0, image * 1.5, -image * 2.5)
									local frame = camera(moved, start + jump)
									turn = swivel(frame, foot, home, turn, STEP)
									local result = isDark(frame, foot, turn, tangent, 2.8)
									total += if result == nil then 0 else 1
									dark += if result then 1 else 0
								end
							end
						end
					end
				end
			end
			return dark, total
		end

		-- Cette méthode permet de rejouer la première règle, témoin du test : elle suivait le regard avec un retard sans limite.
		local function oldRule(frame: CFrame, _, home: number, turn: number?, step: number): number
			local look = frame.LookVector
			local function wrap(angle: number): number
				return (angle + math.pi) % (math.pi * 2) - math.pi
			end
			local gap = wrap(math.atan2(-look.X, -look.Z) - home)
			local goal = home + math.sign(gap) * math.max(math.abs(gap) - math.rad(12), 0)
			return if turn then turn + wrap(goal - turn) * step else goal
		end

		local title = "jamais leurs tranches sombres : demi-tour brusque, saut, bord d'un écran très large"
		local cases = {}
		for group = 1, GROUPS do
			cases[group] = group
		end
		T.itSplit(title, cases, function(group)
			local dark, total = count(Framing.swivel, group)
			return { dark = dark, total = total, before = count(oldRule, group) }
		end, function(results)
			local dark, total, before = 0, 0, 0
			for _, result in results do
				dark, total, before = dark + result.dark, total + result.total, before + result.before
			end
			print(`  petits décors noirs : {before} images avant, {dark} après, sur {total}`)
			T.expect(before > 0, "le test doit voir la différence")
			T.expectEqual(dark, 0)
		end)
	end)
end
