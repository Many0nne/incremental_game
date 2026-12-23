-- Montre les coups des gribouillis (événement "move" de server/Moves) : le gribouillis grossit et fait un geste, quelque chose part
-- de lui, et les dessins touchés réagissent. Aucun texte, aucune pluie : la page est déjà chargée.
-- Un seul grand effet à la fois, celui du plus rare ; les autres se réduisent à une goutte de leur couleur. Le premier coup de chacun
-- se joue toujours en grand : il attend son tour. Hors de l'écran, rien. Ajouter un effet : une entrée de SHOWS, au nom du
-- gribouillis ; sans entrée, son coup se montre par une goutte.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Balance = require(Shared:WaitForChild("Balance"))
local Characters = require(Shared:WaitForChild("Characters"))
local Framing = require(Shared:WaitForChild("Framing"))
local Layout = require(Shared:WaitForChild("Layout"))
local ModelKit = require(Shared:WaitForChild("ModelKit"))
local Rarity = require(Shared:WaitForChild("Rarity"))

local Audio = require(script.Parent:WaitForChild("Audio"))
local DrawingView = require(script.Parent:WaitForChild("DrawingView"))
local Effects = require(script.Parent:WaitForChild("Effects"))
local TroopView = require(script.Parent:WaitForChild("TroopView"))

-- `view` : la caméra et le joueur à la dernière image (voir Framing)
local MoveView = { view = nil :: any }

local settings = Balance.moves
local player = Players.LocalPlayer
-- Combien il grossit pendant son geste : franchement, ou un peu s'il cacherait le joueur
local GROW, GROW_NEAR = 1.1, 0.35
-- Il s'avance vers la caméra : le dessin qu'il vient de finir se lève au même endroit et le cacherait
local STEP_OUT = 4
-- Couleur des violets, qui vont partout
local VIOLET = Color3.fromRGB(168, 92, 255)
local WHITE = Color3.new(1, 1, 1)

local folder = Instance.new("Folder")
folder.Name = "Moves"
folder.Parent = workspace

local clock = 0
-- Grand effet en cours : jusqu'à quand, et son rang de rareté
local stageUntil, stageRank = 0, 0
-- Gribouillis dont le coup a déjà été montré en grand, et premiers coups qui attendent leur tour
local known, waiting = {}, {}
-- Objets en vol, réserves de modèles par nom, et choses à faire plus tard
local flights, pool, later = {}, {}, {}

-- Cette méthode permet de monter vite, tenir, puis redescendre : 0, 1, puis 0.
local function hold(t: number): number
	return math.clamp(math.min(t / 0.15, (1 - t) / 0.2), 0, 1)
end

-- Cette méthode permet de monter puis redescendre en douceur entre deux instants d'un geste.
local function swell(t: number, from: number, to: number): number
	return math.sin(math.clamp((t - from) / (to - from), 0, 1) * math.pi)
end

-- Cette méthode permet de faire quelque chose dans `delay` secondes.
local function after(delay: number, action: () -> ())
	table.insert(later, { at = clock + delay, action = action })
end

