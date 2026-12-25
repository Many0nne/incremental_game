-- Le planeur, côté serveur : le client de son joueur vole, ici on juge. Il l'ouvre sans attendre notre réponse ; un vol impossible est refusé, et un joueur
-- qui passe une porte, remonte, va trop vite ou ne descend pas est ramené d'où il est parti. Règles pures, sans service Roblox (shared/Glide).
--
-- On ne juge que des totaux depuis l'ouverture, jamais un pas : les places arrivent en retard et par paquets, un joueur honnête à 200 ms de latence n'en
-- souffre pas. Le même compte court jusqu'à ce qu'il se pose : replier et rouvrir ne remet rien à zéro.
--
-- Événements : "glideNo", pour lui seul : ce vol est refusé, il se replie ; "caught" (voir Paving), vu de tous : un nuage le ramène, sans rien renverser. Pour
-- le serveur : "glideUp", `toX`, `toY`, `toZ` : il s'envole par là, ce lieu peut se charger ; "glideHome", `x`, `y`, `z` : il n'y est toujours pas, il faut l'y poser.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local ServerScriptService = game:GetService("ServerScriptService")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Balance = require(Shared:WaitForChild("Balance"))
local Glide = require(Shared:WaitForChild("Glide"))
local Layout = require(Shared:WaitForChild("Layout"))
local Sky = require(Shared:WaitForChild("Sky"))
local Zones = require(Shared:WaitForChild("Zones"))
local Server = ServerScriptService:WaitForChild("Server")
local Health = require(Server:WaitForChild("Health"))

local settings = Balance.glide

-- Retard toléré, en secondes : une place vieille d'autant est encore crue
local LATE = 1
-- Sur un appareil lent, la physique prend du retard sur notre montre : il descend, et avance, d'autant moins vite (88 % mesurés à 20 images par seconde). On
-- compte cette part du temps ; la distance parcourue, elle, ne ment pas
local SLOW = 0.6
-- Studs pardonnés : en distance parcourue, en hauteur, et à l'ouverture, où l'on ne voit pas encore son saut
local FAR, HIGH, LOW = 24, 2, 6
-- Pendant ce temps après l'ouverture, on cherche encore d'où il est vraiment parti ; un saut n'ajoute pas plus de tant de studs
local SETTLE, HOP = 0.6, 9
-- Posé : pieds à moins de tant de studs du sol, ou immobile en hauteur depuis tant de secondes, planeur replié. Jamais tout de suite : au début, on le voit
-- encore au bord d'où il vient de sauter
local FLOOR, STILL, SOONEST = 2, 0.35, 1
-- À pied depuis tant de secondes là où l'on ne marche pas : le nuage vient aussi
local LOST = 1
-- Le nuage : durée de son vol, puis patience avant de reposer le joueur nous-mêmes ; arrivé, il est à moins de tant de studs
local RIDE, PATIENCE, NEAR = 1.7, 1.5, 12
-- Il va d'ordinaire à tant de studs de là où il s'envole
local AWAY = 260
-- Au plus un geste toutes les tant de secondes
local REST = 0.12

local Glider = {}

-- Cette méthode permet de savoir si le planeur d'un joueur est ouvert.
function Glider.isOpen(player): boolean
	return player.glide ~= nil and player.glide.isOpen
end

-- Cette méthode permet de savoir si un joueur est en l'air par son planeur, ou porté par le nuage : il ne peint ni ne verse.
function Glider.isBusy(player): boolean
	return player.glide ~= nil and (player.glide.isOpen or player.glide.goal ~= nil)
end

-- Cette méthode permet d'envoyer le nuage sous un joueur, pour le poser en (x, z).
local function catch(sim, player, x: number, z: number)
	local glide = player.glide
	glide.isOpen, glide.goal = false, { x = x, z = z, untilAt = sim.now + RIDE + PATIENCE, from = sim.now }
	player.flyingUntil = sim.now + RIDE
	player.stats.glides.caught += 1
	sim:emit({
		type = "caught",
		playerId = player.id,
		x = player.x,
		y = sim.feet(player),
		z = player.z,
		toX = x,
		toY = Layout.groundAt(x, z),
		toZ = z,
		seconds = RIDE,
		ink = 0,
	})
