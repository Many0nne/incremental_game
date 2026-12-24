-- Montre les coups des gribouillis (événement "move" de server/Moves) : le gribouillis grossit et fait son geste (Moves/Gestures),
-- quelque chose part de lui (Moves/Painters, Supporters, Fighters, Carriers : une famille par fichier), et les dessins touchés
-- réagissent. Ce module choisit seulement qui se montre : un seul grand effet à la fois, celui du plus rare ; les autres se réduisent à
-- une goutte de leur couleur. Le premier coup de chacun se joue toujours en grand : il attend son tour. Hors de l'écran, rien.
-- Ajouter un effet : une entrée dans sa famille et une dans Gestures, au nom du gribouillis ; sans elles, une goutte.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Balance = require(Shared:WaitForChild("Balance"))
local Characters = require(Shared:WaitForChild("Characters"))
local Framing = require(Shared:WaitForChild("Framing"))
local ModelKit = require(Shared:WaitForChild("ModelKit"))
local Rarity = require(Shared:WaitForChild("Rarity"))

local Effects = require(script.Parent:WaitForChild("Effects"))
local MonsterView = require(script.Parent:WaitForChild("MonsterView"))
local TroopView = require(script.Parent:WaitForChild("TroopView"))
local Moves = script.Parent:WaitForChild("Moves")
local Gestures = require(Moves:WaitForChild("Gestures"))
local MoveKit = require(Moves:WaitForChild("MoveKit"))
local Target = require(Moves:WaitForChild("Target"))

-- `view` : la caméra et le joueur à la dernière image (voir Framing)
local MoveView = { view = nil :: any }

local settings = Balance.moves
local player = Players.LocalPlayer
-- Combien il grossit pendant son geste, et de combien il s'avance vers la caméra : le dessin qu'il vient de finir se lève au même
-- endroit et le cacherait
local GROW, STEP_OUT = 1.1, 4
-- Couleur des violets, qui vont partout
local VIOLET = Color3.fromRGB(168, 92, 255)
-- Un dessin croqué par Krok disparaît d'un coup, sans se lever : temps pendant lequel on s'en souvient
local EATEN_SECONDS = 1.5

-- Effets, par `id` de gribouillis : `play(show)`, et au besoin `waits` (il attend son tour au lieu de se réduire) et `isBig` (il gère
-- lui-même sa taille)
local SHOWS: { [string]: any } = {}
for _, family in { "Painters", "Supporters", "Fighters", "Carriers" } do
	for id, show in require(Moves:WaitForChild(family)) :: any do
		SHOWS[id] = show
	end
end

local clock = 0
-- Grand effet en cours : jusqu'à quand, et son rang de rareté
local stageUntil, stageRank = 0, 0
-- Gribouillis dont le coup a déjà été montré en grand, et coups qui attendent leur tour
local known, waiting = {}, {}
-- [dessin] = jusqu'à quand il compte comme croqué
local eaten = {}

-- Cette méthode permet de connaître la couleur d'un gribouillis : la même que son dessin préféré.
local function colorOf(id: string): Color3
	local ink = Characters.BY_ID[id].ink
	return if ink then ModelKit.PAINTS[ink] else VIOLET
end

-- Cette méthode permet de savoir si le joueur voit un point, sans compter les bords de l'écran.
local function isOnScreen(at: Vector3): boolean
	local camera = workspace.CurrentCamera
	local point, isAhead = camera:WorldToViewportPoint(at)
	local size = camera.ViewportSize
	return isAhead
		and point.X > size.X * 0.04
		and point.X < size.X * 0.96
		and point.Y > size.Y * 0.06
		and point.Y < size.Y * 0.98
end

-- Cette méthode permet de réduire un coup à une goutte de sa couleur, vers la première chose touchée ou au-dessus de lui.
local function playSmall(event, at: Vector3)
	local first = Target.list(event)[1]
	local goal = if first then MoveKit.target(first) else at + Vector3.new(0, 1, 0)
	Effects.drop(at, function()
		return goal
	end, colorOf(event.id), settings.lands, 3, 1)
end

