-- Le château du ciel, chez son seul joueur (docs/design/ciel.md, partie 2) : des volumes simples, et des images à plat pour le dessin des marches, le visage
-- endormi, les toits, le bonnet et les meubles. Un étage peint est en couleur, les autres sont blancs, au trait. La couleur monte sur la marche que l'on
-- peint, la troupe y grimpe ; pleine, l'étage devient vrai : la
-- couleur court sur son sol et ses murs, son escalier se déplie, une fois. En chemin, chaque voyage montre du neuf : les marches de l'escalier, encore à
-- plat, se colorent une à une, et deux paliers habillent la salle (Castle.stage). L'encre qui reste à verser est sur une pancarte, au bord de la marche.
-- Ce qui porte et ce qui arrête est au serveur (World/Islands), sauf le mur au pied d'un escalier pas encore peint. Places et effacement devant la
-- caméra : shared/Castle.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Art = require(Shared:WaitForChild("Art"))
local Balance = require(Shared:WaitForChild("Balance"))
local Castle = require(Shared:WaitForChild("Castle"))
local City = require(Shared:WaitForChild("City"))
local CloudShop = require(Shared:WaitForChild("CloudShop"))
local CardModel = require(Shared:WaitForChild("Models"):WaitForChild("CardModel"))
local ModelKit = require(Shared:WaitForChild("ModelKit"))
local Paper = require(Shared:WaitForChild("Paper"))
local Sky = require(Shared:WaitForChild("Sky"))

local Audio = require(script.Parent:WaitForChild("Audio"))
local Effects = require(script.Parent:WaitForChild("Effects"))
local GearView = require(script.Parent:WaitForChild("GearView"))
local InkSign = require(script.Parent:WaitForChild("InkSign"))
local LiftView = require(script.Parent:WaitForChild("LiftView"))
local RoofView = require(script.Parent:WaitForChild("RoofView"))
local TroopView = require(script.Parent:WaitForChild("TroopView"))
local WakeView = require(script.Parent:WaitForChild("WakeView"))

local CastleView = {}
local player = Players.LocalPlayer

local WHITE, INK, GOLD = Color3.fromRGB(250, 250, 252), ModelKit.INK, ModelKit.GOLD
local PLAIN = Color3.new(1, 1, 1)
local WARNING = Color3.fromRGB(255, 120, 90)
-- On ne lit le nom d'une salle que du gradin d'où on la voit bien : de la cour, il passerait derrière les dents
local READ_FAR = 75
-- Trait des volumes, et grosseur des bords d'un escalier au trait
local LINE, BEAM = 0.35, 0.4
-- Le bord de la couleur qui monte : tant de bosses, plus ou moins hautes
local BUMPS, BUMP = 24, 0.7
-- Devant une façade ou une marche, une image est à tant de studs ; un toit de tour, à tant devant son fût
local AHEAD, EAVES = 0.1, 0.4
-- Un toit de tour se tourne vers la caméra par pas de tant de radians
local TURN = math.rad(0.5)
-- Part du chemin que fait la couleur montrée vers la vraie, par seconde
local PACE = 7
-- Marches d'un escalier
local STEPS = 12
-- Le moment où l'étage devient vrai : la couleur court sur le sol, puis l'escalier se déplie marche après marche, puis on passe
local SWEEP, UNFOLD_AT, UNFOLD_GAP, UNFOLD, OPEN_AT = 0.6, 0.35, 0.06, 0.28, 1.15
-- La troupe reste sur la marche finie tant de secondes ; sans coup de pinceau, elle descend du mur au bout de tant d'autres
local CHEER, IDLE = 1.8, 0.9
-- Un mot au plus tous les tant de secondes quand les pots sont vides
local DRY_EVERY = 2.5
-- La fenêtre d'un étage, avant et après son premier palier ; hauteur du bas des murs qui se colore alors
local GLASS, GLOW, BAND = Color3.fromRGB(150, 208, 255), Color3.fromRGB(255, 205, 60), 7
-- Hauteur de la pancarte au-dessus du bord de la marche
local SIGN_LIFT = 3.4
-- Une image qui va servir est déjà là, presque invisible : sans cela, elle arrivait floue au moment de la fête
local READY = 0.985
-- Vu de la ville, ses traits grossissent encore de tant de studs, et sa silhouette est cernée d'un vrai contour, que la brume ne pâlit pas : blanc sur un ciel
-- clair, on ne le remarquait pas. Le contour redessine tout ce qu'il cerne : seulement ces pièces-là
local BOLD, OUTLINED = 2.4, { front = true, tower = true, cap = true, back = true }
-- La page de la terrasse s'efface pour qui est à moins de tant de studs de sa marche, plus bas, caméra au nord
local PAGE_NEAR = 40
-- L'avion du hangar : papier à lignes bleues, dessous gris, roues rouges, comme celui de Loopy (personnages/loopy)
local RULE, UNDER, WHEEL = Color3.fromRGB(120, 180, 236), Color3.fromRGB(200, 210, 228), Color3.fromRGB(255, 61, 92)
-- Un meuble surgit en tant de secondes, un peu trop grand d'abord
local POP = 0.45

local folder = Instance.new("Folder")
folder.Name = "Castle"
-- Ce qui fait sa silhouette, et son contour
local bulk = Instance.new("Model")
bulk.Name = "Bulk"
bulk.Parent = folder
local edge = Instance.new("Highlight")
edge.FillTransparency, edge.OutlineTransparency, edge.OutlineColor = 1, 0.15, INK
edge.DepthMode = Enum.HighlightDepthMode.Occluded
edge.Enabled = false
edge.Parent = bulk

local clock = 0
-- [nom d'une pièce] = { piece, model, roof : son effacement, bodies : ce qui prend sa couleur, tint, steps : marches d'un escalier, look : son allure }
local views: { [string]: any } = {}
-- Le mur au pied de chaque escalier fermé, par étage
local blockers: { [number]: Part } = {}
-- La couleur qui monte : ses panneaux ({ part, print }), les bosses de son bord, l'étage en cours, la part montrée
local paint = { storey = 0, sheets = {}, bumps = {}, shown = 0, goal = 0 }
-- Ce qui est écrit sur chaque marche peinte : { gui, name, number } ; et la pancarte de l'étage en cours
local signs: { [number]: any } = {}
local inkSign: any = nil
-- Palier montré de l'étage en cours, et marches de son escalier déjà en couleur
local stage, treads = 0, 0
-- L'étage qui devient vrai : { storey, age, unfolded }
local party: any = nil
local state: City.State = City.new()
local known: string? = nil
-- Après un départ d'essai, tout se pose sans fête jusqu'à cet instant : l'annonce arrive avant la nouvelle cité, ou après, selon les fois
local quietUntil = 0
local QUIET = 2
-- Combien de fois plus grand il est montré (Castle.swell), et l'écart à partir duquel on le retaille
local swell = 1
local NOTCH = 0.01
-- Étages montrés comme peints ; nil : rien de connu, tout se pose sans fête
local floors: number? = nil
local lastPaintAt, nextDry, nextDrop = -math.huge, 0, 0
-- La marche où la troupe grimpe, si c'est nous qui l'y avons envoyée
local ownWall: any = nil
-- Le château a les yeux ouverts : tout est peint, et son réveil a commencé
local isAwake = false
-- Le meuble qui surgit : { view, age }
local popping: any = nil

