-- Les îles du ciel, en formes simples (issue #141) : un plateau gris clair, des boules de nuage dessous. Du château, le serveur ne bâtit que ce qui porte
-- et ce qui arrête, invisible : chacun a le sien, à moitié blanc ou tout en couleur (client/CastleView).
-- Bâti dans Studio seulement (shared/Sky). Aucun mur : on tombe, un nuage ramène (server/Paving).
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local ServerScriptService = game:GetService("ServerScriptService")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Castle = require(Shared:WaitForChild("Castle"))
local ModelKit = require(Shared:WaitForChild("ModelKit"))
local Sky = require(Shared:WaitForChild("Sky"))
local Here = ServerScriptService:WaitForChild("Server"):WaitForChild("World")
local Build = require(Here:WaitForChild("Build"))

local Islands = {}

local TOP, SIDE = Color3.fromRGB(226, 230, 240), Color3.fromRGB(190, 197, 214)
-- Épaisseur d'une île
local THICK = 6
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

-- Cette méthode permet de poser un bloc invisible qui porte ou arrête le joueur : la caméra de Roblox passe au travers.
local function addSolid(kit, name: string, size: Vector3, at: CFrame, form: string?)
	kit:add({
		shape = form or "box",
		size = size,
		at = at,
		color = SIDE,
		transparency = 1,
		collide = true,
		name = name,
	})
end

-- Cette méthode permet de rendre solide le château : gradins, planches des escaliers, murs, façade et tours. La même chose pour tous les joueurs ; le mur
-- au pied d'un escalier pas encore peint, lui, n'est que chez son joueur.
local function addCastle(kit)
	for _, ground in Sky.CASTLE :: { any } do
		if ground.isStep and ground.storey > 0 then
			local tall = ground.y - Sky.Y
			addSolid(
				kit,
				"CastleStep",
				Vector3.new(ground.halfX * 2, tall, ground.halfZ * 2),
				CFrame.new(ground.x, Sky.Y + tall / 2, ground.z)
			)
		elseif not ground.isStep then
			local slope = math.atan(ground.climbX)
			local run = ground.halfX * 2
			local rise = math.abs(ground.climbX) * run
			-- Plein dessous : on n'y entre pas par le côté. La cale monte vers son +Z
			addSolid(
				kit,
				"CastleStairBody",
				Vector3.new(ground.halfZ * 2, rise, run),
				CFrame.new(ground.x, ground.y - 0.2, ground.z)
					* CFrame.Angles(0, if ground.climbX > 0 then math.pi / 2 else -math.pi / 2, 0),
				"wedge"
			)
			addSolid(
				kit,
				"CastleStair",
				Vector3.new(ground.halfX * 2 / math.cos(slope), 0.8, ground.halfZ * 2),
				CFrame.new(ground.x, ground.y, ground.z) * CFrame.Angles(0, 0, slope) * CFrame.new(0, -0.4, 0)
			)
		end
	end
	for _, own in Castle.solids() do
		addSolid(
			kit,
			"CastleWall",
			Vector3.new(own.maxX - own.minX, own.maxY - own.minY, own.maxZ - own.minZ),
			CFrame.new((own.minX + own.maxX) / 2, (own.minY + own.maxY) / 2, (own.minZ + own.maxZ) / 2)
		)
	end
end

-- Cette méthode permet de bâtir toutes les îles du ciel lorsque le monde se construit.
function Islands.build(stage)
	local kit = stage.ground
	for _, island in Sky.ISLANDS do
		Build.terrace(kit, island, island.y - THICK, TOP, SIDE)
		addPuffs(kit, island)
	end
	addCastle(kit)
	addVat(kit)
end

return Islands
