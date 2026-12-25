-- La cité du ciel, côté serveur : l'encre versée dans un étage, ce que donnent les étages finis, et le refus de tout ce qui se fait sur un étage que ce
-- joueur n'a pas peint. Règles pures, sans service Roblox ; calculs communs avec l'écran : shared/City. Chacun a sa cité : un ami plus avancé monte sans
-- rien demander à personne. C'est ici aussi que se décident les vols : la feuille du haricot, le toboggan et l'avion
-- de Loopy (shared/Lift).
--
-- Événements, pour son joueur seul : "city", un coup de pinceau sur un bâtiment : `id`, `floor` l'étage peint, `ink` versée, `result` "paint", "finish"
-- (il est à lui) ou "dry" (pots vides) ; "cityBack", il est sur un étage qu'il n'a pas : un nuage le repose en `x`, `y`, `z` en `seconds`,
-- et il ne perd rien ; `isHard` : il n'y est toujours pas, le serveur l'y pose lui-même.
-- "lift", vu de tous : il s'envole, `way` "up", "down", "plane" ou "top", de `x`, `y`, `z` à `toX`, `toY`, `toZ` en `seconds` ; ou `ok` faux, avec `reason`.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local ServerScriptService = game:GetService("ServerScriptService")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Balance = require(Shared:WaitForChild("Balance"))
local Data = require(Shared:WaitForChild("City"))
local Layout = require(Shared:WaitForChild("Layout"))
local Lift = require(Shared:WaitForChild("Lift"))
local Sky = require(Shared:WaitForChild("Sky"))
local Upgrades = require(Shared:WaitForChild("Upgrades"))
local Zones = require(Shared:WaitForChild("Zones"))
local Server = ServerScriptService:WaitForChild("Server")
local Health = require(Server:WaitForChild("Health"))
local Wallet = require(Server:WaitForChild("Wallet"))

-- Secondes laissées à qui déborde sur un étage qui n'est pas à lui, puis avant de l'en ramener encore : ses nouvelles arrivent en retard
local GRACE, RETRY = 0.4, 1.8
-- Durée du vol en nuage qui l'en ramène
local RIDE = 0.9
-- Un étage plein ferme le robinet jusqu'à ce que le bouton soit relâché (demande "release"), ou que plus un coup ne vienne pendant tant de secondes
local LET_GO = 1
-- Jamais reposé plus loin du milieu d'un gradin : ses murs sont à 42 studs
local ASIDE = 30

local City = {}

-- Cette méthode permet de donner à un joueur qui arrive une cité toute blanche.
function City.setup(player)
	player.city = Data.new()
	-- Instant où on le ramène d'un étage qui n'est pas à lui ; nil : il est en règle
	player.backAt = nil
	-- Départ d'essai seulement (TrialStart) : [bâtiment] = { [étage] = encre déjà versée quand vient son tour }
	player.cityAhead = nil
	-- Dernier coup reçu depuis qu'il a fini un étage sans relâcher le bouton ; nil : il peut verser
	player.heldAt = nil
	-- On a déjà envoyé le nuage, et il est toujours là-haut
	player.isBackLate = false
	City.sync(player)
end

-- Cette méthode permet de mettre à jour ce que vend la cuve lorsqu'un étage est fini ou une sauvegarde rendue ; la vitesse de la troupe : Sim:syncTroop.
function City.sync(player)
	player.wallet.CitySell = Data.bonus(player.city, "sell")
end

-- Cette méthode permet de savoir si un joueur a le droit d'agir en (x, z) : sa zone est ouverte, et l'étage est à lui.
function City.allows(player, x: number, z: number): boolean
	return Zones.allows(player.zones, x, z) and Data.allows(player.city, x, z)
end