-- Cette méthode permet de jouer un coup en grand : le geste, puis ce qui part de lui.
local function playBig(event, at: Vector3, view)
	local character = Characters.BY_ID[event.id]
	local show, gesture = SHOWS[event.id], Gestures.MOVES[event.id]
	known[event.id] = true
	stageUntil, stageRank = clock + settings.seconds, Rarity.BY_ID[character.rarity].rank
	local hits = Target.list(event)
	local toward = hits[1] and MoveKit.target(hits[1])
	-- Tout près de la caméra, il est déjà grand : grossi en plus, il prenait un tiers de l'écran d'un téléphone
	local grow = if show.isBig then 0 else math.max((1 + GROW) * MoveKit.slim(at) - 1, 0)
	-- Devant le joueur, il fait un pas de côté : on doit toujours voir où l'on marche
	local tall = character.height * (1 + grow)
	local shift = Framing.aside(view, at, tall * 0.5)
	-- Son coup l'emporte ailleurs (la vague de Splaf) : `ride.at(t)` donne son écart et sa taille
	local ride = show.ride and show.ride(event, at)
	TroopView.act(player.UserId, event.id, function(t: number)
		local pose = gesture(t)
		local part = Gestures.hold(t)
		pose.scale = (1 + grow * part) * (pose.scale or 1)
		pose.poke = (pose.poke or 0) + STEP_OUT * part
		pose.shift = shift * part
		if ride then
			local away, size = ride.at(t * settings.seconds)
			pose.shift, pose.scale = away, pose.scale * size
		end
		return pose
	end, settings.seconds, if ride then ride.toward else toward)
	if event.id == "krok" then
		for _, index in hits do
			eaten[index] = clock + EATEN_SECONDS
		end
	end
	-- Sa bouche, une fois grossi et avancé
	local back = -workspace.CurrentCamera.CFrame.LookVector
	local near = Vector3.new(back.X, 0, back.Z)
	near = if near.Magnitude > 0.01 then near.Unit else Vector3.zAxis
	show.play({
		event = event,
		id = event.id,
		owner = event.playerId,
		at = at + shift + near * STEP_OUT + Vector3.new(0, tall * 0.5, 0),
		color = colorOf(event.id),
		hits = hits,
		view = function()
			return MoveView.view
		end,
	})
end

-- Cette méthode permet de montrer un coup annoncé par le serveur : en grand, en goutte, plus tard, ou pas du tout. Près d'un monstre qui annonce
-- le sien, seul un premier coup, ou un coup qui dure, attend son tour ; les autres ne se montrent pas.
function MoveView.onEvent(event)
	if event.id == "zippy" then
		-- Toute la troupe file, que l'on ait vu Zippy crier ou non
		TroopView.hurry(event.playerId, event.id, settings.zippy.seconds)
	end
	local at = TroopView.place(event.playerId, event.id)
	if not at or not isOnScreen(at) then
		return
	end
	local show = SHOWS[event.id]
	local isBusy = clock < stageUntil
	local rank = Rarity.BY_ID[Characters.BY_ID[event.id].rarity].rank
	local isTense = MonsterView.isTense(at)
	if show and (isBusy or isTense) and (show.waits or not known[event.id]) then
		waiting[event.id] = { event = event, at = clock }
	elseif isTense then
		return
	elseif not show or isBusy and rank <= stageRank then
		playSmall(event, at)
	else
		playBig(event, at, MoveView.view)
	end
end

-- Cette méthode permet de savoir si Krok vient de croquer un dessin, une seule fois par bouchée.
function MoveView.isEaten(index: number): boolean
	local untilAt = eaten[index]
	eaten[index] = nil
	return untilAt ~= nil and clock < untilAt
end

-- Cette méthode permet d'arrêter les coups qui durent, et d'oublier ceux qui attendent, lorsque la page se tourne.
function MoveView.cut()
	table.clear(waiting)
	table.clear(eaten)
	MoveKit.cut()
end

-- Cette méthode permet de faire jouer le coup qui attend depuis le plus longtemps.
local function playNext(view)
	local id, oldest = nil, math.huge
	for other, wait in waiting do
		if wait.at < oldest then
			id, oldest = other, wait.at
		end
	end
	if not id then
		return
	end
	local event = waiting[id].event
	local at = TroopView.place(event.playerId, id)
	if at and MonsterView.isTense(at) then
		return
	end
	waiting[id] = nil
	-- Parti hors de l'écran : son prochain coup sera le premier
	if at and isOnScreen(at) then
		playBig(event, at, view)
	end
end

-- Cette méthode permet d'avancer les effets à chaque image ; `view` : la caméra et le joueur (voir Framing).
function MoveView.step(dt: number, view)
	clock += dt
	MoveView.view = view
	if clock >= stageUntil then
		playNext(view)
	end
	MoveKit.step(dt)
end

return MoveView
