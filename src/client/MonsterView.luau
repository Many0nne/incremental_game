-- Les monstres de notre joueur à l'écran, toutes espèces confondues : des autocollants debout qui sortent du papier, marchent, annoncent leur coup,
-- frappent et meurent chacun à leur façon (MonsterStyles, MonsterPoses). Tout arrive par l'événement "monster" (server/Monsters) ; ce module ne
-- décide de rien. Ce qu'ils laissent au sol est dans DropView, ce que ressent le joueur touché dans HurtView.
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Art = require(Shared:WaitForChild("Art"))
local Balance = require(Shared:WaitForChild("Balance"))
local ClipArt = require(Shared:WaitForChild("ClipArt"))
local Framing = require(Shared:WaitForChild("Framing"))
local Layout = require(Shared:WaitForChild("Layout"))
local ModelKit = require(Shared:WaitForChild("ModelKit"))
local Paper = require(Shared:WaitForChild("Paper"))
local Species = require(Shared:WaitForChild("Species"))

local Audio = require(script.Parent:WaitForChild("Audio"))
local DrawingView = require(script.Parent:WaitForChild("DrawingView"))
local DizzyStars = require(script.Parent:WaitForChild("DizzyStars"))
local Effects = require(script.Parent:WaitForChild("Effects"))
local MonsterPoses = require(script.Parent:WaitForChild("MonsterPoses"))
local MonsterStyles = require(script.Parent:WaitForChild("MonsterStyles"))
local MonsterTag = require(script.Parent:WaitForChild("MonsterTag"))

local MonsterView = {}

local WHITE = Color3.new(1, 1, 1)
local LOOKS = { "repos", "attaque", "touche" }
-- Quand le joueur passe derrière lui, il se laisse voir au travers
local VEIL = 0.35
-- Sa barre de vie reste tant de secondes après le dernier coup, donné ou reçu
local FIGHTING = 5
-- Zone de danger : pixels de sa toile, hauteur au-dessus du sol, temps pour s'ouvrir et se refermer
local ZONE_PIXELS, ZONE_LIFT, ZONE_FADE = 512, 0.34, 0.12
local DANGER = ModelKit.PAINTS[1]
-- Ce qui jaillit d'un orage qui éclate
local RAINBOW = {
	ModelKit.PAINTS[1],
	Color3.fromRGB(255, 138, 31),
	ModelKit.GOLD,
	Color3.fromRGB(76, 214, 84),
	ModelKit.PAINTS[2],
}
-- Pendant une annonce, rien d'autre ne commence à moins de tant de studs du monstre : c'est le seul moment à lire
local QUIET = 18
-- Débris d'un coup reçu, au plus un petit tas toutes les tant de secondes
local CHIP_EVERY = 0.35

local settings = Balance.monsters

local folder = Instance.new("Folder")
folder.Name = "Monsters"
folder.Parent = workspace

local clock = 0
-- [rang sur la page] = monstre debout ; ceux qui s'en vont ou meurent finissent leur geste à part, leur rang est déjà libre
local monsters: { [number]: any } = {}
local leaving: { any } = {}
-- [page:rang] = temps de retour d'un monstre battu
local signs: { [string]: any } = {}
-- Où est notre joueur, à la dernière image
local playerAt = nil :: Vector3?

-- Cette méthode permet de fabriquer l'autocollant d'un monstre : ses trois images l'une sur l'autre, une seule visible, prêtes d'avance.
function MonsterView.build(style)
	local pixels = Art.size(`{style.art}_repos`)
	local wide = style.side * pixels.X / pixels.Y
	local part = Paper.part("Sticker", Vector3.new(wide, style.side, 0.05))
	local canvas = Paper.canvas(part, Enum.NormalId.Front, pixels.X / 24, pixels.Y / 24)
	local images = {}
	for _, look in LOOKS do
		images[look] = Paper.image(canvas, `{style.art}_{look}`, 1)
		images[look].Visible = false
	end
	local shadow = ModelKit.blob(4)
	part.Parent, shadow.Parent = folder, folder
	return { part = part, shadow = shadow, images = images, box = Art.box(`{style.art}_repos`), wide = wide }