-- Cette méthode permet de donner le milieu et la taille d'une boîte.
local function shape(own: Castle.Box): (Vector3, Vector3)
	return Vector3.new((own.minX + own.maxX) / 2, (own.minY + own.maxY) / 2, (own.minZ + own.maxZ) / 2),
		Vector3.new(own.maxX - own.minX, own.maxY - own.minY, own.maxZ - own.minZ)
end

-- Cette méthode permet de connaître la couleur d'une pièce peinte : franche sur la marche, plus claire au sol et sur les murs.
local function tintOf(piece: Castle.Piece): Color3
	local tint = Castle.TINTS[piece.storey]
	return if piece.kind == "step"
		then tint:Lerp(WHITE, 0.5)
		elseif piece.kind == "stair" then tint
		else tint:Lerp(WHITE, 0.3)
end

-- Cette méthode permet d'ajouter un volume cerné d'un trait ; renvoie sa pièce.
local function block(kit, name: string, size: Vector3, at: CFrame, color: Color3, form: string?, line: number?): Part
	return kit:add({
		shape = form or "box",
		size = size,
		at = at,
		color = color,
		outline = line or LINE,
		name = name,
	})
end

-- Cette méthode permet de tenir prête l'image en couleur d'une pièce encore au trait, une fois son étage bien avancé.
local function stand(part: BasePart, face: Enum.NormalId, name: string, isFlipped: boolean?)
	local spare = CardModel.print(part, face, name, nil, 0)
	spare.Transparency = READY
	if isFlipped then
		local size = Art.size(name)
		Paper.crop(spare, name, { 0, 0, size.X, size.Y }, true)
	end
end

-- Cette méthode permet de coller un morceau d'image face au sud, son milieu en `at` ; il s'efface et grandit avec sa pièce du château.
local function stick(
	kit,
	name: string,
	rect: { number }?,
	at: Vector3,
	wide: number,
	tall: number,
	isFlipped: boolean?
): Decal
	local part = Paper.part("Print", Vector3.new(wide, tall, 0.05))
	part.CFrame = CFrame.new(at)
	local print = CardModel.print(part, Enum.NormalId.Back, name)
	if rect then
		Paper.crop(print, name, rect, isFlipped)
	end
	part.Parent = kit.model
	return print
end

-- Cette méthode permet de bâtir la façade : deux pans, un linteau au-dessus de la porte, et son visage, qui dort tant que tout n'est pas peint. Renvoie ses
-- paupières : elles ont la couleur du mur.
local function buildFront(kit, own: Castle.Box, color: Color3, bodies: { Part }): { Decal }
	local middle, size = shape(own)
	local wide = (size.X - Castle.DOOR * 2) / 2
	for _, side in { -1, 1 } do
		table.insert(
			bodies,
			block(
				kit,
				"Front",
				Vector3.new(wide, size.Y, size.Z),
				CFrame.new(side * (Castle.DOOR + wide / 2), middle.Y, middle.Z),
				color
			)
		)
	end
	local over = size.Y - Castle.LINTEL
	table.insert(
		bodies,
		block(
			kit,
			"Lintel",
			Vector3.new(Castle.DOOR * 2, over, size.Z),
			CFrame.new(0, own.maxY - over / 2, middle.Z),
			color
		)
	)
	local lids = {}
	-- Cette fonction colle un morceau du visage, du côté `side` ; 0 : au milieu.
	local function add(piece, side: number): Decal
		local at = Vector3.new(side * piece.x, own.minY + piece.y - piece.size[2] / 2, own.maxZ + AHEAD)
		return stick(kit, "chateau/visage", piece.rect, at, piece.size[1], piece.size[2], side > 0)
	end
	local face = Castle.FACE
	for _, side in { -1, 1 } do
		local eye = add(if isAwake then face.awake else face.asleep, side)
		if not isAwake then
			eye.Color3 = color
			table.insert(lids, eye)
		end
		add(face.cheek, side)
	end
	add(if isAwake then face.awakeTeeth else face.asleepTeeth, 0)
	return lids
end

-- Cette méthode permet de bâtir une tour : un fût rond, et l'image de son toit, que `turnRoofs` tourne vers la caméra. Renvoie ce toit.
local function buildTower(
	kit,
	piece: Castle.Piece,
	color: Color3,
	bodies: { Part },
	isReal: boolean,
	isNear: boolean
): any
	local own, roof = piece.box, Castle.ROOF
	local middle, size = shape(own)
	local foot = own.maxY - roof.under
	local tall = foot + roof.sunk - own.minY
	table.insert(
		bodies,
		block(
			kit,
			"Tower",
			Vector3.new(tall, size.X, size.Z),
			CFrame.new(middle.X, own.minY + tall / 2, middle.Z) * ModelKit.UPRIGHT,
			color,
			"tube"
		)
	)
	local card = Paper.part("Roof", Vector3.new(roof.width, roof.tall, 0.05))
	local name = if isReal then "chateau/toit_rempli" else "chateau/toit_trait"
	local print = CardModel.print(card, Enum.NormalId.Back, name)
	if piece.side < 0 then
		Paper.crop(print, name, { 0, 0, 512, 592 }, true)
	end
	if isNear then
		stand(card, Enum.NormalId.Back, "chateau/toit_rempli", piece.side < 0)
	end
	card.Parent = kit.model
	return {
		part = card,
		print = print,
		at = Vector3.new(middle.X, foot + roof.tall / 2, middle.Z),
		swell = 0,
		turn = 0,
	}
end

-- Cette méthode permet de bâtir la tour du fond, sa fenêtre ronde et le bonnet de nuit qui la coiffe.
local function buildCap(kit, own: Castle.Box, color: Color3, bodies: { Part }, isReal: boolean, isNear: boolean)
	local middle, size = shape(own)
	local hat = Castle.HAT
	table.insert(bodies, block(kit, "Cap", size, CFrame.new(middle), color))
	kit:add({
		shape = "tube",
		size = Vector3.new(0.4, hat.radius * 2, hat.radius * 2),
		at = CFrame.new(middle.X, own.minY + hat.window, own.maxZ + 0.1) * ModelKit.FORWARD,
		color = if isReal then GLOW else GLASS,
		outline = 0.3,
		name = "Window",
	})
	stick(
		kit,
		if isReal then "chateau/bonnet_rempli" else "chateau/bonnet_trait",
		nil,
		Vector3.new(hat.x, own.minY + hat.y + hat.tall / 2, own.maxZ + EAVES),
		hat.width,
		hat.tall
	)
	if isNear then
		stand(kit.model:FindFirstChild("Print"), Enum.NormalId.Back, "chateau/bonnet_rempli")
	end
end

