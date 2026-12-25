-- Le château vu de la ville, chez son seul joueur : un nuage au-dessus du parc, où entre la tige du haricot, et dessus le château en petit, ses six étages
-- blancs ou peints comme le vrai (client/CastleView). Tout est en volume : on passe dessous et autour tous les jours, rien n'a de dos ni de tranche. Les
-- boules du nuage portent chacune leur trait, plus grand qu'elles et retourné : là où deux se touchent, il disparaît, et il n'en reste que le tour. Le
-- nuage s'efface quand la caméra y entre. Là-haut, il n'y est plus : on voit la vraie cité. Places : shared/Loft.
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

local LoftView = {}
local player = Players.LocalPlayer

local WHITE, INK = Color3.fromRGB(250, 250, 252), ModelKit.INK
-- Le nuage, et son trait, du bleu pâle des nuages dessinés
local CLOUD, RIM = Color3.fromRGB(255, 255, 255), Color3.fromRGB(150, 178, 214)
-- Épaisseur du trait du château et de celui du nuage : à cette distance, un stud fait trois pixels environ
local LINE, SOFT = 0.4, 0.45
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
-- Par étage : { body : son volume, fill : la couleur qui monte } ; ce qui se tourne : { part, print, at, ahead, image, storey, turn }
local tiers: { any }, cards: { any }, towers: { any } = {}, {}, {}
-- Les yeux et les dents : { print, name : nom du morceau de Castle.FACE sans son début, isFlipped }
local faces: { any } = {}
local known: string? = nil
local isKnown, isShown = false, false

-- Cette méthode permet de donner la couleur d'un étage peint.
local function tintOf(storey: number): Color3
	return Castle.TINTS[storey]:Lerp(WHITE, PALE)
end

-- Cette méthode permet de gonfler le nuage.
local function buildCloud(kit)
	for _, puff in puffs do
		kit:add({
			shape = "ball",
			size = puff.size,
			at = CFrame.new(puff.at),
			color = CLOUD,
			outline = SOFT,
			lineColor = RIM,
			name = "Cloud",
		})
	end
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
		-- La façade est plus basse que la vraie : le visage descend d'autant
		local y = math.min(piece.y * scale, first.size.Y - 0.2) - piece.size[2] * scale / 2
		if name == "Teeth" then
			y = DOOR[2]
		end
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
		at = frame * CFrame.new(0, DOOR[2] / 2, first.size.Z / 2),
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
	local cloud, castle = ModelKit.new("Cloud"), ModelKit.new("SmallCastle")
	buildCloud(cloud)
	buildCastle(castle)
	cloud.model.Parent, castle.model.Parent = folder, folder
	RoofView.watch("loft", function()
		return folder:GetDescendants()
	end, function(eye: Vector3, body: Vector3, wasAway: boolean)
		return Loft.isInside(puffs, eye, body, wasAway)
	end)
end

-- Cette méthode permet de tenir à jour ce qu'on voit de la ville, à chaque image : rien là-haut, ni à la longue-vue, où le nuage cacherait la page.
function LoftView.step()
	if not Sky.isOn() then
		return
	end
	local eye = workspace.CurrentCamera.CFrame.Position
	local isSeen = not Loft.isAloft(eye) and not CastleToys.isSpying()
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
end

return LoftView