end

-- Cette méthode permet de tracer au sol la zone de danger d'un monstre : là où son coup touchera, ni plus ni moins. Elle se remplit pendant
-- l'annonce ; pleine, il frappe.
local function newZone(radius: number)
	local wide = 2 * (radius + settings.reach + settings.slack)
	local part = Paper.part("Danger", Vector3.new(wide, 0.05, wide))
	local canvas = Paper.canvas(part, Enum.NormalId.Top, 1, 1)
	canvas.CanvasSize = Vector2.new(ZONE_PIXELS, ZONE_PIXELS)
	local discs = {}
	for order, transparency in { 0.72, 0.5 } do
		local disc = Instance.new("Frame")
		disc.AnchorPoint = Vector2.new(0.5, 0.5)
		disc.Position = UDim2.fromScale(0.5, 0.5)
		disc.BackgroundColor3 = DANGER
		disc.BackgroundTransparency = transparency
		disc.BorderSizePixel = 0
		disc.ZIndex = order
		local corner = Instance.new("UICorner")
		corner.CornerRadius = UDim.new(0.5, 0)
		corner.Parent = disc
		disc.Parent = canvas
		discs[order] = disc
	end
	local rim = Instance.new("UIStroke")
	rim.Thickness = 13
	rim.Color = DANGER
	rim.BorderStrokePosition = Enum.BorderStrokePosition.Inner
	rim.Parent = discs[1]
	return { part = part, whole = discs[1], fill = discs[2], open = 0 }
end

-- Cette méthode permet de savoir si un monstre arme son coup.
local function isArming(monster): boolean
	return clock < monster.armedUntil
end

-- Cette méthode permet de lancer un geste d'un monstre, le sien s'il en a un (`acts` de MonsterStyles) ; `seconds` : sa durée, sinon celle du geste.
local function act(monster, name: string, seconds: number?)
	local own = monster.style.acts
	local move = MonsterPoses.ACTS[own and own[name] or name]
	monster.act = { move = move, name = name, from = clock, seconds = seconds or move.seconds }
end

-- Cette méthode permet de retirer de l'écran tout ce qui montre un monstre.
local function destroy(monster)
	monster.sticker.part:Destroy()
	monster.sticker.shadow:Destroy()
	MonsterTag.remove(monster.tag)
	if monster.zone then
		monster.zone.part:Destroy()
	end
	if monster.stars then
		monster.stars:hide()
	end
end

-- Cette méthode permet de nommer le repaire d'un monstre, sur la page où est le joueur.
local function lairKey(id: number): string
	return `{DrawingView.here.field.id}:{id}`
end

-- Cette méthode permet de retirer le temps de retour écrit à un repaire.
local function dropSign(key: string)
	if signs[key] then
		MonsterTag.remove(signs[key].tag)
		signs[key] = nil
	end
end

-- Cette méthode permet de situer ses pieds, puis le milieu de son corps.
local function feet(monster): Vector3
	return Vector3.new(monster.x, Layout.groundAt(monster.x, monster.z), monster.z)
end
local function middle(monster): Vector3
	return feet(monster) + Vector3.new(0, monster.tall * 0.5, 0)
end