-- Cette méthode permet de bâtir un pan de mur de côté, percé d'une fenêtre ronde.
local function buildWall(kit, piece: Castle.Piece, color: Color3, bodies: { Part }, done: number)
	local middle, size = shape(piece.box)
	table.insert(bodies, block(kit, "Wall", size, CFrame.new(middle), color))
	if piece.kind == "wall" then
		kit:add({
			shape = "tube",
			size = Vector3.new(size.X + 0.3, 7, 7),
			at = CFrame.new(middle.X, piece.box.maxY - 6.5, middle.Z),
			color = if done > 0 then GLOW else GLASS,
			outline = 0.3,
			name = "Window",
		})
		if done == 1 then
			-- Premier palier : le bas du mur, au-dessus du sol de la salle
			kit:add({
				shape = "box",
				size = Vector3.new(size.X + 0.3, BAND, size.Z),
				at = CFrame.new(middle.X, piece.box.maxY - 16 + BAND / 2, middle.Z),
				color = tintOf(piece),
				name = "Band",
			})
		end
	end
end

-- Cette méthode permet de bâtir un escalier : ses marches s'il est peint, prêtes à se déplier ; sinon son dessin, à plat là où il servira.
local function buildStair(kit, piece: Castle.Piece, isReal: boolean, color: Color3, colored: number): { any }
	local own = piece.box
	local middle, size = shape(own)
	local run = size.X / STEPS
	local steps = {}
	for index = 1, STEPS do
		local x = middle.X + piece.side * (-size.X / 2 + run * (index - 0.5))
		if isReal then
			local tall = size.Y * index / STEPS
			local from = #kit.pieces
			block(
				kit,
				"Step",
				Vector3.new(run, tall, size.Z),
				CFrame.new(x, own.minY + tall / 2, middle.Z),
				if index % 2 == 0 then color else color:Lerp(WHITE, 0.4),
				nil,
				0.15
			)
			local pieces = {}
			for at = from + 1, #kit.pieces do
				table.insert(pieces, { piece = kit.pieces[at], size = kit.pieces[at].size })
			end
			steps[index] = { x = x, low = own.minY, z = middle.Z, tall = tall, pieces = pieces }
		else
			kit:add({
				shape = "box",
				size = Vector3.new(0.25, 0.08, size.Z),
				at = CFrame.new(x + piece.side * run / 2, own.minY + 0.05, middle.Z),
				color = INK,
				name = "Rung",
			})
			if index <= colored then
				kit:add({
					shape = "box",
					size = Vector3.new(run, 0.07, size.Z),
					at = CFrame.new(x, own.minY + 0.03, middle.Z),
					color = if index % 2 == 0 then tintOf(piece) else tintOf(piece):Lerp(WHITE, 0.4),
					name = "Tread",
				})
			end
		end
	end
	if not isReal then
		kit:add({
			shape = "box",
			size = Vector3.new(size.X, 0.06, size.Z),
			at = CFrame.new(middle.X, own.minY + 0.02, middle.Z),
			color = WHITE,
			name = "Drawn",
		})
		for _, z in { own.minZ + 0.2, own.maxZ } do
			kit:add({
				shape = "box",
				size = Vector3.new(size.X, 0.1, BEAM),
				at = CFrame.new(middle.X, own.minY + 0.05, z),
				color = INK,
				name = "Rail",
			})
		end
	end
	return steps
end

-- Cette méthode permet de poser l'avion en papier du hangar, nez vers la salle ; `isDrawn` : encore au trait.
local function buildPlane(kit, at: CFrame, side: number, isDrawn: boolean)
	-- Cette fonction choisit la couleur d'une pièce : blanche tant qu'elle n'est qu'au trait.
	local function tint(color: Color3): Color3
		return if isDrawn then WHITE else color
	end
	local plane = at * CFrame.new(0, 3.4, 0) * CFrame.Angles(0, side * math.rad(60), 0)
	for _, way in { -1, 1 } do
		local wing = plane * CFrame.Angles(0, 0, way * math.rad(14)) * CFrame.new(way * 2.6, 0, 0)
		block(kit, "Wing", Vector3.new(5, 0.4, 7), wing, WHITE, nil, 0.24)
		-- Les lignes de la feuille de cahier où il est plié
		for line = -2, 2 do
			kit:add({
				shape = "box",
				size = Vector3.new(4.9, 0.06, 0.16),
				at = wing * CFrame.new(0, 0.21, line * 1.25),
				color = tint(RULE),
				name = "Rule",
			})
		end
		block(
			kit,
			"Wheel",
			Vector3.new(0.6, 1.5, 1.5),
			at * CFrame.new(0, 0.95, 0) * CFrame.Angles(0, side * math.rad(60), 0) * CFrame.new(way * 1.2, 0, 1.6),
			tint(WHEEL),
			"tube",
			0.2
		)
	end
	block(kit, "Keel", Vector3.new(0.6, 2.4, 9), plane * CFrame.new(0, -0.8, -0.6), tint(UNDER), nil, 0.24)
	block(kit, "Nose", Vector3.new(0.9, 0.9, 1.4), plane * CFrame.new(0, -0.1, -5.2), tint(WHEEL), "ball", 0.2)
end

-- Cette méthode permet de donner du volume au lit : son matelas, derrière l'image, et l'étagère au-dessus, où l'on n'arrive qu'en rebondissant.
local function buildBed(kit, isDrawn: boolean)
	local at, bed, tint = CFrame.new(Castle.bed()), Castle.BED, Castle.TINTS[4]
	block(
		kit,
		"Mattress",
		Vector3.new(bed.halfX * 2 - 0.6, 1.5, bed.halfZ * 2),
		at * CFrame.new(0, 1.7, -bed.halfZ - 0.2),
		if isDrawn then WHITE else tint:Lerp(WHITE, 0.55),
		nil,
		0.2
	)
	block(
		kit,
		"Shelf",
		Vector3.new(5, 0.5, 6),
		at * CFrame.new(-6, bed.shelf - 0.25, 0),
		if isDrawn then WHITE else Color3.fromRGB(184, 115, 58),
		nil,
		0.2
	)
end

-- Cette méthode permet de meubler une salle : ce qu'on y découvre en montant, au trait dès le second palier (`isDrawn`).
local function buildGoods(kit, piece: Castle.Piece, isDrawn: boolean)
	local own = piece.box
	local middle = shape(own)
	local goods = Castle.GOODS[piece.storey]
	if piece.storey == 1 then
		buildPlane(kit, CFrame.new(middle.X, own.minY, middle.Z), piece.side, isDrawn)
	elseif piece.storey == 4 then
		buildBed(kit, isDrawn)
	end
	if goods then
		-- Une carte à deux faces : en redescendant, on la voit de dos
		local name = goods.image .. (if isDrawn then "_trait" else "_rempli")
		local tall, lift = CardModel.measure(name, goods.width)
		stick(kit, name, nil, Vector3.new(middle.X, own.minY + lift, middle.Z), goods.width, tall)
		local card = kit.model:FindFirstChild("Print")
		if piece.storey == CloudShop.STOREY then
			-- Derrière son comptoir, tourné comme lui
			card.CFrame *= CFrame.Angles(0, math.rad(CloudShop.PLACE.turn), 0)
		end
		CardModel.print(card, Enum.NormalId.Front, name)
		if isDrawn then
			stand(card, Enum.NormalId.Back, goods.image .. "_rempli")
		end
	end
