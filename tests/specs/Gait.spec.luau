return function(T, Loader)
	local loader = Loader.new()
	local Balance = loader:require("src/shared/Balance")
	local Gait = loader:require("src/client/Gait")
	local Layout = loader:require("src/shared/Layout")
	local NearTag = loader:require("src/client/NearTag")

	local TOP = Balance.scribble.speed * 1.25

	-- Cette méthode permet d'imiter un sol plat.
	local function flat(): number
		return 0
	end

	-- Cette méthode permet de poser un gribouillis immobile à l'origine.
	local function newBody(groundAt: ((number, number) -> number)?): any
		local body = { facing = 1, turn = 1 }
		Gait.place(body, 0, 0, groundAt or flat)
		return body
	end

	-- Cette méthode permet de faire suivre un joueur pendant `seconds` à `fps` images par seconde : `pathAt(t)` donne sa place, `each(body, t, dt)`
	-- observe chaque image. Les images durent plus ou moins longtemps si `isRough`.
	local function follow(body, seconds: number, fps: number, pathAt, each, isRough: boolean?, groundAt)
		local t = 0
		for frame = 1, math.round(seconds * fps) do
			local dt = (if isRough then 1 + 0.45 * math.sin(frame * 2.4) else 1) / fps
			t += dt
			local x, z = pathAt(t)
			Gait.walk(body, x, z, Gait.FOLLOW, TOP, 1, groundAt or flat, dt)
			if each then
				each(body, t, dt)
			end
		end
	end

	T.describe("Démarche de la troupe", function()
		T.it("derrière un joueur qui marche, il ne s'arrête jamais et ne donne aucun à-coup", function()
			for _, speed in { 6, 10, 20 } do
				for _, fps in { 30, 60, 120 } do
					local body, lastSpeed, worst = newBody(), 0, 0
					follow(body, 6, fps, function(t: number)
						return speed * t, 0
					end, function(_, t: number)
						if t > 0.5 then
							T.expect(body.arc ~= nil, `arrêt à {t} s, {fps} images/s, {speed} studs/s`)
							worst = math.max(worst, math.abs(body.vx - lastSpeed))
						end
						lastSpeed = body.vx
					end, true)
					T.expectNear(body.vx, speed, 0.1)
					-- L'ancienne démarche passait de 26,9 à 0 stud/s d'une image à l'autre
					T.expect(worst < 1.5, `à-coup de {worst} studs/s à {fps} images/s`)
				end
			end
		end)

		T.it("sa place ne dépend pas du nombre d'images par seconde, même en virage", function()
			local places = {}
			for _, fps in { 30, 60, 120 } do
				local body = newBody()
				follow(body, 4, fps, function(t: number)
					return 12 * math.sin(t * 20 / 12), 12 * math.cos(t * 20 / 12) - 12
				end)
				places[fps] = body
			end
			for _, fps in { 30, 60 } do
				T.expectNear(places[fps].x, places[120].x, 0.05, `{fps} images/s, x`)
				T.expectNear(places[fps].z, places[120].z, 0.05, `{fps} images/s, z`)
			end
		end)

		T.it("le joueur s'arrête : il finit son bond, se pose à sa place et n'en bouge plus", function()
			for _, fps in { 30, 60, 120 } do
				local body = newBody()
				local lastHop, lastRest = 0, nil :: number?
				follow(body, 6, fps, function(t: number)
					return 20 * math.min(t, 2), 0
				end, function(_, t: number)
					local hop = Gait.stridePose(body)
					if not body.arc then
						-- Le bond d'avant était presque retombé : il ne s'éteint pas en l'air
						T.expect(lastHop < 0.3, `coupé à {lastHop} stud du sol, {fps} images/s`)
						lastRest = lastRest or (if t > 2 then t else nil)
					elseif lastRest then
						error(`repart à {t} s`)
					end
					lastHop = hop
					T.expect(body.vx > -0.6, "il ne recule pas")
				end)
				T.expect(lastRest ~= nil and lastRest < 3.2, `posé à {lastRest} s`)
				T.expectNear(body.x, 40, 0.05)
			end
		end)

		T.it("il arrive à un dessin en même temps que sur le serveur", function()
			for _, away in { 6, 15, 30, 48 } do
				local body, seconds = newBody(), 0
				while math.abs(body.x - away) > 1.6 do
					Gait.walk(body, away, 0, Gait.ERRAND, TOP, 1, flat, 1 / 60)
					seconds += 1 / 60
				end
				T.expect(seconds < (away - 1.6) / Balance.scribble.speed + 0.12, `{away} studs en {seconds} s`)
			end
		end)

		T.it("une marche se franchit sans saut, une pente se suit au ras du sol", function()
			for _, step in { 0.3, 0.9, 4, -4 } do
				for _, fps in { 30, 60, 120 } do
					local function groundAt(x: number): number
						return if x > 20 then step else 0
					end
					local body, last, worst = newBody(groundAt), 0, 0
					follow(body, 3, fps, function(t: number)
						return 20 * t, 0
					end, function()
						worst = math.max(worst, math.abs(body.y - last))
						last = body.y
					end, false, groundAt)
					T.expectNear(body.y, step, 0.01)
					T.expect(worst <= math.abs(step) * 0.45, `marche de {step} : saut de {worst}, {fps} images/s`)
				end
			end
			local function slope(x: number): number
				return 0.5 * x
			end
			local body = newBody(slope)
			follow(body, 3, 60, function(t: number)
				return 20 * t, 0
			end, function()
				T.expectNear(body.y, slope(body.x), 1e-6)
			end, false, slope)
		end)

		T.it("droit devant la caméra, il ne se retourne pas ; de côté, si", function()
			local body = newBody()
			local turns, last = 0, 1
			for frame = 1, 300 do
				-- Il file vers le fond en oscillant un peu
				body.vx, body.vz = 3 * math.sin(frame / 5), -20
				Gait.faceRoad(body, 1, 0)
				turns += if body.facing ~= last then 1 else 0
				last = body.facing
			end
			T.expectEqual(turns, 0)
			body.vx, body.vz = -15, -10
			Gait.faceRoad(body, 1, 0)
			T.expectEqual(body.facing, -1)
		end)

		T.it("le demi-tour dure autant à 30 qu'à 120 images par seconde", function()
			local shown = {}
			for _, fps in { 30, 120 } do
				local body = { facing = -1, turn = 1 }
				for _ = 1, fps * 0.1 do
					Gait.turn(body, 1 / fps)
				end
				table.insert(shown, body.turn)
			end
			T.expectNear(shown[1], shown[2], 1e-6)
		end)

		T.it("d'une activité à l'autre, la pose glisse ; un tour complet ne se défait pas", function()
			-- Cette méthode permet de décrire une pose, au repos sauf ce que le test change.
			local function pose(changes)
				local made = { slide = 0, hop = 0, roll = 0, squash = 0, poke = 0, x = 0, z = 0 }
				for name, value in changes do
					made[name] = value
				end
				return made
			end
			local body = newBody()
			Gait.blend(body, pose({ roll = 0.3, x = 2 }), "tic", 1 / 60)
			local first = pose({})
			Gait.blend(body, first, "walk", 1 / 60)
			T.expect(first.roll > 0.2 and first.x > 1.5, `d'un coup : {first.roll}, {first.x}`)
			local later = first
			for _ = 1, 30 do
				later = pose({})
				Gait.blend(body, later, "walk", 1 / 60)
			end
			T.expectNear(later.roll, 0, 0.01)
			T.expectNear(later.x, 0, 0.01)
			local spun = newBody()
			Gait.blend(spun, pose({ roll = 2 * math.pi }), "leap", 1 / 60)
			local after = pose({})
			Gait.blend(spun, after, "walk", 1 / 60)
			T.expectNear(after.roll, 0, 1e-6)
		end)
	end)

	T.describe("Étiquettes du monde", function()
		T.it("entières de près, en fondu, plus rien de loin", function()
			T.expectEqual(NearTag.opacity(5, 11, 17), 1)
			T.expectEqual(NearTag.opacity(14, 11, 17), 0.5)
			T.expectEqual(NearTag.opacity(17, 11, 17), 0)
			T.expectEqual(NearTag.opacity(math.huge, 11, 17), 0)
		end)

		T.it("de la cuve, là où l'on verse, aucun prix ne s'affiche", function()
			local places = { Layout.DISPENSER }
			for _, spot in Layout.STANDS do
				table.insert(places, spot)
			end
			for _, spot in places do
				local gap = math.sqrt((spot.x - Layout.WORKSHOPS[4].x) ^ 2 + (spot.z - Layout.WORKSHOPS[4].z) ^ 2)
				T.expect(NearTag.opacity(gap, 11, 17) == 0, `{gap} studs`)
			end
		end)
	end)
end
