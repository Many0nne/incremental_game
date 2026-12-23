-- Outils communs des quatre zones (Downtown, Docks, Fair, Hill) : terrasse, falaise, rampe, marches, rue, immeuble, carte dressée, clôture, disque,
-- porte, enseigne. Un décor de plus = une ligne de données dans le module de sa zone. Mode d'emploi : docs/design/carte.md.
--
-- Chaque zone range ses pièces en deux paquets (Build.stage) : `ground`, toujours là chez tous les joueurs (sols, falaises, portes, grands
-- repères), et `decor`, un modèle par immeuble ou objet, que Roblox charge selon la distance.
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Gate = require(Shared:WaitForChild("Gate"))
local Layout = require(Shared:WaitForChild("Layout"))
local ModelKit = require(Shared:WaitForChild("ModelKit"))
local Paper = require(Shared:WaitForChild("Paper"))
local CardModel = require(Shared:WaitForChild("Models"):WaitForChild("CardModel"))

local Build = {}

-- Une colonne d'immeuble, et un étage, en studs : la taille des calques de assets/art/ville
Build.COLUMN, Build.FLOOR = 12.5, 10
-- Trait autour des grands volumes, et des petits
Build.LINE, Build.THIN = 0.3, 0.2
-- Murs de la ville, d'après la vue d'ambiance
Build.WALLS = {
	orange = Color3.fromRGB(255, 201, 143),
	blue = Color3.fromRGB(169, 214, 255),
	yellow = Color3.fromRGB(255, 230, 140),
	purple = Color3.fromRGB(196, 176, 255),
	pink = Color3.fromRGB(255, 154, 168),
	green = Color3.fromRGB(176, 236, 176),
}
-- Couleur de chaque atelier, dans l'ordre du rang (COULEURS, assets/art/src/monde_kit.mjs) : un arc-en-ciel
Build.WORKSHOPS = Layout.WORKSHOP_TINTS
-- Couleur de chaque zone : son arche, ses disques, ses panneaux
Build.ZONES = {
	downtown = Color3.fromRGB(255, 214, 10),
	docks = Color3.fromRGB(31, 143, 255),
	fair = Color3.fromRGB(143, 91, 255),
	hill = Color3.fromRGB(75, 224, 75),
}

local LINE, THIN = Build.LINE, Build.THIN
local STONE, WOOD = Color3.fromRGB(142, 151, 173), Color3.fromRGB(184, 115, 58)
-- Dalles posées au sol, l'une sur l'autre : du terrain vers le dessus. Toutes sous 0,15 : on ne bute dans aucune
Build.LAYER = { walk = 0.04, road = 0.07, mark = 0.1, disc = 0.13 }

-- Cette méthode permet de préparer les deux paquets d'une zone dans le dossier du monde.
function Build.stage(folder: Instance, id: string)
	local ground = ModelKit.new(id .. "Ground")
	ground.model.ModelStreamingMode = Enum.ModelStreamingMode.Persistent
	ground.model.Parent = folder
	local decor = Instance.new("Folder")
	decor.Name = id .. "Decor"
	decor.Parent = folder
	return { id = id, ground = ground, decor = decor }
end

-- Cette méthode permet de commencer un objet du décor : un modèle qui se charge d'un bloc.
function Build.object(stage, name: string)
	local kit = ModelKit.new(name)
	kit.model.ModelStreamingMode = Enum.ModelStreamingMode.Atomic
	kit.model.Parent = stage.decor
	return kit
end

-- Cette méthode permet de situer un décor : posé sur ce qui le porte, façade tournée vers `turn` (degrés, comme dans Layout).
function Build.place(x: number, z: number, turn: number?, y: number?): CFrame
	return CFrame.new(x, y or Layout.floorAt(x, z), z) * CFrame.Angles(0, math.rad(turn or 0), 0)
end