-- Cette méthode permet de faire surgir du papier un monstre annoncé par le serveur ; `event.from` : là où l'écran le montrait déjà (GrumbleView), d'où il
-- glisse à sa place.
local function appear(event)
	if monsters[event.id] then
		destroy(monsters[event.id])
	end
	dropSign(lairKey(event.id))
	local species, style = Species.BY_ID[event.species], MonsterStyles[event.species]
	local sticker = MonsterView.build(style)
	local monster = {
		id = event.id,
		species = species,
		style = style,
		sticker = sticker,
		tag = MonsterTag.new(species.name, event.level, folder, species.isBoss),
		zone = nil :: any,
		x = event.x,
		z = event.z,
		vx = 0,
		vz = 0,
		glide = 0,
		pace = 0,
		stride = 0,
		most = event.most or event.health,
		health = event.health,
		tall = style.side * sticker.box.height,
		facing = 1,
		turn = 1,
		veil = 0,
		-- Hauteur à laquelle il vole : son étiquette monte avec lui
		lift = 0,
		look = nil :: string?,
		isFlipped = nil :: boolean?,
		flinchAt = -10,
		dazedAt = -10,
		chipAt = -10,
		-- Étourdi par Plouf : depuis quand, et jusqu'à quand
		stunnedAt = -math.huge,
		stunnedUntil = -math.huge,
		-- Dernier coup donné ou reçu
		foughtAt = -math.huge,
		armedUntil = -math.huge,
		act = nil :: any,
		-- Direction de la caméra, telle que la suit la troupe
		front = nil :: number?,
	}
	monsters[event.id] = monster
	act(monster, "appear", event.seconds)
	if event.from then
		monster.x, monster.z = event.from.X, event.from.Z
		MonsterPoses.aim(monster, event.x, event.z, event.seconds)
	end
	Audio.play("rise", 0.75)
end

-- Cette méthode permet de préparer, cachés, les trous qu'un mourant se fait (MonsterStyles, `holes`) : des ronds de papier cernés d'encre.
local function newHoles(monster)
	monster.holes = {}
	for index, hole in monster.style.holes do
		local disc = Instance.new("Frame")
		disc.Name, disc.ZIndex = "Hole", 3
		disc.AnchorPoint = Vector2.new(0.5, 0.5)
		disc.BackgroundColor3, disc.BorderSizePixel = ModelKit.PAGE, 0
		disc.Position = UDim2.fromScale((if monster.isFlipped then 512 - hole.x else hole.x) / 512, hole.y / 512)
		disc.Size = UDim2.fromScale(hole.wide / 512, hole.wide / 512)
		disc.Visible = false
		local rim = Instance.new("UIStroke")
		rim.Thickness, rim.Color = 5, ModelKit.INK
		rim.Parent = disc
		local corner = Instance.new("UICorner")
		corner.CornerRadius = UDim.new(0.5, 0)
		corner.Parent = disc
		disc.Parent = monster.sticker.images.touche.Parent
		monster.holes[index] = disc
	end
end

-- Cette méthode permet de détacher un monstre de la page : il finit son geste, et ne compte plus.
local function dismiss(monster, name: string)
	if name == monster.style.death and monster.style.holes then
		newHoles(monster)
	end
	monsters[monster.id] = nil
	monster.armedUntil, monster.foughtAt = -math.huge, -math.huge
	-- Il finit son geste sans ses étoiles
	monster.stunnedUntil = -math.huge
	if monster.stars then
		monster.stars:hide()
		monster.stars = nil
	end
	if name == "left" and monster.style.isGuest then
		-- Il ne rentre pas dans le papier : GrumbleView le reprend là où il est
		destroy(monster)
		return
	end
	act(monster, name)
	table.insert(leaving, monster)
end

-- Cette méthode permet de montrer un coup qu'il vient de prendre : il se tasse, perd quelques miettes, et un chiffre s'envole. Pendant qu'il
-- annonce le sien, seule sa barre baisse.
local function hurt(monster, amount: number)
	monster.foughtAt = clock
	if isArming(monster) then
		return
	end
	monster.flinchAt = clock
	if clock - monster.dazedAt > MonsterPoses.DAZED_EVERY then
		monster.dazedAt = clock
	end
	-- À côté de lui, du côté opposé au joueur : ni sur sa tête, ni sur sa barre
	local right = workspace.CurrentCamera.CFrame.RightVector
	local aside = Vector3.new(right.X, 0, right.Z) * (-monster.facing * monster.style.side * 0.5)
	Effects.tally(`hit{monster.id}`, middle(monster) + aside, amount, "", WHITE)
	if clock - monster.chipAt > CHIP_EVERY then
		monster.chipAt = clock
		Effects.burst(middle(monster), monster.style.chips, 3, 5)
		Audio.play("thump", 0.9 + 0.2 * math.random())
	end
