-- Ce qui est posé au sol pour notre joueur : les jetons d'un monstre battu, et la flaque d'encre laissée là où il est tombé KO, une goutte debout
-- dedans pour la retrouver. Événements "drop" et "take" (server/Drops). Leur temps se lit à leur taille : ils rétrécissent avant de disparaître, rien ne clignote.
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Framing = require(Shared:WaitForChild("Framing"))
local Layout = require(Shared:WaitForChild("Layout"))
local ModelKit = require(Shared:WaitForChild("ModelKit"))
local Paper = require(Shared:WaitForChild("Paper"))

local Audio = require(script.Parent:WaitForChild("Audio"))
local Effects = require(script.Parent:WaitForChild("Effects"))
local KoView = require(script.Parent:WaitForChild("KoView"))

local DropView = {}

local WHITE = Color3.new(1, 1, 1)
-- Image et côté (studs) de chaque jeton : assez gros pour se voir d'un coup d'œil dans la mêlée ; "spill" : la goutte debout dans la flaque
local TOKENS = {
	coins = { art = "butin/jeton_piece", side = 3.5 },
	ink = { art = "butin/goutte_encre", side = 3.5 },
	boulette = { art = "butin/mini_boulette", side = 4.3 },
	spill = { art = "butin/goutte_encre", side = 4.6 },
}
-- Un jeton est collé sur une pastille de papier : son bord clair le détache des dessins et des éclats. Part de son côté que prend l'image, et
-- hauteur à laquelle il flotte, au-dessus de ce qui est peint
local PRINT, FLOAT = 0.84, 0.9
-- On voit d'abord mourir le monstre ; puis les jetons en giclent, à tant de secondes l'un de l'autre, en cloche
local BURST, APART, FLIGHT, ARC = 0.6, 0.05, 0.5, 6
-- Un jeton rapetisse ses dernières secondes, jusqu'à cette taille ; ramassé, il file au joueur
local SHRINK, SMALLEST, GRAB = 4, 0.35, 0.26
-- Flaque : ses ronds, { x, z, diamètre }, son bord d'encre, sa hauteur au-dessus du sol (sur les dessins), et sa taille quand son temps finit
local PUDDLE =
	{ { 0, 0, 5.2 }, { 2.3, 0.9, 2.9 }, { -2.2, 1.1, 2.5 }, { 0.5, -2.3, 2.7 }, { -1.7, -1.7, 1.6 }, { 3.4, -1.1, 1 } }
local RIM, LIFT, DRY = 0.45, 0.32, 0.45
-- Elle est plus large que le joueur étalé, et n'arrive qu'une fois qu'il l'est
local WIDE, SPLAT, STAND = 1.35, KoView.TUMBLE, 1.2
-- L'encre met ce temps à jaillir de son dos jusqu'à la flaque
local JET, JET_DROPS = 0.42, 11

local folder = Instance.new("Folder")
folder.Name = "Drops"
folder.Parent = workspace

local clock = 0
-- [numéro] = jeton ou flaque au sol ; jetons ramassés qui filent encore
local drops: { [number]: any } = {}
local grabbed: { any } = {}
-- Autocollants de jetons déjà construits, par sorte
local pool: { [string]: { any } } = {}

-- Cette méthode permet de prendre l'autocollant d'un jeton dans la réserve, ou de le construire.
local function takeSticker(kind: string)
	pool[kind] = pool[kind] or {}
	local sticker = table.remove(pool[kind])
	if not sticker then
		local token = TOKENS[kind]
		local part = Paper.part("Token", Vector3.new(token.side, token.side, 0.05))
		local canvas = Paper.canvas(part, Enum.NormalId.Front, 6, 6)
		local disc = Instance.new("Frame")
		disc.Size = UDim2.fromScale(1, 1)
		disc.BackgroundColor3 = ModelKit.PAPER
		disc.BorderSizePixel = 0
		local corner = Instance.new("UICorner")
		corner.CornerRadius = UDim.new(0.5, 0)
		corner.Parent = disc
		disc.Parent = canvas
		local print = Paper.image(canvas, token.art, 2)
		print.AnchorPoint, print.Position = Vector2.new(0.5, 0.5), UDim2.fromScale(0.5, 0.5)
		print.Size = UDim2.fromScale(PRINT, PRINT)
		sticker = { part = part, shadow = ModelKit.blob(1), kind = kind, side = token.side }
	end
	sticker.part.Parent, sticker.shadow.Parent = folder, folder
	return sticker
end