-- Cette méthode permet d'écrire sur une face d'une pièce ; renvoie le texte, pour le changer.
function Build.write(part: BasePart, face: Enum.NormalId, text: string, color: Color3, font: Enum.Font?): TextLabel
	local gui = Instance.new("SurfaceGui")
	gui.Face = face
	gui.SizingMode = Enum.SurfaceGuiSizingMode.PixelsPerStud
	gui.PixelsPerStud = 40
	gui.LightInfluence = 0
	local label = Instance.new("TextLabel")
	label.Size = UDim2.fromScale(1, 1)
	label.BackgroundTransparency = 1
	label.Font = font or Enum.Font.LuckiestGuy
	label.TextScaled = true
	label.TextColor3 = color
	label.Text = text
	label.Parent = gui
	gui.Parent = part
	return label
end

-- Cette méthode permet de répéter un calque sur une face d'un mur, un motif tous les `wide` × `tall` studs.
function Build.pattern(part: BasePart, face: Enum.NormalId, image: string, wide: number, tall: number): Texture
	local texture = Paper.tile(part, face, image, wide)
	texture.StudsPerTileV = tall
	return texture
end

-- Cette méthode permet de dresser une carte (voir CardModel.Row) dans un paquet ; `solid` : rayon de ce qui arrête le joueur, rien sinon.
function Build.card(kit, row: CardModel.Row, solid: number?): Part
	local part = CardModel.build(row)
	part.Parent = kit.model
	if solid then
		-- Invisible : la caméra de Roblox bondit devant ce qui est visible et solide
		kit:add({
			shape = "tube",
			size = Vector3.new(14, solid * 2, solid * 2),
			at = row.at * CFrame.new(0, 7, 0) * ModelKit.UPRIGHT,
			color = ModelKit.INK,
			transparency = 1,
			collide = true,
			name = "Collider",
		})
	end
	return part
end

-- Cette méthode permet de dresser une rangée de cartes du décor : { image, x, z, width, turn?, solid?, y? }.
function Build.cards(stage, rows)
	for _, row in rows do
		local kit = Build.object(stage, row.image)
		Build.card(kit, {
			image = row.image,
			at = Build.place(row.x, row.z, row.turn, row.y),
			width = row.width,
			tint = row.tint,
		}, row.solid)
	end
end

-- Cette méthode permet de poser un disque au sol, cerclé de couleur : le signe de tout ce qui s'utilise. `ring` : largeur du cercle ; `heart` : couleur
-- de son milieu, blanc sinon.
function Build.disc(
	kit,
	x: number,
	z: number,
	radius: number,
	color: Color3,
	name: string,
	ring: number?,
	heart: Color3?
)
	local floor = Layout.floorAt(x, z)
	local layers = { { 0, ModelKit.INK }, { 0.3, color }, { 0.3 + (ring or radius * 0.18), heart or ModelKit.PAPER } }
	for index, layer in layers do
		local wide = (radius - (layer[1] :: number)) * 2
		kit:add({
			shape = "tube",
			size = Vector3.new(0.1, wide, wide),
			at = CFrame.new(x, floor + Build.LAYER.disc - 0.05 + index * 0.03, z) * ModelKit.UPRIGHT,
			color = layer[2],
			name = name,
		})
	end
end

-- Cette méthode permet de poser une dalle au sol d'un coin à l'autre ; `layer` : sa hauteur (Build.LAYER) ; `line` : cernée d'un trait.
function Build.slab(kit, x1: number, x2: number, z1: number, z2: number, layer: number, color: Color3, line: boolean?)
	local x, z = (x1 + x2) / 2, (z1 + z2) / 2
	local floor = Layout.floorAt(x, z)
	if line then
		kit:add({
			shape = "box",
			size = Vector3.new(x2 - x1 + 0.7, layer, z2 - z1 + 0.7),
			at = CFrame.new(x, floor + layer / 2 - 0.02, z),
			color = ModelKit.INK,
			name = "SlabLine",
		})
	end
	return kit:add({
		shape = "box",
		size = Vector3.new(x2 - x1, layer, z2 - z1),
		at = CFrame.new(x, floor + layer / 2, z),
		color = color,
		name = "Slab",
	})