end

-- Cette méthode permet de ramener un joueur là où il avait encore pied avant d'ouvrir son planeur ; devant chez lui si cet endroit lui est fermé.
local function sendBack(sim, player)
	local glide = player.glide
	local x, z = glide.startX, glide.startZ
	if not Zones.allows(player.zones, x, z) then
		local shop = Layout.workshop(player.workshop)
		x, z = shop.x, shop.spawn
	end
	catch(sim, player, x, z)
end

-- Cette méthode permet de commencer à suivre un joueur en l'air. `isOpen` faux : son vol est refusé, mais il a pu sauter dans le vide avant de l'apprendre ;
-- on regarde quand même où il tombe.
local function follow(sim, player, isOpen: boolean)
	local feet = sim.feet(player)
	player.glide = {
		isOpen = isOpen,
		at = sim.now,
		-- D'où il part : le plus haut qu'on l'ait vu au début, d'où il ne fera que descendre ; `run` : studs parcourus
		top = feet,
		limit = feet + HOP,
		run = 0,
		x = player.x,
		y = feet,
		z = player.z,
		startX = player.solidX,
		startZ = player.solidZ,
		-- Depuis quand sa hauteur ne change plus
		steadyAt = sim.now,
		-- Là où le nuage le ramène, s'il le porte
		goal = nil,
	}
end

-- Cette méthode permet d'ouvrir ou de replier le planeur d'un joueur (`isOpen`) ; `yaw` : le cap qu'il prend, en radians. Renvoie faux, et le lui dit, si
-- ce vol n'est pas permis. Replier l'est toujours.
function Glider.request(sim, id: number, isOpen: any, yaw: any): boolean
	local player = sim.players[id]
	if not player then
		return false
	end
	local glide = player.glide
	if isOpen ~= true then
		if glide and glide.isOpen then
			glide.isOpen, glide.steadyAt = false, sim.now
		end
		return true
	end
	local owns = player.wallet.GliderTier > 0 and not Health.isDown(player)
	-- La comparaison écarte aussi les NaN
	local isValid = type(yaw) == "number" and math.abs(yaw) < 10
	-- En plein saut de rampe ou au lance-pierres ; son propre vol, lui, se rouvre
	local launchedUntil = math.max(player.boostUntil, player.flyingUntil) - Balance.boost.graceSeconds
	local isLaunched = glide == nil and sim.now < launchedUntil
	local isBusy = glide ~= nil and (glide.isOpen or glide.goal ~= nil)
	local isFree = owns and not isLaunched and not isBusy and sim.now >= (player.nextGlideAt or 0)
	player.nextGlideAt = sim.now + REST
	local canOpen = isValid
		and isFree
		and Glide.canOpen(player.x, player.z, sim.feet(player), math.sin(yaw), math.cos(yaw), LOW)
	if not canOpen then
		-- Au ciel, un autre nuage veille déjà (Paving)
		if owns and not glide and not Sky.covers(player.x, player.z) then
			follow(sim, player, false)
		end
		sim:emit({ type = "glideNo", playerId = id })
		return false
	end
	if glide then
		glide.isOpen = true
		return true
	end
	player.stats.glides.count += 1
	follow(sim, player, true)
	local edge = Layout.EDGE
	local toX = math.clamp(player.x + math.sin(yaw) * AWAY, edge.minX, edge.maxX)
	local toZ = math.clamp(player.z + math.cos(yaw) * AWAY, edge.minZ, edge.maxZ)
	sim:emit({ type = "glideUp", playerId = id, toX = toX, toY = Layout.groundAt(toX, toZ), toZ = toZ })
	return true
end

