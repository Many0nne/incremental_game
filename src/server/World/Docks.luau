-- The Docks, le port : sa porte, la grue qui suit le joueur du regard, les conteneurs (la page haute est posée sur leur toit), le bateau amarré et
-- le chiffre de la vanne, derrière laquelle est The Deep End (World/Deep). Les planches en couleur, les bittes et l'eau, propres à chaque joueur, sont au client (QuayView).
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local ServerScriptService = game:GetService("ServerScriptService")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Layout = require(Shared:WaitForChild("Layout"))
local Balance = require(Shared:WaitForChild("Balance"))
local ModelKit = require(Shared:WaitForChild("ModelKit"))
local Zones = require(Shared:WaitForChild("Zones"))
local Motion = require(Shared:WaitForChild("Motion"))
local CardModel = require(Shared:WaitForChild("Models"):WaitForChild("CardModel"))
local Here = ServerScriptService:WaitForChild("Server"):WaitForChild("World")
local Build = require(Here:WaitForChild("Build"))
local Scenes = require(Here:WaitForChild("Scenes"))

local Docks = {}

-- Palette de assets/art/vues/ambiance_docks.png
Docks.SOIL = Color3.fromRGB(136, 146, 166)
local STEEL, RED = Color3.fromRGB(142, 151, 173), Color3.fromRGB(255, 51, 85)
local BLUE, YELLOW = Color3.fromRGB(31, 143, 255), Color3.fromRGB(255, 214, 10)
local PAINTS = { red = RED, blue = BLUE, yellow = YELLOW }
-- La mer d'encre, au-delà du barrage
local DEEP = { Color3.fromRGB(58, 74, 140), Color3.fromRGB(46, 58, 116) }
-- L'image d'un conteneur est 2,5 fois plus longue que haute
local RATIO = 1024 / 410

-- Piles de conteneurs : { x, z, longueur, étages de bas en haut, faces imprimées, turn? : 90 si la longueur suit z, isFar? }. Jamais plus hautes que le
-- regard de la caméra par-dessus la page voisine, sinon elle bondirait vers le joueur. Faces : seulement celles qu'on peut voir, chacune coûte ;
-- B et F : les flancs (sud et nord, ou est et ouest tournée), R et L : les bouts (est et ouest, ou nord et sud tournée). `isFar` : on ne
-- s'en approche jamais, ni coins ni étiquette
local STACKS = {
	-- L'allée d'entrée, entre la rivière et la page : on longe des conteneurs dès la porte
	{ -10.5, -107.1, 13, { "red" }, "BFR" },
	{ -24, -107.1, 13, { "blue" }, "BFL" },
	{ -50, -107.1, 13, { "yellow" }, "BFR" },
	{ -63.5, -107.1, 13, { "red" }, "BFL" },
	{ -90, -107.1, 13, { "blue" }, "BFRL" },
	-- Entre la grue et le coin de Mamie
	{ -107, -164.5, 20, { "yellow", "red" }, "BRL" },
	-- Le fond du port, à l'est : deux gradins autour de la page haute
	{ 160, -119, 24, { "blue", "yellow" }, "BFL", 90 },
	{ 160, -143.5, 24, { "red", "blue" }, "BF", 90 },
	{ 160, -168, 24, { "yellow", "red" }, "BFR", 90 },
	-- Celle-ci se voit aussi du nid, de dos et d'en haut
	{ 170, -112, 24, { "yellow", "red", "blue" }, "BFRL", 90 },
	{ 137, -182, 24, { "blue", "yellow" }, "BL" },
	-- Le fond du port, à l'ouest, derrière le silo
	{ -186, -118, 27, { "red", "yellow", "blue" }, "BL", 90, true },
	{ -186, -145.5, 27, { "blue", "red", "yellow" }, "B", 90, true },
	{ -186, -173, 27, { "yellow", "blue" }, "B", 90, true },
}
local FACES = { B = Enum.NormalId.Back, F = Enum.NormalId.Front, R = Enum.NormalId.Right, L = Enum.NormalId.Left }

-- Caisses de bois : { x, z, côté, y? } ; sans `y`, posée au sol
local CRATES = {
	{ -101, -171 + 13.5, 4.4 },
	{ -121, -166.5, 5 },
	{ -121, -161.4, 5 },
	{ -121, -164, 5, 5.5 },
	-- Aux coins de la page haute
	{ 147.6, -108.7, 3.4 },
	{ 147.9, -171 + 0.9, 3 },
}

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