end

-- Cette méthode permet de placer une boîte de la couleur qui monte, à la taille où le château est montré.
local function put(part: Part, size: Vector3, at: Vector3)
	part.Size = size * swell
	part.CFrame = CFrame.new(Castle.place(at, swell))
end

-- Cette méthode permet de noter la vraie taille et la vraie place de tout ce qui fait une pièce, quand elle vient d'être bâtie.
local function measure(view)
	local list = {}
	for _, part in view.model:GetChildren() do
		-- Le toit d'une tour a sa propre place (turnRoofs)
		if part:IsA("BasePart") and part.Name ~= "Roof" then
			-- L'échelle d'un contour est la sienne ; celle d'une sphère suit déjà sa pièce
			local mesh = part:FindFirstChildOfClass("SpecialMesh")
			local own = if mesh and mesh.MeshType == Enum.MeshType.FileMesh then mesh else nil
			local tile = part:FindFirstChildOfClass("Texture")
			table.insert(list, {
				part = part,
				color = part.Color,
				print = part:FindFirstChildWhichIsA("Decal"),
				size = part.Size,
				at = part.CFrame,
				mesh = own,
				scale = own and own.Scale,
				offset = own and own.Offset,
				-- Une image qui se répète a sa taille en studs : elle grandit à part
				tile = tile,
				tileSize = tile and Vector3.new(tile.StudsPerTileU, tile.StudsPerTileV, tile.OffsetStudsV),
			})
		end
	end
	for _, each in list do
		each.dye = if each.print then each.print.Color3 else nil
	end
	view.base, view.swell = list, 1
end

-- Cette méthode permet de donner à une image du château ce qui la teinte à la taille du moment ; `dye` : sa teinte à elle, blanche si elle n'en a pas.
local function dyeAt(dye: Color3): Color3
	return if dye == PLAIN then Castle.warm(swell) else Castle.vivid(dye, swell)
end

-- Cette méthode permet de donner à une pièce la taille `size` fois la sienne, `at` disant où va chacun de ses points.
local function scale(each, size: number, at: (Vector3) -> Vector3)
	each.part.Size = each.size * size
	each.part.CFrame = each.at.Rotation + at(each.at.Position)
	if each.mesh then
		local own, bold = each.size * size, Vector3.one * BOLD * math.max(swell - 1, 0)
		local more = Vector3.new((own.X + bold.X) / own.X, (own.Y + bold.Y) / own.Y, (own.Z + bold.Z) / own.Z)
		each.mesh.Scale, each.mesh.Offset = each.scale * size * more, each.offset * size * more
	end
	if each.tile then
		local own = each.tileSize * size
		each.tile.StudsPerTileU, each.tile.StudsPerTileV, each.tile.OffsetStudsV = own.X, own.Y, own.Z
	end
end

-- Cette méthode permet de montrer une pièce à la taille du moment, et ses couleurs à travers la brume ; déjà à cette taille, elle n'y touche pas.
local function stretch(view)
	if view.swell == swell then
		return
	end
	view.swell = swell
	for _, each in view.base do
		each.part.Color = Castle.vivid(each.color, swell)
		if each.print then
			each.print.Color3 = dyeAt(each.dye)
		end
		scale(each, swell, function(at: Vector3): Vector3
			return Castle.place(at, swell)
		end)
	end
end

-- Cette méthode permet de tourner le toit des tours vers la caméra, autour de leur fût ; déjà bien tournés, elle n'y touche pas.
local function turnRoofs()
	local eye = workspace.CurrentCamera.CFrame.Position
	for _, view in views do
		local roof = view.top
		if roof then
			local at = Castle.place(roof.at, swell)
			local turn = math.atan2(eye.X - at.X, eye.Z - at.Z)
			if roof.swell ~= swell or math.abs(turn - roof.turn) > TURN then
				roof.swell, roof.turn = swell, turn
				roof.print.Color3 = Castle.warm(swell)
				roof.part.Size = Vector3.new(Castle.ROOF.width * swell, Castle.ROOF.tall * swell, 0.05)
				roof.part.CFrame = CFrame.new(at)
					* CFrame.Angles(0, turn, 0)
					* CFrame.new(0, 0, (Castle.TOWER + EAVES) * swell)
			end
		end
	end
end

-- Cette méthode permet d'habiller le devant d'une marche de son dessin, répété sur toute sa largeur : au trait sur du blanc, ou en couleur. Une seule pièce, un
-- seul appel de dessin.
local function buildRiser(kit, piece: Castle.Piece, isReal: boolean)
	local own, wall = piece.box, Castle.WALLS[piece.storey]
	local _, size = shape(own)
	local rise = own.maxY - Sky.gradin(piece.storey - 1).y
	local name = wall.image .. (if isReal then "_rempli" else "_trait")
	local riser = kit:add({
		shape = "box",
		size = Vector3.new(size.X, rise, 0.5),
		at = CFrame.new(0, own.maxY - rise / 2, own.maxZ + 0.2),
		color = if isReal then Castle.TINTS[piece.storey] else WHITE,
		name = "Riser",
	})
	local print = Paper.tile(riser, Enum.NormalId.Back, name, size.X / Castle.TIMES)
	-- Deux salles par image : la hauteur entière, et ce qu'il faut sauter pour arriver à la nôtre
	print.StudsPerTileV = rise * Art.size(name).Y / wall.rect[4]
	print.OffsetStudsV = rise * wall.rect[2] / wall.rect[4]
end

-- Cette méthode permet de rebâtir une pièce du château quand son allure change (Castle.look) ; déjà bonne, elle n'y touche pas. `done`, `colored` : paliers
-- passés, et marches d'escalier en couleur, pour l'étage en cours ; `colored` absent : trop haut encore, son escalier n'est pas dessiné.
local function dress(view, look: string, done: number?, colored: number?)
	local passed, colors = done or 0, colored or -1
	local eyes = view.piece.kind == "front" and isAwake
	if
		view.look == look
		and view.passed == passed
		and view.eyes == eyes
		and (view.piece.kind ~= "stair" or view.colors == colors)
	then
		return
	end
	view.look, view.passed, view.colors, view.eyes = look, passed, colors, eyes
	if view.model then
		view.model:Destroy()
	end
	local piece: Castle.Piece = view.piece
	local own = piece.box
	local kit = ModelKit.new(piece.id)
	local isReal = look == "real"
	local color = if isReal or passed == 2 and piece.kind ~= "step" and piece.kind ~= "front"
		then tintOf(piece)
		else WHITE
	view.bodies, view.steps, view.tint, view.lids, view.top = {}, nil, tintOf(piece), nil, nil
	if piece.kind == "goods" then
		-- La surprise : rien ne l'annonce avant le second palier
		if isReal or passed == 2 then
			buildGoods(kit, piece, not isReal)
		end
	elseif piece.kind == "stair" then
		if isReal or colors >= 0 then
			view.steps = buildStair(kit, piece, isReal, if isReal then color else WHITE, colors)
		end
	elseif piece.kind == "front" then
		view.lids = buildFront(kit, own, color, view.bodies)
	elseif piece.kind == "tower" then
		view.top = buildTower(kit, piece, color, view.bodies, isReal, not isReal and passed >= 1)
	elseif piece.kind == "cap" then
		buildCap(kit, own, color, view.bodies, isReal, not isReal and passed >= 1)
	elseif piece.kind == "step" then
		local middle, size = shape(own)
		table.insert(view.bodies, block(kit, "Floor", size, CFrame.new(middle), color))
		buildRiser(kit, piece, isReal)
	else
		buildWall(kit, piece, color, view.bodies, if isReal then 2 else passed)
	end
	view.model = kit.model
	measure(view)
	stretch(view)
	kit.model.Parent = if OUTLINED[piece.kind] then bulk else folder
	view.roof.isStale = true