-- Modèles qui volent, construits une fois puis repris
local MODELS = {
	-- Grosse goutte de peinture, avec un reflet
	glob = function(color: Color3)
		local kit = ModelKit.new("Glob")
		kit:add({ shape = "ball", size = Vector3.new(2.6, 2.6, 2.6), color = color, outline = 0.2 })
		kit:add({
			shape = "ball",
			size = Vector3.new(0.7, 0.7, 0.7),
			at = CFrame.new(-0.6, 0.8, 0.9),
			color = WHITE,
		})
		return kit
	end,
	-- Gant de boxe : le poing, le pouce, la manchette ; il part vers -Z
	glove = function(color: Color3)
		local kit = ModelKit.new("Glove")
		kit:add({ shape = "ball", size = Vector3.new(3.4, 3.2, 3.6), color = color, outline = 0.22 })
		kit:add({
			shape = "ball",
			size = Vector3.new(1.3, 1.3, 1.9),
			at = CFrame.new(-1.6, 0.5, 0.1),
			color = color,
			outline = 0.18,
		})
		kit:add({
			shape = "tube",
			size = Vector3.new(1.3, 2.3, 2.3),
			at = CFrame.new(0, 0, 2.1) * ModelKit.FORWARD,
			color = ModelKit.PAPER,
			outline = 0.18,
		})
		return kit
	end,
	-- Avion en papier : deux ailes en triangle et leur ombre d'encre, qui leur fait un contour ; il part vers -Z
	plane = function(color: Color3)
		local kit = ModelKit.new("Plane")
		for _, side in { -1, 1 } do
			for _, layer in
				{
					{ grow = 0.35, thick = 0.08, color = ModelKit.INK },
					{ grow = 0, thick = 0.2, color = ModelKit.PAPER },
				}
			do
				local wing = Instance.new("WedgePart")
				wing.Size = Vector3.new(layer.thick, 2.3 + layer.grow, 6 + layer.grow * 2.6)
				wing.Color = layer.color
				wing.Material = Enum.Material.SmoothPlastic
				wing.Anchored = true
				wing.CanCollide, wing.CanTouch, wing.CanQuery, wing.CastShadow = false, false, false, false
				wing.Parent = kit.model
				-- Le triangle, debout, se couche de chaque côté du pli ; l'aile se relève un peu
				local flat = CFrame.Angles(0, 0, -side * math.rad(74)) * CFrame.new(0, wing.Size.Y / 2, 0)
				table.insert(kit.pieces, { part = wing, offset = CFrame.new(0, 0, layer.grow * 0.5) * flat })
			end
		end
		kit:add({
			shape = "box",
			size = Vector3.new(0.4, 0.8, 5.2),
			at = CFrame.new(0, -0.35, 0.2),
			color = color,
		})
		return kit
	end,
}

-- Cette méthode permet de lancer un objet. Options : `model` (MODELS), `color`, `from`, `to` (fonction : la cible peut bouger),
-- `delay`, `seconds`, `height` de la cloche, `bend` (studs) : détour vers la droite à mi-course, `onLand`.
local function launch(options)
	local key = options.model .. options.color:ToHex()
	pool[key] = pool[key] or {}
	local kit = table.remove(pool[key]) or MODELS[options.model](options.color)
	table.insert(flights, { options = options, key = key, kit = kit, age = -(options.delay or 0), last = options.from })
end

-- Cette méthode permet de poser un modèle entier, étiré le long de sa course (`stretch` : 1 = normal).
local function place(kit, frame: CFrame, stretch: number)
	for _, piece in kit.pieces do
		if stretch ~= 1 and piece.size then
			local thin = 1 / math.sqrt(stretch)
			ModelKit.resize(piece, piece.size * Vector3.new(thin, thin, stretch))
		end
		piece.part.CFrame = frame * piece.offset
	end
end

-- Cette méthode permet de faire avancer un objet lancé ; renvoie faux quand il est arrivé.
local function stepFlight(flight, dt: number): boolean
	local options = flight.options
	flight.age += dt
	if flight.age < 0 then
		return true
	end
	flight.kit.model.Parent = folder
	local t = math.min(flight.age / options.seconds, 1)
	local arc = 4 * t * (1 - t)
	local at = options.from:Lerp(options.to(), t) + Vector3.new((options.bend or 0) * arc, options.height * arc, 0)
	local way = at - flight.last
	if way.Magnitude > 0.05 then
		-- L'avion s'incline vers la caméra : à plat, on ne verrait que sa tranche
		local up = if options.model == "plane"
			then (workspace.CurrentCamera.CFrame.Position - at).Unit + Vector3.new(0, 0.5, 0)
			else Vector3.yAxis
		flight.frame = CFrame.lookAt(Vector3.zero, way, up)
	end
	flight.last = at
	local frame = flight.frame or CFrame.new()
	place(flight.kit, CFrame.new(at) * frame.Rotation, if options.model == "glob" then 1.35 else 1)
	if t < 1 then
		return true
	end
	flight.kit.model.Parent = nil
	table.insert(pool[flight.key], flight.kit)
	if options.onLand then
		options.onLand()
	end
	return false
