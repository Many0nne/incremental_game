-- Les monstres à l'écran, EN ATTENDANT leur vrai affichage (#84, étape 2) : toutes les espèces ont le corps de la gomme, un autocollant
-- debout qui se remplit de couleur à mesure qu'on la blesse, et les jetons sont de simples pastilles. Tout arrive par les événements
-- "monster", "drop" et "take" (server/Monsters, server/Drops) ; ce module ne décide de rien.
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Art = require(Shared:WaitForChild("Art"))
local Framing = require(Shared:WaitForChild("Framing"))
local Layout = require(Shared:WaitForChild("Layout"))
local ModelKit = require(Shared:WaitForChild("ModelKit"))
local Paper = require(Shared:WaitForChild("Paper"))
local Species = require(Shared:WaitForChild("Species"))

local Audio = require(script.Parent:WaitForChild("Audio"))
local Effects = require(script.Parent:WaitForChild("Effects"))
local GumPoses = require(script.Parent:WaitForChild("GumPoses"))

local GumView = {}

local WHITE = Color3.new(1, 1, 1)
local PINK = Color3.fromRGB(255, 94, 174)
-- Teinte pendant qu'il arme son coup : multiplie celles de l'image
local ALARM = Color3.fromRGB(255, 130, 130)
-- Quand le joueur passe derrière lui, il se laisse voir au travers
local VEIL = 0.35
-- Un jeton clignote ses dernières secondes
local FADE = 3
local DROP_COLORS = {
	coins = ModelKit.GOLD,
	ink = ModelKit.PAINTS[2],
	spill = ModelKit.PAINTS[2],
	boulette = ModelKit.PAPER,
}

local folder = Instance.new("Folder")
folder.Name = "Monsters"
folder.Parent = workspace

local clock = 0
-- [rang sur la page] = monstre affiché ; [numéro] = jeton au sol
local monsters: { [number]: any } = {}
local drops: { [number]: any } = {}

-- Cette méthode permet de fabriquer l'autocollant d'un monstre : son trait, et par-dessus sa couleur, dévoilée depuis les pieds.
local function build()
	local part = Paper.part("Sticker", Vector3.new(1, 1, 0.05))
	local canvas = Paper.canvas(part, Enum.NormalId.Front, 512 / 24, 512 / 24)
	local line = Paper.image(canvas, "gommes/gomme_gonflee_trait", 1)
	local tank = Instance.new("Frame")
	tank.Name = "Tank"
	tank.AnchorPoint = Vector2.new(0, 1)
	tank.Position = UDim2.fromScale(0, 1)
	tank.BackgroundTransparency = 1
	tank.ClipsDescendants = true
	tank.ZIndex = 2
	tank.Parent = canvas
	local fill = Paper.image(tank, "gommes/gomme_gonflee_rempli", 1)
	fill.AnchorPoint = Vector2.new(0, 1)
	fill.Position = UDim2.fromScale(0, 1)
	local shadow = ModelKit.blob(4)
	part.Parent, shadow.Parent = folder, folder
	return {
		part = part,
		shadow = shadow,
		line = line,
		tank = tank,
		fill = fill,
		box = Art.box("gommes/gomme_gonflee_rempli"),
	}
end

-- Cette méthode permet de situer ses pieds, puis le milieu de son corps.
local function feet(monster): Vector3
	return Vector3.new(monster.x, Layout.groundAt(monster.x, monster.z), monster.z)
end
local function middle(monster): Vector3
	return feet(monster) + Vector3.new(0, monster.tall * 0.5, 0)
end

-- Cette méthode permet de lancer un de ses gestes.
local function act(monster, name: string, seconds: number?)
	monster.act = { name = name, from = clock, seconds = seconds or GumPoses.SECONDS[name] }
end

-- Cette méthode permet de retirer un monstre de l'écran.
local function remove(id: number)
	local monster = monsters[id]
	if monster then
		monster.sticker.part:Destroy()
		monster.sticker.shadow:Destroy()
		monsters[id] = nil
	end
end