-- Cette méthode permet de poser un conteneur : une boîte de couleur, imprimée sur les faces de `faces` ; `isFar` : la couleur
-- seule, sans coins ni étiquette.
function Docks.container(kit, at: CFrame, size: Vector3, color: Color3, faces: { Enum.NormalId }, isFar: boolean?)
	local part = kit:add({
		shape = "box",
		size = size,
		at = at * CFrame.new(0, size.Y / 2, 0),
		color = color,
		name = "Container",
		collide = true,
	})
	for _, face in faces do
		local isSide = face == Enum.NormalId.Back or face == Enum.NormalId.Front
		local image = if isSide then "docks/conteneur" else "docks/conteneur_bout"
		CardModel.print(part, face, image .. "_teinte", color, 1)
		if not isFar then
			CardModel.print(part, face, image .. "_fixe", nil, 2)
		end
	end
end

-- Cette méthode permet de bâtir ce qui porte la page haute : trois conteneurs sur six, serrés, aussi hauts que Layout le dit. Seuls ceux du bord
-- sont imprimés, et seulement vers le dehors.
local function buildRoof(kit, ground)
	local columns, rows = 3, 6
	local wide, deep = ground.halfX * 2 / columns, ground.halfZ * 2 / rows
	local base = Layout.QUAY.y
	local tints = { RED, BLUE, YELLOW }
	for column = 1, columns do
		for row = 1, rows do
			local faces = {}
			if row == 1 then
				table.insert(faces, Enum.NormalId.Front)
			elseif row == rows then
				table.insert(faces, Enum.NormalId.Back)
			end
			if column == 1 then
				table.insert(faces, Enum.NormalId.Left)
			elseif column == columns then
				table.insert(faces, Enum.NormalId.Right)
			end
			local x = ground.x - ground.halfX + (column - 0.5) * wide
			local z = ground.z - ground.halfZ + (row - 0.5) * deep
			Docks.container(
				kit,
				CFrame.new(x, base, z),
				Vector3.new(wide, ground.y - base, deep),
				tints[(column + row * 2) % 3 + 1],
				faces
			)
		end
	end
end

-- Cette méthode permet d'empiler des conteneurs, chaque étage un peu décalé du précédent.
local function buildStack(stage, row)
	local kit = Build.object(stage, "Containers")
	local long, tall = row[3], row[3] / RATIO
	local floor = Layout.floorAt(row[1], row[2])
	local faces = {}
	for letter in string.gmatch(row[5], ".") do
		table.insert(faces, FACES[letter])
	end
	for level, name in row[4] do
		local shift = if level % 2 == 0 then long * 0.05 else 0
		local at = Build.place(row[1], row[2], row[6], floor + (level - 1) * tall) * CFrame.new(shift, 0, 0)
		Docks.container(kit, at, Vector3.new(long, tall, tall), PAINTS[name], faces, row[7])
	end
end

-- Cette méthode permet de poser une caisse : la même face de planches sur ses côtés visibles.
local function buildCrate(stage, row)
	local kit = Build.object(stage, "Crate")
	local side = row[3]
	local floor = row[4] or Layout.floorAt(row[1], row[2])
	local part = kit:add({
		shape = "box",
		size = Vector3.one * side,
		at = CFrame.new(row[1], floor + side / 2, row[2]) * CFrame.Angles(0, math.rad(row[1] * 7 % 14 - 7), 0),
		color = Color3.fromRGB(255, 236, 190),
		name = "Crate",
		collide = true,
	})
	for _, face in { Enum.NormalId.Back, Enum.NormalId.Left, Enum.NormalId.Right, Enum.NormalId.Top } do
		CardModel.print(part, face, "docks/caisse")
	end
end