end

-- Cette méthode permet de situer le milieu d'un dessin touché, un peu au-dessus de la page.
local function targetOf(index: number): Vector3
	return DrawingView.heart(index) + Vector3.new(0, 0.8, 0)
end

-- Effets des coups. `gesture(t)` : la déformation du gribouillis, comme un tic (Tics) ; `play(show)` : ce qui part de lui, `show` =
-- { event, at (sa bouche), color, hits (dessins touchés, tels que le client les connaît) }
local SHOWS: { [string]: any } = {
	-- Blot aspire, joues gonflées, puis crache deux grosses gouttes sur les dessins voisins
	blot = {
		gesture = function(t: number)
			local breath, spit = swell(t, 0, 0.32), swell(t, 0.24, 0.8)
			return { squash = 0.34 * breath - 0.16 * spit, roll = 0.3 * breath - 0.42 * spit, slide = 0.7 * spit }
		end,
		play = function(show)
			local delay = 0.15
			after(delay, function()
				Audio.play("splash", 1.5)
			end)
			for _, index in show.hits do
				launch({
					model = "glob",
					color = show.color,
					from = show.at,
					to = function()
						return targetOf(index)
					end,
					delay = delay,
					seconds = settings.lands - delay,
					height = 3.5,
					onLand = function()
						DrawingView.splash(index, show.color)
						Audio.play("splash", 1.1)
					end,
				})
			end
		end,
	},
	-- Zippy s'étire et hurle : deux ondes, et toute la troupe détale
	zippy = {
		gesture = function(t: number)
			local shout = hold(t)
			return {
				squash = 0.25 * swell(t, 0, 0.25) - 0.18 * shout,
				roll = 0.13 * shout * math.sin(t * 70),
				hop = 1.2 * shout,
			}
		end,
		play = function(show)
			Audio.play("cheer", 1.5)
			for wave = 1, 2 do
				after(0.05 + wave * 0.13, function()
					local x, z = show.at.X, show.at.Z
					Effects.ring(Vector3.new(x, Layout.groundAt(x, z), z), show.color, 4 + wave * 4, 0.55)
				end)
			end
		end,
	},
	-- Grumpf arme son poing, puis son gant part cogner le grand dessin
	grumpf = {
		gesture = function(t: number)
			local wind, punch = swell(t, 0, 0.34), swell(t, 0.24, 0.9)
			return {
				roll = 0.45 * wind - 0.5 * punch,
				slide = 1.5 * punch - 0.8 * wind,
				squash = 0.16 * wind - 0.14 * punch,
				poke = 0.6 * punch,
			}
		end,
		play = function(show)
			local index = show.hits[1]
			if not index then
				return
			end
			local delay = 0.17
			launch({
				model = "glove",
				color = show.color,
				from = show.at,
				to = function()
					return targetOf(index)
				end,
				delay = delay,
				seconds = settings.lands - delay,
				height = 1.2,
				onLand = function()
					DrawingView.splash(index, show.color)
					Audio.play("bass", 1.4)
				end,
			})
		end,
	},
	-- Plume plie l'encre du dessin en avion et le lance vers l'atelier
	plume = {
		gesture = function(t: number)
			local wind, throw = swell(t, 0, 0.6), swell(t, 0.52, 1)
			return { roll = 0.5 * wind - 0.75 * throw, hop = 1.6 * throw, squash = 0.14 * wind - 0.18 * throw }
		end,
		play = function(show)
			local delay = 0.42
			after(delay, function()
				Audio.play("rise", 1.5)
			end)
			launch({
				model = "plane",
				color = DrawingView.color(show.event.index),
				from = show.at + Vector3.new(0, 1.5, 0),
				to = function()
					return Vector3.new(Layout.VAT.x, 8, Layout.VAT.z)
				end,
				delay = delay,
				seconds = 1.7,
				height = 5,
				-- Par le côté du joueur où il est lancé, au large : la caméra est sur la ligne droite
				bend = if show.at.X >= workspace.CurrentCamera.CFrame.Position.X then 18 else -18,
				onLand = function()
					Audio.play("coin", 0.8)
				end,
			})
		end,
	},
}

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