-- Cette méthode permet de faire surgir un monstre annoncé par le serveur.
local function appear(event)
	remove(event.id)
	local monster = {
		sticker = build(),
		x = event.x,
		z = event.z,
		goalX = event.x,
		goalZ = event.z,
		most = event.health,
		health = event.health,
		level = 0,
		-- Une espèce plus large est plus grande
		tall = 3.4 * Species.BY_ID[event.species].radius,
		facing = 1,
		turn = 1,
		veil = 0,
		walkedAt = -1,
		hitAt = -1,
		armedUntil = -1,
		act = nil :: any,
	}
	monsters[event.id] = monster
	act(monster, "fall", event.seconds)
	Audio.play("rise", 0.7)
end

-- Cette méthode permet de réagir à ce que le serveur annonce d'un monstre ; `playerAt` : où est notre joueur ; `onBurst(où)` : ce qui
-- accompagne sa mort.
function GumView.onEvent(event, playerAt: Vector3?, onBurst: (Vector3) -> ())
	if event.act == "appear" then
		appear(event)
		return
	end
	local monster = monsters[event.id]
	if not monster then
		return
	end
	monster.goalX, monster.goalZ = event.x, event.z
	if event.act == "state" then
		monster.hitAt = if event.hurt > 0 then clock else monster.hitAt
		monster.health = event.health
	elseif event.act == "windup" then
		monster.armedUntil = clock + event.seconds
	elseif event.act == "strike" then
		act(monster, "bite")
		if event.isHit and playerAt then
			Audio.play("bass", 1.6)
			Effects.burst(playerAt, { DROP_COLORS.spill, WHITE }, 10, 6)
		end
	elseif event.act == "left" then
		act(monster, "left")
	elseif event.act == "dead" then
		monster.health = 0
		act(monster, "burst", 0.4)
		onBurst(middle(monster))
		Effects.burst(
			middle(monster),
			{ ModelKit.PAINTS[1], ModelKit.PAINTS[2], ModelKit.PAINTS[3], PINK, WHITE },
			24,
			12
		)
		Effects.ring(feet(monster), PINK, 14)
		Audio.play("splash", 0.8)
	end
end

-- Cette méthode permet de poser au sol les jetons qu'un monstre laisse, ou l'encre que le joueur lâche.
function GumView.onDrop(event)
	for _, data in event.list do
		local size = if data.kind == "spill" then 6 else 3
		local part = ModelKit.blob(size)
		part.Color, part.Transparency = DROP_COLORS[data.kind], 0.1
		part.CFrame = CFrame.new(data.x, Layout.groundAt(data.x, data.z) + 0.2, data.z) * ModelKit.UPRIGHT
		part.Parent = folder
		drops[data.id] = { part = part, untilAt = clock + event.seconds, at = part.Position }
	end
end

-- Cette méthode permet de ramasser un jeton : son gain s'affiche ; ce qui n'est pas entré dans les pots reste au sol.
function GumView.onTake(event)
	local drop = drops[event.id]
	if not drop then
		return
	end
	Audio.play(if event.kind == "coins" then "coin" else "pop", 1.1)
	if event.kind == "coins" then
		Effects.label(drop.at, `+{event.amount} coins`, ModelKit.GOLD)
	elseif event.kind == "boulette" then
		Effects.label(drop.at, "A PAPER BALL!", ModelKit.GOLD, true)
	else
		Effects.label(drop.at, `+{event.amount}`, WHITE)
	end
	if event.left <= 0 then
		drop.part:Destroy()
		drops[event.id] = nil
	end
end

-- Cette méthode permet d'oublier les monstres de la page que le joueur vient de quitter ; les jetons, eux, l'attendent.
function GumView.enter()
	for id in monsters do
		remove(id)
	end
end

-- Cette méthode permet de déplacer un monstre vers sa place au serveur, et de faire rattraper sa couleur à ses blessures.
local function advance(monster, dt: number)
	local dx, dz = monster.goalX - monster.x, monster.goalZ - monster.z
	local rate = math.min(dt * 6, 1)
	monster.x += dx * rate
	monster.z += dz * rate
	if dx * dx + dz * dz > 0.3 then
		monster.walkedAt = clock
		local across = dx * workspace.CurrentCamera.CFrame.RightVector.X
		if math.abs(across) > 0.3 then
			monster.facing = if across > 0 then 1 else -1
		end
	end
	monster.level += (1 - monster.health / monster.most - monster.level) * math.min(dt * 10, 1)
