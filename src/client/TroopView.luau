-- Affichage des gribouillis de tous les joueurs : des autocollants plats, toujours face à la caméra, qui sautillent,
-- peignent et ont chacun leur tic. Le serveur annonce ce que chacun fait (événement "scribble") ; la position affichée
-- est calculée ici (Gait), un peu plus vite pour arriver avec lui malgré ses départs et ses freinages en douceur.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Balance = require(Shared:WaitForChild("Balance"))
local Characters = require(Shared:WaitForChild("Characters"))
local CrewPour = require(Shared:WaitForChild("CrewPour"))
local Framing = require(Shared:WaitForChild("Framing"))
local Layout = require(Shared:WaitForChild("Layout"))
local Loft = require(Shared:WaitForChild("Loft"))
local ModelKit = require(Shared:WaitForChild("ModelKit"))
local Paper = require(Shared:WaitForChild("Paper"))
local Sky = require(Shared:WaitForChild("Sky"))
local Sling = require(Shared:WaitForChild("Sling"))
local Tail = require(Shared:WaitForChild("Tail"))
local StickerModel = require(Shared:WaitForChild("Models"):WaitForChild("StickerModel"))

local Effects = require(script.Parent:WaitForChild("Effects"))
local Gait = require(script.Parent:WaitForChild("Gait"))
local MoveModels = require(script.Parent:WaitForChild("Moves"):WaitForChild("MoveModels"))
local MonsterPoses = require(script.Parent:WaitForChild("MonsterPoses"))
local MonsterView = require(script.Parent:WaitForChild("MonsterView"))
local PerkView = require(script.Parent:WaitForChild("PerkView"))
local Tics = require(script.Parent:WaitForChild("Tics"))

-- `troops[joueur][id]` : gribouillis affichés ; `teams[joueur]` : l'équipe (attribut `Team`) qu'ils représentent ; `hidden` :
-- celui que notre joueur découvre dans une boulette, et qui ne doit pas se montrer avant ; `veil` : { x, z, radius } où personne ne se montre, le temps de
-- regarder une étagère ; `wall` : la marche du château que la nôtre peint en ce moment, où elle grimpe (client/CastleView)
-- `flatAt(x, z)` : la hauteur où marcher là où le plan dit un escalier que notre joueur n'a pas encore peint ; nil ailleurs
local TroopView = {
	troops = {},
	teams = {},
	hidden = nil :: string?,
	veil = nil :: any,
	wall = nil :: any,
	flatAt = nil :: ((number, number) -> number?)?,
}

-- Là où l'on range qui ne doit pas se voir : sous le parc, plutôt qu'éteint
local BURIED = CFrame.new(0, -200, 40)

local folder = Instance.new("Folder")
folder.Name = "Scribbles"
folder.Parent = workspace

local random = Random.new()
local clock = 0
-- Battements du versement (CrewPour)
local pourBeat = 0
local parts, frames = {}, {}
-- [joueur] : sa trace dans le ciel, que suit sa troupe (Tail)
local tails: { [number]: any } = {}
-- Le cri de Zippy : sursaut (secondes, studs), vitesse à laquelle il atteint la troupe, et traits de vitesse { hauteur, longueur, recul }
local STARTLE, STARTLE_HOP, SHOUT_SPEED = 0.4, 2.8, 45
local DASHES = { { 0.2, 0.62, 0.12 }, { 0.5, 0.9, 0 }, { 0.8, 0.5, 0.2 } }
local DASH_WIDE, DASH_TALL = 4.6, 3.6
-- Diamètre de l'ombre
local SHADOW = 2.7
-- Sa vitesse la plus grande, en part de celle que lui donne le serveur ; plus loin que `LOST` studs, il est téléporté
local HASTE, LOST = 1.25, 70
-- « Zzz » d'un gribouillis qui dort : taille en studs, transparence ; un sur deux seulement en a un
local DOZE_WIDE, DOZE_TALL, DOZE_FADE = 2.4, 1.3, 0.2
-- D'où part la goutte qu'il verse, au-dessus de ses pieds
local HEAD = 3.4
-- Derrière un planeur : part du chemin qu'il rattrape par seconde
local SKY_PACE = 5
-- Rangs du V, et studs d'un V au suivant
local SKY_ROWS, SKY_WING = 4, 9
-- Au mur du château : part du chemin faite par seconde, et de combien il monte et descend autour de la peinture
local CLAMBER_PACE, CLAMBER_SWAY = 6, 0.9
-- Il se bat dès qu'il est à tant de studs de sa place contre le monstre, même si celui-ci bouge
local GRIPS = 2.6

-- Cette méthode permet de connaître la hauteur où marche un gribouillis à l'écran : celle du plan, sauf sur un escalier du château encore à plat.
local function treadAt(x: number, z: number): number
	return TroopView.flatAt and TroopView.flatAt(x, z) or Layout.treadAt(x, z)
end