end

-- Cette méthode permet de poser au repaire d'un monstre battu le temps avant son retour.
local function putSign(monster, seconds: number)
	local field = DrawingView.here.field
	local lair = (Species.PAGES[field.id] or {})[monster.id]
	if not lair then
		return
	end
	local x, z = Species.homeOf(field, lair)
	local key = lairKey(monster.id)
	dropSign(key)
	signs[key] = {
		tag = MonsterTag.sign(monster.species.name, Vector3.new(x, Layout.groundAt(x, z) + 2.4, z), folder),
		untilAt = clock + seconds,
	}
end

-- Cette méthode permet de réagir à ce que le serveur annonce d'un monstre ; `onBurst(où)` : ce qui accompagne sa mort.
function MonsterView.onEvent(event, onBurst: (Vector3) -> ())
	if event.act == "appear" then
		appear(event)
		return
	end
	local monster = monsters[event.id]
	if not monster then
		return
	end
	if event.act == "state" then
		MonsterPoses.aim(monster, event.x, event.z, MonsterPoses.NEWS)
		monster.health = event.health
		if event.hurt > 0 then
			hurt(monster, event.hurt)
		end
		return
	end
	-- Pour le reste, sa place est exacte : il y est tout de suite
	MonsterPoses.aim(monster, event.x, event.z, 0.1)
	if event.act == "windup" then
		monster.armedUntil, monster.armedFor, monster.foughtAt = clock + event.seconds, event.seconds, clock
		act(monster, "windup", event.seconds)
		Audio.play("swish", 0.75)
	elseif event.act == "strike" then
		monster.armedUntil, monster.foughtAt = -math.huge, clock
		-- Il a déjà frappé, quand son disque était plein (poseOf) : on ne fait que changer la suite de son geste
		local from = if monster.act and monster.act.name == "hit" then monster.act.from else clock
		act(monster, if event.isHit then "hit" else "miss")
		monster.act.from = from
		Audio.play(if event.isHit then "bass" else "swish", if event.isHit then 0.9 else 1.3)
	elseif event.act == "stun" then
		-- Le coup qu'il armait ne partira pas
		monster.armedUntil, monster.foughtAt = -math.huge, clock
		monster.act = nil
		monster.stunnedAt, monster.stunnedUntil = clock, clock + event.seconds
		monster.stars = monster.stars or DizzyStars.new(1.9, math.max(monster.tall * 0.34, 2))
	elseif event.act == "left" then
		dismiss(monster, "left")
	elseif event.act == "dead" then
		monster.health = 0
		dismiss(monster, monster.style.death)
		putSign(monster, event.seconds)
		onBurst(middle(monster))
		Effects.burst(middle(monster), monster.style.chips, 14, 9)
		Audio.play("splash", 0.8)
	end
end

-- Cette méthode permet de coller une fausse moustache à un monstre (événement "pocket", server/Pocket) : il montre les dents jusqu'à la fin, sa barre
-- s'allonge et son niveau monte.
function MonsterView.anger(event)
	local monster = monsters[event.monster]
	if not monster then
		return
	end
	local place = monster.style.mustache
	local image = Paper.image(monster.sticker.images.attaque.Parent, ClipArt.mustache, 3)
	image.AnchorPoint = Vector2.new(0.5, 0.5)
	image.Size = UDim2.fromScale(place.wide / 512, place.wide / 512)
	monster.mustache = image
	-- Sa place dépend du côté où il regarde : `show` la recalcule
	monster.isFlipped = nil
	monster.most, monster.health = event.most, event.health
	monster.tag.badge.Text = tostring(event.level)
	monster.flinchAt, monster.foughtAt = clock, clock
	Audio.play("bass", 0.7)
	Effects.burst(middle(monster), { ModelKit.INK, WHITE }, 8, 6)
