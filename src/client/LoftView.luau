-- Le château vu de la ville, chez son seul joueur : un nuage au-dessus du parc, où entre la tige du haricot, et dessus le château en petit, ses six étages
-- blancs ou peints comme le vrai (client/CastleView). Le château est en volume : on passe dessous et autour tous les jours. Le nuage est dessiné, avec les
-- touffes des îles (server/World/Islands), toujours parallèles à l'écran : ni dos, ni tranche, même d'en dessous. Derrière chacune, la même en plus grand et
-- plus sombre, reculée : il n'en dépasse que le tour du nuage, au trait épais des arbres. Il s'efface quand la caméra y entre. Là-haut, il n'y est plus :
-- on voit la vraie cité. Places : shared/Loft.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Art = require(Shared:WaitForChild("Art"))
local Castle = require(Shared:WaitForChild("Castle"))
local City = require(Shared:WaitForChild("City"))
local Loft = require(Shared:WaitForChild("Loft"))
local CardModel = require(Shared:WaitForChild("Models"):WaitForChild("CardModel"))
local ModelKit = require(Shared:WaitForChild("ModelKit"))
local Paper = require(Shared:WaitForChild("Paper"))
local Sky = require(Shared:WaitForChild("Sky"))

local CastleToys = require(script.Parent:WaitForChild("CastleToys"))
local RoofView = require(script.Parent:WaitForChild("RoofView"))
local ShopCamera = require(script.Parent:WaitForChild("ShopCamera"))

local LoftView = {}
local player = Players.LocalPlayer

local WHITE, INK = Color3.fromRGB(250, 250, 252), ModelKit.INK
-- Le nuage, éclairci : tourné vers le sol, il prenait le gris de l'ombre ; et ce qui assombrit le trait de son tour
local GLOW = 1.18
local CLOUD, RIM = Color3.new(GLOW, GLOW, GLOW), Color3.fromRGB(120, 140, 190)
-- Épaisseur du trait du château et du tour du nuage : à cette distance, un stud fait trois pixels environ
local LINE, THICK = 0.4, 0.45
-- Le tour du nuage est à tant de studs derrière lui ; on ne le retaille que s'il change de tant
local BACK, NOTCH = 9, 0.01
-- Derrière chaque touffe, une plaque opaque que son dessin couvre, en parts du dessin : une image ne cache rien au moteur, qui dessinait la fête et la colline
-- derrière le nuage (353 appels de dessin sans elles, 332 avec)
local CORE_WIDE, CORE_TALL, CORE_BACK = 0.66, 0.54, 0.5
-- Un étage peint, à peine éclairci ; la couleur qui monte dépasse du mur de tant
local PALE, FILL = 0.12, 0.12
local RADIUS, ROOF = Loft.RADIUS, Loft.ROOF
-- La porte : largeur, hauteur
local DOOR = { 9.5, 2.6 }
-- Un toit ou le bonnet se tourne vers la caméra par pas de tant de radians
local TURN = math.rad(1)

local folder = Instance.new("Folder")
folder.Name = "Loft"
local puffs: { Loft.Puff } = {}
-- [touffe] = { front, back : ses deux cartes, une seule au milieu du nuage, core : sa plaque, sink : de combien elle est plus bas, scale : taille de celle de derrière }
local clouds: { any } = {}
local moved, frames = {}, {}
-- Par étage : { body : son volume, fill : la couleur qui monte } ; ce qui se tourne : { part, print, at, ahead, image, storey, turn }
local tiers: { any }, cards: { any }, towers: { any } = {}, {}, {}
-- Les yeux et les dents : { print, name : nom du morceau de Castle.FACE sans son début, isFlipped }
local faces: { any } = {}
local known: string? = nil
local isKnown, isShown, isHeld = false, false, false
-- La caméra pour laquelle les touffes sont placées
local seenFrom: CFrame? = nil

-- Cette méthode permet de donner la couleur d'un étage peint.
local function tintOf(storey: number): Color3
	return Castle.TINTS[storey]:Lerp(WHITE, PALE)
end

-- Cette méthode permet de découper une touffe du nuage, plus grande de `more` studs tout autour, teintée de `color`.
local function newPuff(puff: Loft.Puff, name: string, more: number, color: Color3, parent: Instance): Part
	local part = Paper.part(name, Vector3.new(puff.width + more * 2, puff.height + more * 2, 0.05))
	local print = CardModel.print(part, Enum.NormalId.Back, puff.image, color)
	if puff.isFlipped then
		local size = Art.size(puff.image)
		Paper.crop(print, puff.image, { 0, 0, size.X, size.Y }, true)
	end
	part.Parent = parent
	return part
end

-- Cette méthode permet de découper la plaque opaque d'une touffe.
local function newCore(puff: Loft.Puff, parent: Instance): Part
	local box = Art.box(puff.image)
	local part =
		Paper.part("Core", Vector3.new(puff.width * box.width * CORE_WIDE, puff.height * box.height * CORE_TALL, 0.05))
	part.Transparency = 0
	part.Color = WHITE
	part.Material = Enum.Material.SmoothPlastic
	part.Parent = parent
	return part
