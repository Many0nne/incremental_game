-- Les visites de Big Grumble vues de toute la cité (server/Grumble, événement "grumble"). Annoncé, l'orage de la route se fâche, gonfle et gronde, et son
-- ombre grandit sur la page où il va tomber ; à l'heure dite, il s'y écrase, plus petit et bien plus près. Tant que son joueur n'est pas sur cette page, il
-- y boude, montré d'autant plus grand qu'on est loin ; dès que le combat commence, c'est MonsterView qui le montre. Parti sans être battu, il le dit et
-- remonte au-dessus de la route ; battu, un petit nuage tout neuf y redescend. Rien ne clignote, et rien ne s'affiche au milieu de l'écran.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Framing = require(Shared:WaitForChild("Framing"))
local Layout = require(Shared:WaitForChild("Layout"))
local Loft = require(Shared:WaitForChild("Loft"))
local ModelKit = require(Shared:WaitForChild("ModelKit"))
local Sky = require(Shared:WaitForChild("Sky"))
local SkyFolk = require(Shared:WaitForChild("SkyFolk"))

local Audio = require(script.Parent:WaitForChild("Audio"))
local Effects = require(script.Parent:WaitForChild("Effects"))
local MonsterPoses = require(script.Parent:WaitForChild("MonsterPoses"))
local MonsterStyles = require(script.Parent:WaitForChild("MonsterStyles"))
local MonsterView = require(script.Parent:WaitForChild("MonsterView"))
local StormView = require(script.Parent:WaitForChild("StormView"))
local TroopView = require(script.Parent:WaitForChild("TroopView"))

local GrumbleView = {}
local player = Players.LocalPlayer
local style = MonsterStyles[SkyFolk.GRUMBLE]

-- Nuage au-dessus de la route : tant de fois sa taille au sol, juste la largeur de l'orage dont il prend la place (StormView.SIZE, vérifié par CloudCity.spec) ;
-- fâché, il gonfle encore d'autant
local CLOUD, ANGER = 1.87, 0.5
-- Secondes de sa chute de la route à la page, et de son départ ; hauteur de la cloche de l'une et de l'autre
local DIVE, LEAVE, ARC = 1.4, 2.6, 26
-- Son ombre sur la page : largeur au début et à la fin de l'annonce, et ce qu'elle laisse voir des dessins
local SHADE_FROM, SHADE_TO, VEIL_FROM, VEIL_TO = 5, 17, 0.8, 0.55
-- Il gronde toutes les tant de secondes, puis deux fois plus souvent quand il en reste moins de `SOON`
local GROWL, SOON = 5, 8
-- Seul sur sa page : passé `FAR` studs de la caméra, il ne rapetisse plus, jusqu'à `MOST` fois sa taille ; il y marche à tant de studs par seconde
local FAR, MOST, PACE = 75, 2.6, 9
-- Battu, le nouveau nuage arrive au bout de tant de secondes, de tant de studs plus haut
local FRESH_WAIT, FRESH_SECONDS, FRESH_HIGH = 1.6, 2.2, 55
GrumbleView.CLOUD = CLOUD
local BLUES = { style.tint, Color3.new(1, 1, 1), ModelKit.PAINTS[2] }

local clock = 0
local sticker: any = nil
local shade: Part? = nil
-- { phase = "warn", "stay", "leave" ou "fresh", from = son début, ... } ; nil : l'orage est à sa place
local visit: any = nil

-- Cette méthode permet de savoir si notre joueur est dans la cité : ailleurs, il n'entend rien.
local function isHere(from: Vector3?): boolean
	return from ~= nil and Sky.covers(from.X, from.Z)
end

-- Cette méthode permet de montrer Big Grumble, ses pieds en `foot`, à `size` fois sa taille ; `look` : son image, `pose` : voir MonsterPoses.
local function show(foot: Vector3, size: number, look: string, pose: any, ground: number?)
	if not sticker then
		sticker = MonsterView.build(style)
		sticker.home = sticker.part.Parent
	end
	for name, image in sticker.images do
		image.Visible = name == look
	end
	local squash = pose.squash or 0
	local wide, tall = sticker.wide * size * (1 + squash * 0.6), style.side * size * (1 - squash)
	local facing, right = Framing.standing(workspace.CurrentCamera.CFrame)
	local margin = 1 - sticker.box.y - sticker.box.height
	sticker.part.Size = Vector3.new(wide, tall, 0.05)
	sticker.part.CFrame = CFrame.new(foot + Vector3.new(0, (pose.hop or 0) * size, 0) + right * (pose.slide or 0))
		* facing
		* CFrame.Angles(0, 0, -(pose.roll or 0))
		* CFrame.new(0, tall * (0.5 - margin), 0)
	local round = if ground then style.half * 1.8 * size else 0.05
	sticker.shadow.Size = Vector3.new(0.05, round, round)
	sticker.shadow.CFrame = CFrame.new(foot.X, (ground or foot.Y) + 0.12, foot.Z) * ModelKit.UPRIGHT
	-- De la ville, on ne voit rien de la cité (shared/Loft)
	local home = if Loft.isAloft(workspace.CurrentCamera.CFrame.Position) then sticker.home else nil
	sticker.part.Parent, sticker.shadow.Parent = home, home
