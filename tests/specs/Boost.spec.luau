return function(T, Loader)
	local loader = Loader.new()
	local Balance = loader:require("src/shared/Balance")
	local Boost = loader:require("src/shared/Boost")
	local Layout = loader:require("src/shared/Layout")
	local Sim = loader:require("src/server/Sim")

	local RAMP = Layout.SCENERY[1]
	local STEP = 1 / 30

	-- Cette méthode permet de lister les rampes de la carte.
	local function ramps()
		local list = {}
		for _, spot in Layout.SCENERY do
			-- Celle du quai saute exprès par-dessus la rivière : Quay.spec
			if spot.kind == "ramp" and not spot.leap then
				table.insert(list, spot)
			end
		end
		return list
	end

	-- Cette méthode permet de situer un point par rapport à une rampe : `forward` vers sa façade, `side` vers une tour.
	local function at(spot, forward: number, side: number): (number, number)
		local angle = math.rad(spot.turn)
		local x, z = math.sin(angle), math.cos(angle)
		return spot.x + x * forward + z * side, spot.z + z * forward - x * side
	end

	-- Cette méthode permet de préparer un joueur devant la première rampe.
	local function setup(isColored: boolean)
		local sim = Sim.new(function()
			return 0.5
		end)
		local player = sim:addPlayer(1)
		player.welcome = nil
		player.scenery[1].fill = if isColored then 1 else 0.9
		player.x, player.z = at(RAMP, 12, 0)
		sim:step(STEP)
		sim:drainEvents()
		return sim, player
	end

	-- Cette méthode permet de traverser la rampe à pied et de compter les sauts annoncés.
	local function cross(sim, player, from: number, to: number): number
		local boosts = 0
		for step = 0, 45 do
			player.x, player.z = at(RAMP, from + (to - from) * step / 45, 1)
			sim:step(STEP)
			for _, event in sim:drainEvents() do
				boosts += if event.type == "boost" then 1 else 0
			end
		end
		return boosts
	end

	T.describe("Élan des rampes", function()
		T.it("part quand on franchit le milieu, dans le sens de la marche", function()
			for _, spot in ramps() do
				local x0, z0 = at(spot, 0.3, 2)
				local x1, z1 = at(spot, -0.3, 2)
				T.expectEqual(Boost.crosses(spot, x0, z0, x1, z1), -1, spot.id)
				T.expectEqual(Boost.crosses(spot, x1, z1, x0, z0), 1, spot.id)
				T.expectEqual(Boost.crosses(spot, x0, z0, x0, z0), nil, "immobile")
			end
		end)

		T.it("pas en longeant la rampe, en passant à côté des tours, ni en se téléportant", function()
			for _, spot in ramps() do
				local x0, z0 = at(spot, 2, -3)
				local x1, z1 = at(spot, 2, 3)
				T.expectEqual(Boost.crosses(spot, x0, z0, x1, z1), nil, "le long de la façade")
				x0, z0 = at(spot, 0.3, 13 * spot.scale)
				x1, z1 = at(spot, -0.3, 13 * spot.scale)
				T.expectEqual(Boost.crosses(spot, x0, z0, x1, z1), nil, "à côté")
				x0, z0 = at(spot, 30, 0)
				x1, z1 = at(spot, -30, 0)
				T.expectEqual(Boost.crosses(spot, x0, z0, x1, z1), nil, "téléporté")
			end
		end)

		T.it("retombe toujours sur la carte, sur la même rive, et assez loin vers la page", function()
			local edge, river = Layout.EDGE, Layout.RIVER
			for _, spot in ramps() do
				local best = 0
				for _, side in { -1, 1 } do
					local launch = Boost.launch(spot, side)
					local name = `{spot.id}, sens {side}`
					T.expect(launch.landX > edge.minX + 2 and launch.landX < edge.maxX - 2, name)
					T.expect(launch.landZ > river.z + river.halfWidth + 2 and launch.landZ < edge.maxZ - 2, name)
					T.expect(not Layout.inside(Layout.WORKSHOP, launch.landX, launch.landZ), name)
					local gone = math.sqrt((launch.landX - spot.x) ^ 2 + (launch.landZ - spot.z) ^ 2)
					T.expectNear(launch.speed * launch.seconds, gone, 0.01, name)
					best = math.max(best, gone)
				end
				T.expectNear(best, Balance.boost.distance, 0.01, `{spot.id} : un grand saut dans un sens au moins`)
			end
		end)

		T.it("seulement une fois la rampe coloriée, et une seule fois par passage", function()
			local sim, player = setup(false)
			T.expectEqual(cross(sim, player, 10, -8), 0)
			sim, player = setup(true)
			T.expectEqual(cross(sim, player, 10, -8), 1)
			sim, player = setup(true)
			T.expectEqual(cross(sim, player, 10, 1), 0, "s'arrêter avant le milieu")
		end)

		T.it("peindre devant la rampe ne lance personne", function()
			local sim, player = setup(true)
			for _ = 1, 90 do
				sim:stroke(1, player.x, player.z, 0, -1)
				sim:step(STEP)
			end
			T.expectEqual(#sim:drainEvents(), 0)
		end)
	end)

	T.describe("Coups de pinceau pendant un saut", function()
		-- Cette méthode permet de voler comme un vrai client, que le serveur voit avec `lag` secondes de retard, et de compter les
		-- coups refusés sur ceux donnés.
		local function fly(lag: number, isKnown: boolean): (number, number)
			local sim, player = setup(true)
			local launch = Boost.launch(RAMP, 1)
			local x0, z0 = at(RAMP, -0.2, 0)
			local x1, z1 = at(RAMP, 0.2, 0)
			player.x, player.z = x0, z0
			sim:step(STEP)
			local refused, sent = 0, 0
			local late = math.round(lag / STEP)
			local path = {}
			for step = 1, math.floor(launch.seconds / STEP) + late do
				local time = math.min(step * STEP, launch.seconds)
				path[step] = { x1 + launch.x * time, z1 + launch.z * time }
				local seen = path[step - late] or { x1, z1 }
				player.x, player.z = seen[1], seen[2]
				sim:step(STEP)
				if not isKnown then
					player.boostUntil = 0
				end
				-- Un coup à chaque pas : seule la distance compte ici
				player.nextStrokeAt = 0
				sent += 1
				refused += if sim:stroke(1, path[step][1], path[step][2], 0, -1) then 0 else 1
			end
			return refused, sent
		end

		T.it("tous acceptés jusqu'à 0,5 s de retard ; sans la tolérance, le serveur en refuserait", function()
			for _, lag in { 0, 0.1, 0.25, 0.5 } do
				local refused, sent = fly(lag, true)
				T.expectEqual(refused, 0, `retard {lag} s, sur {sent} coups`)
			end
			T.expect(fly(0.5, false) > 0, "le test doit voir la différence")
		end)

		T.it("la tolérance s'arrête avec le saut", function()
			local sim, player = setup(true)
			cross(sim, player, 3, -3)
			local far = Balance.stroke.maxDrift + 2
			player.nextStrokeAt = 0
			T.expect(sim:stroke(1, player.x + 1, player.z, 0, -1))
			for _ = 1, 60 do
				sim:step(STEP)
			end
			T.expect(not sim:stroke(1, player.x + far, player.z, 0, -1))
		end)
	end)
end