-- Cette méthode permet de suivre un joueur que le nuage ramène ; pas encore vu à l'arrivée, on l'y repose.
local function stepRide(sim, player, glide)
	local goal = glide.goal
	local away = math.sqrt((player.x - goal.x) ^ 2 + (player.z - goal.z) ^ 2)
	local isThere = away < NEAR and math.abs(sim.feet(player) - Layout.groundAt(goal.x, goal.z)) < NEAR
	if isThere and sim.now >= goal.from + RIDE * 0.8 then
		player.glide = nil
	elseif sim.now >= goal.untilAt then
		goal.untilAt = sim.now + PATIENCE
		sim:emit({
			type = "glideHome",
			playerId = player.id,
			x = goal.x,
			y = Layout.groundAt(goal.x, goal.z),
			z = goal.z,
		})
	end
end

-- Cette méthode permet de sortir un joueur d'un endroit d'où l'on ne revient pas à pied, même longtemps après son vol : descendu d'une clôture dans la
-- rivière, par exemple.
local function rescue(sim, player)
	local y = sim.feet(player)
	local isLost = player.wallet.GliderTier > 0
		and not Health.isDown(player)
		and sim.now >= math.max(player.flyingUntil, player.boostUntil)
		and y <= Layout.groundAt(player.x, player.z) + FLOOR
		and Glide.isLost(player.zones, player.x, player.z)
	player.lostAt = if isLost then player.lostAt or sim.now else nil
	if isLost and sim.now - player.lostAt >= LOST then
		player.lostAt = nil
		follow(sim, player, false)
		catch(sim, player, Glide.refuge(player.zones, player.x, player.z))
	end
end

-- Cette méthode permet de juger un vol à chaque pas de la partie, jusqu'à ce que son joueur soit posé là où il en a le droit.
function Glider.step(sim, player)
	local glide = player.glide
	if not glide then
		rescue(sim, player)
		return
	elseif Health.isDown(player) then
		player.glide = nil
		return
	elseif glide.goal then
		stepRide(sim, player, glide)
		return
	end
	local x, y, z = player.x, sim.feet(player), player.z
	if glide.isOpen then
		-- Les pages survolées ne deviennent pas la sienne, aucune rampe ne le relance, et ses premiers coups une fois posé sont acceptés
		player.flyingUntil = sim.now + 0.2
		player.boostUntil = sim.now + Balance.boost.graceSeconds
		player.boostSpeed = settings.speed
	end
	if Glide.isForbidden(player.zones, x, z) then
		sendBack(sim, player)
		return
	end
	local age = sim.now - glide.at
	if age <= SETTLE then
		glide.top = math.max(glide.top, math.min(y, glide.limit))
	end
	-- Une place déjà jugée ne l'est pas deux fois : sans nouvelles de lui, on attend
	if x ~= glide.x or y ~= glide.y or z ~= glide.z then
		glide.run += math.sqrt((x - glide.x) ^ 2 + (z - glide.z) ^ 2)
		if math.abs(y - glide.y) > 0.05 then
			glide.steadyAt = sim.now
		end
		glide.x, glide.y, glide.z = x, y, z
		-- Il descend avec le temps, et avec la distance : la même pente, vue des deux façons
		local flown = math.max(age * SLOW - LATE, (glide.run - FAR) / settings.speed - LATE, 0)
		local isTooHigh = y > glide.top + HIGH - settings.sink * flown
		local isAirborne = y > Layout.groundAt(x, z) + FLOOR
		if isAirborne and isTooHigh or glide.run > settings.speed * age + FAR then
			sendBack(sim, player)
			return
		end
	end
	local isDown = y <= Layout.groundAt(x, z) + FLOOR
	if age >= SOONEST and (isDown or not glide.isOpen and sim.now - glide.steadyAt >= STILL) then
		if Glide.canLand(player.zones, x, z) then
			player.glide = nil
		else
			-- Rivière, ravin, toit d'un immeuble : le nuage l'en sort, au plus près
			catch(sim, player, Glide.refuge(player.zones, x, z))
		end
	end
end

return table.freeze(Glider)
