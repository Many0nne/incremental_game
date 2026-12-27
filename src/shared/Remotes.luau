-- Canaux réseau : créés par le serveur, attendus par le client.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local NAMES = {
	-- Client -> serveur : prêt à recevoir, coup de pinceau (x, z, dirX, dirZ),
	-- demande sur la collection (action, puis ses valeurs : voir Sim:request)
	"Ready",
	"Stroke",
	"Collection",
	-- Achat en Robux : l'article voulu (`id` de Premium ; voir server/Checkout)
	"Store",
	-- Réponse à un personnage : "accept" ou "finish", puis la quête (voir Sim:talk)
	"Talk",
	-- Route peinte dans le ciel : à plat, le numéro, x et z de chaque pastille (voir Paving.pave)
	"Road",
	-- Serveur -> client : dessins modifiés (puis `id` de leur page, voir Fields, celle du joueur ou une autre), décor modifié, puis événements de la
	-- partie (voir Sim:emit) ; "field" : le joueur change de page
	"Drawings",
	"Scenery",
	"Events",
}

local folder: Instance
if RunService:IsServer() then
	folder = Instance.new("Folder")
	folder.Name = "Remotes"
	for _, name in NAMES do
		local remote = Instance.new("RemoteEvent")
		remote.Name = name
		remote.Parent = folder
	end
	folder.Parent = ReplicatedStorage
else
	folder = ReplicatedStorage:WaitForChild("Remotes")
end

local Remotes: { [string]: RemoteEvent } = {}
for _, name in NAMES do
	Remotes[name] = folder:WaitForChild(name) :: RemoteEvent
end

return Remotes