-- Cette méthode permet de finir d'un coup tous les étages d'un bâtiment (panneau d'essai).
function City.complete(player, id: string)
	player.city[id] = { floors = #Balance.city.buildings[id].floors, spent = 0 }
	City.sync(player)
end

-- Cette méthode permet de noter que le joueur a relâché son bouton : le prochain appui versera dans l'étage suivant.
function City.release(player)
	player.heldAt = nil
end

-- Cette méthode permet de verser un coup de pinceau dans l'étage en cours, au débit de la cuve ; ce que l'étage ne boit pas reste dans les pots. Renvoie
-- faux si la pointe (tipX, tipZ) ne touche aucun bâtiment à peindre.
function City.paint(sim, player, tipX: number, tipZ: number): boolean
	-- Haricot compris : sans la porte de la cité, ses barricades le ferment
	-- Le nuage qui le ramène d'une chute passe devant : il ne verse pas en vol (en planeur, Sim:stroke refuse déjà)
	local canPaint = player.zones[Sky.ID] and not player.paving.rideUntil
	local id = if canPaint then Data.siteAt(player.city, player.x, player.z, tipX, tipZ) else nil
	if not id then
		return false
	end
	-- Il tient encore le bouton qui a fini l'étage d'avant : c'est à lui de choisir de payer le suivant
	if player.heldAt and sim.now - player.heldAt < LET_GO then
		player.heldAt = sim.now
		return true
	end
	player.heldAt = nil
	local building, wallet = player.city[id], player.wallet
	local floor, ink = Data.next(player.city, id)
	local crew = if Health.isCrewUp(player, sim.now) then #player.scribbles else 1
	local flow = Wallet.flow(wallet, crew) * Upgrades.strokeInterval(wallet.BrushNotch)
	local sip = math.min(math.ceil(flow), ink - building.spent, wallet.Ink)
	local result = "dry"
	if sip > 0 then
		Wallet.drain(wallet, sip)
		building.spent += sip
		result = "paint"
		if building.spent >= ink then
			local ahead = player.cityAhead and player.cityAhead[id]
			building.floors, building.spent = floor, ahead and ahead[floor + 1] or 0
			result = "finish"
			player.heldAt = sim.now
			City.sync(player)
			sim:syncTroop(player)
		end
	end
	sim:emit({ type = "city", playerId = player.id, id = id, floor = floor, ink = sip, result = result })
	return true
end

-- Cette méthode permet de lancer un joueur par la feuille du haricot (`way` = "up"), par le toboggan ("down"), par l'avion de Loopy ("plane") ou par le toboggan géant ("top"), depuis leur
-- disque. Refus : "far", "closed" (la porte, le haricot ou, pour l'avion, aucun étage du château), "heavy" (l'avion ne porte pas l'encre), "unknown".
function City.lift(sim, id: number, way: any): (boolean, string?)
	local player, spot = sim.players[id], Lift.spot(way)
	if not Sky.isOn() or not player or not spot or sim.now < player.flyingUntil or Health.isDown(player) then
		return false, "unknown"
	end
	local isUp = math.abs(sim.feet(player) - Layout.floorAt(spot.x, spot.z)) < Lift.LAG
	if
		not isUp or not Layout.inside({ x = spot.x, z = spot.z, radius = spot.radius + Lift.LAG }, player.x, player.z)
	then
		return false, "far"
	elseif not Data.canClimb(player.city, player.zones) or player.paving.rideUntil then
		return false, "closed"
	end
	local floors = player.city.castle.floors
	if way == "top" and floors < #Balance.city.buildings.castle.floors then
		return false, "closed"
	elseif way == "plane" then
		if floors < 1 then
			return false, "closed"
		elseif player.wallet.Ink > Wallet.capacity(player.wallet) * Balance.plane.most then
			sim:emit({ type = "lift", playerId = id, ok = false, way = way, reason = "heavy" })
			return false, "heavy"
		end
	end
	local to = Lift.landing(way, player.workshop, floors)
	player.flyingUntil = sim.now + Lift.SECONDS + Balance.boost.graceSeconds
	player.boostUntil = player.flyingUntil
	player.boostSpeed = math.sqrt((to.X - player.x) ^ 2 + (to.Z - player.z) ^ 2) / Lift.SECONDS
	sim:emit({
		type = "lift",
		playerId = id,
		ok = true,
		way = way,
		x = player.x,
		y = sim.feet(player),
		z = player.z,
		toX = to.X,
		toY = to.Y,
		toZ = to.Z,
		seconds = Lift.SECONDS,
	})
	return true, nil
end

-- Cette méthode permet de savoir ce que paie un dessin s'il est doré (phare) ; nil : il ne l'est pas. `ink` : ce qu'il paierait sinon, peinture fraîche
-- comprise. Sans phare, aucun tirage : le hasard de la partie ne change pas.
function City.gild(sim, player, item, ink: number): number?
	local chance = Data.bonus(player.city, "gold")
	if chance <= 0 or item.zone or sim.random() >= chance then
		return nil
	end
	return ink * Balance.city.goldTimes
end

-- Cette méthode permet de ramener un joueur posé sur un étage du château qu'il n'a pas peint : au milieu du dernier gradin qui est à lui, encre comprise.
function City.step(sim, player)
	local storey = Sky.storeyAt(player.x, player.z)
	local floors = player.city.castle.floors
	if not storey or storey <= floors or sim.now < player.flyingUntil or Health.isDown(player) then
		player.backAt, player.isBackLate = nil, false
		return
	end
	player.backAt = player.backAt or sim.now + GRACE
	if sim.now < player.backAt then
		return
	end
	player.backAt = sim.now + RETRY
	local step = Sky.gradin(floors)
	local x, z = math.clamp(player.x, step.x - ASIDE, step.x + ASIDE), step.z
	player.x, player.y, player.z, player.lastX, player.lastZ = x, step.y, z, x, z
	sim:emit({
		type = "cityBack",
		playerId = player.id,
		x = x,
		y = step.y,
		z = z,
		seconds = RIDE,
		isHard = player.isBackLate,
	})
	player.isBackLate = true
end

return table.freeze(City)