end

-- Cette méthode permet de tracer au crayon une ligne au sol.
function Build.groundLine(kit, x1: number, z1: number, x2: number, z2: number, width: number, color: Color3)
	local dx, dz = x2 - x1, z2 - z1
	kit:add({
		shape = "box",
		size = Vector3.new(width, 0.05, math.sqrt(dx * dx + dz * dz)),
		at = CFrame.new((x1 + x2) / 2, 0.05, (z1 + z2) / 2) * CFrame.Angles(0, math.atan2(dx, dz), 0),
		color = color,
		name = "PencilMark",
	})
end

-- Cette méthode permet de bâtir une terrasse de Layout.TERRACES : un socle plein depuis `base` jusqu'à son dessus. `soil` : le sol, `cliff` : ses flancs.
function Build.terrace(kit, ground, base: number, soil: Color3, cliff: Color3)
	local width, depth = ground.halfX * 2, ground.halfZ * 2
	-- Le sol, puis le corps, enfoncé d'un demi-stud dans ce qui le porte
	kit:add({
		shape = "box",
		size = Vector3.new(width, 1, depth),
		at = CFrame.new(ground.x, ground.y - 0.5, ground.z),
		color = soil,
		outline = LINE,
		name = "Terrace",
		collide = true,
	})
	local tall = ground.y - 1 - (base - 0.5)
	kit:add({
		shape = "box",
		size = Vector3.new(width, tall, depth),
		at = CFrame.new(ground.x, base - 0.5 + tall / 2, ground.z),
		color = cliff,
		name = "TerraceBody",
		collide = true,
	})
end

-- Cette méthode permet de bâtir une rampe de Layout.TERRACES : sa planche en pente et, dessous, une cale pleine jusqu'à `base`. `rail` : ses rives.
function Build.ramp(kit, ground, base: number, color: Color3, body: Color3, rail: Color3?)
	local isAlongX = ground.climbX ~= nil
	local climb = ground.climbX or ground.climbZ
	local run = (if isAlongX then ground.halfX else ground.halfZ) * 2
	local across = (if isAlongX then ground.halfZ else ground.halfX) * 2
	local rise = math.abs(climb) * run
	-- Un repère qui monte vers son +Z
	local up = if climb > 0 then 0 else math.pi
	local at = CFrame.new(ground.x, ground.y, ground.z)
		* CFrame.Angles(0, up + (if isAlongX then math.pi / 2 else 0), 0)
	local slope = math.atan2(rise, run)
	local tilted = at * CFrame.Angles(-slope, 0, 0)
	local length = run / math.cos(slope)
	kit:add({
		shape = "box",
		size = Vector3.new(across, 0.8, length),
		at = tilted * CFrame.new(0, -0.4, 0),
		color = color,
		name = "Ramp",
		collide = true,
	})
	kit:add({
		shape = "wedge",
		size = Vector3.new(across, rise, run),
		at = at * CFrame.new(0, -0.5, 0),
		color = body,
		name = "RampBody",
		collide = true,
	})
	local low = ground.y - rise / 2
	if low - base > 0.6 then
		local tall = low - base
		kit:add({
			shape = "box",
			size = Vector3.new(across, tall, run),
			at = at * CFrame.new(0, base - ground.y + tall / 2 - 0.5, 0),
			color = body,
			name = "RampBase",
			collide = true,
		})
	end
	for _, side in { -1, 1 } do
		-- À plat sur ses bords : une couleur vive qui dit où monter, sans rien à enjamber
		kit:add({
			shape = "box",
			size = Vector3.new(1, 0.06, length),
			at = tilted * CFrame.new(side * (across / 2 - 0.5), 0.02, 0),
			color = rail or ModelKit.PAPER,
			name = "RampEdge",
		})
	end
end

