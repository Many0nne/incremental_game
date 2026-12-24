-- Les îles du ciel, en formes simples (issue #141, étape 1) : un plateau gris clair, des boules de nuage dessous, et le début de route déjà peint.
-- Bâti dans Studio seulement (shared/Sky). Aucun mur : on tombe, un nuage ramène (server/Paving).
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local ServerScriptService = game:GetService("ServerScriptService")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local ModelKit = require(Shared:WaitForChild("ModelKit"))
local Sky = require(Shared:WaitForChild("Sky"))
local Here = ServerScriptService:WaitForChild("Server"):WaitForChild("World")
local Build = require(Here:WaitForChild("Build"))

local Islands = {}

local TOP, SIDE = Color3.fromRGB(226, 230, 240), Color3.fromRGB(190, 197, 214)
-- Épaisseur d'une île, et de la route
local THICK, THIN = 6, 0.8
-- Une boule de nuage tous les tant de studs, sous le bord
local PUFF = 17

-- Cette méthode permet de poser les boules de nuage sous le bord d'une île : on voit de loin qu'elle flotte.
local function addPuffs(kit, island)
	for _, side in { -1, 1 } do
		for along = -island.halfX, island.halfX, PUFF do
			kit:add({
				shape = "ball",
				size = Vector3.new(PUFF * 1.3, 11, PUFF * 1.1),
				at = CFrame.new(island.x + along, island.y - 7.5, island.z + side * (island.halfZ - 3)),
				color = TOP,
				name = "Puff",
			})
		end
		for along = -island.halfZ + PUFF, island.halfZ - PUFF, PUFF do
			kit:add({
				shape = "ball",
				size = Vector3.new(PUFF * 1.1, 11, PUFF * 1.3),
				at = CFrame.new(island.x + side * (island.halfX - 3), island.y - 7.5, island.z + along),
				color = TOP,
				name = "Puff",
			})
		end
	end
end

-- Cette méthode permet de poser la cuve de l'île de départ, sur un disque doré comme ce qui s'utilise.
local function addVat(kit)
	local vat = Sky.VAT
	Build.disc(kit, vat.x, vat.z, vat.radius, ModelKit.GOLD, "SkyVatDisc")
	for _, piece in { { 3.4, 6, SIDE }, { 3.8, 0.8, ModelKit.GOLD } } do
		local wide, tall = piece[1] :: number, piece[2] :: number
		kit:add({
			shape = "tube",
			size = Vector3.new(tall, wide * 2, wide * 2),
			at = CFrame.new(vat.x, Sky.Y + (if tall > 1 then 3 else 6.2), vat.z) * ModelKit.UPRIGHT,
			color = piece[3] :: Color3,
			outline = 0.2,
			name = "SkyVat",
			collide = true,
		})
	end
end

-- Cette méthode permet de bâtir toutes les îles du ciel lorsque le monde se construit.
function Islands.build(stage)
	local kit = stage.ground
	for _, island in Sky.ISLANDS do
		if island.isPaint then
			-- Le début de la route : la même épaisseur et la même couleur que celle qu'on va peindre
			kit:add({
				shape = "box",
				size = Vector3.new(island.halfX * 2, THIN, island.halfZ * 2),
				at = CFrame.new(island.x, island.y - THIN / 2, island.z),
				color = ModelKit.PAINTS[1],
				name = "RoadStub",
				collide = true,
			})
		else
			Build.terrace(kit, island, island.y - THICK, TOP, SIDE)
			addPuffs(kit, island)
		end
	end
	addVat(kit)
end

return Islands