end

-- Cette méthode permet de dire, sur sa marche, ce que donne un étage peint ; "" : une salle, et rien de plus.
local function giftOf(storey: number): string
	local entry: any = Balance.city.buildings.castle.floors[storey]
	return if entry.sell then `+{math.round(entry.sell * 100)}% INK PRICE` else ""
end

-- Cette méthode permet de planter la plaque d'un étage peint, au bord de sa marche : son nom, et ce qu'il donne. Même fond et mêmes couleurs que la pancarte qui
-- en disait le prix (InkSign), à la même place.
local function newSign(storey: number)
	local own, plate = Castle.BY_ID[`step{storey}`].box, Castle.PLATE
	local kit = ModelKit.new("CastlePlate")
	local at = CFrame.new(Castle.signX(storey), own.maxY + plate.up, own.maxZ - 0.4)
	local part = kit:add({
		shape = "box",
		size = Vector3.new(plate.wide, plate.tall, 0.3),
		at = at,
		color = INK,
		outline = 0.15,
		lineColor = WHITE,
		name = "CastleSign",
	})
	for _, side in { -1, 1 } do
		kit:add({
			shape = "box",
			size = Vector3.new(0.5, plate.up, 0.3),
			at = at * CFrame.new(side * plate.wide * 0.32, -plate.up / 2, -0.05),
			color = INK,
			name = "Post",
		})
	end
	local gui = Instance.new("SurfaceGui")
	-- La face « Back » regarde vers +Z : le sud, d'où l'on arrive
	gui.Face = Enum.NormalId.Back
	gui.SizingMode = Enum.SurfaceGuiSizingMode.PixelsPerStud
	gui.PixelsPerStud = 40
	gui.LightInfluence = 0
	gui.MaxDistance = READ_FAR + 40
	local labels = {}
	local hasGift = giftOf(storey) ~= ""
	local rows: { { number } } = if hasGift then { { 0.06, 0.46 }, { 0.54, 0.4 } } else { { 0.16, 0.68 }, { 0.9, 0.1 } }
	for index, place in rows do
		local label = Instance.new("TextLabel")
		label.Position, label.Size = UDim2.fromScale(0.05, place[1]), UDim2.fromScale(0.9, place[2])
		label.BackgroundTransparency = 1
		label.Font = Enum.Font.LuckiestGuy
		label.TextScaled = true
		label.TextColor3 = if index == 1 then ModelKit.PAPER else GOLD
		label.Text = ""
		label.Parent = gui
		labels[index] = label
	end
	gui.Parent = part
	return { model = kit.model, gui = gui, name = labels[1], number = labels[2], at = at.Position }
end

-- Cette méthode permet de mettre à jour les plaques : celles des étages peints, et elles seules. De plus loin, le château est montré plus grand : elles ne
-- seraient plus à leur place.
local function writeSigns()
	for storey, sign in signs do
		local isShown = storey <= (floors or 0) and swell == 1
		sign.gui.Enabled = isShown
		sign.model.Parent = if isShown then folder else nil
		sign.name.Text = string.upper(Castle.NAMES[storey])
		sign.number.Text = giftOf(storey)
	end
end

-- Cette méthode permet de tenir la pancarte de l'étage en cours : au bord de sa marche, là où le joueur la lit en peignant ; absent, trop loin ou en
-- pleine fête, elle n'y est pas.
local function stepSign(dt: number, root: BasePart?, top: number)
	local storey, ink = City.next(state, "castle")
	local left: number? = nil
	local at = Vector3.zero
	-- Du gradin d'où on la peint, et de lui seul : vue de plus bas, la pancarte monterait sur l'encre et les pièces de l'écran
	local here = root and Sky.storeyAt(root.Position.X, root.Position.Z)
	if root and storey and ink and not party and here == storey - 1 then
		local own = Castle.BY_ID[`step{storey}`].box
		left = ink - state.castle.spent
		local x = Castle.signAt(storey, workspace.CurrentCamera.CFrame.Position, root.Position)
		at = Vector3.new(x, own.maxY + SIGN_LIFT, own.maxZ)
	end
	InkSign.set(inkSign, dt, at, left, storey and string.upper(Castle.NAMES[storey]), top)
end

-- Cette méthode permet de fermer le pied des escaliers qui mènent à un étage pas encore peint, et d'ouvrir les autres.
local function setBlockers(done: number)
	for storey = 1, Castle.COUNT do
		local part = blockers[storey]
		if storey <= done and part then
			part:Destroy()
			blockers[storey] = nil
		elseif storey > done and not part then
			local middle, size = shape(Castle.BY_ID[`stair{storey}`].box)
			local wall = Instance.new("Part")
			wall.Name = "CastleBlocker"
			-- Du sol jusqu'au-dessus d'un saut depuis l'étage
			wall.Size = size + Vector3.new(0, 14, 0)
			wall.CFrame = CFrame.new(middle + Vector3.new(0, 7, 0))
			wall.Transparency = 1
			wall.Anchored, wall.CanCollide, wall.CanTouch, wall.CanQuery, wall.CastShadow =
				true, true, false, false, false
			wall.Parent = folder
			blockers[storey] = wall
		end
	end
end