end

-- Cette méthode permet de renvoyer sous le papier les monstres de la page que le joueur vient de quitter.
function MonsterView.enter()
	for _, monster in table.clone(monsters) do
		dismiss(monster, "left")
	end
end

-- Cette méthode permet de situer un monstre au sol et de savoir à combien de studs de lui on se bat : autour de son dessin, pour ne pas le
-- cacher ; hors de sa zone de danger tant qu'il arme son coup, et la troupe s'écarte d'un bond. nil s'il n'est pas debout.
function MonsterView.place(id: number): (Vector3?, number)
	local monster = monsters[id]
	if not monster then
		return nil, 0
	end
	return feet(monster),
		if isArming(monster)
			then monster.species.radius + settings.reach + settings.slack + 1.5
			else monster.style.side * 0.5 + 0.6
end

-- Cette méthode permet de situer le milieu d'un monstre lorsqu'un coup de gribouillis le vise.
function MonsterView.heart(id: number): Vector3?
	return monsters[id] and middle(monsters[id])
end

-- Cette méthode permet de connaître l'espèce d'un monstre debout ; nil s'il ne l'est plus.
function MonsterView.speciesOf(id: number): string?
	return monsters[id] and monsters[id].species.id
end

-- Cette méthode permet de situer les pieds du mini-boss de la page ; nil s'il n'y est pas debout.
function MonsterView.bossAt(): Vector3?
	for _, monster in monsters do
		if monster.species.isBoss then
			return feet(monster)
		end
	end
	return nil
end

-- Cette méthode permet de secouer un monstre lorsqu'un coup de gribouillis le touche ; `color` : la peinture qui gicle sur lui.
function MonsterView.jolt(id: number, color: Color3?)
	local monster = monsters[id]
	if monster and not isArming(monster) then
		monster.flinchAt, monster.dazedAt = clock, clock
		if color then
			Effects.burst(middle(monster), { color, WHITE }, 5, 5)
		end
	end
end

-- Cette méthode permet de situer la place du `rank`-ième combattant autour d'un monstre, à ses côtés ou derrière lui ; nil s'il n'est pas debout.
function MonsterView.spot(id: number, rank: number): (Vector3?, Vector3?)
	local at, reach = MonsterView.place(id)
	if not at then
		return nil, nil
	end
	local x, z = MonsterPoses.spot(rank, monsters[id].front or 0, reach)
	return at + Vector3.new(x, 0, z), at
end

-- Cette méthode permet de lister le milieu de chaque monstre debout, pour ne pas le cacher.
function MonsterView.hearts(): { Vector3 }
	local list = {}
	for _, monster in monsters do
		table.insert(list, middle(monster))
	end
	return list
end

-- Cette méthode permet de savoir si un monstre annonce son coup tout près d'un point : rien ne doit y commencer.
function MonsterView.isTense(at: Vector3, reach: number?): boolean
	for _, id in MonsterView.around(at, reach or QUIET) do
		if isArming(monsters[id]) then
			return true
		end
	end
	return false
end

-- Cette méthode permet de savoir si un objet debout en `foot` cacherait un monstre à la caméra (voir Framing.hides).
function MonsterView.isHiddenBy(view, foot: Vector3, halfWidth: number, height: number): boolean
	for _, monster in monsters do
		if Framing.hides(view, foot, halfWidth, height, feet(monster)) then
			return true
		end
	end
	return false
end

