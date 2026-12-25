-- Les îles du ciel (issue #141) : un sol mince, et des nuages qui en cachent le bord et le dessous (ciel.md, « Cacher le dessous des îles »). Ce sont des
-- longs rideaux plats où la même touffe se répète : une face, un appel de dessin, là où chaque touffe en demandait un. Du château, le serveur ne bâtit que ce qui porte
-- et ce qui arrête, invisible : chacun a le sien, à moitié blanc ou tout en couleur (client/CastleView).
-- Bâti dans Studio seulement (shared/Sky). Aucun mur : on tombe, un nuage ramène (server/Paving).
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local ServerScriptService = game:GetService("ServerScriptService")

local Shared = ReplicatedStorage:WaitForChild("Shared")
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
-- Les rideaux d'un bord, l'un derrière l'autre. `wide` : largeur d'une touffe, différente pour chacun, sans quoi le motif se verrait ; `lean` : de combien il
-- rentre vers l'île ; `over` : son haut au-dessus du sol ; `slant` : il se rapproche du bord d'un bout à l'autre, en studs ; `isInner` : on le voit aussi de
-- l'île, il lui faut une face de plus ; `isBig` : seulement autour d'une grande île
local CURTAINS = {
	{ image = "cite/nuage_touffe_a", wide = 22, lean = 4, over = 3.2, slant = 2, isInner = true, isBig = false },
	{ image = "cite/nuage_touffe_b", wide = 17, lean = 1, over = 1.4, slant = -2, isInner = false, isBig = true },
	{ image = "cite/nuage_panse", wide = 28, lean = -1, over = -3, slant = 2, isInner = false, isBig = false },
}
-- Une île plus étroite que tant de studs, de son milieu à son bord, est un rocher ou un îlot
local SMALL = 25
-- Roblox trie les images transparentes selon le milieu de leur pièce, mesuré dans l'axe du regard. La face qu'on voit de l'île est donc le devant d'un bloc qui
-- part de tant de studs vers le large, et celle d'un bord est ou ouest, qu'on longe des yeux, est coupée en tronçons (Sky.SPLIT) : ce qui est sur l'île passe
-- devant elle. Sans cela, un rideau coupait le pied du moulin
local BEHIND = 60
-- Aucun rideau du haut devant le toboggan : tant de studs de chaque côté
local CHUTE = 9
-- Sous une île, un rideau de grosses touffes tous les tant de studs, son haut à tant de studs sous le sol
local BELLY, BELLY_LOW = 74, 4
-- La mer de nuages : un carreau répété sur une seule grande pièce, à tant de studs sous les îles, qui dépasse de l'emprise ; et les grosses touffes qui la
-- bordent, à demi enfoncées
local SEA_LOW, SEA_MORE, TILE = 26, 62, 64
local RIM_WIDE, RIM_BACK, RIM_HIGH = 73, 57, 26
-- Au sud, elle s'arrête sous l'île d'arrivée : du bord, on voit la vraie ville en dessous. Une nappe plus basse que tout comble le vide jusqu'au monde
local SEA_SOUTH = Sky.ISLANDS[1].z + Sky.ISLANDS[1].halfZ - 2
local GULF = { y = -15, south = -337, minX = -520, maxX = 620 }
-- Le dessus de la mer prend plus de lumière que les touffes, dressées : sans cela, ses crêtes se perdent dans le blanc
local SEA_TINT = Color3.fromRGB(226, 229, 236)

-- Cette méthode permet de tendre un rideau : la touffe `image`, large d'environ `wide` studs, répétée un nombre entier de fois sur `long` studs. `at` : le milieu
-- de son bord haut, tourné vers +Z ; `inner` : on le voit aussi de derrière, en tant de tronçons (0 : non).
local function hang(kit, image: string, at: CFrame, long: number, wide: number, inner: number)
	local own = long / math.max(math.round(long / wide), 1)
	local tall = CardModel.measure(image, own)
	-- Cette fonction pose une des deux faces, ou le tronçon `index` des `count` qui la font.
	local function add(face: Enum.NormalId, deep: number, index: number, count: number)
		local span = long / count
		local part = Paper.part("Puff", Vector3.new(span, tall, deep))
		part.CFrame = at
			* CFrame.new(
				(index - (count + 1) / 2) * span,
				-tall / 2,
				if face == Enum.NormalId.Front then deep / 2 else -deep / 2
			)
		local print = Paper.tile(part, face, image, own)
		print.StudsPerTileV = tall
		-- De derrière, la gauche de la face est à droite : chaque tronçon reprend le dessin là où son voisin l'a laissé
		print.OffsetStudsU = (count - index) * span % own
		part.Parent = kit.model
	end
	add(Enum.NormalId.Back, 0.05, 1, 1)
	for index = 1, inner do
		add(Enum.NormalId.Front, BEHIND, index, inner)
	end
end

-- Cette méthode permet de cacher un bord d'une île, vu du dehors : `turn` tourne sa façade. `gap` : là où les rideaux du haut s'ouvrent, { début, fin } le long
-- du bord, vers la droite de qui le regarde.
local function addEdge(kit, island, turn: number, long: number, across: number, gap: { number }?)
	local face = CFrame.new(island.x, island.y, island.z) * CFrame.Angles(0, turn, 0)
	for _, curtain in CURTAINS do
		-- De la route, on voit les côtés d'un îlot par la tranche : ce qui y pendrait ferait des plumes
		local isEdge = island.isStone and turn % math.pi ~= 0 and curtain.over < 0
		if curtain.isBig and island.halfX < SMALL or isEdge then
			continue
		end
		local spans = { { -long, long } }
		if gap and curtain.over > 0 then
			spans = { { -long, gap[1] }, { gap[2], long } }
		end
		for _, span in spans do
			local wide = span[2] - span[1]
			-- Sur un îlot, un écart d'un bout à l'autre se verrait comme un rideau de travers
			local slant = math.atan(curtain.slant * math.min(long / 60, 1) / long)
			hang(
				kit,
				curtain.image,
				face
					* CFrame.new((span[1] + span[2]) / 2, curtain.over, across - curtain.lean)
					* CFrame.Angles(0, slant, 0),
				wide,
				curtain.wide,
				if not curtain.isInner then 0 elseif turn % math.pi == 0 then 1 else Sky.SPLIT[island.id] or 1
			)
		end
	end
end

-- Cette méthode permet de cacher le bord et le dessous d'une île : ses quatre bords, puis de grosses touffes qui pendent dessous.
local function addPuffs(kit, island)
	local slide = Sky.SLIDE.x - island.x
	local gap = if island.id == "skyTown" then { slide - CHUTE, slide + CHUTE } else nil
	addEdge(kit, island, 0, island.halfX, island.halfZ, gap)
	addEdge(kit, island, math.pi, island.halfX, island.halfZ)
	addEdge(kit, island, math.pi / 2, island.halfZ, island.halfX)
	addEdge(kit, island, -math.pi / 2, island.halfZ, island.halfX)
	-- Une seule face, vers le sud : on ne les voit que de la route, ou en tombant d'elle. Un rocher n'a pas de ventre : ses rideaux se touchent presque, et son sol porte le carreau de la mer dessous
	local count = if island.halfX < SMALL then 0 else math.round(island.halfZ * 2 / BELLY)
	for row = 1, count do
		local z = island.z - island.halfZ + (row - 0.5) * island.halfZ * 2 / count
		local at = CFrame.new(island.x, island.y - BELLY_LOW, z)
		hang(kit, "cite/nuage_panse", at, island.halfX * 1.9, 46 - row % 2 * 8, 0)
	end
end

-- Cette méthode permet d'étaler la mer de nuages : elle ferme la vue sous les îles, sans jamais toucher ce qui y tombe.
local function addSea(kit)
	local area, y = Sky.AREA, Sky.Y - SEA_LOW
	local minX, maxX, minZ, maxZ = area.minX - SEA_MORE, area.maxX + SEA_MORE, area.minZ - SEA_MORE, SEA_SOUTH
	local sea = kit:add({
		shape = "box",
		size = Vector3.new(maxX - minX, 1, maxZ - minZ),
		at = CFrame.new((minX + maxX) / 2, y - 0.5, (minZ + maxZ) / 2),
		color = TOP,
		name = "Sea",
	})
	Paper.tile(sea, Enum.NormalId.Top, "cite/nuage_mer", TILE).Color3 = SEA_TINT
	Paper.tile(sea, Enum.NormalId.Bottom, "cite/nuage_mer", TILE)
	local gulf = kit:add({
		shape = "box",
		size = Vector3.new(GULF.maxX - GULF.minX, 1, GULF.south - maxZ),
		at = CFrame.new((GULF.minX + GULF.maxX) / 2, GULF.y - 0.5, (GULF.south + maxZ) / 2),
		color = TOP,
		name = "Gulf",
	})
	Paper.tile(gulf, Enum.NormalId.Top, "cite/nuage_mer", TILE).Color3 = SEA_TINT
	-- Des rideaux tournés vers l'intérieur : personne ne les voit de derrière
	for _, rim in
		{
			{ x = (minX + maxX) / 2, z = minZ, turn = 0, long = maxX - minX, high = RIM_HIGH },
			{ x = minX, z = (minZ + maxZ) / 2, turn = math.pi / 2, long = maxZ - minZ, high = RIM_HIGH },
			{ x = maxX, z = (minZ + maxZ) / 2, turn = -math.pi / 2, long = maxZ - minZ, high = RIM_HIGH },
		}
	do
		local at = CFrame.new(rim.x, y + rim.high, rim.z) * CFrame.Angles(0, rim.turn, 0)
		hang(kit, "cite/nuage_panse", at, rim.long, RIM_WIDE, 0)
		-- Un second rideau au nord, là où l'on regarde le plus
		if rim.turn == 0 then
			hang(kit, "cite/nuage_panse", at * CFrame.new(0, -5, 14), rim.long, RIM_BACK, 0)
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