-- Cette méthode permet de montrer la couleur qui monte sur la marche en cours : le bas de son dessin, et un bord bosselé comme de la peinture fraîche.
local function drawPaint()
	local storey, part = paint.storey, paint.shown
	local step = Castle.BY_ID[`step{storey}`]
	if not step or part <= 0.002 then
		for _, sheet in paint.sheets do
			sheet.part.Parent = nil
		end
		for _, bump in paint.bumps do
			bump.Parent = nil
		end
		return
	end
	local own, wall = step.box, Castle.WALLS[storey]
	local low, z = Sky.gradin(storey - 1).y, own.maxZ + 0.2 + AHEAD
	local tall, wide = own.maxY - low, (own.maxX - own.minX) / BUMPS
	local high = math.clamp(tall * part, 0.05, tall)
	local name = wall.image .. "_rempli"
	local rect, hidden = wall.rect, 1 - high / tall
	local color, panel = Castle.vivid(Castle.TINTS[storey], swell), (own.maxX - own.minX) / Castle.TIMES
	for index, sheet in paint.sheets do
		sheet.print.Texture = Art.id(name)
		sheet.print.Color3 = Castle.warm(swell)
		Paper.crop(sheet.print, name, { rect[1], rect[2] + rect[4] * hidden, rect[3], rect[4] * (1 - hidden) })
		sheet.part.Color = color
		put(sheet.part, Vector3.new(panel, high, 0.5), Vector3.new(own.minX + (index - 0.5) * panel, low + high / 2, z))
		sheet.part.Parent = folder
	end
	for index, bump in paint.bumps do
		-- Aucune ne dépasse le haut de la marche
		local puff = math.min(BUMP * (0.65 + 0.35 * math.sin(index * 2.4 + storey)), tall - high)
		if puff > 0.1 then
			bump.Color = color
			local x = own.minX + wide * (index - 0.5)
			put(bump, Vector3.new(wide * 1.05, puff * 2, 0.45), Vector3.new(x, low + high, z))
			bump.Parent = folder
		else
			bump.Parent = nil
		end
	end
end

-- Cette méthode permet de situer la hauteur de la couleur sur la marche en cours.
local function levelOf(storey: number): number
	local low = Sky.gradin(storey - 1).y
	return low + (Sky.gradin(storey).y - low) * paint.shown
end

-- Cette méthode permet de dire à la troupe où grimper : le long de la marche, juste sous le bord de la couleur ; finie, elle saute dessus.
local function newWall(storey: number)
	local z = Castle.BY_ID[`step{storey}`].box.maxZ
	local wall = { storey = storey, isDone = false }
	-- Cette méthode permet de situer le n-ième de `count` gribouillis : au bord de la couleur, ou debout sur la marche une fois finie.
	function wall.spot(index: number, count: number): Vector3
		local x = Castle.perch(index, count)
		if wall.isDone then
			return Vector3.new(x, Sky.gradin(storey).y, z - 3)
		end
		return Vector3.new(x, math.max(levelOf(storey) - 2.4, Sky.gradin(storey - 1).y), z + 1.6)
	end
	return wall
end

-- Cette méthode permet de faire redescendre la troupe de la marche, si elle y est encore.
local function leaveWall()
	if ownWall and TroopView.wall == ownWall then
		TroopView.wall = nil
	end
	ownWall = nil
end

-- Cette méthode permet de poser d'un coup l'état du château, sans fête : à l'arrivée, ou quand une autre partie remplace celle-ci.
local function settle(done: number)
	local _, ink = City.next(state, "castle")
	local part = if ink then state.castle.spent / ink else 0
	stage, treads = Castle.stage(part), Castle.treads(part, STEPS)
	floors, party, popping = done, nil, nil
	-- Le réveil, lui, ouvre ses yeux au bon moment
	isAwake = done >= Castle.COUNT and not WakeView.isOn()
	for _, view in views do
		local isNext = view.piece.storey == done + 1
		dress(view, Castle.look(view.piece.storey, done), if isNext then stage else 0, if isNext then treads else nil)
	end
	setBlockers(done)
	leaveWall()
end

-- Cette méthode permet d'habiller l'étage en cours à mesure que l'encre monte : une marche de plus en couleur, un palier passé. Petite joie à chaque
-- palier, un simple tintement à chaque marche.
local function advance(storey: number)
	local newStage, newTreads = Castle.stage(paint.shown), Castle.treads(paint.shown, STEPS)
	if newStage == stage and newTreads == treads then
		return
	end
	local hasStage = newStage > stage
	stage, treads = newStage, newTreads
	for _, view in views do
		if view.piece.storey == storey then
			dress(view, Castle.look(storey, floors or 0), stage, treads)
		end
	end
	if not hasStage then
		Audio.play("double", 0.8 + treads * 0.05)
		return
	end
	Audio.play("buy")
	TroopView.cheer(player.UserId, 0.8)
	local own = Castle.BY_ID[`step{storey}`].box
	for _, side in { -1, 1 } do
		Effects.burst(
			Vector3.new(side * 36, own.maxY + 6, own.maxZ - 6),
			{ Castle.TINTS[storey], GLOW, WHITE },
			10,
			9,
			1.4
		)
	end
end

-- Cette méthode permet de faire surgir du sol le meuble d'un étage qui vient d'être fini.
local function popGoods(dt: number)
	popping.age += dt
	local t = math.min(popping.age / POP, 1)
	-- Il dépasse un peu, puis se pose
	local size = math.max(t + 0.9 * math.sin(math.pi * t) * (1 - t), 0.02)
	local own = popping.view.piece.box
	local foot = Vector3.new((own.minX + own.maxX) / 2, own.minY, (own.minZ + own.maxZ) / 2)
	for _, each in popping.view.base do
		scale(each, size, function(at: Vector3): Vector3
			return foot + (at - foot) * size
		end)
	end
	if t >= 1 then
		popping = nil
	end
end

-- Cette méthode permet d'ouvrir ou de fermer les yeux du château, pendant son réveil.
local function setEyes(isOpen: boolean)
	isAwake = isOpen
	dress(views.front, "real")
end

-- Cette méthode permet de faire sauter le bonnet de nuit : `high`, en studs au-dessus de sa place.
local function tossHat(high: number)
	for _, each in views.cap.base do
		if each.part.Name == "Print" then
			each.part.CFrame = each.at + Vector3.new(0, high, 0)
		end
	end
end

-- Cette méthode permet de lancer le moment où un étage devient vrai.
local function celebrate(storey: number)
	party = { storey = storey, age = 0, unfolded = 0, isOpen = false }
	floors = storey
	paint.shown = 1
	drawPaint()
	local own = Castle.BY_ID[`step{storey}`].box
	for _, view in views do
		if view.piece.storey == storey then
			if view.piece.kind == "stair" then
				dress(view, "real")
				-- Encore à plat : elles se dressent une à une
				for _, step in view.steps do
					for _, each in step.pieces do
						each.piece.part.Transparency = 1
					end
				end
			end
		else
			dress(view, Castle.look(view.piece.storey, storey))
		end
	end
	-- La couleur qui court sur le sol, du bord vers le fond
	local sheet = Instance.new("Part")
	sheet.Name = "Sweep"
	sheet.Color = tintOf(Castle.BY_ID[`step{storey}`])
	sheet.Material = Enum.Material.SmoothPlastic
	sheet.Anchored, sheet.CanCollide, sheet.CanTouch, sheet.CanQuery, sheet.CastShadow =
		true, false, false, false, false
	sheet.Parent = folder
	party.sheet = sheet
	Audio.play("cheer")
	Audio.play("page")
	for index = -2, 2 do
		Effects.burst(
			Vector3.new(index * 16, own.maxY + 1, own.maxZ + 1),
			{ Castle.TINTS[storey], GOLD, WHITE },
			9,
			11,
			1.6
		)
	end
	ownWall = ownWall or newWall(storey)
	ownWall.isDone = true
	TroopView.wall = ownWall
	TroopView.cheer(player.UserId, CHEER)
	writeSigns()
end