-- Cette méthode permet de lister les monstres debout à moins de `reach` studs d'un point, bord compris.
function MonsterView.around(at: Vector3, reach: number): { number }
	local list = {}
	for id, monster in monsters do
		local away = math.sqrt((monster.x - at.X) ^ 2 + (monster.z - at.Z) ^ 2)
		if away - monster.species.radius <= reach then
			table.insert(list, id)
		end
	end
	return list
end

-- Cette méthode permet de montrer une seule de ses trois images, du bon côté.
local function show(monster, look: string, isFlipped: boolean)
	local images = monster.sticker.images
	if monster.look ~= look then
		for name, image in images do
			image.Visible = name == look
		end
		monster.look = look
	end
	if monster.isFlipped ~= isFlipped then
		monster.isFlipped = isFlipped
		for name, image in images do
			Paper.mirror(image, `{monster.style.art}_{name}`, isFlipped)
		end
		if monster.mustache then
			local place = monster.style.mustache
			local x = if isFlipped then 512 - place.x else place.x
			monster.mustache.Position = UDim2.fromScale(x / 512, place.y / 512)
			monster.mustache.Rotation = if isFlipped then -place.turn else place.turn
		end
	end
end

-- Cette méthode permet d'ouvrir, de remplir puis de refermer la zone de danger d'un monstre qui arme son coup.
local function stepZone(monster, dt: number)
	local isArmed = isArming(monster)
	local zone = monster.zone
	if not isArmed and (not zone or zone.open <= 0) then
		return
	end
	if not zone then
		zone = newZone(monster.species.radius)
		monster.zone = zone
	end
	zone.open = math.clamp(zone.open + (if isArmed then dt else -dt) / ZONE_FADE, 0, 1)
	zone.part.Parent = if zone.open > 0 then folder else nil
	local size = 0.7 + 0.3 * zone.open
	zone.whole.Size = UDim2.fromScale(size, size)
	if isArmed then
		-- Elle grandit d'un pas égal : pleine, le coup part
		local full = 1 - (monster.armedUntil - clock) / monster.armedFor
		zone.fill.Size = UDim2.fromScale(full, full)
		local ground = Layout.groundAt(monster.x, monster.z)
		zone.part.CFrame = CFrame.new(monster.x, ground + ZONE_LIFT, monster.z)
	else
		zone.fill.Size = zone.whole.Size
	end
end

-- Cette méthode permet de choisir sa pose et son image : son geste en cours, sinon sa marche ; nil quand son dernier geste est fini.
local function poseOf(monster): (any, string)
	local playing = monster.act
	if playing then
		local t = (clock - playing.from) / playing.seconds
		if t < 1 then
			return playing.move.move(t), playing.move.look(t)
		elseif playing.name == "windup" then
			-- Le disque est plein : il frappe, sans attendre de savoir s'il touche
			act(monster, "hit")
			return monster.act.move.move(0), monster.act.move.look(0)
		elseif playing.move.isLast then
			return nil, "repos"
		end
		monster.act = nil
	end
	if clock < monster.stunnedUntil then
		-- Sonné : il tangue sur place, tassé
		local since = clock - monster.stunnedAt
		return { roll = 0.16 * math.sin(since * 5), squash = 0.08 + 0.04 * math.sin(since * 10) }, "touche"
	end
	local isDazed = clock - monster.dazedAt < MonsterPoses.DAZED
	return MonsterPoses.GAITS[monster.style.gait](monster.stride, monster.pace, clock),
		if isDazed then "touche" else "repos"
end

-- Cette méthode permet de le tourner vers le joueur, sans hésiter quand il est droit devant ou derrière.
local function face(monster, right: Vector3, dt: number)
	if playerAt then
		local across = (playerAt.X - monster.x) * right.X + (playerAt.Z - monster.z) * right.Z
		if math.abs(across) > 1.5 then
			monster.facing = if across > 0 then 1 else -1
		end
	end
	monster.turn += (monster.facing - monster.turn) * (1 - math.exp(-dt * 14))
end