end

-- Cette méthode permet de découper toutes les touffes du nuage ; `placeCloud` les met à leur place.
local function buildCloud(parent: Instance)
	for index, puff in puffs do
		clouds[index] = {
			front = newPuff(puff, "Cloud", 0, CLOUD, parent),
			back = if puff.isInner then nil else newPuff(puff, "CloudRim", THICK, RIM, parent),
			core = newCore(puff, parent),
			-- Le dessin n'est pas au milieu de son image
			sink = (Art.box(puff.image).y + Art.box(puff.image).height / 2 - 0.5) * puff.height,
			scale = 1,
		}
	end
end

-- Cette méthode permet de tourner les touffes vers l'écran, et de mettre derrière chacune celle qui en fait le tour ; caméra immobile, elle n'y touche pas.
local function placeCloud(camera: CFrame)
	if camera == seenFrom then
		return
	end
	seenFrom = camera
	table.clear(moved)
	table.clear(frames)
	local eye, look, turn = camera.Position, camera.LookVector, camera.Rotation
	for index, puff in puffs do
		local cloud, away = clouds[index], puff.at - eye
		table.insert(moved, cloud.front)
		table.insert(frames, turn + puff.at)
		table.insert(moved, cloud.core)
		table.insert(frames, turn + (puff.at + look * CORE_BACK - camera.UpVector * cloud.sink))
		if not cloud.back then
			continue
		end
		-- Reculée, elle est agrandie d'autant : à l'écran, elle reste derrière la sienne
		local far = math.max(away:Dot(look), 1)
		local scale = (far + BACK) / far
		if math.abs(scale - cloud.scale) > NOTCH * cloud.scale then
			cloud.scale = scale
			cloud.back.Size = Vector3.new((puff.width + THICK * 2) * scale, (puff.height + THICK * 2) * scale, 0.05)
		end
		table.insert(moved, cloud.back)
		table.insert(frames, turn + (eye + away * scale))
	end
	workspace:BulkMoveTo(moved, frames, Enum.BulkMoveMode.FireCFrameChanged)
end

-- Cette méthode permet de poser une image que `turnCards` tourne vers la caméra : `at` son milieu, `ahead` studs devant.
local function addCard(kit, image: string, storey: number, at: Vector3, wide: number, tall: number, ahead: number)
	local part = Paper.part("Card", Vector3.new(wide, tall, 0.05))
	local print = CardModel.print(part, Enum.NormalId.Back, image .. "_trait")
	part.Parent = kit.model
	table.insert(
		cards,
		{ part = part, print = print, at = at, ahead = ahead, image = image, storey = storey, turn = math.huge }
	)
end

-- Cette méthode permet de coller le visage sur la façade, le vrai en plus petit.
local function buildFace(kit, frame: CFrame)
	local first = Loft.tier(1)
	local scale = first.size.X / (Castle.BY_ID.front.box.maxX * 2)
	local front = first.size.Z / 2 + 0.08
	for _, own in { { "", -1 }, { "", 1 }, { "Teeth", 0 } } do
		local name, side = own[1] :: string, own[2] :: number
		local piece = Castle.FACE["asleep" .. name]
		local part = Paper.part("Face", Vector3.new(piece.size[1] * scale, piece.size[2] * scale, 0.05))
		-- La façade est plus basse que la vraie : ses yeux sont juste au-dessus des touffes, ses dents au haut de la porte
		local y = Loft.SILL + (if name == "Teeth" then DOOR[2] else 2.75)
		part.CFrame = frame * CFrame.new(side * piece.x * scale, y, front + (if side == 0 then 0.1 else 0))
		local print = CardModel.print(part, Enum.NormalId.Back, "chateau/visage")
		part.Parent = kit.model
		table.insert(faces, { print = print, name = name, isFlipped = side > 0 })
	end
end

-- Cette méthode permet de bâtir le petit château : six étages, chacun un peu plus étroit que celui d'en dessous, quatre tours et le bonnet.
local function buildCastle(kit)
	local frame = Loft.frame()
	for storey = 1, Loft.COUNT do
		local own = Loft.tier(storey)
		local body = kit:add({
			shape = "box",
			size = own.size,
			at = frame * CFrame.new(own.at),
			color = WHITE,
			outline = LINE,
			name = "Tier",
		})
		local fill = kit:add({
			shape = "box",
			size = own.size,
			at = frame * CFrame.new(own.at),
			color = tintOf(storey),
			transparency = 1,
			name = "Fill",
		})
		tiers[storey] = { body = body, fill = fill, own = own }
	end
	local first = Loft.tier(1)
	kit:add({
		shape = "box",
		size = Vector3.new(DOOR[1], DOOR[2], 0.3),
		at = frame * CFrame.new(0, Loft.SILL + DOOR[2] / 2, first.size.Z / 2),
		color = INK:Lerp(WHITE, 0.25),
		name = "Door",
	})
	buildFace(kit, frame)
	for _, tower in Loft.TOWERS do
		local at = Vector3.new(tower[2] * first.size.X / 2, tower[4] / 2, tower[3] * first.size.Z / 2)
		local body = kit:add({
			shape = "tube",
			size = Vector3.new(tower[4], RADIUS * 2, RADIUS * 2),
			at = frame * CFrame.new(at) * ModelKit.UPRIGHT,
			color = WHITE,
			outline = LINE,
			name = "Tower",
		})
		table.insert(towers, { body = body, storey = tower[1] })
		local tall = ROOF * Castle.ROOF.tall / Castle.ROOF.width
		local top = frame * Vector3.new(at.X, tower[4] + tall / 2 - 0.6, at.Z)
		addCard(kit, "chateau/toit", tower[1], top, ROOF, tall, RADIUS + 0.2)
	end
	local high = Loft.CASTLE.tall - Loft.HAT
	local wide = Loft.HAT * Castle.HAT.width / Castle.HAT.tall
	addCard(kit, "chateau/bonnet", Loft.COUNT, frame * Vector3.new(0, high + Loft.HAT / 2 - 0.2, 0), wide, Loft.HAT, 0)