-- Cette méthode permet de faire naître un gribouillis près de son joueur lorsqu'il rejoint la troupe, dans la case `index`.
local function spawnScribble(id: string, index: number, at: Vector3)
	local sticker = StickerModel.build(id, false)
	sticker.part.Parent = folder
	local shadow = ModelKit.blob(SHADOW)
	shadow.Parent = folder
	local x, z = Layout.followSpot(index, at.X, at.Z)
	local scribble = {
		sticker = sticker,
		shadow = shadow,
		index = index,
		style = Characters.BY_ID[id],
		mode = "follow",
		pace = 1,
		joyUntil = clock + 1.6,
		idleSince = clock,
		facing = 1,
		turn = 1,
		-- Sa taille, 1 d'ordinaire (Mégalo géant), et ce qu'on appelle à chacun de ses pas
		size = 1,
		onStep = nil,
		dashes = nil :: any,
		doze = nil :: any,
	}
	-- Chacun son rythme : la troupe ne sautille pas d'un seul bloc
	scribble.tempo = random:NextNumber(0.85, 1.15)
	Gait.place(scribble, x, z, treadAt)
	return scribble
end

-- Cette méthode permet de tracer au feutre les traits de vitesse d'un gribouillis, la première fois qu'il file.
local function newDashes()
	local part = Paper.part("Dashes", Vector3.new(DASH_WIDE, DASH_TALL, 0.05))
	local canvas = Paper.canvas(part, Enum.NormalId.Front, DASH_WIDE, DASH_TALL)
	local marks = {}
	for index = 1, #DASHES do
		local mark = Instance.new("Frame")
		mark.BackgroundColor3 = ModelKit.INK
		mark.BorderSizePixel = 0
		local corner = Instance.new("UICorner")
		corner.CornerRadius = UDim.new(0.5, 0)
		corner.Parent = mark
		mark.Parent = canvas
		marks[index] = mark
	end
	return { part = part, marks = marks }
end

-- Cette méthode permet d'écrire le « Zzz » d'un gribouillis, la première fois qu'il dort.
local function newDoze(): Part
	local part = Paper.part("Doze", Vector3.new(DOZE_WIDE, DOZE_TALL, 0.05))
	local label = Instance.new("TextLabel")
	label.Size = UDim2.fromScale(1, 1)
	label.BackgroundTransparency = 1
	label.Font = Enum.Font.FredokaOne
	label.Text = "Zzz"
	label.TextScaled = true
	label.TextColor3 = ModelKit.PAPER
	label.TextTransparency = DOZE_FADE
	local stroke = Instance.new("UIStroke")
	stroke.Thickness, stroke.Color, stroke.Transparency = 3, ModelKit.INK, DOZE_FADE
	stroke.Parent = label
	label.Parent = Paper.canvas(part, Enum.NormalId.Front, DOZE_WIDE, DOZE_TALL)
	return part
end

-- Cette méthode permet de poser le « Zzz » au-dessus d'un gribouillis qui dort, où il monte et descend lentement ; sinon il disparaît.
local function poseDoze(scribble, isAsleep: boolean, facingCamera: CFrame)
	if not isAsleep or scribble.index % 2 == 0 then
		if scribble.doze then
			scribble.doze.Parent = nil
		end
		return
	end
	scribble.doze = scribble.doze or newDoze()
	scribble.doze.Parent = folder
	table.insert(parts, scribble.doze)
	local rise = scribble.sticker.size.X * 0.5 + 1.6 + 0.35 * math.sin(clock * 1.6 + scribble.index)
	table.insert(frames, CFrame.new(scribble.x, scribble.y + rise, scribble.z) * facingCamera)
end

-- Cette méthode permet de retirer un gribouillis de l'écran lorsqu'il quitte la troupe.
local function despawn(scribble)
	scribble.sticker.part:Destroy()
	scribble.shadow:Destroy()
	if scribble.dashes then
		scribble.dashes.part:Destroy()
	end
	if scribble.doze then
		scribble.doze:Destroy()
	end
	if scribble.plane then
		scribble.plane.model:Destroy()
	end
end

-- Cette méthode permet d'ajuster les gribouillis affichés lorsque l'équipe du joueur change : ceux qui restent gardent
-- leur place à l'écran, même s'ils changent de case.
local function sync(player: Player, at: Vector3)
	local old = TroopView.troops[player.UserId] or {}
	local team = (player:GetAttribute("Team") :: string?) or ""
	local hidden = if player == Players.LocalPlayer then TroopView.hidden else nil
	local shown = if hidden then `{team}|{hidden}` else team
	if TroopView.teams[player.UserId] == shown then
		return old
	end
	local troop = {}
	for slot, id in string.split(team, ",") do
		if Characters.BY_ID[id] and id ~= hidden then
			troop[id] = old[id] or spawnScribble(id, slot, at)
			troop[id].index = slot
		end
	end
	for id, scribble in old do
		if not troop[id] then
			despawn(scribble)
		end
	end
	TroopView.troops[player.UserId], TroopView.teams[player.UserId] = troop, shown
	return troop
end

-- Cette méthode permet de retirer la troupe d'un joueur lorsqu'il quitte le serveur.
function TroopView.remove(player: Player)
	for _, scribble in TroopView.troops[player.UserId] or {} do
		despawn(scribble)
	end
	TroopView.troops[player.UserId], TroopView.teams[player.UserId] = nil, nil
	tails[player.UserId] = nil
