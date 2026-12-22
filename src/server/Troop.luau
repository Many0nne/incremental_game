-- Décisions des gribouillis : suivre, courir vers la peinture fraîche, peindre. Règles pures ; le client anime.
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Balance = require(Shared:WaitForChild("Balance"))
local Grid = require(Shared:WaitForChild("Grid"))
local Layout = require(Shared:WaitForChild("Layout"))

local settings = Balance.scribble
local ARRIVE_DISTANCE = 1.6

local Troop = {}

-- Cette méthode permet de créer un gribouillis à côté de son joueur lorsqu'il l'obtient.
function Troop.new(index: number, x: number, z: number)
	local dx, dz = Layout.followOffset(index)
	return {
		index = index,
		x = x + dx,
		z = z + dz,
		mode = "follow",
		wait = 0,
		finishes = 0,
		nextBubbleAt = 0,
		drops = 0,
	}
end

-- Cette méthode permet de changer l'activité d'un gribouillis et de prévenir les clients lorsqu'elle change vraiment.
local function setMode(sim, player, scribble, mode: string)
	if scribble.mode == mode and scribble.sent == scribble.target then
		return
	end
	scribble.mode = mode
	scribble.sent = scribble.target
	sim:emit({
		type = "scribble",
		playerId = player.id,
		index = scribble.index,
		mode = mode,
		cell = scribble.target,
		pace = sim:troopPace(player),
	})
end

-- Cette méthode permet de libérer la fleur visée lorsqu'elle est finie, trop loin, ou remplacée par une meilleure.
function Troop.release(player, scribble)
	local cell = scribble.target and player.field.cells[scribble.target]
	if cell and cell.claim == scribble then
		cell.claim = nil
	end
	scribble.target = nil
end

-- Cette méthode permet de réserver une fleur lorsqu'un gribouillis la choisit : deux gribouillis ne visent jamais la même.
local function claim(player, scribble, index: number, fresh: boolean)
	Troop.release(player, scribble)
	player.field.cells[index].claim = scribble
	scribble.target = index
	scribble.targetFresh = fresh
end

-- Cette méthode permet de trouver la fleur libre la plus proche du gribouillis lorsqu'il cherche du travail :
-- la peinture fraîche de son joueur (`fresh`), ou n'importe quelle fleur à portée du joueur.
local function search(sim, player, scribble, fresh: boolean): number?
	local radius = if fresh then settings.leash else settings.idleRadius
	local best, bestDistance = nil, math.huge
	for index, cell in player.field.cells do
		if cell.alive and not cell.claim and (not fresh or player.field:isFresh(index, sim.now)) then
			local cx, cz = Grid.position(Balance.field, index)
			local distance = (cx - scribble.x) ^ 2 + (cz - scribble.z) ^ 2
			if distance < bestDistance and (cx - player.x) ^ 2 + (cz - player.z) ^ 2 <= radius * radius then
				best, bestDistance = index, distance
			end
		end
	end
	return best
end

-- Cette méthode permet d'avancer vers un point sans le dépasser ; renvoie la distance restante.
local function moveTo(scribble, x: number, z: number, distance: number): number
	local dx, dz = x - scribble.x, z - scribble.z
	local length = math.sqrt(dx * dx + dz * dz)
	if length <= distance then
		scribble.x, scribble.z = x, z
		return 0
	end
	scribble.x += dx / length * distance
	scribble.z += dz / length * distance
	return length - distance
end

-- Cette méthode permet de faire vivre un gribouillis pendant `dt` secondes : choisir, courir, peindre.
function Troop.step(sim, player, scribble, dt: number)
	local pace = sim:troopPace(player)
	local onField = Grid.contains(Balance.field, player.x, player.z, 6)

	if scribble.target then
		local cell = player.field.cells[scribble.target]
		local cx, cz = Grid.position(Balance.field, scribble.target)
		local far = (cx - player.x) ^ 2 + (cz - player.z) ^ 2 > settings.leash ^ 2
		if not cell.alive or cell.claim ~= scribble or far or not onField then
			Troop.release(player, scribble)
			scribble.mode = "done"
		end
	end

	-- La peinture fraîche passe avant tout le reste, sauf une couche déjà commencée
	if onField and scribble.mode ~= "paint" and not (scribble.target and scribble.targetFresh) then
		local fresh = search(sim, player, scribble, true)
		if fresh then
			claim(player, scribble, fresh, true)
		end
	end
	if onField and not scribble.target then
		scribble.wait -= dt * pace
		if scribble.wait <= 0 then
			local idle = search(sim, player, scribble, false)
			if idle then
				claim(player, scribble, idle, false)
			else
				scribble.wait = 0.3
			end
		end
	end

	if not scribble.target then
		local dx, dz = Layout.followOffset(scribble.index)
		local goalX, goalZ = player.x + dx, player.z + dz
		-- Rattrapage après une téléportation (marque-page, réapparition)
		if (goalX - scribble.x) ^ 2 + (goalZ - scribble.z) ^ 2 > 70 ^ 2 then
			scribble.x, scribble.z = goalX, goalZ
		end
		moveTo(scribble, goalX, goalZ, settings.speed * pace * dt)
		setMode(sim, player, scribble, "follow")
		return
	end

	local cx, cz = Grid.position(Balance.field, scribble.target)
	if scribble.mode ~= "paint" or scribble.sent ~= scribble.target then
		if moveTo(scribble, cx, cz, settings.speed * pace * dt) > ARRIVE_DISTANCE then
			setMode(sim, player, scribble, "run")
			return
		end
		scribble.work = 0
		setMode(sim, player, scribble, "paint")
	end

	scribble.work += dt * pace
	player.field:keepFresh(scribble.target, settings.paintSeconds, sim.now)
	if scribble.work >= settings.paintSeconds then
		scribble.work -= settings.paintSeconds
		local index = scribble.target
		if sim:paint(player, index, 1, "scribble") then
			-- Seules les fleurs que le joueur a touchées font des bulles : dormir sur place ne doit pas remplir les bocaux
			if scribble.targetFresh then
				scribble.finishes += 1
			end
			scribble.wait = settings.idleDelay
			Troop.release(player, scribble)
			sim:maybeDropBubble(player, scribble, cx, cz)
			scribble.mode = "done"
		end
	end
end

return table.freeze(Troop)