end

-- Cette méthode permet de donner au petit château les couleurs du vrai : les étages peints, et celui qu'on peint jusqu'où il en est.
local function dress(state: City.State)
	local done = state.castle.floors
	local _, ink = City.next(state, "castle")
	for storey, tier in tiers do
		local isPainted = storey <= done
		tier.body.Color = if isPainted then tintOf(storey) else WHITE
		local part = if storey == done + 1 and ink then state.castle.spent / ink else 0
		tier.fill.Transparency = if part > 0 then 0 else 1
		if part > 0 then
			local size: Vector3, tall = tier.own.size, tier.own.size.Y * math.clamp(part, 0.05, 1)
			tier.fill.Size = Vector3.new(size.X + FILL, tall, size.Z + FILL)
			tier.fill.CFrame = Loft.frame() * CFrame.new(0, tier.own.at.Y - size.Y / 2 + tall / 2, 0)
		end
	end
	for _, tower in towers do
		tower.body.Color = if tower.storey <= done then tintOf(tower.storey) else WHITE
	end
	for _, card in cards do
		card.print.Texture = Art.id(card.image .. (if card.storey <= done then "_rempli" else "_trait"))
	end
	local look = if done >= Loft.COUNT then "awake" else "asleep"
	for _, face in faces do
		Paper.crop(face.print, "chateau/visage", Castle.FACE[look .. face.name].rect, face.isFlipped)
		-- Ses paupières ont la couleur du mur
		face.print.Color3 = if face.name == "" and look == "asleep" then tiers[1].body.Color else Color3.new(1, 1, 1)
	end
end

-- Cette méthode permet de tourner les toits et le bonnet vers la caméra ; déjà bien tournés, elle n'y touche pas.
local function turnCards(eye: Vector3)
	for _, card in cards do
		local turn = math.atan2(eye.X - card.at.X, eye.Z - card.at.Z)
		if math.abs(turn - card.turn) > TURN then
			card.turn = turn
			card.part.CFrame = CFrame.new(card.at) * CFrame.Angles(0, turn, 0) * CFrame.new(0, 0, card.ahead)
		end
	end
end

-- Cette méthode permet de bâtir le nuage et le petit château lorsque le client démarre, s'il y a un ciel.
function LoftView.start()
	if not Sky.isOn() then
		return
	end
	puffs = Loft.puffs()
	local cloud, castle = Instance.new("Model"), ModelKit.new("SmallCastle")
	cloud.Name = "Cloud"
	buildCloud(cloud)
	buildCastle(castle)
	cloud.Parent, castle.model.Parent = folder, folder
	local roof = RoofView.watch("loft", function()
		return folder:GetDescendants()
	end, function(eye: Vector3, body: Vector3, wasAway: boolean)
		return not isHeld and Loft.isInside(puffs, eye, body, wasAway)
	end)
	-- À demi effacé, le château serait tout noir : ses traits partent d'un coup, et ne reviennent qu'avec des murs pleins
	roof.rush = 1000
end

-- Cette méthode permet de tenir à jour ce qu'on voit de la ville, à chaque image : rien là-haut, ni à la longue-vue, où le nuage cacherait la page, ni
-- quand la caméra en revient. `isFlying` : son joueur y monte ou en descend ; il doit alors le voir, même la caméra tout près.
function LoftView.step(isFlying: boolean?)
	isHeld = isFlying == true
	if not Sky.isOn() then
		return
	end
	local camera = workspace.CurrentCamera.CFrame
	local eye = camera.Position
	local isSpying = CastleToys.isSpying() or ShopCamera.isOn() and eye.Y > Sky.Y
	local isSeen = not Loft.isAloft(eye) and not isSpying
	if isSeen ~= isShown then
		isShown = isSeen
		folder.Parent = if isSeen then workspace else nil
	end
	if not isSeen then
		return
	end
	local text = player:GetAttribute("City") :: string?
	if text ~= known or not isKnown then
		known, isKnown = text, true
		dress(City.read(text))
	end
	turnCards(eye)
	placeCloud(camera)
end

return LoftView