-- Cette méthode permet de changer une rampe raide en marches : on y monte par une pente invisible, on ne voit que les marches.
function Build.stairs(kit, ground, base: number, color: Color3, side: Color3)
	local isAlongX = ground.climbX ~= nil
	local climb = ground.climbX or ground.climbZ
	local run = (if isAlongX then ground.halfX else ground.halfZ) * 2
	local across = (if isAlongX then ground.halfZ else ground.halfX) * 2
	local rise = math.abs(climb) * run
	local at = CFrame.new(ground.x, ground.y, ground.z)
		* CFrame.Angles(0, (if climb > 0 then 0 else math.pi) + (if isAlongX then math.pi / 2 else 0), 0)
	local slope = math.atan2(rise, run)
	kit:add({
		shape = "box",
		size = Vector3.new(across, 0.8, run / math.cos(slope)),
		at = at * CFrame.Angles(-slope, 0, 0) * CFrame.new(0, -0.4, 0),
		color = color,
		transparency = 1,
		name = "Ramp",
		collide = true,
	})
	-- Le plein, sous les marches : on n'y entre pas par le côté
	kit:add({
		shape = "wedge",
		size = Vector3.new(across, rise, run),
		at = at * CFrame.new(0, -0.5, 0),
		color = color,
		transparency = 1,
		name = "RampBody",
		collide = true,
	})
	local count = math.max(math.round(rise), 1)
	for step = 1, count do
		local top = ground.y - rise / 2 + rise * (step - 0.5) / count
		local tall = top - base
		if tall > 0.05 then
			kit:add({
				shape = "box",
				size = Vector3.new(across, tall, run / count),
				at = at * CFrame.new(0, base - ground.y + tall / 2, -run / 2 + run * (step - 0.5) / count),
				color = if step % 2 == 0 then color else side,
				name = "Step",
			})
		end
	end
end

