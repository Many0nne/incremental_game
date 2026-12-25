-- La route du ciel, côté serveur : il compte l'encre, décide de ce qui est solide, et ramène qui tombe. Une seule route pour tous : chacun marche sur
-- celle des autres. Règles pures, sans service Roblox ; la route elle-même est dans shared/Road, ses réglages dans Balance.road.
--
-- Événements : "road", vu de tous : `seq`, le numéro que son joueur a donné à la pastille, `x`, `z`, et `wide`, sa largeur ; "roadNo", pour lui seul : `seq` refusés (`list`) ;
-- "caught", vu de tous : il tombait, un nuage le ramène de `x`, `y`, `z` au départ `toX`, `toY`, `toZ` en `seconds` ; `ink`, ce qu'il a renversé. Pour le serveur : "skyHome", il n'y est
-- toujours pas, il faut l'y poser.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local ServerScriptService = game:GetService("ServerScriptService")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Balance = require(Shared:WaitForChild("Balance"))
local Layout = require(Shared:WaitForChild("Layout"))
local Road = require(Shared:WaitForChild("Road"))
local Sky = require(Shared:WaitForChild("Sky"))
local Tail = require(Shared:WaitForChild("Tail"))
local Upgrades = require(Shared:WaitForChild("Upgrades"))
local Server = ServerScriptService:WaitForChild("Server")
local City = require(Server:WaitForChild("City"))
local Health = require(Server:WaitForChild("Health"))
local Wallet = require(Server:WaitForChild("Wallet"))

local set = Balance.road

-- Pieds à tant de studs sous la route, ou au-dessus (un saut) : il peut encore la peindre
local LOW, HIGH = 3, 12
-- Le serveur voit tout en retard : une pastille le porte encore tant de secondes après être tombée, et tant de studs hors de son bord
local LATE, SLACK = 0.6, 2
-- Il croit la route plus jeune que ne la voit son joueur, d'autant : qui repasse dessus n'est pas refusé pour cela
local LAG = 1
-- Pastilles qu'une demande peut porter, et avance que peut prendre un joueur sur la cadence normale (pastilles)
local MOST, BURST = 24, 12
-- Secondes laissées au nuage, après son vol, pour que le joueur soit vu à l'arrivée
local PATIENCE = 1.5

local Paving = {}

-- Cette méthode permet de donner à un joueur qui arrive ce que suit ce module : pastilles qu'il peut encore poser tout de suite, depuis quand rien ne le
-- porte, et fin de son retour en nuage ; `tail` : sa trace, que suit sa troupe.
function Paving.setup(player)
	player.tail = Tail.new()
	player.paving = {
		spare = BURST,
		looseAt = nil :: number?,
		rideUntil = nil :: number?,
		spent = 0,
		laid = 0,
		falls = 0,
		lost = 0,
	}
end

-- Cette méthode permet de savoir si un point du ciel est solide aux yeux du serveur : une île, ou la route.
function Paving.isSound(sim, x: number, z: number): boolean
	if Layout.hasFloor(x, z) or sim.road:holds(x, z, sim.now, SLACK, LATE) then
		return true
	end
	-- Tout au bord d'une île
	return Layout.hasFloor(x + SLACK, z)
		or Layout.hasFloor(x - SLACK, z)
		or Layout.hasFloor(x, z + SLACK)
		or Layout.hasFloor(x, z - SLACK)
end

-- Cette méthode permet de savoir si un joueur est en règle dans le ciel : posé sur du solide, ou en l'air depuis moins longtemps que ne dure un saut.
-- Hors du ciel, toujours.
function Paving.trusts(player, now: number): boolean
	local looseAt = player.paving.looseAt
	return looseAt == nil or now - looseAt < set.hover
end

-- Cette méthode permet de juger une pastille ; renvoie vrai si elle est posée et payée.
local function lay(sim, player, seq: any, x: any, z: any, drift: number): boolean
	local paving, wallet = player.paving, player.wallet
	local cost = Road.costFor(wallet.PotTier)
	if type(seq) ~= "number" or type(x) ~= "number" or type(z) ~= "number" then
		return false
	end
	-- `not (a <= b)` écarte aussi les NaN
	if not ((x - player.x) ^ 2 + (z - player.z) ^ 2 <= (set.reach + drift) ^ 2) or not Sky.covers(x, z) then
		return false
	elseif paving.spare < 1 or wallet.Ink < cost or Layout.hasFloor(x, z) then
		return false
	elseif sim.road:near(x, z, sim.now, set.gap * 0.6, set.dries * set.again + LAG) then
		-- Un autre vient de peindre là : on ne la paie pas deux fois
		return false
	end
	if not sim.road:ties(x, z, sim.now, Layout.hasFloor, LATE) then
		return false
	end
	local wide = Road.widthFor(wallet.Ink, Wallet.capacity(wallet))
	wallet.Ink -= cost
	paving.spare -= 1
	paving.spent += cost
	paving.laid += 1
	sim.road:add(`{player.id}:{seq}`, x, z, sim.now, wide)
	sim:emit({ type = "road", playerId = player.id, seq = seq, x = x, z = z, wide = wide })
	return true
