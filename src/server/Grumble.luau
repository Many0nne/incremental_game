-- Les visites de Big Grumble, le mini-boss de la cité du ciel (docs/design/ciel.md, partie 6) : quand il vient, où il se pose, quand il repart. Une fois posé,
-- c'est un monstre de la page comme un autre (server/Monsters), qui ne craint la troupe que si son joueur peint. Chacun a le sien, comme ses dessins et ses
-- monstres : personne d'autre ne le voit, ne le blesse ni n'est payé. Règles pures, sans service Roblox ; réglages dans Balance.grumble et shared/SkyFolk.
--
-- Événement "grumble", pour son joueur seul, `page` : là où il se pose ("court" ou "roof"), `x`, `z` son milieu ; `act` :
--   warn    son ombre et un grondement : il se pose dans `seconds`
--   land    il est posé, pour `seconds` au moins ; la route de son joueur ne craint plus l'orage
--   gone    il s'en va, sans rien prendre ni laisser
--   beaten  il est battu ; ses trombones et sa boulette : événements "clipDrop" et "drop"
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local ServerScriptService = game:GetService("ServerScriptService")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Balance = require(Shared:WaitForChild("Balance"))
local CityData = require(Shared:WaitForChild("City"))
local Fields = require(Shared:WaitForChild("Fields"))
local Sky = require(Shared:WaitForChild("Sky"))
local SkyFolk = require(Shared:WaitForChild("SkyFolk"))
local Server = ServerScriptService:WaitForChild("Server")
local Health = require(Server:WaitForChild("Health"))
local Monsters = require(Server:WaitForChild("Monsters"))

local set = Balance.grumble
-- Son heure passée, il finit le combat : il reste tant qu'on l'a blessé il y a moins de tant de secondes
local FIGHTING = 10

local Grumble = {}

-- Cette méthode permet de donner à un joueur qui arrive l'attente entière avant sa première visite.
function Grumble.setup(player)
	player.grumble = {
		-- Secondes à jouer dans la cité avant qu'il ne se pose, annonce comprise
		wait = set.every,
		-- Page qu'il a choisie, et instant où il s'y pose ; nil : il n'est pas annoncé
		page = nil :: string?,
		landsAt = nil :: number?,
		-- Page où il est posé, et instant où il voudra repartir ; nil : il n'est pas là. Lu par Monsters, Paving et l'écran
		landed = nil :: string?,
		leavesAt = 0,
	}
end

-- Cette méthode permet d'annoncer ce qu'il fait à son joueur.
local function announce(sim, player, act: string, seconds: number?)
	local field = Fields.find(player.grumble.page) :: Fields.Field
	sim:emit({
		type = "grumble",
		playerId = player.id,
		act = act,
		page = field.id,
		x = field.x,
		z = field.z,
		seconds = seconds,
	})
end

-- Cette méthode permet de clore sa visite : il reviendra après une attente entière.
local function close(player)
	local own = player.grumble
	own.wait, own.page, own.landsAt, own.landed = set.every, nil, nil, nil
end

-- Cette méthode permet de tenir compte de sa mort, annoncée par la partie (Sim:emit).
function Grumble.notify(sim, player, event)
	if event.type == "pop" and event.monster == SkyFolk.GRUMBLE and player.grumble.landed then
		announce(sim, player, "beaten")
		close(player)
	end
end

-- Cette méthode permet de connaître les secondes de jeu qui restent avant sa venue, à enregistrer ; annoncé ou posé, il reviendra tout de suite.
function Grumble.left(player): number
	return if player.grumble.page then 0 else math.ceil(player.grumble.wait)
end

-- Cette méthode permet de faire vivre ses visites pendant `dt` secondes. Le temps ne compte que pour qui joue dans la cité : debout, chez lui là-haut, et qui a
-- bougé ou peint il y a peu. Une fois annoncé, il se pose à l'heure dite, où que soit son joueur.
function Grumble.step(sim, player, dt: number)
	if not Sky.isOn() then
		return
	end
	local own = player.grumble
	if own.landed then
		local monster = Monsters.boss(player, own.landed)
		local isFought = monster ~= nil and sim.now - (monster.hurtAt or -math.huge) < FIGHTING
		if sim.now >= own.leavesAt and not isFought then
			Monsters.sendAway(sim, player, own.landed)
			announce(sim, player, "gone")
			close(player)
		end
		return
	elseif own.landsAt then
		if sim.now >= own.landsAt then
			own.landed, own.landsAt, own.leavesAt = own.page, nil, sim.now + set.stays
			announce(sim, player, "land", set.stays)
		end
		return
	end
	local isHere = Sky.covers(player.x, player.z)
		and CityData.allows(player.city, player.x, player.z)
		and player.zones[Sky.ID] == true
		and not Health.isDown(player)
		and Monsters.areOpen(player)
		and Monsters.isPlaying(sim, player)
	if not isHere then
		return
	end
	own.wait = math.max(own.wait - dt, 0)
	if own.wait <= set.warn then
		own.page = if CityData.isDone(player.city, "castle") then "roof" else "court"
		own.landsAt = sim.now + set.warn
		announce(sim, player, "warn", set.warn)
	end
end

return table.freeze(Grumble)