-- Cette méthode permet d'avancer ce moment : le sol, les murs, puis l'escalier, marche après marche ; à la fin, tout est à sa place.
local function stepParty(dt: number)
	party.age += dt
	local age, storey = party.age, party.storey
	local own = Castle.BY_ID[`step{storey}`].box
	local swept = math.min(age / SWEEP, 1)
	swept = 1 - (1 - swept) ^ 2
	local deep = math.max((own.maxZ - own.minZ) * swept, 0.05)
	party.sheet.Size = Vector3.new(own.maxX - own.minX, 0.12, deep)
	party.sheet.CFrame = CFrame.new(0, own.maxY + 0.03, own.maxZ - deep / 2)
	for _, view in views do
		local kind = view.piece.kind
		if view.piece.storey == storey and view.look == "paper" and kind ~= "step" and kind ~= "goods" then
			-- Ses murs ont pu prendre leur couleur au second palier
			local from = if view.passed == 2 and kind ~= "front" then view.tint else WHITE
			for _, body in view.bodies do
				body.Color = from:Lerp(view.tint, swept)
			end
			for _, lid in view.lids or {} do
				lid.Color3 = from:Lerp(view.tint, swept)
			end
		end
	end
	local stair = views[`stair{storey}`]
	for index, step in stair.steps do
		local t = math.clamp((age - UNFOLD_AT - (index - 1) * UNFOLD_GAP) / UNFOLD, 0, 1)
		if t > 0 and party.unfolded < index then
			party.unfolded = index
			Audio.play("pop", 0.8 + index * 0.06)
			for _, each in step.pieces do
				each.piece.part.Transparency = 0
			end
		end
		if t > 0 and step.shown ~= t then
			step.shown = t
			-- Elle dépasse un peu, puis se pose
			local tall = step.tall * (t + 0.35 * math.sin(math.pi * t) * (1 - t))
			for _, each in step.pieces do
				local size = Vector3.new(each.size.X, tall + (each.size.Y - step.tall), each.size.Z)
				ModelKit.resize(each.piece, size)
				each.piece.part.CFrame = CFrame.new(step.x, step.low + tall / 2, step.z)
			end
		end
	end
	if age >= OPEN_AT and not party.isOpen then
		party.isOpen = true
		setBlockers(storey)
	end
	if age >= CHEER then
		party.sheet:Destroy()
		party = nil
		settle(storey)
		paint.storey, paint.shown, paint.goal = 0, 0, 0
		drawPaint()
		writeSigns()
		Audio.play("rise")
		local goods = views[`goods{storey}`]
		if #goods.base > 0 and swell == 1 then
			popping = { view = goods, age = 0 }
			local spot = goods.piece.box
			Effects.burst(
				Vector3.new((spot.minX + spot.maxX) / 2, spot.minY + 3, spot.maxZ),
				{ Castle.TINTS[storey], GOLD, WHITE },
				14,
				9,
				1.3
			)
		end
		if storey == Castle.COUNT and player.Character then
			WakeView.start(player.Character:FindFirstChild("HumanoidRootPart"), { eyes = setEyes, hat = tossHat })
			setEyes(not WakeView.isOn())
		end
	end
end

-- Cette méthode permet de relire la cité du joueur quand elle change (attribut `City`) : un étage de plus se fête, tout autre écart se pose d'un coup.
local function refresh()
	local text = player:GetAttribute("City") :: string?
	if text == known then
		return
	end
	known, state = text, City.read(text)
	local done = state.castle.floors
	local isQuiet = clock < quietUntil
	if floors and done == floors + 1 and not party and not isQuiet then
		celebrate(done)
	elseif done ~= floors or isQuiet then
		if party then
			party.sheet:Destroy()
		end
		settle(done)
		paint.shown = -1
	end
	writeSigns()
end

-- Cette méthode permet de donner la hauteur du sol là où un escalier n'est encore qu'un dessin à plat ; nil partout ailleurs.
local function flatAt(x: number, z: number): number?
	for storey = (floors or 0) + 1, Castle.COUNT do
		local own = Castle.BY_ID[`stair{storey}`].box
		if x >= own.minX and x <= own.maxX and z >= own.minZ and z <= own.maxZ then
			return own.minY
		end
	end
	return nil
end

-- Cette méthode permet de tailler le château selon la distance de la caméra ; une fête en cours se finit d'un coup si son joueur n'est plus là (KO).
local function resize()
	local eye = workspace.CurrentCamera.CFrame.Position
	local wanted = Castle.swell(eye.X, eye.Z)
	if wanted == swell or math.abs(wanted - swell) < NOTCH * swell and wanted > 1 and wanted < 2 then
		return
	end
	swell = wanted
	if party then
		party.sheet:Destroy()
		settle(party.storey)
		paint.shown = -1
		writeSigns()
	end
	popping = nil
	edge.Enabled = swell >= 1.5
	for _, view in views do
		stretch(view)
	end
	drawPaint()
	writeSigns()
end