end

-- Cette méthode permet de le retirer de l'écran.
local function hide()
	if sticker then
		sticker.part:Destroy()
		sticker.shadow:Destroy()
		sticker = nil
	end
end

-- Cette méthode permet de poser son ombre sur la page, à la part `part` de l'annonce, ou de l'enlever (nil).
local function cast(part: number?)
	if not part then
		if shade then
			shade:Destroy()
			shade = nil
		end
		return
	end
	local disc: Part = shade or ModelKit.blob(1)
	shade = disc
	local wide = SHADE_FROM + (SHADE_TO - SHADE_FROM) * part
	disc.Size = Vector3.new(0.05, wide, wide)
	disc.Transparency = VEIL_FROM + (VEIL_TO - VEIL_FROM) * part
	disc.CFrame = CFrame.new(visit.home + Vector3.new(0, 0.3, 0)) * ModelKit.UPRIGHT
	disc.Parent = if Loft.isAloft(workspace.CurrentCamera.CFrame.Position) then workspace else nil
end

-- Cette méthode permet de le suivre d'un point à un autre par une cloche ; `t` de 0 à 1.
local function arc(from: Vector3, to: Vector3, t: number, high: number): Vector3
	return from:Lerp(to, t) + Vector3.new(0, high * 4 * t * (1 - t), 0)
end

-- Cette méthode permet de situer ses pieds quand il est au-dessus de la route, à `size` fois sa taille : son ventre est là où était celui de l'orage.
local function above(size: number): Vector3
	return StormView.at() - Vector3.new(0, style.side * size * 0.45, 0)
end

-- Cette méthode permet de réagir à ce que le serveur annonce de sa visite.
function GrumbleView.onEvent(event)
	local home = Vector3.new(event.x, Layout.groundAt(event.x, event.z), event.z)
	if event.act == "warn" then
		visit = {
			phase = "warn",
			from = clock,
			home = home,
			landsAt = clock + event.seconds,
			seconds = event.seconds,
			growlAt = clock,
		}
	elseif event.act == "land" then
		visit = { phase = "stay", from = clock, home = home, at = home, isNew = true }
	elseif event.act == "gone" then
		visit = {
			phase = "leave",
			from = clock,
			home = home,
			at = if visit and visit.at then visit.at else home,
			isNew = true,
		}
	else
		visit = { phase = "fresh", from = clock, home = home }
	end
	StormView.isAway, StormView.isDry = true, visit.phase == "stay"
end