end

-- Cette méthode permet de poser l'autocollant d'un monstre selon son geste ; renvoie faux quand il n'est plus là.
local function pose(monster, view, dt: number): boolean
	local move
	local playing = monster.act
	if playing then
		local t = (clock - playing.from) / playing.seconds
		if t < 1 then
			move = GumPoses.ACTS[playing.name](t)
		elseif playing.name == "burst" or playing.name == "left" then
			return false
		else
			monster.act = nil
		end
	end
	local isArmed = clock < monster.armedUntil
	if not move then
		local mood = if isArmed then "cower" elseif clock - monster.walkedAt < 0.2 then "walk" else "wait"
		move = GumPoses.MOODS[mood](clock)
	end
	local sticker, ground = monster.sticker, Layout.groundAt(monster.x, monster.z)
	local facingCamera, right = Framing.standing(workspace.CurrentCamera.CFrame)
	monster.turn += (monster.facing - monster.turn) * math.min(dt * 14, 1)
	local squash = (move.squash or 0) + 0.14 * math.max(1 - (clock - monster.hitAt) / 0.22, 0)
	-- Sa hauteur est celle du dessin, pas du carré de l'image
	local side = monster.tall / sticker.box.height * (move.scale or 1)
	local wide, tall = side * (1 + squash * 0.6) * math.max(math.abs(monster.turn), 0.12), side * (1 - squash)
	sticker.part.Size = Vector3.new(wide, tall, 0.05)
	local foot = Vector3.new(monster.x, ground + (move.hop or 0), monster.z)
		+ right * ((move.slide or 0) * monster.facing)
	-- La marge sous ses pieds passe sous terre
	local margin = 1 - sticker.box.y - sticker.box.height
	sticker.part.CFrame = CFrame.new(foot)
		* facingCamera
		* CFrame.Angles(0, 0, -(move.roll or 0) * monster.facing)
		* CFrame.new(0, tall * (0.5 - margin), 0)
	local round = math.clamp(monster.tall * 0.8 * (1 - (move.hop or 0) / 45), 1, 16)
	sticker.shadow.Size = Vector3.new(0.05, round, round)
	sticker.shadow.CFrame = CFrame.new(monster.x, ground + 0.12, monster.z) * ModelKit.UPRIGHT

	-- On doit toujours voir où l'on marche
	local isVeiled = Framing.hides(view, foot, monster.tall * 0.4, monster.tall)
	monster.veil += ((if isVeiled then VEIL else 0) - monster.veil) * math.min(dt * 12, 1)
	local top, bottom = sticker.box.y, sticker.box.y + sticker.box.height
	local share = if monster.level > 0.001 then 1 - (bottom + (top - bottom) * monster.level) else 0
	sticker.tank.Visible = share > 0
	if share > 0 then
		sticker.tank.Size = UDim2.fromScale(1, share)
		sticker.fill.Size = UDim2.fromScale(1, 1 / share)
	end
	for _, image in { sticker.line, sticker.fill } do
		image.ImageColor3 = if isArmed then ALARM else WHITE
		image.ImageTransparency = monster.veil
	end
	return true
end

-- Cette méthode permet d'animer monstres et jetons à chaque image ; `view` : la caméra et le joueur (voir Framing).
function GumView.step(dt: number, view)
	clock += dt
	for id, monster in monsters do
		advance(monster, dt)
		if not pose(monster, view, dt) then
			remove(id)
		end
	end
	for id, drop in drops do
		local left = drop.untilAt - clock
		if left <= 0 then
			drop.part:Destroy()
			drops[id] = nil
		elseif left < FADE then
			drop.part.Transparency = 0.1 + 0.8 * (1 - left / FADE)
		end
	end
end

return GumView
