-- Un vol en planeur simulé des deux côtés : le client de son joueur, qui vole avec les mêmes règles que le vrai (shared/Glide), et le serveur, qui ne le voit
-- qu'après la latence, par paquets, et parfois plus du tout pendant un moment.
local Flight = {}

local CLIENT, SERVER = 1 / 60, 1 / 30
-- Saut et gravité de Roblox ; hauteur du saut : celle d'un personnage ordinaire
local GRAVITY, JUMP = 196.2, 50

-- Cette méthode permet d'ouvrir une partie avec un joueur qui a le planeur ; `zones` : celles qui lui sont ouvertes, toutes par défaut.
function Flight.setup(loader, zones: { string }?)
	local Sim = loader:require("src/server/Sim")
	local sim = Sim.new(function()
		return 0.5
	end)
	local player = sim:addPlayer(1)
	player.welcome = nil
	player.wallet.GliderTier = 1
	for _, id in zones or { "downtown", "docks", "fair", "hill", "deep" } do
		player.zones[id] = true
	end
	return sim, player
end

-- Cette méthode permet de poser un joueur au sol, comme s'il y marchait depuis un moment.
function Flight.stand(loader, sim, player, x: number, z: number)
	local Layout = loader:require("src/shared/Layout")
	for _ = 1, 3 do
		sim:locate(player, x, Layout.groundAt(x, z), z)
		sim:step(SERVER)
	end
	sim:drainEvents()
end

-- Cette méthode permet de jouer un vol ; `plan` : `from` et `to` ({ x, z }), `latency` (aller, secondes), `jitter`, `stall` ({ début, durée } sans nouvelles),
-- `pace` (part du temps réel que fait sa physique : moins de 1 sur un appareil lent),
-- `foldAt` (distance du but où il se replie), `seconds`, et `cheat(state, dt)`, qui déplace le joueur à sa guise. Renvoie les événements du serveur, la
-- place finale du client, et la durée du vol.
function Flight.fly(loader, sim, player, plan)
	local Balance = loader:require("src/shared/Balance")
	local Glide = loader:require("src/shared/Glide")
	local Layout = loader:require("src/shared/Layout")
	local latency, jitter = plan.latency or 0, plan.jitter or 0
	Flight.stand(loader, sim, player, plan.from.x, plan.from.z)
	local seed = plan.seed or 7
	local function random(): number
		seed = (seed * 1103515245 + 12345) % 2147483648
		return seed / 2147483648
	end
	local dirX, dirZ = plan.to.x - plan.from.x, plan.to.z - plan.from.z
	local long = math.sqrt(dirX * dirX + dirZ * dirZ)
	dirX, dirZ = dirX / long, dirZ / long
	local state = {
		x = plan.from.x,
		y = Layout.groundAt(plan.from.x, plan.from.z),
		z = plan.from.z,
		fall = JUMP,
		dirX = dirX,
		dirZ = dirZ,
		mode = "jump",
		age = 0,
	}
	-- Ce qui est en route vers le serveur : les ordres gardent leur ordre, les places aussi
	local wires, events = {}, {}
	local clock, nextServer, lastPlaceAt, lastOrderAt = 0, 0, 0, 0
	local flown = 0
	-- Un pas de sa physique : elle prend du retard sur la montre du serveur
	local step = CLIENT * (plan.pace or 1)
	local function send(kind: string, ...)
		local at = clock + latency + random() * jitter
		if kind == "place" then
			at = math.max(at, lastPlaceAt)
			if plan.stall and at >= plan.stall[1] and at < plan.stall[1] + plan.stall[2] then
				at = plan.stall[1] + plan.stall[2]
			end
			lastPlaceAt = at
		else
			at = math.max(at, lastOrderAt)
			lastOrderAt = at
		end
		table.insert(wires, { at = at, kind = kind, data = { ... } })
	end
	while clock < (plan.seconds or 20) do
		clock += CLIENT
		state.age += step
		if plan.cheat and state.mode ~= "jump" then
			plan.cheat(state, CLIENT, send)
		elseif state.mode == "fly" then
			flown += CLIENT
			state.dirX, state.dirZ = Glide.steer(state.dirX, state.dirZ, plan.to.x - state.x, plan.to.z - state.z, step)
			local speed = Glide.speedAt(state.age, Balance.walk)
			state.x += state.dirX * speed * step
			state.z += state.dirZ * speed * step
			state.y -= Balance.glide.sink * step
			local left = math.sqrt((plan.to.x - state.x) ^ 2 + (plan.to.z - state.z) ^ 2)
			if left < (plan.foldAt or 8) then
				state.mode, state.fall = "drop", 0
				send("order", false)
			end
		elseif state.mode ~= "stand" then
			state.fall -= GRAVITY * step
			state.y += state.fall * step
			if state.mode == "jump" then
				state.x += dirX * Balance.walk * step
				state.z += dirZ * Balance.walk * step
				-- Second appui en haut du saut
				if state.fall <= 5 then
					state.mode, state.age = "fly", 0
					send("order", true, math.atan2(dirX, dirZ))
				end
			end
		end
		local ground = Layout.groundAt(state.x, state.z)
		if state.mode ~= "stand" and state.fall <= 5 and state.y <= ground then
			if state.mode == "fly" then
				send("order", false)
			end
			state.y, state.mode = ground, if plan.cheat then state.mode else "stand"
		end
		send("place", state.x, state.y, state.z)
		if clock >= nextServer then
			nextServer += SERVER
			local kept = {}
			for _, wire in wires do
				if wire.at > clock then
					table.insert(kept, wire)
				elseif wire.kind == "place" then
					sim:locate(player, wire.data[1], wire.data[2], wire.data[3])
				else
					sim:request(1, "glide", wire.data[1], wire.data[2])
				end
			end
			wires = kept
			sim:step(SERVER)
			for _, event in sim:drainEvents() do
				table.insert(events, event)
				if event.type == "caught" and not plan.ignores then
					-- Le nuage le porte : il y est, au bout du vol
					state.x, state.y, state.z, state.mode = event.toX, event.toY, event.toZ, "stand"
					if plan.cheat then
						return events, state, flown
					end
				end
			end
		end
	end
	return events, state, flown
end

-- Cette méthode permet de compter les événements d'un genre.
function Flight.count(events, kind: string): (number, any)
	local count, last = 0, nil
	for _, event in events do
		if event.type == kind then
			count += 1
			last = event
		end
	end
	return count, last
end

return Flight