-- Cette méthode permet d'oublier sa visite lorsqu'une autre partie commence (départ d'essai).
function GrumbleView.forget()
	visit = nil
	StormView.isAway, StormView.isDry = false, false
	cast(nil)
	hide()
end

-- Cette méthode permet de savoir où l'écran le montre, seul sur sa page, lorsque le combat commence : MonsterView l'y reprend. nil : nulle part.
function GrumbleView.place(): Vector3?
	return if visit and visit.phase == "stay" then visit.at else nil
end

-- Cette méthode permet de connaître la taille à laquelle le montrer, seul en `at` : d'autant plus grand qu'on en est loin.
local function swell(at: Vector3): number
	return math.clamp((workspace.CurrentCamera.CFrame.Position - at).Magnitude / FAR, 1, MOST)
end

-- Cette méthode permet de le fâcher au-dessus de la route, puis de le faire tomber sur la page à l'instant dit.
local function warn(here: boolean)
	local left = math.max(visit.landsAt - clock, 0)
	local part = 1 - left / visit.seconds
	cast(part)
	if here and clock >= visit.growlAt then
		visit.growlAt = clock + (if left > SOON then GROWL else GROWL / 2)
		visit.shakeAt = clock
		Audio.play("bass", 0.75)
		if not visit.hasSpoken then
			visit.hasSpoken = true
			Effects.label(StormView.at() + Vector3.new(0, 4, 0), "GRRRR...", Color3.new(1, 1, 1), true)
		end
	end
	-- Un grondement le secoue, puis il se calme
	local since = clock - (visit.shakeAt or -10)
	local shake = math.max(1 - since / 1.2, 0)
	local size = CLOUD + ANGER * part
	if left > DIVE then
		show(above(size), size, if part > 0.5 then "attaque" else "repos", {
			slide = 1.1 * shake * math.sin(clock * 55),
			squash = 0.03 * math.sin(clock * 2) - 0.08 * shake * math.abs(math.sin(since * 7)),
		})
		return
	end
	local t = 1 - left / DIVE
	local own = size + (swell(visit.home) - size) * t
	show(arc(above(size), visit.home, t * t, ARC * (1 - t * 0.5)), own, "attaque", { squash = -0.14 * t }, visit.home.Y)
end

-- Cette méthode permet de le montrer sur sa page tant que notre joueur n'y est pas : il s'y écrase, puis y boude. `from` : le joueur.
local function stay(dt: number, from: Vector3?)
	cast(nil)
	if visit.isNew then
		visit.isNew = false
		if isHere(from) then
			Audio.play("bass", 0.8)
			Audio.play("splash", 0.8)
			Effects.ring(visit.home, style.tint, 20)
			Effects.burst(visit.home + Vector3.new(0, 1, 0), BLUES, 22, 13)
			if from and ((from - visit.home) * Vector3.new(1, 0, 1)).Magnitude < 60 then
				TroopView.startle(player.UserId, visit.home)
			end
		end
	end
	local fighting = MonsterView.bossAt()
	if fighting then
		visit.at = fighting
		hide()
		return
	end
	-- Resté seul, il retourne bouder au milieu
	local gap = (visit.home - visit.at) * Vector3.new(1, 0, 1)
	if gap.Magnitude > 0.1 then
		visit.at += gap.Unit * math.min(PACE * dt, gap.Magnitude)
	end
	local ground = Layout.groundAt(visit.at.X, visit.at.Z)
	visit.at = Vector3.new(visit.at.X, ground, visit.at.Z)
	local pose = MonsterPoses.GAITS[style.gait](clock * 3, if gap.Magnitude > 0.1 then 0.6 else 0, clock)
	-- Écrasé par sa chute, il reprend sa forme
	local since = clock - visit.from
	pose.squash += 0.4 * math.exp(-since * 6) * math.cos(since * 16)
	show(visit.at, swell(visit.at), "repos", pose, ground)
end

-- Cette méthode permet de le renvoyer bouder au-dessus de la route ; faux une fois arrivé.
local function leave(here: boolean): boolean
	cast(nil)
	if visit.isNew then
		visit.isNew = false
		if here then
			Audio.play("swish", 0.75)
			Effects.label(
				visit.at + Vector3.new(0, style.side + 1, 0),
				"HMPF! I'll be back!",
				Color3.new(1, 1, 1),
				true
			)
		end
	end
	local t = (clock - visit.from) / LEAVE
	if t >= 1 then
		return false
	end
	-- Il se tasse, vexé, avant de s'en aller
	local up = math.clamp((t - 0.22) / 0.78, 0, 1)
	local eased = up * up * (3 - 2 * up)
	local from = swell(visit.at)
	local size = from + (CLOUD - from) * eased
	local huff = math.sin(math.clamp(t / 0.22, 0, 1) * math.pi)
	show(
		arc(visit.at, above(CLOUD), eased, ARC),
		size,
		"repos",
		{ squash = 0.22 * huff, roll = 0.1 * math.sin(clock * 5) * up }
	)
	return true
end

-- Cette méthode permet de faire redescendre un nuage tout neuf au-dessus de la route quand il vient d'être battu ; faux une fois arrivé.
local function refresh(): boolean
	cast(nil)
	local t = (clock - visit.from - FRESH_WAIT) / FRESH_SECONDS
	if t < 0 then
		hide()
		return true
	elseif t >= 1 then
		return false
	end
	local eased = 1 - (1 - t) ^ 3
	show(above(CLOUD) + Vector3.new(0, FRESH_HIGH * (1 - eased), 0), 1 + (CLOUD - 1) * eased, "repos", {})
	return true
end

-- Cette méthode permet de faire vivre sa visite à chaque image, après les monstres ; `from` : le joueur.
function GrumbleView.step(dt: number, from: Vector3?)
	clock += dt
	if not visit then
		return
	end
	local isGoing = true
	if visit.phase == "warn" then
		warn(isHere(from))
	elseif visit.phase == "stay" then
		stay(dt, from)
	elseif visit.phase == "leave" then
		isGoing = leave(isHere(from))
	else
		isGoing = refresh()
	end
	if not isGoing then
		GrumbleView.forget()
	end
end

return GrumbleView