-- Cette méthode permet de poser l'autocollant d'un monstre ; renvoie faux quand il n'est plus là.
local function pose(monster, view, dt: number, facingCamera: CFrame, right: Vector3): boolean
	local move, look = poseOf(monster)
	if not move then
		return false
	end
	if monster.mustache then
		-- La moustache est calée sur cette image-là
		look = "attaque"
	end
	local flinch, shake = MonsterPoses.flinch(clock - monster.flinchAt)
	-- Son annonce ne se brouille pas : les coups qu'il prend ne la déforment plus
	if monster.act then
		flinch, shake = flinch * 0.3, 0
	end
	local sticker, style = monster.sticker, monster.style
	local side = if monster.turn >= 0 then 1 else -1
	show(monster, look, side * style.faces < 0)

	local scale, squash = move.scale or 1, (move.squash or 0) + flinch
	local wide = sticker.wide * scale * (1 + squash * 0.6) * math.max(math.abs(monster.turn), 0.12)
	wide *= math.max(math.abs(move.flat or 1), 0.08)
	local tall = style.side * scale * (1 - squash)
	sticker.part.Size = Vector3.new(math.max(wide, 0.05), math.max(tall, 0.05), 0.05)

	local ground = Layout.groundAt(monster.x, monster.z)
	local at = Vector3.new(monster.x, ground, monster.z)
	if playerAt and move.lunge then
		-- Il se jette vers le joueur, sans lui passer au travers
		local way = Vector3.new(playerAt.X - monster.x, 0, playerAt.Z - monster.z)
		if way.Magnitude > 0.1 then
			at += way.Unit * math.min(style.lunge, way.Magnitude * 0.6) * move.lunge
		end
	end
	local hop = move.hop or 0
	monster.lift = if style.isFlying then hop else 0
	local foot = at
		+ right * ((move.slide or 0) * monster.turn)
		+ Vector3.new(0, hop - (move.sink or 0) * monster.tall * scale * 1.04, 0)
	-- La marge de l'image, sous ses pieds, passe sous terre
	local margin = 1 - sticker.box.y - sticker.box.height
	sticker.part.CFrame = CFrame.new(foot)
		* facingCamera
		* CFrame.Angles(0, 0, -((move.roll or 0) + shake) * monster.turn)
		* CFrame.new(0, tall * (0.5 - margin), 0)
		* CFrame.Angles(0, 0, (move.spin or 0) * side)
	local round = math.clamp(
		(if style.half then style.half * 1.8 else monster.tall * 0.75)
			* scale
			* (1 - hop / 24)
			* (1 - (move.sink or 0) * 0.5),
		0.5,
		14
	)
	sticker.shadow.Size = Vector3.new(0.05, round, round)
	sticker.shadow.CFrame = CFrame.new(foot.X, ground + 0.12, foot.Z) * ModelKit.UPRIGHT

	-- On doit toujours voir où l'on marche
	local isVeiled = Framing.hides(view, at, style.half or monster.tall * 0.4, monster.tall)
	monster.veil += ((if isVeiled then style.veil or VEIL else 0) - monster.veil) * math.min(dt * 12, 1)
	sticker.images[look].ImageTransparency = monster.veil
	if monster.mustache then
		monster.mustache.ImageTransparency = monster.veil
	end
	return true
end

-- Cette méthode permet de faire tourner des étoiles au-dessus d'un monstre étourdi.
local function stepStars(monster)
	if not monster.stars then
		return
	elseif clock < monster.stunnedUntil then
		monster.stars:pose(feet(monster) + Vector3.new(0, monster.tall * 0.98, 0), clock - monster.stunnedAt)
	else
		monster.stars:hide()
		monster.stars = nil
	end
end