-- Cette méthode permet de rendre un autocollant à la réserve.
local function giveSticker(sticker)
	sticker.part.Parent, sticker.shadow.Parent = nil, nil
	table.insert(pool[sticker.kind], sticker)
end

-- Cette méthode permet de fabriquer une flaque : des ronds de peinture cernés d'encre, dont les bords se fondent.
local function newPuddle(color: Color3)
	local discs = {}
	for order, spot in PUDDLE do
		local fill, rim = ModelKit.blob(1), ModelKit.blob(1)
		fill.Name, rim.Name = "Puddle", "PuddleRim"
		fill.Color, fill.Transparency, rim.Transparency = color, 0, 0
		fill.Parent, rim.Parent = folder, folder
		discs[order] = { fill = fill, rim = rim, x = spot[1], z = spot[2], wide = spot[3] }
	end
	return discs
end

-- Cette méthode permet de poser une flaque à la taille voulue.
local function spread(drop, size: number)
	for _, disc in drop.puddle do
		local wide, x, z = disc.wide * size, drop.x + disc.x * size, drop.z + disc.z * size
		disc.fill.Size = Vector3.new(0.02, wide, wide)
		disc.rim.Size = Vector3.new(0.02, wide + RIM * 2 * size, wide + RIM * 2 * size)
		disc.fill.CFrame = CFrame.new(x, drop.ground + LIFT, z) * ModelKit.UPRIGHT
		disc.rim.CFrame = CFrame.new(x, drop.ground + LIFT - 0.02, z) * ModelKit.UPRIGHT
	end
end

-- Cette méthode permet de retirer une flaque du sol.
local function wipe(drop)
	for _, disc in drop.puddle do
		disc.fill:Destroy()
		disc.rim:Destroy()
	end
end

-- Cette méthode permet de faire gicler les jetons d'un monstre, ou jaillir l'encre du dos du joueur ; `back` : le haut de ses pots, `color` :
-- celle de son encre. `launch`, s'ils viennent d'ailleurs que d'un monstre : { from, d'où ils partent, wait et seconds, l'attente et le vol }.
function DropView.onDrop(event, back: Vector3, color: Color3, launch: any?)
	for order, data in event.list do
		local ground = Layout.groundAt(data.x, data.z)
		local drop: any = {
			kind = data.kind,
			x = data.x,
			z = data.z,
			ground = ground,
			untilAt = clock + event.seconds,
			seconds = event.seconds,
			color = color,
		}
		if data.kind == "spill" then
			drop.from = clock + SPLAT
			drop.puddle = newPuddle(color)
			drop.sticker = takeSticker("spill")
			spread(drop, 0.01)
			local spot = Vector3.new(data.x, ground + LIFT, data.z)
			for _ = 1, JET_DROPS do
				local aside = Vector3.new(math.random() * 4 - 2, 0, math.random() * 4 - 2)
				Effects.drop(back, function()
					return spot + aside
				end, color, JET * (0.75 + 0.5 * math.random()), 3 + math.random() * 3, 0.5 + math.random() * 0.5)
			end
			Audio.play("splash", 1.2)
		else
			drop.from = clock + (if launch then launch.wait else BURST) + APART * order
			drop.flight = if launch then launch.seconds else FLIGHT
			drop.start = if launch
				then launch.from
				else Vector3.new(event.x, Layout.groundAt(event.x, event.z) + 3, event.z)
			drop.sticker = takeSticker(data.kind)
			drop.at = drop.start
		end
		drops[data.id] = drop
	end
end

-- Cette méthode permet de ramasser : le jeton file au joueur, ou l'encre remonte dans ses pots, avec le compte ; ce qui n'y est pas entré reste
-- au sol. `back()` : le haut de ses pots.
function DropView.onTake(event, back: () -> Vector3)
	local drop = drops[event.id]
	if not drop then
		return
	end
	local isGone = event.left <= 0
	local at = if drop.puddle then Vector3.new(drop.x, drop.ground + 1, drop.z) else drop.at
	if event.kind == "coins" then
		Audio.play("coin", 1.1)
		Effects.tally("coins", at, event.amount, "+", ModelKit.GOLD)
	elseif event.kind == "boulette" then
		Audio.play("cheer")
		Effects.label(at, "A PAPER BALL!", ModelKit.GOLD, true)
	else
		Audio.play("pop", 1.1)
		Effects.tally("ink", at, event.amount, "+", WHITE)
	end
	if drop.puddle or not isGone then
		for _ = 1, 7 do
			local aside = Vector3.new(math.random() * 4 - 2, 0, math.random() * 4 - 2)
			Effects.drop(at + aside, back, drop.color, 0.3 + math.random() * 0.2, 2.5, 0.6)
		end
	end
	if not isGone then
		return
	end
	drops[event.id] = nil
	if drop.puddle then
		wipe(drop)
		giveSticker(drop.sticker)
	else
		table.insert(grabbed, { sticker = drop.sticker, from = drop.at, age = 0, back = back })
	end
