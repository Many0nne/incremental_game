-- Canaux réseau : créés par le serveur, attendus par le client.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local NAMES = {
	-- Client -> serveur : prêt à recevoir, coup de pinceau (x, z, dirX, dirZ), retour au champ,
	-- demande sur la collection (action, puis ses valeurs : voir Sim:request)
	"Ready",
	"Stroke",
	"Bookmark",
	"Collection",
	-- Réponse à un personnage : "accept" ou "finish", puis la quête (voir Sim:talk)
	"Talk",
	-- Serveur -> client : dessins modifiés (puis `id` de leur page, voir Fields ; tous ses dessins quand le joueur en change), décor modifié, puis événements de la partie (voir Sim:emit)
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
