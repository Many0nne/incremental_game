-- The Docks, le port : les conteneurs et leur escalier, le plancher des quais, la porte « 3 » et la grue. Les planches en couleur, les bittes et
-- l'eau, propres à chaque joueur, sont au client (QuayView).
-- Squelette : l'habillage (flancs des conteneurs, caisses, bateau, bouées) reste à construire ici, une ligne de données par décor.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local ServerScriptService = game:GetService("ServerScriptService")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Layout = require(Shared:WaitForChild("Layout"))
local ModelKit = require(Shared:WaitForChild("ModelKit"))
local Build = require(ServerScriptService:WaitForChild("Server"):WaitForChild("World"):WaitForChild("Build"))

local Docks = {}

-- Palette de assets/art/vues/ambiance_docks.png
Docks.SOIL = Color3.fromRGB(185, 192, 204)
local STEEL, RED = Color3.fromRGB(142, 151, 173), Color3.fromRGB(255, 51, 85)

-- Cette méthode permet de poser la dalle sombre d'un plancher, celle qui porte et qui fait les fentes entre les planches du client.
local function addDeck(kit, x1: number, x2: number, z1: number, z2: number)
	local tall = Layout.QUAY.y - 0.06
	kit:add({
		shape = "box",
		size = Vector3.new(x2 - x1, tall, z2 - z1),
		at = CFrame.new((x1 + x2) / 2, tall / 2, (z1 + z2) / 2),
		color = ModelKit.INK,
		name = "Deck",
		collide = true,
	})
end

-- Cette méthode permet de bâtir la zone lorsque le serveur démarre ; `terraces` : celles de Layout, par leur nom.
function Docks.build(stage, terraces)
	local kit = stage.ground
	local quay, jetty = Layout.QUAY, Layout.JETTY
	addDeck(kit, quay.minX, quay.maxX, quay.north, quay.south)
	addDeck(kit, jetty.x - jetty.halfWidth, jetty.x + jetty.halfWidth, jetty.north, quay.north)
	Build.terrace(kit, terraces.containers, 0, STEEL, RED)
	Build.terrace(kit, terraces.stairsTop, 0, STEEL, RED)
	Build.stairs(kit, terraces.stairs, Layout.QUAY.y, Color3.fromRGB(255, 214, 10), STEEL)
	Build.gate(stage)
	Build.landmark(stage, "crane", 0, { { image = "docks/grue", width = 70 } })
end

return Docks