end

-- Cette méthode permet de noter la nouvelle activité d'un gribouillis lorsque le serveur l'annonce.
function TroopView.onEvent(event)
	local scribble = (TroopView.troops[event.playerId] or {})[event.id]
	if scribble then
		scribble.mode, scribble.pace = event.mode, event.pace
		scribble.goalX, scribble.goalZ, scribble.faceX = event.x, event.z, event.faceX
		scribble.foe = event.monster
	end
end

-- Cette méthode permet de lister les bagarres des autres joueurs : où est la mêlée, par joueur et par monstre. Leurs monstres ne sont qu'à eux.
function TroopView.brawls(): { [string]: { x: number, z: number } }
	local brawls: { [string]: any } = {}
	for playerId, troop in TroopView.troops do
		for _, scribble in if playerId == Players.LocalPlayer.UserId then {} else troop do
			if scribble.isBrawling and scribble.faceX then
				local key = `{playerId}:{scribble.foe}`
				local brawl = brawls[key] or { x = 0, z = 0, count = 0 }
				brawl.x, brawl.z, brawl.count = brawl.x + scribble.x, brawl.z + scribble.z, brawl.count + 1
				brawls[key] = brawl
			end
		end
	end
	for _, brawl in brawls do
		brawl.x, brawl.z = brawl.x / brawl.count, brawl.z / brawl.count
	end
	return brawls
end

-- Cette méthode permet de faire sauter de joie toute une troupe lorsqu'il y a de quoi.
function TroopView.cheer(playerId: number, seconds: number)
	for _, scribble in TroopView.troops[playerId] or {} do
		scribble.joyUntil = clock + seconds
	end
end

-- Cette méthode permet de faire décoller avec son joueur la troupe qui le suit, le temps d'un saut de rampe.
function TroopView.leap(playerId: number, seconds: number)
	for _, scribble in TroopView.troops[playerId] or {} do
		-- L'un après l'autre, comme une chenille
		scribble.leapAt = clock + 0.06 * scribble.index
		scribble.leapSeconds = seconds
	end
end

-- Cette méthode permet d'emporter une troupe dans le vol de son joueur au lance-pierres, de `from` à `to` (au sol) : ceux qui le suivaient partent
-- l'un après l'autre par la même courbe. `isBlown` : la baleine les souffle tous à la fois, chacun de là où il est. `course` : une autre courbe que celle
-- du lance-pierres, { at (de, vers, 0 à 1), seconds, age? } ; `age()` : secondes de vol de son joueur. Il avance avec la physique, nous avec les images :
-- à bas régime, chacun son horloge mettait la troupe 45 studs devant lui.
function TroopView.ride(playerId: number, from: Vector3, to: Vector3, isBlown: boolean?, course: any)
	for _, scribble in TroopView.troops[playerId] or {} do
		scribble.act, scribble.sky, scribble.clamber = nil, nil, nil
		if scribble.plane then
			scribble.plane.model.Parent = nil
		end
		if isBlown then
			-- Vers la place qu'il aura derrière son joueur, une fois retombé
			local x, z = Layout.followSpot(scribble.index, to.X, to.Z)
			scribble.ride = {
				from = Vector3.new(scribble.x, treadAt(scribble.x, scribble.z), scribble.z),
				to = Vector3.new(x, to.Y, z),
				isBlown = true,
				at = clock + 0.03 * scribble.index,
			}
		else
			scribble.ride = {
				from = from,
				to = to,
				late = 0.09 * scribble.index,
				at = clock + (if course then 0 else Sling.PULL) + 0.09 * scribble.index,
				course = course,
			}
		end
	end
end

-- Cette méthode permet d'emmener une troupe derrière le planeur de son joueur, chacun sur son avion en papier (`isOpen`), puis de la reposer.
function TroopView.glide(playerId: number, isOpen: boolean)
	for _, scribble in TroopView.troops[playerId] or {} do
		if isOpen then
			scribble.act, scribble.ride, scribble.clamber = nil, nil, nil
			scribble.sky = scribble.sky or { at = Vector3.new(scribble.x, scribble.y, scribble.z) }
			scribble.sky.isDown = false
		elseif scribble.sky then
			scribble.sky.isDown = true
		end
	end
end