end

-- Cette méthode permet de poser l'autocollant d'un jeton, son milieu en `at`.
local function place(sticker, at: Vector3, size: number, ground: number?, facingCamera: CFrame)
	local side = sticker.side * size
	sticker.part.Size = Vector3.new(side, side, 0.05)
	sticker.part.CFrame = CFrame.new(at) * facingCamera
	local round = if ground then math.max(side * 0.7 * (1 - (at.Y - ground) / 14), 0.1) else 0.05
	sticker.shadow.Size = Vector3.new(0.05, round, round)
	sticker.shadow.CFrame = CFrame.new(at.X, (ground or at.Y) + 0.12, at.Z) * ModelKit.UPRIGHT
end

-- Cette méthode permet de faire voler puis attendre un jeton, debout sur le papier.
local function stepToken(drop, facingCamera: CFrame)
	local t = math.clamp((clock - drop.from) / drop.flight, 0, 1)
	local left = drop.untilAt - clock
	local size = SMALLEST + (1 - SMALLEST) * math.clamp(left / SHRINK, 0, 1)
	local half = drop.sticker.side * size * 0.5
	local rest = Vector3.new(drop.x, drop.ground + half + FLOAT, drop.z)
	-- Un seul petit rebond en se posant
	local after = math.clamp((clock - drop.from - drop.flight) / 0.22, 0, 1)
	local arc = ARC * 4 * t * (1 - t) + 0.9 * 4 * after * (1 - after)
	drop.at = drop.start:Lerp(rest, t) + Vector3.new(0, arc, 0)
	-- Pas encore parti : rien à voir
	place(drop.sticker, drop.at, if t > 0 then size * math.min(0.3 + t * 2, 1) else 0.01, drop.ground, facingCamera)
end

-- Cette méthode permet de faire s'étaler une flaque, puis sécher : sa taille dit le temps qui reste.
local function stepPuddle(drop, facingCamera: CFrame)
	local open = math.clamp((clock - drop.from) / 0.22, 0, 1)
	local dry = 1 - (1 - DRY) * math.clamp((clock - drop.from) / (drop.untilAt - drop.from), 0, 1)
	local size = math.max(open * (1 + 0.25 * math.sin(open * math.pi)) * dry, 0.01)
	spread(drop, size * WIDE)
	-- La goutte se dresse quand le joueur n'est plus dessus
	local stand = math.clamp((clock - drop.from - STAND) / 0.25, 0.01, 1) * (0.6 + 0.4 * dry)
	local half = drop.sticker.side * stand * 0.5
	place(drop.sticker, Vector3.new(drop.x, drop.ground + half + LIFT, drop.z), stand, drop.ground, facingCamera)
end

-- Cette méthode permet de savoir s'il y a un jeton à moins de `radius` studs d'un point : un dessin qui se lève ne doit pas le cacher.
function DropView.isNear(at: Vector3, radius: number): boolean
	for _, drop in drops do
		if not drop.puddle and (drop.x - at.X) ^ 2 + (drop.z - at.Z) ^ 2 < radius * radius then
			return true
		end
	end
	return false
end

-- Cette méthode permet d'animer jetons et flaques à chaque image.
function DropView.step(dt: number)
	clock += dt
	local facingCamera = Framing.standing(workspace.CurrentCamera.CFrame)
	for id, drop in drops do
		if clock >= drop.untilAt then
			if drop.puddle then
				wipe(drop)
			end
			giveSticker(drop.sticker)
			drops[id] = nil
		elseif drop.puddle then
			stepPuddle(drop, facingCamera)
		else
			stepToken(drop, facingCamera)
		end
	end
	for index = #grabbed, 1, -1 do
		local grab = grabbed[index]
		grab.age += dt
		local t = grab.age / GRAB
		if t >= 1 then
			giveSticker(grab.sticker)
			table.remove(grabbed, index)
		else
			local at = grab.from:Lerp(grab.back(), t * t) + Vector3.new(0, 5 * t * (1 - t), 0)
			place(grab.sticker, at, 1 - 0.6 * t, nil, facingCamera)
		end
	end
end

return DropView
