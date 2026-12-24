-- Les îles du ciel, en formes simples (issue #141) : un sol mince, et des nuages qui en cachent le bord et le dessous (ciel.md, « Cacher le dessous des
-- îles »). Du château, le serveur ne bâtit que ce qui porte
-- et ce qui arrête, invisible : chacun a le sien, à moitié blanc ou tout en couleur (client/CastleView).
-- Bâti dans Studio seulement (shared/Sky). Aucun mur : on tombe, un nuage ramène (server/Paving).
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local ServerScriptService = game:GetService("ServerScriptService")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Castle = require(Shared:WaitForChild("Castle"))
local Layout = require(Shared:WaitForChild("Layout"))
local ModelKit = require(Shared:WaitForChild("ModelKit"))
local Sky = require(Shared:WaitForChild("Sky"))
local Here = ServerScriptService:WaitForChild("Server"):WaitForChild("World")
local Build = require(Here:WaitForChild("Build"))

local Islands = {}

local TOP, SIDE = Color3.fromRGB(226, 230, 240), Color3.fromRGB(190, 197, 214)
local CLOUD, SHADE = Color3.fromRGB(255, 255, 255), Color3.fromRGB(222, 233, 248)
-- Épaisseur du sol, et de combien il est rentré sous les nuages ; ce qui porte va jusqu'au vrai bord de l'île, invisible
local THICK, INSET = 1.5, 6
-- Une touffe tous les tant de studs, sur deux rangs en quinconce ; de combien celui du haut dépasse le sol
local GAP, OVER = 14, 2
-- Les touffes du haut sont tirées de tant de studs vers l'île : elles couvrent la tranche de son sol
local LEAN = 3
-- Sous une île, une grosse touffe par carré de ce côté
local BELLY = 46
-- La mer de nuages : à quelle profondeur sous les îles, et combien de touffes en long et en large
local DEEP, SEA_X, SEA_Z = 26, 4, 6

-- Cette méthode permet de poser une touffe de nuage, ovale et sans trait.
local function addTuft(kit, x: number, y: number, z: number, size: Vector3, color: Color3)
	kit:add({ shape = "ball", size = size, at = CFrame.new(x, y, z), color = color, name = "Puff" })
end

-- Cette méthode permet de faire le tour d'une île, `lean` studs en dedans de son bord : `each(x, z, along, index)` à chaque pas, `along` vrai le long
-- d'un bord est ou ouest.
local function goRound(island, shift: number, lean: number, each: (number, number, boolean, number) -> ())
	local index = 0
	for _, isAlongZ in { false, true } do
		local half, across = island.halfX, island.halfZ
		if isAlongZ then
			half, across = across, half
		end
		local count = math.max(math.round(half * 2 / GAP), 2)
		for _, side in { -1, 1 } do
			for step = 0, count - 1 do
				local along = -half + (step + 0.5 + shift) * half * 2 / count
				index += 1
				if isAlongZ then
					each(island.x + side * (across - lean), island.z + along, true, index)
				else
					each(island.x + along, island.z + side * (across - lean), false, index)
				end
			end
		end
	end
end

-- Cette méthode permet de cacher le bord et le dessous d'une île : deux rangs de touffes en quinconce, puis de plus grosses qui pendent dessous.
local function addPuffs(kit, island)
	for rank, shift in { 0, 0.5 } do
		local isHigh = rank == 1
		goRound(
			island,
			shift - 0.25,
			if isHigh then LEAN else 0,
			function(x: number, z: number, isAlongZ: boolean, index: number)
				-- Aucune n'a tout à fait la même taille
				local swell = 1 + 0.18 * math.sin(index * 2.4)
				local long, deep, tall =
					GAP * 1.45 * swell, (if isHigh then 19 else 13) * swell, if isHigh then 9 else 13
				addTuft(
					kit,
					x,
					if isHigh then island.y + OVER - tall / 2 else island.y - 5 - tall / 2,
					z,
					Vector3.new(if isAlongZ then deep else long, tall, if isAlongZ then long else deep),
					if isHigh then CLOUD else SHADE
				)
			end
		)
	end
	local countX = math.max(math.round(island.halfX * 2 / BELLY), 1)
	local countZ = math.max(math.round(island.halfZ * 2 / BELLY), 1)
	local wide, deep = island.halfX * 2 / countX, island.halfZ * 2 / countZ
	for column = 1, countX do
		for row = 1, countZ do
			addTuft(
				kit,
				island.x - island.halfX + (column - 0.5) * wide,
				island.y - 11,
				island.z - island.halfZ + (row - 0.5) * deep,
				Vector3.new(wide * 1.25, 20, deep * 1.25),
				SHADE
			)
		end
	end
end

-- Cette méthode permet d'étaler la mer de nuages : elle ferme la vue sous les îles, sans jamais toucher ce qui y tombe.
local function addSea(kit)
	local area = Sky.AREA
	local wide, deep = (area.maxX - area.minX) / SEA_X, (area.maxZ - area.minZ) / SEA_Z
	for column = 1, SEA_X do
		for row = 1, SEA_Z do
			addTuft(
				kit,
				area.minX + (column - 0.5) * wide,
				Sky.Y - DEEP - 5 * (1 + math.sin(column * 2.1 + row * 1.7)),
				area.minZ + (row - 0.5) * deep,
				Vector3.new(wide * 1.5, 16, deep * 1.5),
				if (column + row) % 2 == 0 then CLOUD else SHADE
			)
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
		addSolid(
			kit,
			"IslandFloor",
			Vector3.new(island.halfX * 2, THICK, island.halfZ * 2),
			CFrame.new(island.x, island.y - THICK / 2, island.z)
		)
		-- Un îlot est trop petit pour rentrer autant
		local inset = math.min(INSET, island.halfX / 3)
		kit:add({
			shape = "box",
			size = Vector3.new((island.halfX - inset) * 2, THICK, (island.halfZ - inset) * 2),
			at = CFrame.new(island.x, island.y - THICK / 2, island.z),
			color = TOP,
			name = "Island",
			-- Vue d'en dessous, la caméra s'y arrête
			collide = true,
		})
		addPuffs(kit, island)
	end
	addSea(kit)
	for id, site in Sky.SITES :: { [string]: any } do
		addSolid(
			kit,
			`Site_{id}`,
			Vector3.new(24, site.body * 2, site.body * 2),
			CFrame.new(site.x, Layout.floorAt(site.x, site.z) + 12, site.z) * ModelKit.UPRIGHT,
			"tube"
		)
	end
	addCastle(kit)
	addVat(kit)
end

return Islands