-- Cette méthode permet de lister les dessins touchés que le client affiche.
local function hitsOf(event): { number }
	local hits = {}
	for _, index in event.targets do
		if DrawingView.drawings[index] then
			table.insert(hits, index)
		end
	end
	return hits
end

-- Cette méthode permet de réduire un coup à une goutte de sa couleur, vers le premier dessin touché ou au-dessus de lui.
local function playSmall(event, at: Vector3)
	local first = hitsOf(event)[1]
	local goal = if first then targetOf(first) else at + Vector3.new(0, 1, 0)
	Effects.drop(at, function()
		return goal
	end, colorOf(event.id), settings.lands, 3, 1)
end

-- Cette méthode permet de jouer un coup en grand : le geste, puis ce qui part de lui.
local function playBig(event, at: Vector3, view)
	local character = Characters.BY_ID[event.id]
	local show = SHOWS[event.id]
	known[event.id] = true
	stageUntil, stageRank = clock + settings.seconds, Rarity.BY_ID[character.rarity].rank
	local hits = hitsOf(event)
	local toward = hits[1] and targetOf(hits[1])
	-- Devant le joueur, il grossit moins : on doit toujours voir où l'on marche
	-- Derrière lui, il ne cache rien
	local isNearer = view.player ~= nil and (at - view.player):Dot(view.look) < STEP_OUT
	local isInTheWay = isNearer and Framing.blocks(view, at, at + Vector3.new(0, character.height * 1.5, 0)) > 0
	local grow = if isInTheWay then GROW_NEAR else GROW
	TroopView.act(player.UserId, event.id, function(t: number)
		local pose = show.gesture(t)
		pose.scale = 1 + grow * hold(t)
		pose.poke = (pose.poke or 0) + STEP_OUT * hold(t)
		return pose
	end, settings.seconds, toward)
	show.play({
		event = event,
		at = at + Vector3.new(0, character.height * 0.75, 0),
		color = colorOf(event.id),
		hits = hits,
	})
end

-- Cette méthode permet de montrer un coup annoncé par le serveur : en grand, en goutte, plus tard, ou pas du tout.
function MoveView.onEvent(event)
	if event.id == "zippy" then
		-- Toute la troupe file, que l'on ait vu Zippy crier ou non
		TroopView.hurry(event.playerId, settings.zippy.seconds)
	end
	local at = TroopView.place(event.playerId, event.id)
	if not at or not isOnScreen(at) then
		return
	end
	local isBusy = clock < stageUntil
	local rank = Rarity.BY_ID[Characters.BY_ID[event.id].rarity].rank
	local isFirst = SHOWS[event.id] ~= nil and not known[event.id]
	if isFirst and isBusy then
		waiting[event.id] = event
	elseif not SHOWS[event.id] or isBusy and rank <= stageRank then
		playSmall(event, at)
	else
		playBig(event, at, MoveView.view)
	end
end

-- Cette méthode permet d'avancer les effets à chaque image ; `view` : la caméra et le joueur (voir Framing).
function MoveView.step(dt: number, view)
	clock += dt
	MoveView.view = view
	if clock >= stageUntil then
		local id, event = next(waiting)
		if id then
			waiting[id] = nil
			local at = TroopView.place(event.playerId, id)
			-- Parti hors de l'écran : son prochain coup sera le premier
			if at and isOnScreen(at) then
				playBig(event, at, view)
			end
		end
	end
	for at = #later, 1, -1 do
		if clock >= later[at].at then
			local due = later[at]
			table.remove(later, at)
			due.action()
		end
	end
	for at = #flights, 1, -1 do
		if not stepFlight(flights[at], dt) then
			table.remove(flights, at)
		end
	end
end

return MoveView