end

-- Cette méthode permet de peindre la route que demande un client : `list`, à plat, seq, x, z de chaque pastille, de la plus proche à la plus lointaine.
-- Celles qui sont refusées lui sont nommées, il les efface. Sans ciel dans cette partie (hors de Studio), la demande est ignorée, sans réponse.
function Paving.pave(sim, id: number, list: any)
	local player = sim.players[id]
	if not Sky.isOn() or not player or type(list) ~= "table" or #list > MOST * 3 then
		return
	end
	local feet = (player.y or Sky.Y) - Sky.Y
	local canPaint = Sky.covers(player.x, player.z)
		and City.allows(player, player.x, player.z)
		and not Health.isDown(player)
		and not player.paving.rideUntil
		and Paving.trusts(player, sim.now)
		and feet > -LOW
		and feet < HIGH
	local drift = Balance.stroke.maxDrift * Upgrades.walkSpeed(player.wallet.ShoeTier) / Balance.walk
	local refused = {}
	for at = 1, #list - 2, 3 do
		if not canPaint or not lay(sim, player, list[at], list[at + 1], list[at + 2], drift) then
			table.insert(refused, list[at])
		end
		player.lastStrokeAt = if canPaint then sim.now else player.lastStrokeAt
	end
	if #refused > 0 then
		sim:emit({ type = "roadNo", playerId = player.id, list = refused })
	end
end

-- Cette méthode permet d'envoyer le nuage sous un joueur qui tombe : il le ramène au départ de la zone. La chute a renversé une part de son encre :
-- rentrer par la route coûte moins.
function Paving.catch(sim, player)
	local seconds = set.ride
	local x, z = Sky.START.x, Sky.START.z
	local lost = math.floor(player.wallet.Ink * Balance.health.spill)
	player.wallet.Ink -= lost
	player.paving.lost += lost
	player.paving.rideUntil, player.paving.looseAt = sim.now + seconds + PATIENCE, nil
	player.paving.falls += 1
	-- Comme au lance-pierres : les pages survolées ne deviennent pas la sienne
	player.flyingUntil = sim.now + seconds
	sim:emit({
		type = "caught",
		playerId = player.id,
		x = player.x,
		y = sim.feet(player),
		z = player.z,
		toX = x,
		toY = Sky.Y,
		toZ = z,
		seconds = seconds,
		ink = lost,
	})
end

-- Cette méthode permet de faire sécher la route commune, à chaque pas de la partie ; plus vite sous l'orage.
function Paving.dry(sim, dt: number)
	local x, z = Sky.stormAt(sim.now)
	-- Big Grumble posé, c'est l'orage qui est sur la page : la route de son joueur, et elle seule, ne le craint plus
	local calm, hasCalm = {}, false
	for id, player in sim.players do
		if player.grumble.landed then
			calm[tostring(id)], hasCalm = true, true
		end
	end
	sim.road:weather(
		x,
		z,
		dt,
		if hasCalm
			then function(key: string): boolean
				return calm[string.match(key, "^[^:]+") :: string] == true
			end
			else nil
	)
	sim.road:sweep(sim.now, LATE)
end

-- Cette méthode permet de suivre un joueur dans le ciel : en l'air trop longtemps, ou trop bas, le nuage vient.
function Paving.step(sim, player, dt: number)
	local paving = player.paving
	paving.spare = math.min(paving.spare + set.rush * 1.3 / set.gap * dt, BURST)
	-- Porté par le haricot ou le toboggan, il traverse le vide : ce n'est pas une chute
	local isLifted = not paving.rideUntil and sim.now < player.flyingUntil
	if not Sky.covers(player.x, player.z) or Health.isDown(player) or isLifted then
		paving.looseAt, paving.rideUntil = nil, nil
		return
	end
	Tail.push(player.tail, player.x, player.z)
	if paving.rideUntil then
		local away = math.sqrt((player.x - Sky.START.x) ^ 2 + (player.z - Sky.START.z) ^ 2)
		local isBack = away < 12 and math.abs(sim.feet(player) - Sky.Y) < 4
		if isBack and sim.now >= paving.rideUntil - PATIENCE then
			paving.rideUntil = nil
		elseif sim.now >= paving.rideUntil then
			paving.rideUntil = sim.now + PATIENCE
			sim:emit({ type = "skyHome", playerId = player.id })
		end
		return
	end
	local feet = sim.feet(player)
	if feet < Sky.Y - set.drop then
		Paving.catch(sim, player)
	elseif Paving.isSound(sim, player.x, player.z) then
		paving.looseAt = nil
	else
		paving.looseAt = paving.looseAt or sim.now
		if not Paving.trusts(player, sim.now) then
			Paving.catch(sim, player)
		end
	end
end

return table.freeze(Paving)