-- Cette méthode permet d'habiller un flanc de falaise : de grands pans de roche inégaux. `from`, `to` : ses deux coins { x, z } ; `turn` : ce
-- qu'elle regarde ; `low`, `top` : ses hauteurs ; `colors` : ses teintes ; `gaps` : ce qu'elle laisse libre { de, à }, en studs depuis `from`.
function Build.cliff(kit, from, to, turn: number, low: number, top: number, colors: { Color3 }, gaps, seed: number)
	local random = Random.new(seed)
	local dx, dz = to[1] - from[1], to[2] - from[2]
	local length = math.sqrt(dx * dx + dz * dz)
	local at, index = 0, 0
	while at < length - 2 do
		index += 1
		local wide = math.min(random:NextNumber(9, 17), length - at)
		local isFree = false
		for _, gap in gaps or {} do
			if at < gap[2] and at + wide > gap[1] then
				-- Le pan s'arrête au bord du passage, ou reprend juste après
				if gap[1] - at > 2 then
					wide = gap[1] - at
				else
					isFree, at = true, gap[2]
				end
				break
			end
		end
		if isFree then
			continue
		end
		local middle = (at + wide / 2) / length
		local tall = (top - low) * random:NextNumber(0.62, 0.97)
		local deep = random:NextNumber(0.6, 1.5)
		kit:add({
			shape = "box",
			size = Vector3.new(wide + 0.4, tall + 0.5, deep),
			at = CFrame.new(from[1] + dx * middle, low + tall / 2 - 0.25, from[2] + dz * middle)
				* CFrame.Angles(0, math.rad(turn), 0)
				* CFrame.new(0, 0, deep / 2 - 0.05),
			color = colors[index % #colors + 1],
			outline = LINE,
			name = "Cliff",
			collide = true,
		})
		at += wide
	end
end

-- Cette méthode permet de monter un immeuble de papier. `row` : { x, z, turn, color, columns, deep?, shop = calques du rez-de-chaussée, un par
-- colonne, floors = { { calque, combien d'étages } } de bas en haut, roof? = { image, colonne }, sides?, back? : ses côtés, son dos ont des fenêtres } ;
-- `x`, `z` : le milieu de sa façade. Une boîte par suite d'étages pareils.
function Build.tower(stage, row)
	local kit = Build.object(stage, "Building")
	local at = Build.place(row.x, row.z, row.turn)
	local width, deep = row.columns * Build.COLUMN, row.deep or Build.COLUMN
	local color = Build.WALLS[row.color]
	local top = 0
	-- Cette méthode permet d'empiler une boîte de `tall` studs ; renvoie la pièce.
	local function stack(tall: number, x: number, wide: number, name: string): Part
		return kit:add({
			shape = "box",
			size = Vector3.new(wide, tall, deep),
			at = at * CFrame.new(x, top + tall / 2, -deep / 2),
			color = color,
			name = name,
			collide = true,
		})
	end
	if row.front then
		-- Une seule devanture sur toute la façade
		CardModel.print(stack(Build.FLOOR, 0, width, "Shopfront"), Enum.NormalId.Back, row.front)
	else
		-- Deux colonnes pareilles font une seule pièce et une seule image, répétée
		local column = 1
		while column <= row.columns do
			local last = column
			while row.shop[last + 1] == row.shop[column] do
				last += 1
			end
			local count = last - column + 1
			local x = ((column + last) / 2 - (row.columns + 1) / 2) * Build.COLUMN
			local part = stack(Build.FLOOR, x, Build.COLUMN * count, "Shopfront")
			Build.pattern(part, Enum.NormalId.Back, row.shop[column], Build.COLUMN, Build.FLOOR)
			column = last + 1
		end
	end
	top += Build.FLOOR
	for _, run in row.floors do
		local tall = run[2] * Build.FLOOR
		local part = stack(tall, 0, width, "Storeys")
		Build.pattern(part, Enum.NormalId.Back, run[1], Build.COLUMN, Build.FLOOR)
		if row.sides then
			for _, face in { Enum.NormalId.Left, Enum.NormalId.Right } do
				Build.pattern(part, face, run[1], Build.COLUMN, Build.FLOOR)
			end
		end
		if row.back then
			Build.pattern(part, Enum.NormalId.Front, run[1], Build.COLUMN, Build.FLOOR)
		end
		top += tall
	end
	kit:edge("box", Vector3.new(width, top, deep), at * CFrame.new(0, top / 2, -deep / 2), LINE)
	if row.roof then
		-- Son pied s'enfonce un peu : le trait du mur le recouvre
		Build.card(kit, {
			image = row.roof[1],
			at = at * CFrame.new((row.roof[2] - (row.columns + 1) / 2) * Build.COLUMN, top - 0.1, -1),
			width = Build.COLUMN,
			fixed = true,
			both = true,
		})
	end
	return kit, at, top
end

-- Cette méthode permet de poser une clôture basse, blanche, d'un point à l'autre ; elle arrête le joueur, jamais sa caméra.
function Build.fence(stage, x1: number, z1: number, x2: number, z2: number, color: Color3?)
	local kit = Build.object(stage, "Fence")
	local dx, dz = x2 - x1, z2 - z1
	local length = math.sqrt(dx * dx + dz * dz)
	local at = CFrame.new((x1 + x2) / 2, Layout.floorAt((x1 + x2) / 2, (z1 + z2) / 2), (z1 + z2) / 2)
		* CFrame.Angles(0, math.atan2(dx, dz), 0)
	for _, y in { 1.2, 2.5 } do
		kit:add({
			shape = "box",
			size = Vector3.new(0.3, 0.5, length),
			at = at * CFrame.new(0, y, 0),
			color = color or ModelKit.PAPER,
			outline = 0.12,
			name = "Rail",
		})
	end
	local count = math.max(math.round(length / 5), 1)
	for post = 0, count do
		kit:add({
			shape = "box",
			size = Vector3.new(0.6, 3.4, 0.8),
			at = at * CFrame.new(0, 1.7, -length / 2 + length * post / count),
			color = color or ModelKit.PAPER,
			outline = 0.12,
			name = "Post",
		})
	end
	kit:add({
		shape = "box",
		size = Vector3.new(0.8, 5, length),
		at = at * CFrame.new(0, 2.5, 0),
		color = ModelKit.INK,
		transparency = 1,
		name = "Collider",
		collide = true,
	})
end

-- Cette méthode permet de bâtir l'arche d'une zone, à sa couleur : l'image devant et derrière, un vrai volume entre les deux. La vitre et le chiffre,
-- propres à chaque joueur, sont au client (ZoneView).
function Build.gate(stage)
	local kit, tint = stage.ground, Build.ZONES[stage.id]
	local gate = Gate.describe(stage.id)
	local deep = 0.12 * gate.width
	-- Devant, puis derrière : la même arche des deux côtés
	for _, back in { 0, math.pi } do
		Build.card(kit, {
			image = { Gate.FRAME, "porte/arche_teinte" },
			tint = tint,
			at = gate.at * CFrame.Angles(0, back, 0) * CFrame.new(0, 0, deep / 2 + 0.05),
			width = gate.width,
			fixed = true,
		})
	end
	-- L'image fait 940 pixels : ses piliers sont à 321 du milieu, larges de 150 ; le haut est une demi-ellipse
	local stud = gate.stud
	local reach, wide, straight = 321 * stud, 118 * stud, 540 * stud
	for _, side in { -1, 1 } do
		kit:add({
			shape = "box",
			size = Vector3.new(wide, straight, deep),
			at = gate.at * CFrame.new(side * reach, straight / 2, 0),
			color = tint,
			name = "GatePillar",
			collide = true,
		})
		kit:add({
			shape = "box",
			size = Vector3.new(wide * 1.5, 80 * stud, deep * 1.4),
			at = gate.at * CFrame.new(side * reach, 40 * stud, 0),
			color = STONE,
			name = "GateFoot",
			collide = true,
		})
	end
	-- La clef de voûte est pleine : le visage dessiné dessus en ajoutait trois au même cadre (un seul regard à la fois)
	kit:add({
		shape = "box",
		size = Vector3.new(268 * stud, 212 * stud, deep + 1.4),
		at = gate.at * CFrame.new(0, (992 - 231) * stud, 0),
		color = Color3.fromRGB(255, 233, 184),
		outline = LINE,
		name = "Keystone",
	})
	local bends, rise = 7, 175 * stud
	for bend = 1, bends do
		local a, b = math.pi * (bend - 1) / bends, math.pi * bend / bends
		local ax, ay = math.cos(a) * reach, math.sin(a) * rise
		local bx, by = math.cos(b) * reach, math.sin(b) * rise
		local length = math.sqrt((bx - ax) ^ 2 + (by - ay) ^ 2)
		kit:add({
			shape = "box",
			size = Vector3.new(length + 0.4, 84 * stud, deep),
			at = gate.at
				* CFrame.new((ax + bx) / 2, straight + (ay + by) / 2, 0)
				* CFrame.Angles(0, 0, math.atan2(by - ay, bx - ax)),
			color = tint,
			name = "GateArch",
		})
	end
end

-- Cette méthode permet de planter un panneau de rue : chaque pancarte pointe vraiment vers ce qu'elle nomme. `signs` : { texte, x, z, couleur? }.
function Build.signpost(stage, x: number, z: number, signs)
	local kit = Build.object(stage, "Signpost")
	local floor = Layout.floorAt(x, z)
	-- Moitié moins grand qu'un lieu : il renseigne, il n'appelle pas
	local small = 0.55
	local tall = 4.2 + #signs * 2.4 * small
	kit:add({
		shape = "tube",
		size = Vector3.new(tall, 0.4, 0.4),
		at = CFrame.new(x, floor + tall / 2, z) * ModelKit.UPRIGHT,
		color = STONE,
		outline = THIN,
		name = "Pole",
	})
	for index, sign in signs do
		-- L'axe X de la pancarte va vers son but ; on la lit des deux côtés
		local toward = math.atan2(-(sign.z - z), sign.x - x)
		local at = CFrame.new(x, floor + tall - (1.4 + (index - 1) * 2.4) * small, z) * CFrame.Angles(0, toward, 0)
		local board = kit:add({
			shape = "box",
			size = Vector3.new(7.4, 2, 0.6) * small,
			at = at * CFrame.new(2.6 * small, 0, 0),
			color = sign.color or STONE,
			outline = 0.1,
			name = "Board",
		})
		-- La pointe : un losange au bout
		kit:add({
			shape = "box",
			size = Vector3.new(1.42, 1.42, 0.56) * small,
			at = at * CFrame.new(6.3 * small, 0, 0) * CFrame.Angles(0, 0, math.pi / 4),
			color = sign.color or STONE,
			outline = 0.1,
			name = "Point",
		})
		for _, face in { Enum.NormalId.Front, Enum.NormalId.Back } do
			Build.write(board, face, sign.text, ModelKit.PAPER)
		end
	end
	return kit
end

-- Cette méthode permet de poser le grand repère provisoire d'une zone, une image dressée face à la ville : on le voit d'où qu'on soit. `rows` :
-- { image, width, y?, aside?, ahead?, hangs? }, du fond vers l'avant.
function Build.landmark(stage, id: string, turn: number, rows)
	for _, mark in Layout.LANDMARKS do
		if mark.id == id then
			local at = Build.place(mark.x, mark.z, turn)
			for index, row in rows do
				Build.card(stage.ground, {
					image = row.image,
					at = at * CFrame.new(row.aside or 0, row.y or 0, (row.ahead or index * 0.6)),
					width = row.width,
					fixed = true,
					both = true,
					hangs = row.hangs,
				})
			end
			stage.ground:add({
				shape = "tube",
				size = Vector3.new(16, mark.radius * 2, mark.radius * 2),
				at = at * CFrame.new(0, 8, 0) * ModelKit.UPRIGHT,
				color = ModelKit.INK,
				transparency = 1,
				name = "Collider",
				collide = true,
			})
		end
	end
end

-- Couleur du socle de chaque famille d'achats
local STANDS = {
	notch = Color3.fromRGB(255, 190, 60),
	pot = Color3.fromRGB(96, 206, 160),
	brush = Color3.fromRGB(255, 120, 120),
	scribble = Color3.fromRGB(176, 134, 255),
	shoes = Color3.fromRGB(120, 190, 255),
}

-- Cette méthode permet de poser le présentoir d'une famille d'achats dans une boutique, en attendant les étagères ; son nom dit lequel : « prize_pot ». Le
-- client y met l'article suivant et son prix (ShopView). `stands` : le modèle qui les réunit tous.
function Build.stand(kit, stands: Model, shop: string, kind: string, spot)
	local floor = Layout.floorAt(spot.x, spot.z)
	Build.disc(kit, spot.x, spot.z, 5, ModelKit.GOLD, "StandZone")
	kit:add({
		shape = "tube",
		size = Vector3.new(2, 6, 6),
		at = CFrame.new(spot.x, floor + 1, spot.z) * ModelKit.UPRIGHT,
		color = (STANDS :: any)[kind],
		outline = LINE,
		name = "Stand",
		collide = true,
	})
	local top = kit:add({
		shape = "tube",
		size = Vector3.new(0.4, 6.6, 6.6),
		at = CFrame.new(spot.x, floor + 2.1, spot.z) * ModelKit.UPRIGHT,
		color = ModelKit.PAPER,
		outline = LINE,
		name = `{shop}_{kind}`,
		collide = true,
	})
	local prompt = Instance.new("ProximityPrompt")
	prompt.Name = "Buy"
	prompt.ActionText = "Buy"
	prompt.HoldDuration = 0
	prompt.MaxActivationDistance = 11
	prompt.RequiresLineOfSight = false
	prompt.KeyboardKeyCode = Enum.KeyCode.E
	prompt.GamepadKeyCode = Enum.KeyCode.ButtonX
	prompt:SetAttribute("Kind", kind)
	prompt.Parent = top
	top.Parent = stands
end

Build.WOOD, Build.STONE = WOOD, STONE

return table.freeze(Build)