-- Cette méthode permet de lâcher derrière un mourant de quoi il est fait, tant que son geste dure.
local function crumble(monster)
	for index, disc in monster.holes or {} do
		disc.Visible = (clock - monster.act.from) / monster.act.seconds >= monster.style.holes[index].at
	end
	local popAt = monster.style.popAt
	if popAt and (clock - monster.act.from) / monster.act.seconds >= popAt then
		if not monster.hasPopped then
			-- Il éclate : l'arc-en-ciel qu'il avait sur la tête retombe en gouttes, et son butin part (DropView)
			monster.hasPopped = true
			Effects.burst(middle(monster), RAINBOW, 40, 19, 1.9)
			Effects.ring(feet(monster), ModelKit.GOLD, 20, 0.6)
			Audio.play("bass", 0.9)
			Audio.play("cheer")
		end
		return
	end
	if monster.act.name ~= "left" and clock - monster.chipAt > 0.09 then
		monster.chipAt = clock
		local at = monster.sticker.part.Position
		Effects.burst(Vector3.new(at.X, math.max(at.Y, feet(monster).Y + 1), at.Z), monster.style.chips, 2, 5)
	end
end

-- Cette méthode permet de situer l'étiquette d'un monstre : au-dessus de sa tête ; celle d'un mini-boss descend devant lui plutôt que de passer sous les
-- jauges, dont `top` est le bas.
local function tagAt(monster, top: number): Vector3
	local at = feet(monster) + Vector3.new(0, monster.tall * 1.12 + 1.6 + monster.lift, 0)
	if not monster.species.isBoss then
		return at
	end
	local camera = workspace.CurrentCamera
	-- La sienne tient par le bas, au ras de sa tête : tout le reste est au-dessus
	at = feet(monster) + Vector3.new(0, monster.tall * 1.02, 0)
	return Framing.lower(
		camera.CFrame,
		camera.FieldOfView,
		camera.ViewportSize.Y,
		at,
		MonsterTag.height(monster.tag),
		top,
		monster.tall * 0.7,
		MonsterTag.AHEAD
	)
end

-- Cette méthode permet d'animer tous les monstres à chaque image ; `view` : la caméra et le joueur (voir Framing) ; `top` : bas des jauges, en pixels ;
-- `isIdle` : le joueur ne peint plus, un mini-boss ne craint alors plus sa troupe (attribut `Hand`).
function MonsterView.step(dt: number, view, top: number?, isIdle: boolean?)
	clock += dt
	playerAt = view.player
	local facingCamera, right = Framing.standing(workspace.CurrentCamera.CFrame)
	for _, monster in monsters do
		local style = monster.style
		if MonsterPoses.glide(monster, dt, monster.species.speed, style.perStud) and style.isHeavy then
			Effects.burst(feet(monster), { ModelKit.PAGE }, 3, 4)
		end
		face(monster, right, dt)
		local eye = view.at
		monster.front = MonsterPoses.front(monster.front, math.atan2(eye.X - monster.x, eye.Z - monster.z), dt)
		pose(monster, view, dt, facingCamera, right)
		stepZone(monster, dt)
		stepStars(monster)
		MonsterTag.step(
			monster.tag,
			dt,
			playerAt,
			tagAt(monster, top or 0),
			monster.health / monster.most,
			monster.species.isBoss or clock - monster.foughtAt < FIGHTING
		)
		MonsterTag.numb(monster.tag, isIdle == true)
	end
	for at = #leaving, 1, -1 do
		local monster = leaving[at]
		stepZone(monster, dt)
		MonsterTag.step(monster.tag, dt, nil, monster.tag.anchor.Position, 0, false)
		if pose(monster, view, dt, facingCamera, right) then
			crumble(monster)
		else
			destroy(monster)
			table.remove(leaving, at)
		end
	end
	for key, sign in signs do
		MonsterTag.stepSign(sign.tag, dt, playerAt, sign.untilAt - clock)
		-- Prêt : il attend qu'on revienne, plus rien à lire
		if clock >= sign.untilAt then
			dropSign(key)
		end
	end
end

return MonsterView
