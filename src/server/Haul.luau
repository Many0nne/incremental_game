-- Ce que les quêtes de Loopy (shared/SkyFolk) demandent de savoir d'un joueur dans la cité : a-t-il atteint la cour, et a-t-il porté des pots pleins de l'île
-- d'arrivée au château par la route, sans tomber. Règles pures, sans service Roblox ; réglages dans Balance.haul.
--
-- Événement "haul", pour son joueur seul : une livraison réussie ; `ink`, ce qu'il lui reste en arrivant.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local ServerScriptService = game:GetService("ServerScriptService")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Balance = require(Shared:WaitForChild("Balance"))
local Sky = require(Shared:WaitForChild("Sky"))
local Server = ServerScriptService:WaitForChild("Server")
local Health = require(Server:WaitForChild("Health"))
local Wallet = require(Server:WaitForChild("Wallet"))

local set = Balance.haul
-- D'où l'on part, et où l'on arrive (Sky.ISLANDS)
local FROM, TO = "skyTown", "skyCastle"

local Haul = {}

-- Cette méthode permet de donner à un joueur qui arrive ce que suit ce module.
function Haul.setup(player)
	-- 1 dès qu'il a mis le pied sur l'île du château, ou s'il y a un étage fini (Quests, `stat`) ; enregistré. Jamais l'encre versée : le panneau d'essai en
	-- donne d'avance (TrialStart), et la quête qui apprend la route se réussirait sans bouger
	player.courtSeen = 0
	-- Parti de l'île d'arrivée pots pleins, et pas encore tombé
	player.isHauling = false
end

-- Cette méthode permet de suivre un joueur à chaque pas : pots pleins en quittant l'île, encore à moitié au château. Une chute, un KO ou un vol annule tout.
function Haul.step(sim, player)
	local island = Sky.islandAt(player.x, player.z)
	if island == TO or player.city.castle.floors > 0 then
		player.courtSeen = 1
	end
	local isCarried = player.paving.rideUntil ~= nil or sim.now < player.flyingUntil
	if Health.isDown(player) or isCarried or not Sky.covers(player.x, player.z) then
		player.isHauling = false
	elseif island == FROM then
		player.isHauling = player.wallet.Ink >= Wallet.capacity(player.wallet) * set.full
	elseif island == TO and player.isHauling then
		player.isHauling = false
		if player.wallet.Ink >= Wallet.capacity(player.wallet) * set.left then
			sim:emit({ type = "haul", playerId = player.id, ink = player.wallet.Ink })
		end
	end
end

return table.freeze(Haul)
