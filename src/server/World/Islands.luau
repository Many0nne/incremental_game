-- Les îles du ciel (issue #141) : un sol mince, et des nuages qui en cachent le bord et le dessous (ciel.md, « Cacher le dessous des îles »). Ce sont des
-- images à deux faces, fixes : rien à calculer à chaque image (client/CardView n'y touche pas). Du château, le serveur ne bâtit que ce qui porte
-- et ce qui arrête, invisible : chacun a le sien, à moitié blanc ou tout en couleur (client/CastleView).
-- Bâti dans Studio seulement (shared/Sky). Aucun mur : on tombe, un nuage ramène (server/Paving).
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local ServerScriptService = game:GetService("ServerScriptService")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Art = require(Shared:WaitForChild("Art"))
local Castle = require(Shared:WaitForChild("Castle"))
local Layout = require(Shared:WaitForChild("Layout"))
local CardModel = require(Shared:WaitForChild("Models"):WaitForChild("CardModel"))
local ModelKit = require(Shared:WaitForChild("ModelKit"))
local Paper = require(Shared:WaitForChild("Paper"))
local Sky = require(Shared:WaitForChild("Sky"))
local Here = ServerScriptService:WaitForChild("Server"):WaitForChild("World")
local Build = require(Here:WaitForChild("Build"))

local Islands = {}

local TOP, SIDE = Color3.fromRGB(230, 232, 238), Color3.fromRGB(190, 197, 214)
-- Épaisseur du sol, celle de ce qu'on en voit, et de combien il est rentré sous les nuages ; ce qui porte va jusqu'au vrai bord de l'île, invisible. Presque
-- sans tranche : penché au-dessus du bord, on la voyait entre deux touffes
local THICK, SHEET, INSET = 1.5, 0.2, 6
-- Une touffe tous les tant de studs, sur deux rangs en quinconce. `lean` : de combien elle rentre vers l'île ; `over` : son haut au-dessus du sol ;
-- `scale` : part de sa vraie taille
local GAP = 14
local RANKS = {
	{
		images = { "cite/nuage_touffe_a", "cite/nuage_touffe_b" },
		width = 22,
		lean = 3,
		over = 3.2,
		scale = 1,
		shift = -0.25,
	},
	{ images = { "cite/nuage_panse" }, width = 44, lean = 0, over = -3, scale = 0.62, shift = 0.25 },
}
-- Les touffes tournent un peu, d'un côté puis de l'autre. À 23°, une sur deux se voyait par la tranche dès qu'on longeait l'île : une plume, pas un nuage
local TWIST, TWIST_SIDE = 0.18, 0.18
-- Un rocher ou un îlot se regarde surtout de la route, au milieu : ses touffes du nord et du sud tournent d'autant vers elle
local SMALL, TOWARD = 25, 0.6
-- Aucune touffe de côté à moins de tant de studs d'un coin : celles du bord nord ou sud le couvrent, et vue par la tranche, elle y ressemblait à une plume
local CORNER = 10
-- Aucune touffe du haut devant le toboggan : tant de studs de chaque côté
local CHUTE = 9
-- Sous une île, une grosse touffe pend par carré de ce côté, son haut à tant de studs sous le sol
local BELLY, BELLY_LOW = 46, 4
-- La mer de nuages : un carreau répété sur une seule grande pièce, à tant de studs sous les îles, qui dépasse de l'emprise ; et les grosses touffes qui la
-- bordent, à demi enfoncées. Au sud, plus basses : de la ville, elles cacheraient le château
local SEA_LOW, SEA_MORE, TILE = 26, 62, 64
local RIM_GAP, RIM_SCALE, RIM_HIGH, RIM_SOUTH = 56, 1.65, 26, 13
-- Le dessus de la mer prend plus de lumière que les touffes, dressées : sans cela, ses crêtes se perdent dans le blanc
local SEA_TINT = Color3.fromRGB(226, 229, 236)

-- Cette méthode permet de poser une touffe, droite et fixe, visible des deux côtés, ou du sien seulement (`isOneSided`) ; `at` : son milieu. `isFar` : elle ne
-- se voit pas de la ville, le client l'éteint tant qu'il y est (client/SiteView). Chaque face est un appel de dessin.
local function addTuft(
	kit,
	image: string,
	at: CFrame,
	width: number,
	isFlipped: boolean,
	isFar: boolean,
	isOneSided: boolean?
)
	local part =
		CardModel.build({ image = image, at = at, width = width, fixed = true, both = not isOneSided, hangs = true })
	part.Name = if isFar then "FarPuff" else "Puff"
	if isFlipped then
		for _, print in part:GetChildren() do
			local size = Art.size(image)
			Paper.crop(print :: Decal, image, { 0, 0, size.X, size.Y }, true)
		end
	end
	part.Parent = kit.model
end

-- Cette méthode permet de cacher le bord d'une île d'un rang de touffes.
local function addRank(kit, island, rank)
	local index = 0
	local toward = if island.halfX < SMALL then -math.sign(island.x) * TOWARD else 0
	for _, isAlongZ in { false, true } do
		local long, across = island.halfX, island.halfZ
		if isAlongZ then
			long, across = across, long
		end
		if isAlongZ then
			long -= CORNER
		end
		local count = if long > 0 then math.max(math.round(long * 2 / GAP), 2) else 0
		for _, side in { -1, 1 } do
			for step = 1, count do
				index += 1
				local along = -long + (step - 0.5 + rank.shift) * long * 2 / count
				local away = side * (across - rank.lean)
				local x = island.x + (if isAlongZ then away else along)
				local z = island.z + (if isAlongZ then along else away)
				local isChute = not isAlongZ
					and side > 0
					and rank.over > 0
					and island.id == "skyTown"
					and math.abs(x - Sky.SLIDE.x) < CHUTE + rank.width / 2
				if isChute then
					continue
				end
				-- Aucune n'a tout à fait la même taille
				local scale = rank.scale * (1 + 0.16 * math.sin(index * 2.4))
				local image = rank.images[index % #rank.images + 1]
				local tall = CardModel.measure(image, rank.width * scale)
				local swing = if index % 2 == 0 then 1 else -1
				local turn = if isAlongZ then math.pi / 2 + swing * TWIST_SIDE else swing * TWIST + toward
				addTuft(
					kit,
					image,
					CFrame.new(x, island.y + rank.over - tall / 2, z) * CFrame.Angles(0, turn, 0),
					rank.width * scale,
					index % 3 == 0,
					island.id ~= "skyTown"
				)
			end
		end
	end
end

-- Cette méthode permet de cacher le bord et le dessous d'une île : deux rangs de touffes en quinconce, puis de plus grosses qui pendent dessous.
local function addPuffs(kit, island)
	for _, rank in RANKS do
		addRank(kit, island, rank)
	end
	local image = "cite/nuage_panse"
	local countX = math.max(math.round(island.halfX * 2 / BELLY), 1)
	local countZ = math.max(math.round(island.halfZ * 2 / BELLY), 1)
	local wide, deep = island.halfX * 2 / countX, island.halfZ * 2 / countZ
	for column = 1, countX do
		for row = 1, countZ do
			local width = math.min(wide * 1.1, 50)
			addTuft(
				kit,
				image,
				CFrame.new(
					island.x - island.halfX + (column - 0.5) * wide,
					island.y - BELLY_LOW - CardModel.measure(image, width) / 2,
					island.z - island.halfZ + (row - 0.5) * deep
				) * CFrame.Angles(0, if (column + row) % 2 == 0 then TWIST else -TWIST, 0),
				width,
				(column + row) % 3 == 0,
				true
			)
		end
	end
end

-- Cette méthode permet d'étaler la mer de nuages : elle ferme la vue sous les îles, sans jamais toucher ce qui y tombe.
local function addSea(kit)
	local area, y = Sky.AREA, Sky.Y - SEA_LOW
	local minX, maxX, minZ, maxZ =
		area.minX - SEA_MORE, area.maxX + SEA_MORE, area.minZ - SEA_MORE, area.maxZ + SEA_MORE
	local sea = kit:add({
		shape = "box",
		size = Vector3.new(maxX - minX, 1, maxZ - minZ),
		at = CFrame.new((minX + maxX) / 2, y - 0.5, (minZ + maxZ) / 2),
		color = TOP,
		name = "Sea",
	})
	Paper.tile(sea, Enum.NormalId.Top, "cite/nuage_mer", TILE).Color3 = SEA_TINT
	Paper.tile(sea, Enum.NormalId.Bottom, "cite/nuage_mer", TILE)
	local image, width = "cite/nuage_panse", 44 * RIM_SCALE
	local tall = CardModel.measure(image, width)
	local index = 0
	-- Cette fonction borde la mer entre deux coins.
	local function rim(fromX: number, fromZ: number, toX: number, toZ: number, turn: number, high: number)
		local count = math.round((math.abs(toX - fromX) + math.abs(toZ - fromZ)) / RIM_GAP)
		for step = 0, count do
			index += 1
			local part = step / count
			local top = y + high * (0.85 + 0.15 * math.sin(index * 2))
			addTuft(
				kit,
				image,
				CFrame.new(fromX + (toX - fromX) * part, top - tall / 2, fromZ + (toZ - fromZ) * part)
					* CFrame.Angles(0, turn, 0),
				width,
				index % 2 == 0,
				false,
				-- Personne ne la voit de derrière, sauf au sud : la ville
				high ~= RIM_SOUTH
			)
		end
	end
	rim(minX, minZ, maxX, minZ, 0, RIM_HIGH)
	rim(minX, maxZ, maxX, maxZ, 0, RIM_SOUTH)
	rim(minX, minZ, minX, maxZ, 1.05, RIM_HIGH)
	rim(maxX, minZ, maxX, maxZ, -1.05, RIM_HIGH)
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
		local floor = kit:add({
			shape = "box",
			size = Vector3.new((island.halfX - inset) * 2, SHEET, (island.halfZ - inset) * 2),
			at = CFrame.new(island.x, island.y - SHEET / 2, island.z),
			color = TOP,
			name = "Island",
			-- Vue d'en dessous, la caméra s'y arrête
			collide = true,
		})
		Paper.tile(floor, Enum.NormalId.Bottom, "cite/nuage_mer", TILE)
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