-- Cette méthode permet d'amarrer le bateau, qui tangue : l'image devant et derrière, une coque pleine entre les deux pour qu'il reste un bateau de
-- profil.
local function buildBoat(stage)
	local kit = Build.object(stage, "Boat")
	local width = 40
	-- Au bout ouest : au milieu, il cachait la baleine de The Deep End à qui la regarde de son atelier
	local at = CFrame.new(-143, -1.2, -182) * CFrame.Angles(0, math.rad(4), 0)
	for _, back in { 0, math.pi } do
		Build.card(kit, {
			image = "docks/bateau",
			at = at * CFrame.Angles(0, back, 0) * CFrame.new(0, 0, 3),
			width = width,
			fixed = true,
		})
	end
	-- Volumes calés sur le dessin : { largeur, hauteur, x, y, couleur }
	for _, block in
		{
			{ 27, 3, 0, 1.7, ModelKit.INK },
			{ 31, 5.6, 0, 6, RED },
			{ 15, 6, -2, 11.6, ModelKit.PAPER },
			{ 9.4, 5.6, -0.6, 17.2, ModelKit.PAPER },
		}
	do
		kit:add({
			shape = "box",
			size = Vector3.new(block[1], block[2], 5.6),
			at = at * CFrame.new(block[3], block[4], 0),
			color = block[5],
			name = "Hull",
		})
	end
	for _, part in kit.model:GetChildren() do
		if part:IsA("BasePart") then
			Motion.mark(part, "sail", at, 0.8)
		end
	end
end

-- Cette méthode permet de planter sur le barrage le chiffre de la vanne : on sait dès le quai ce qu'il faudra pour aller plus loin.
-- Un modèle à part, « SluiceNumber » : la vanne ouverte, le client le range dans le barrage (SluiceView).
local function buildNumber(ground)
	local kit = ModelKit.new("SluiceNumber")
	kit.model.ModelStreamingMode = Enum.ModelStreamingMode.Persistent
	kit.model.Parent = ground.model
	local need = Balance.sluice.found
	local at = CFrame.new(Layout.SLUICE.x - 36, Layout.SLUICE.y - 0.8, Layout.SLUICE.z)
	for _, side in { -1, 1 } do
		kit:add({
			shape = "box",
			size = Vector3.new(0.9, 7, 0.9),
			at = at * CFrame.new(side * 4, 3.5, 0),
			color = STEEL,
			outline = Build.THIN,
			name = "SignPost",
		})
	end
	kit:add({
		shape = "box",
		size = Vector3.new(14, 11, 0.8),
		at = at * CFrame.new(0, 11.5, 0.6),
		color = BLUE,
		outline = Build.LINE,
		name = "SignBoard",
	})
	local text = tostring(need)
	for index = 1, #text do
		Build.card(kit, {
			image = "porte/chiffre_" .. string.sub(text, index, index),
			at = at * CFrame.new((index - (#text + 1) / 2) * 4.9, 11.5, 1.1),
			width = 5.8,
			fixed = true,
			hangs = true,
		})
	end
end

-- Cette méthode permet de bâtir la zone lorsque le serveur démarre ; `terraces` : celles de Layout, par leur nom.
function Docks.build(stage, terraces)
	local kit = stage.ground
	local quay, jetty = Layout.QUAY, Layout.JETTY
	addDeck(kit, quay.minX, quay.maxX, quay.north, quay.south)
	addDeck(kit, jetty.x - jetty.halfWidth, jetty.x + jetty.halfWidth, jetty.north, quay.north)
	buildRoof(kit, terraces.containers)
	Build.terrace(kit, terraces.stairsTop, 0, YELLOW, STEEL)
	Build.stairs(kit, terraces.stairs, Layout.QUAY.y, YELLOW, STEEL)
	Build.gate(stage)
	Scenes.landmark(stage, "crane", 0, "docks/grue", 70)
	buildNumber(kit)

	for _, row in STACKS do
		buildStack(stage, row)
	end
	for _, row in CRATES do
		buildCrate(stage, row)
	end
	buildBoat(stage)
	Build.cards(stage, { { image = "docks/bouee", x = -118, z = -181, y = -1, width = 8 } })
	-- Le bord sud du toit donne sur la rivière
	Build.fence(stage, 70.6, -106.6, 149.4, -106.6)
	if not Zones.isComing("deep") then
		-- La mer et l'horizon reculé viennent avec elle (World/Deep)
		Scenes.plain(stage, 150, 175, -192, -104, Docks.SOIL)
		Scenes.plain(stage, -260, -170, -192, -104, Docks.SOIL)
		return
	end
	-- Au-delà de la vanne, des vagues sombres ferment la vue
	Scenes.plain(stage, -515, 175, -690, -260, DEEP[2])
	Scenes.plain(stage, 150, 175, -260, -104, Docks.SOIL)
	Scenes.plain(stage, -260, -170, -260, -104, Docks.SOIL)
	Scenes.hills(stage, DEEP, {
		{ -210, -345, 190, 34, 90 },
		{ -70, -375, 210, 44, 100 },
		{ 80, -355, 180, 30, 90 },
		{ -330, -230, 120, 40, 200 },
	})
end

return Docks