-- Cette méthode permet de faire voler un gribouillis en V derrière son joueur, ou, planeur replié, de le ramener au sol à sa place.
local function soar(scribble, root: BasePart, dt: number)
	local sky = scribble.sky
	local look = Vector3.new(root.CFrame.LookVector.X, 0, root.CFrame.LookVector.Z)
	look = if look.Magnitude > 0.01 then look.Unit else Vector3.new(0, 0, -1)
	local at
	if sky.isDown then
		local x, z = Layout.followSpot(scribble.index, root.Position.X, root.Position.Z)
		local goal = Vector3.new(x, treadAt(x, z), z)
		at = sky.at:Lerp(goal, 1 - math.exp(-dt * SKY_PACE))
		if (goal - at).Magnitude < 1.2 then
			scribble.sky = nil
			if scribble.plane then
				scribble.plane.model.Parent = nil
			end
			Gait.place(scribble, goal.X, goal.Z, treadAt)
			return
		end
	else
		-- Quatre rangs, pas plus : au-delà, ils passeraient entre le joueur et sa caméra. Les suivants élargissent le V
		local pair, side = math.ceil(scribble.index / 2) - 1, if scribble.index % 2 == 0 then 1 else -1
		local row, wing = pair % SKY_ROWS + 1, pair // SKY_ROWS
		local right = Vector3.new(-look.Z, 0, look.X)
		local aside, back = 2.6 + 2.2 * row + SKY_WING * wing, 3 + 3.4 * row
		local spot = right * (side * aside) - look * back - Vector3.new(0, 2.4 + 0.3 * row, 0)
		-- Depuis son joueur : à cette vitesse, courir après un point du monde le laisserait loin derrière
		sky.from = (sky.from or sky.at - root.Position):Lerp(spot, 1 - math.exp(-dt * SKY_PACE))
		local sway = math.sin(clock * 2.6 + scribble.index * 1.7)
		at = root.Position + sky.from + Vector3.new(0, sway * 0.35, 0)
	end
	sky.from = if sky.isDown then nil else sky.from
	sky.at = at
	Gait.place(scribble, at.X, at.Z, function()
		return at.Y
	end)
	local plane = scribble.plane or MoveModels.plane(ModelKit.PAINTS[scribble.style.ink or scribble.index % 3 + 1])
	scribble.plane = plane
	plane.model.Parent = folder
	local frame = CFrame.lookAt(at, at + look)
		* CFrame.Angles(0.12, 0, math.sin(clock * 2.6 + scribble.index * 1.7) * 0.2)
	for _, piece in plane.pieces do
		table.insert(parts, piece.part)
		table.insert(frames, frame * piece.offset)
	end
end

-- Cette méthode permet de faire grimper un gribouillis à la marche que peint son joueur, à la hauteur de la couleur. `wall` : `spot(rang, combien)`, là où
-- il se tient, et `isDone` : la marche est finie, il saute dessus.
local function clamber(scribble, wall: any, count: number, dt: number)
	local at = scribble.clamber or Vector3.new(scribble.x, scribble.y, scribble.z)
	local goal = wall.spot(scribble.index, count)
	if not wall.isDone then
		goal += Vector3.new(0, math.sin(clock * 3.1 + scribble.index * 2.3) * CLAMBER_SWAY, 0)
	end
	-- Chacun son allure : ils n'arrivent pas d'un bloc
	at = at:Lerp(goal, 1 - math.exp(-dt * CLAMBER_PACE * scribble.tempo))
	scribble.clamber = at
	Gait.place(scribble, at.X, at.Z, function()
		return at.Y
	end)
end

-- Cette méthode permet de lâcher le mur, dès que son joueur s'arrête de peindre ou qu'il a autre chose à faire : il retombe sur place, puis marche comme
-- d'habitude. Le ramener en l'air jusqu'à son joueur le faisait glisser au-dessus du vide.
local function letGo(scribble)
	local at = scribble.clamber
	scribble.clamber = nil
	Gait.place(scribble, at.X, at.Z, treadAt)
	scribble.lift = math.max(at.Y - scribble.ground, 0)
	scribble.y = scribble.ground + scribble.lift
end

-- Cette méthode permet de savoir où en est le vol d'un gribouillis au lance-pierres : 0 à 1 ; négatif, il attend son tour. nil : il ne vole pas.
local function rideOf(scribble): number?
	local ride = scribble.ride
	local course = ride and ride.course
	if course then
		return (if course.age then course.age() - ride.late else clock - ride.at) / course.seconds
	end
	return if ride then (clock - ride.at) / Sling.FLIGHT else nil
end

-- Cette méthode permet de connaître la place affichée d'un gribouillis, à ses pieds, lorsqu'un effet part de lui ; nil s'il n'est pas là.
function TroopView.place(playerId: number, id: string): Vector3?
	local scribble = (TroopView.troops[playerId] or {})[id]
	return scribble and Vector3.new(scribble.x, Layout.groundAt(scribble.x, scribble.z), scribble.z)
end

-- Cette méthode permet de faire jouer un geste à un gribouillis, sur place : `gesture(t)` renvoie sa déformation (voir Tics) et son
-- échelle ; `toward` : ce vers quoi il se tourne.
function TroopView.act(playerId: number, id: string, gesture: (number) -> any, seconds: number, toward: Vector3?)
	local scribble = (TroopView.troops[playerId] or {})[id]
	if scribble then
		scribble.act = { gesture = gesture, from = clock, seconds = seconds, toward = toward }
	end
end

-- Cette méthode permet de presser toute une troupe pendant `seconds` secondes au cri de `id` : chacun sursaute quand il l'entend, puis
-- file, penché en avant, avec des traits de vitesse.
function TroopView.hurry(playerId: number, id: string, seconds: number)
	local troop = TroopView.troops[playerId] or {}
	local from = troop[id]
	for _, scribble in troop do
		local away = if from then math.sqrt((scribble.x - from.x) ^ 2 + (scribble.z - from.z) ^ 2) else 0
		scribble.startleAt = if scribble ~= from then clock + 0.1 + away / SHOUT_SPEED else nil
		scribble.hurryUntil = clock + seconds
	end