-- Cette méthode permet d'oublier la partie d'avant (départ d'essai) : ce qui arrive ensuite se pose sans fête.
function CastleView.forget()
	floors, known, quietUntil = nil, nil, clock + QUIET
end

-- Cette méthode permet de bâtir le château lorsque le client démarre, s'il y a un ciel.
function CastleView.start()
	if not Sky.isOn() then
		return
	end
	for _, piece in Castle.PIECES do
		local view: any = { piece = piece, look = nil, model = nil, bodies = {}, steps = nil }
		view.roof = RoofView.watch(`castle_{piece.id}`, function()
			return if view.model then view.model:GetDescendants() else {}
		end, function(eye: Vector3, body: Vector3, wasAway: boolean)
			-- Pendant son réveil, on le regarde du dehors : rien ne s'efface
			if piece.id == "goods1" and LiftView.isOnPlane() then
				return true
			end
			return not WakeView.isOn() and Castle.isAway(piece, eye, body, wasAway)
		end)
		views[piece.id] = view
	end
	-- Les articles de la Cloud Shop s'effacent avec leur étal ; la caméra de visite, elle, est devant
	RoofView.watch("castle_shop", function()
		local list = {}
		local shelves = workspace:FindFirstChild("Shelves")
		for _, model in if shelves then shelves:GetChildren() else {} do
			if string.find(model.Name, CloudShop.ID .. "_", 1, true) == 1 then
				for _, item in model:GetDescendants() do
					table.insert(list, item)
				end
			end
		end
		return list
	end, function(eye: Vector3, body: Vector3, wasAway: boolean)
		local isVisiting = workspace.CurrentCamera.CameraType == Enum.CameraType.Scriptable
		return not isVisiting and Castle.isAway(Castle.BY_ID.goods3, eye, body, wasAway)
	end)
	-- La page de la terrasse est pleine et visible : de l'étage d'en dessous, caméra au nord, Roblox butait dessus et la caméra bondissait. Elle s'efface donc avant
	-- que la caméra n'y arrive
	local roof = Sky.gradin(Castle.COUNT)
	RoofView.watch("castle_page", function()
		local list = {}
		local world = workspace:FindFirstChild("World")
		for _, model in if world then world:GetChildren() else {} do
			for _, part in model:GetChildren() do
				if
					part:IsA("BasePart")
					and string.find(part.Name, "^Page")
					and part.Position.Y > roof.y - 1
					and math.abs(part.Position.Z - roof.z) < roof.halfZ
				then
					table.insert(list, part)
					for _, print in part:GetChildren() do
						table.insert(list, print)
					end
				end
			end
		end
		return list
	end, function(eye: Vector3, body: Vector3): boolean
		return body.Y < roof.y and body.Z < roof.z + roof.halfZ + PAGE_NEAR and body.Z > Castle.NORTH and eye.Z < body.Z
	end)
	-- Cette fonction fabrique une pièce de peinture, rangée tant que rien ne monte.
	local function newPaint(): Part
		local part = Paper.part("CastlePaint", Vector3.one)
		part.Transparency, part.Material = 0, Enum.Material.SmoothPlastic
		return part
	end
	for index = 1, Castle.TIMES do
		local part = newPaint()
		paint.sheets[index] = {
			part = part,
			print = CardModel.print(part, Enum.NormalId.Back, Castle.WALLS[1].image .. "_rempli"),
		}
	end
	for index = 1, BUMPS do
		local mesh = Instance.new("SpecialMesh")
		mesh.MeshType = Enum.MeshType.Sphere
		paint.bumps[index] = newPaint()
		mesh.Parent = paint.bumps[index]
	end
	for storey = 1, Castle.COUNT do
		local sign = newSign(storey)
		signs[storey] = sign
		local at, plate = sign.at, Castle.PLATE
		local box = {
			minX = at.X - plate.wide / 2,
			maxX = at.X + plate.wide / 2,
			minY = at.Y - plate.up - plate.tall / 2,
			maxY = at.Y + plate.tall / 2,
			minZ = at.Z - 0.3,
			maxZ = at.Z + 0.3,
		}
		-- Trop loin pour qu'on la lise, elle n'est qu'un rectangle noir ; entre la caméra et son joueur, elle le cacherait
		RoofView.watch(`plate{storey}`, function()
			return sign.model:GetDescendants()
		end, function(eye: Vector3, body: Vector3, wasAway: boolean)
			return (eye - at).Magnitude > READ_FAR + (if wasAway then 0 else 4)
				or Castle.cuts(box, eye, body + Vector3.new(0, 2, 0), 0.5)
				or Castle.cuts(box, eye, body - Vector3.new(0, 2.5, 0), 0.5)
		end)
	end
	inkSign = InkSign.new(folder, Castle.NAMES[1])
	settle(0)
	floors = nil
	TroopView.flatAt = flatAt
	writeSigns()
	folder.Parent = workspace
end

-- Cette méthode permet de savoir si un coup de pinceau donné en `at`, tourné vers `look`, atteint un bâtiment à peindre : le client ne l'envoie qu'alors.
function CastleView.canPaint(at: Vector3, look: Vector3): boolean
	if not Sky.isOn() then
		return false
	end
	local reach = Balance.stroke.offset
	return City.siteAt(state, at.X, at.Z, at.X + look.X * reach, at.Z + look.Z * reach) ~= nil
end

-- Cette méthode permet de montrer un coup de pinceau accepté par le serveur : l'encre vole des pots au mur, celle de la troupe aussi ; pots vides, il le
-- dit, quel que soit le bâtiment (les autres : SiteView).
function CastleView.onCity(event)
	if not Sky.isOn() then
		return
	end
	local root = player.Character and player.Character:FindFirstChild("HumanoidRootPart") :: BasePart?
	if event.result == "dry" then
		if clock >= nextDry and root then
			nextDry = clock + DRY_EVERY
			Audio.play("deny")
			Effects.label(root.Position + Vector3.new(0, 4, 0), "OUT OF INK!", WARNING)
		end
		return
	end
	if event.id ~= "castle" then
		return
	end
	lastPaintAt = clock
	if event.result == "paint" and not party and not TroopView.wall then
		ownWall = newWall(event.floor)
		TroopView.wall = ownWall
	end
end

-- Cette méthode permet de faire voler l'encre vers la marche tant qu'on la peint : une goutte des pots, une d'un gribouillis au mur.
local function throwInk(root: BasePart)
	if clock < nextDrop then
		return
	end
	nextDrop = clock + 0.09
	local storey = paint.storey
	local own = Castle.BY_ID[`step{storey}`].box
	local color = Castle.TINTS[storey]
	local x = math.clamp(root.Position.X + math.random() * 10 - 5, own.minX + 2, own.maxX - 2)
	local at = Vector3.new(x, levelOf(storey), own.maxZ + 0.6)
	Effects.drop(GearView.potTop(player), function()
		return at
	end, color, 0.7, 4, 0.4)
	Audio.play("splash", 0.9 + 0.5 * paint.shown)
end

-- Cette méthode permet de faire vivre le château à chaque image ; `root` : le corps du joueur ; `top` : bas de la barre du haut, en pixels.
function CastleView.step(dt: number, root: BasePart?, top: number)
	if not Sky.isOn() then
		return
	end
	clock += dt
	resize()
	refresh()
	turnRoofs()
	if root then
		-- Plus bas que lui, une marche arrête la caméra comme un vrai sol ; plus haut, elle s'efface (Castle.isAway)
		for storey = 1, Castle.COUNT do
			local view = views[`step{storey}`]
			local isSolid = Castle.isUnder(view.piece, root.Position)
			if view.isSolid ~= isSolid or view.solidLook ~= view.look then
				view.isSolid, view.solidLook = isSolid, view.look
				for _, body in view.bodies do
					body.CanCollide = isSolid
				end
			end
		end
	end
	stepSign(dt, root, top)
	WakeView.step(dt)
	if popping then
		popGoods(dt)
	end
	if party then
		stepParty(dt)
		return
	end
	local storey, ink = City.next(state, "castle")
	local goal = if storey and ink then state.castle.spent / ink else 0
	if paint.storey ~= (storey or 0) or paint.shown < 0 then
		-- Déjà commencé la dernière fois : la couleur est là où il l'a laissée
		paint.storey, paint.shown = storey or 0, goal
		drawPaint()
	elseif math.abs(goal - paint.shown) > 0.0002 then
		paint.shown += (goal - paint.shown) * (1 - math.exp(-dt * PACE))
		drawPaint()
		if storey then
			advance(storey)
		end
	end
	local isPainting = clock - lastPaintAt < IDLE
	if isPainting and root and storey then
		throwInk(root)
	elseif ownWall then
		leaveWall()
	end
end

-- Cette méthode permet de résumer le château, pour les essais : étages montrés, part de couleur, fête en cours, escaliers fermés.
function CastleView.state(): any
	local closed = {}
	for storey = 1, Castle.COUNT do
		closed[storey] = blockers[storey] ~= nil
	end
	return {
		floors = floors,
		shown = paint.shown,
		storey = paint.storey,
		isParty = party ~= nil,
		closed = closed,
		stage = stage,
		treads = treads,
		swell = swell,
	}
end

return CastleView