end

-- Cette méthode permet de faire sursauter toute une troupe lorsque quelque chose tombe en `from` : chacun quand le choc l'atteint.
function TroopView.startle(playerId: number, from: Vector3)
	for _, scribble in TroopView.troops[playerId] or {} do
		local away = math.sqrt((scribble.x - from.X) ^ 2 + (scribble.z - from.Z) ^ 2)
		scribble.startleAt = clock + away / SHOUT_SPEED
	end
end

-- Cette méthode permet de connaître le milieu d'une troupe, sans compter `id` ; nil s'il est seul.
function TroopView.center(playerId: number, id: string): Vector3?
	local sum, count = Vector3.zero, 0
	for other, scribble in TroopView.troops[playerId] or {} do
		if other ~= id then
			sum += Vector3.new(scribble.x, 0, scribble.z)
			count += 1
		end
	end
	return if count > 0 then sum / count else nil
end

-- Cette méthode permet de savoir ce que fait un gribouillis d'après le serveur ("run", "paint", "follow"…).
function TroopView.modeOf(playerId: number, id: string): string?
	local scribble = (TroopView.troops[playerId] or {})[id]
	return scribble and scribble.mode
end

-- Cette méthode permet de savoir d'où part la goutte suivante de la troupe, à chaque battement du versement (CrewPour) ; nil : aucune cette fois. Tous
-- aident, sauf qui dort après un KO.
function TroopView.nextPourer(playerId: number): Vector3?
	local awake = {}
	for id, scribble in TroopView.troops[playerId] or {} do
		if scribble.mode ~= "rest" then
			table.insert(awake, { id = id, index = scribble.index })
		end
	end
	table.sort(awake, function(a, b)
		return a.index < b.index
	end)
	pourBeat += 1
	local rank = CrewPour.thrower(pourBeat, #awake)
	local spot = if rank then TroopView.place(playerId, awake[rank].id) else nil
	return spot and spot + Vector3.new(0, HEAD, 0)
end

-- Cette méthode permet de changer la taille d'un gribouillis lorsque son coup le rend géant.
function TroopView.setSize(playerId: number, id: string, size: number)
	local scribble = (TroopView.troops[playerId] or {})[id]
	if scribble then
		scribble.size = size
	end
end

-- Cette méthode permet de suivre chaque pas d'un gribouillis : `onStep(at, heading)` à chaque fois qu'il retombe ; nil pour cesser.
function TroopView.onStep(playerId: number, id: string, onStep: ((Vector3, Vector3) -> ())?)
	local scribble = (TroopView.troops[playerId] or {})[id]
	if scribble then
		scribble.onStep = onStep
	end
end

-- Cette méthode permet de savoir où en est le vol d'un gribouillis : 0 à 1, ou nil s'il est au sol ou occupé à peindre.
local function leapOf(scribble): number?
	local t = scribble.leapAt and (clock - scribble.leapAt) / scribble.leapSeconds
	return if t and t >= 0 and t <= 1 and scribble.mode == "follow" then t else nil
end

-- Cette méthode permet de savoir où en est le tic d'un gribouillis à l'arrêt : 0 à 1 pendant le tic, sinon nil.
local function ticProgress(scribble): number?
	local style = scribble.style
	if not style.tic then
		return nil
	end
	local since = clock - scribble.idleSince - style.every * (0.5 + 0.13 * scribble.index)
	if since < 0 then
		return nil
	end
	local phase = since % (style.every + style.lasts)
	if phase >= style.lasts then
		scribble.spilled = false
		return nil
	end
	return phase / style.lasts
end

-- Cette méthode permet de poser les traits de vitesse derrière un gribouillis qui file ; sinon ils disparaissent.
local function poseDashes(scribble, isRushing: boolean, feet: Vector3, facingCamera: CFrame, right: Vector3)
	if not isRushing then
		if scribble.dashes then
			scribble.dashes.part.Parent = nil
		end
		return
	end
	local dashes = scribble.dashes or newDashes()
	scribble.dashes = dashes
	dashes.part.Parent = folder
	for index, mark in dashes.marks do
		-- Ils s'allongent et raccourcissent, chacun à son tour
		local beat = 0.65 + 0.35 * math.sin(clock * 22 + index * 2 + scribble.index)
		mark.Size = UDim2.new(DASHES[index][2] * beat, 0, 0, 13)
		-- Leur bout net est du côté de celui qui court
		if dashes.side ~= scribble.facing then
			local isRight, back = scribble.facing > 0, DASHES[index][3]
			mark.AnchorPoint = Vector2.new(if isRight then 1 else 0, 0.5)
			mark.Position = UDim2.fromScale(if isRight then 1 - back else back, DASHES[index][1])
		end
	end
	local side = scribble.facing
	dashes.side = side
	local at = feet - right * (side * (scribble.sticker.size.X * 0.5 + DASH_WIDE * 0.42)) + Vector3.new(0, 2.3, 0)
	table.insert(parts, dashes.part)
	table.insert(frames, CFrame.new(at) * facingCamera)
end

-- Cette méthode permet de poser l'autocollant d'un gribouillis selon son allure ; `right` : la droite de la caméra ; `isLoud` : il
-- peint au son du mur d'enceintes.
local function pose(
	scribble,
	dt: number,
	moving: boolean,
	painting: boolean,
	facingCamera: CFrame,
	right: Vector3,
	isLoud: boolean
)
	local joyful = clock < scribble.joyUntil
	local isAsleep = false
	local ground = scribble.y
	local slide, hop, roll, squash, poke = 0, 0, 0, 0, 0
	local offsetX, offsetZ = 0, 0
	-- Ce qu'il fait : d'une activité à l'autre, sa pose glisse (Gait.blend)
	local activity = "idle"
	local scale = 1
	local shift = Vector3.zero
	local isHurried = clock < (scribble.hurryUntil or 0)
	local startle = scribble.startleAt and (clock - scribble.startleAt) / STARTLE

	local act = scribble.act
	if act and clock >= act.from + act.seconds then
		scribble.act, act = nil, nil
	end
	local ride = rideOf(scribble)
	local leap = if ride and ride >= 0 then ride else leapOf(scribble)
	if act then
		activity = "act"
		local move = act.gesture((clock - act.from) / act.seconds)
		slide, hop, roll, squash, poke =
			move.slide or 0, move.hop or 0, move.roll or 0, move.squash or 0, move.poke or 0
		scale = move.scale or 1
		-- Il s'écarte du joueur, le temps de son geste
		shift = move.shift or shift
		-- De face dès la première image : se retourner le montrerait par la tranche en plein geste
		scribble.turn = scribble.facing
	elseif scribble.sky then
		-- Debout sur son avion, il tangue
		activity = "fly"
		roll = math.sin(clock * 2.6 + scribble.index * 1.7) * 0.14
	elseif leap then
		activity = "leap"
		-- Au lance-pierres, sa hauteur est déjà celle de la courbe
		hop = if ride then 0 else Balance.boost.height * 0.8 * 4 * leap * (1 - leap)
		roll = leap * leap * (3 - 2 * leap) * math.pi * 2
	elseif scribble.mode == "point" and not moving then
		-- Il montre le dessin : de grands bonds penchés vers lui
		activity = "point"
		hop = math.abs(math.sin(clock * 6)) * 1.8
		roll = 0.35 + 0.15 * math.sin(clock * 12)
		squash = 0.1 - hop * 0.1
	elseif scribble.mode == "rest" and not moving then
		-- Couché sur le côté, il respire ; un sur deux regarde de l'autre côté
		activity, isAsleep = "sleep", true
		scribble.facing = if scribble.index % 2 == 0 then 1 else -1
		scribble.turn = scribble.facing
		roll = math.pi / 2 + 0.05
		hop = scribble.sticker.size.X * 0.36
		-- Il bascule vers l'arrière : on le recentre sur sa place
		slide = scribble.sticker.size.Y * 0.45
		squash = 0.035 * math.sin(clock * 2 + scribble.index)
	elseif startle and startle >= 0 and startle < 1 then
		-- Le cri l'atteint : il décolle, tout étiré
		activity = "startle"
		local jump = math.sin(startle * math.pi)
		hop = STARTLE_HOP * jump
		squash = -0.34 * jump
		roll = 0.12 * math.sin(clock * 60)
	elseif joyful then
		activity = "joy"
		hop = math.abs(math.sin(clock * 9 + scribble.index)) * 1.4
		roll = math.sin(clock * 9 + scribble.index) * 0.22
		squash = 0.12 - hop * 0.16
	elseif scribble.isBrawling then
		activity = "fight"
		local blow = MonsterPoses.brawl(clock * (if isHurried then 1.5 else 1), scribble.index)
		slide, hop, roll, squash = blow.slide, blow.hop, blow.roll, blow.squash
	elseif moving then
		activity = if isHurried then "rush" else "walk"
		hop, roll, squash = Gait.stridePose(scribble)
		if isHurried then
			roll -= 0.34 * scribble.arc
			-- Un peu de poussière jaune derrière lui
			if clock >= (scribble.dustAt or 0) then
				scribble.dustAt = clock + 0.16
				Effects.drop(Vector3.new(scribble.x, ground + 0.3, scribble.z), function()
					return Vector3.new(scribble.x - scribble.vx * 0.06, ground + 0.2, scribble.z - scribble.vz * 0.06)
				end, ModelKit.PAINTS[3], 0.28, 0.8, 0.55)
			end
		end
	elseif painting then
		activity = "paint"
		local rate = if isHurried then 2 else 1
		roll = math.sin(clock * 17 * rate + scribble.index) * 0.13 * rate
		slide = math.sin(clock * 17 * rate + scribble.index) * 0.25 * rate
		squash = 0.05 * math.sin(clock * 21)
		if isLoud then
			-- Il danse en peignant
			hop = math.abs(math.sin(clock * 11 + scribble.index)) * 1.3
			roll *= 2.2
		end
	elseif isHurried then
		-- Rien à faire ? Il trépigne sur place
		activity = "fidget"
		hop = math.abs(math.sin(clock * 17 + scribble.index)) * 0.8
		roll = math.sin(clock * 17 + scribble.index) * 0.16
	else
		squash = 0.03 * math.sin(clock * 3.2 + scribble.index)
		local t = ticProgress(scribble)
		if t then
			activity = "tic"
			local tic = Tics.MOVES[scribble.style.tic](t)
			slide, hop, roll, squash, poke = tic.slide or 0, tic.hop or 0, tic.roll or 0, tic.squash or 0, tic.poke or 0
			if scribble.style.tic == "circle" then
				offsetX, offsetZ, scribble.facing = Tics.orbit(t)
			elseif scribble.style.tic == "trip" and t > 0.2 and not scribble.spilled then
				-- Ses pots se renversent
				scribble.spilled = true
				Effects.burst(
					Vector3.new(scribble.x, ground, scribble.z) + right * scribble.facing * 2,
					ModelKit.PAINTS,
					6,
					2.2
				)
			end
		end
	end

	-- Il se retourne comme une carte, en passant par la tranche
	Gait.turn(scribble, dt)
	local shown = { slide = slide, hop = hop, roll = roll, squash = squash, poke = poke, x = offsetX, z = offsetZ }
	Gait.blend(scribble, shown, activity, dt)
	hop, squash = shown.hop, shown.squash
	local side = if scribble.turn >= 0 then 1 else -1
	local flatness = math.max(math.abs(scribble.turn), 0.12)
	-- Son penché suit le demi-tour ; un tour complet, lui, ne change pas de sens en route
	local lean = if math.abs(shown.roll) > 1 then scribble.facing else scribble.turn
	local sticker = scribble.sticker
	StickerModel.show(sticker, painting or act ~= nil or scribble.isBrawling, side < 0)

	scale *= scribble.size
	hop *= scribble.size
	local size = sticker.size
	local wide = size.X * (1 + squash * 0.6) * flatness * scale
	local tall = size.Y * (1 - squash) * scale
	if math.abs(wide - sticker.part.Size.X) > 0.03 or math.abs(tall - sticker.part.Size.Y) > 0.03 then
		sticker.part.Size = Vector3.new(wide, tall, 0.05)
	end
	local feet = Vector3.new(scribble.x + shown.x, ground + hop, scribble.z + shown.z)
		+ right * (shown.slide * scribble.turn)
		+ shift
	-- Penche autour de ses pieds ; de face, l'axe Z de la pièce s'éloigne de la caméra
	table.insert(parts, sticker.part)
	table.insert(
		frames,
		CFrame.new(feet)
			* facingCamera
			* CFrame.new(0, 0, -shown.poke)
			* CFrame.Angles(0, 0, -shown.roll * lean)
			* CFrame.new(0, tall / 2, 0)
	)
	table.insert(parts, scribble.shadow)
	-- Couché, son ombre est sous son corps, pas sous ses pieds
	local under = if isAsleep then Vector3.new(scribble.x, 0, scribble.z) else feet
	local floor = if scribble.sky or scribble.clamber then treadAt(under.X, under.Z) else ground
	table.insert(frames, CFrame.new(under.X, floor + 0.12, under.Z) * ModelKit.UPRIGHT)
	local round = SHADOW * scribble.size
	if math.abs(scribble.shadow.Size.Y - round) > 0.05 then
		scribble.shadow.Size = Vector3.new(0.05, round, round)
	end
	poseDoze(scribble, isAsleep, facingCamera)
	poseDashes(
		scribble,
		isHurried and moving and not scribble.isBrawling and not act and not leap,
		feet,
		facingCamera,
		right
	)
end

-- Cette méthode permet de situer la place d'un combattant contre le monstre tel qu'on le voit : à ses côtés, puis derrière lui, par ordre de case.
-- Chez les autres joueurs, là où le serveur l'envoie.
local function fightSpot(scribble, isOurs: boolean): (number, number)
	if isOurs and scribble.foe then
		local rank = 1
		for _, other in TroopView.troops[Players.LocalPlayer.UserId] or {} do
			if other.mode == "fight" and other.foe == scribble.foe and other.index < scribble.index then
				rank += 1
			end
		end
		local spot, foe = MonsterView.spot(scribble.foe, rank)
		if spot and foe then
			scribble.faceX = foe.X
			return spot.X, spot.Z
		end
	end
	return scribble.goalX, scribble.goalZ
end

-- Cette méthode permet de mener un gribouillis vers son but, à sa place derrière le joueur ou au dessin que le serveur lui donne ; renvoie
-- vrai tant qu'il marche, dernier bond compris.
local function advance(scribble, root: BasePart, dt: number, isOurs: boolean, tail: any, count: number): boolean
	scribble.isBrawling = false
	if scribble.sky then
		soar(scribble, root, dt)
		return false
	end
	-- Il fait son coup sur place
	if scribble.act then
		Gait.stay(scribble)
		return false
	end
	local ride = rideOf(scribble)
	if ride and ride >= 0 then
		local course = scribble.ride
		local at = (if course.course then course.course.at else Sling.at)(course.from, course.to, ride)
		if ride >= 1 then
			scribble.ride = nil
			local x, z = course.to.X, course.to.Z
			if not course.isBlown then
				x, z = Layout.followSpot(scribble.index, x, z)
			end
			Gait.place(scribble, x, z, treadAt)
			return false
		end
		Gait.place(scribble, at.X, at.Z, function()
			return at.Y
		end)
		return false
	elseif ride then
		Gait.stay(scribble)
		return false
	end
	local wall = if isOurs and (scribble.mode == "follow" or not scribble.goalX) then TroopView.wall else nil
	if wall then
		clamber(scribble, wall, count, dt)
		return false
	elseif scribble.clamber then
		letGo(scribble)
	end
	local goalX, goalZ, manner = scribble.goalX, scribble.goalZ, Gait.ERRAND
	if scribble.mode == "follow" or not goalX then
		if tail then
			goalX, goalZ = Tail.spot(tail, scribble.index, count, root.Position.X, root.Position.Z)
		else
			goalX, goalZ = Layout.followSpot(scribble.index, root.Position.X, root.Position.Z)
		end
		manner = Gait.FOLLOW
	elseif scribble.mode == "fight" then
		goalX, goalZ = fightSpot(scribble, isOurs)
		scribble.isBrawling = (goalX - scribble.x) ^ 2 + (goalZ - scribble.z) ^ 2 < GRIPS * GRIPS
	end
	if (goalX - scribble.x) ^ 2 + (goalZ - scribble.z) ^ 2 > LOST * LOST then
		Gait.place(scribble, goalX, goalZ, treadAt)
		return false
	end
	local leap = if leapOf(scribble) then Balance.boost.troopPace else 1
	local top = Balance.scribble.speed * scribble.pace * leap * HASTE
	local hasLanded = Gait.walk(scribble, goalX, goalZ, manner, top, scribble.size, treadAt, dt)
	if hasLanded and scribble.onStep then
		scribble.onStep(Vector3.new(scribble.x, scribble.ground, scribble.z), Vector3.new(scribble.vx, 0, scribble.vz))
	end
	return scribble.arc ~= nil
end

-- Cette méthode permet de déplacer et d'animer toutes les troupes à chaque image.
function TroopView.step(dt: number)
	clock += dt
	table.clear(parts)
	table.clear(frames)
	local camera = workspace.CurrentCamera.CFrame
	local facingCamera, right = Framing.standing(camera)
	for _, player in Players:GetPlayers() do
		local character = player.Character
		local root = character and character:FindFirstChild("HumanoidRootPart") :: BasePart?
		if root then
			local troop, tail, count = sync(player, root.Position), nil :: any, 0
			if Sky.covers(root.Position.X, root.Position.Z) then
				tail = tails[player.UserId] or Tail.new()
				tails[player.UserId] = tail
				Tail.push(tail, root.Position.X, root.Position.Z)
				for _ in troop do
					count += 1
				end
			end
			for _, scribble in troop do
				local moving = advance(scribble, root, dt, player == Players.LocalPlayer, tail, count)
				local isAtWall = scribble.clamber ~= nil and TroopView.wall ~= nil and not TroopView.wall.isDone
				local painting = not moving and (scribble.mode == "paint" or isAtWall)
				local toward = scribble.act and scribble.act.toward
				if toward then
					scribble.facing = if (toward.X - scribble.x) * right.X >= 0 then 1 else -1
				elseif moving and not scribble.isBrawling then
					Gait.faceRoad(scribble, right.X, right.Z)
				elseif scribble.mode == "point" then
					scribble.facing = if (Layout.welcomeAt(player:GetAttribute("Workshop")).x - scribble.x) * right.X
							>= 0
						then 1
						else -1
				elseif (painting or scribble.isBrawling) and scribble.faceX then
					scribble.facing = if (scribble.faceX - scribble.x) * right.X >= 0 then 1 else -1
				end
				if moving or painting or scribble.isBrawling then
					scribble.idleSince = clock
				end
				local isLoud = painting and player == Players.LocalPlayer and PerkView.isLoud(scribble.x, scribble.z)
				pose(scribble, dt, moving, painting, facingCamera, right, isLoud)
			end
		end
	end
	local veil = TroopView.veil
	if veil then
		-- Sous terre plutôt qu'éteints : une toile rallumée met un instant à retrouver son image
		for index, frame in frames do
			if Layout.inside(veil, frame.X, frame.Z) then
				frames[index] = frame - Vector3.new(0, 60, 0)
			end
		end
	end
	-- De la ville, la cité est éteinte : qui y est encore, la nôtre comprise, flotterait dans le ciel
	for index, frame in frames do
		if Loft.isGone(camera.Position, frame.Position) then
			frames[index] = BURIED
		end
	end
	if #parts > 0 then
		workspace:BulkMoveTo(parts, frames, Enum.BulkMoveMode.FireCFrameChanged)
	end
end

return TroopView
