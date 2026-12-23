-- Les coups des Porteurs : Plume, Radin, Buvard. Même forme que Painters.
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local ModelKit = require(Shared:WaitForChild("ModelKit"))

local Client = script.Parent.Parent
local Audio = require(Client:WaitForChild("Audio"))
local DrawingView = require(Client:WaitForChild("DrawingView"))
local Effects = require(Client:WaitForChild("Effects"))
local Hud = require(Client:WaitForChild("Hud"))
local TroopView = require(Client:WaitForChild("TroopView"))
local MoveKit = require(script.Parent:WaitForChild("MoveKit"))

-- Ce qui va dans une jauge finit sa course à cette distance de la caméra
local GAUGE_DEPTH = 22
-- Avion de Plume : durée, part du vol passée dans sa boucle, rayon de celle-ci (studs)
local PLANE_SECONDS, LOOP, LOOP_RADIUS = 1.7, 0.42, 3.4
local GOLD = ModelKit.GOLD

local Carriers = {}

-- Cette méthode permet de situer une jauge de l'interface pour qui vole vers elle ; `name` : "ink" ou "coins".
local function gauge(name: string)
	return { pixel = Hud.spot(name), depth = GAUGE_DEPTH }
end

-- Plume plie l'encre du dessin en avion : une boucle au-dessus d'elle, puis droit dans la jauge de pièces
Carriers.plume = {
	play = function(show)
		local delay = 0.42
		MoveKit.after(delay, function()
			Audio.play("rise", 1.5)
		end)
		local top = show.at + Vector3.new(0, 1.5 + LOOP_RADIUS, 0)
		local reach = 1
		MoveKit.launch({
			model = "plane",
			color = DrawingView.color(show.event.index),
			from = show.at,
			delay = delay,
			seconds = PLANE_SECONDS,
			path = function(t: number): Vector3
				if t < LOOP then
					local angle = t / LOOP * math.pi * 2
					return top
						+ MoveKit.right() * math.sin(angle) * LOOP_RADIUS
						- Vector3.new(0, math.cos(angle) * LOOP_RADIUS, 0)
				end
				local own = (t - LOOP) / (1 - LOOP)
				local from = MoveKit.seen(top - Vector3.new(0, LOOP_RADIUS, 0))
				reach = from.depth
				return MoveKit.across(from, gauge("coins"), own * own * (1.6 - 0.6 * own), 0.12)
			end,
			-- L'avion montre ses ailes à la caméra : à plat, on ne verrait que sa tranche
			up = function(at: Vector3): Vector3
				return (workspace.CurrentCamera.CFrame.Position - at).Unit + Vector3.new(0, 0.3, 0)
			end,
			-- Il garde sa taille à l'écran en s'approchant de la caméra, puis disparaît dans la jauge
			scale = function(t: number): number
				if t < LOOP then
					return math.min(0.4 + t * 6, 1)
				end
				local own = (t - LOOP) / (1 - LOOP)
				return (1 + (GAUGE_DEPTH / math.max(reach, GAUGE_DEPTH) - 1) * own) * (1 - 0.45 * own ^ 4)
			end,
			onLand = function()
				Hud.swell("coins")
				Audio.play("coin", 0.8)
				Audio.play("buy", 1.4)
			end,
		})
	end,
}

-- Radin fait payer : le dessin crache trois grosses pièces, qu'il avale une par une
Carriers.radin = {
	play = function(show)
		local from = MoveKit.target(show.event.index)
		for coin = 1, 3 do
			MoveKit.launch({
				model = "coin",
				color = GOLD,
				from = from,
				to = function()
					local at = TroopView.place(show.owner, show.id) or from
					return Vector3.new(at.X, show.at.Y + 1.2, at.Z)
				end,
				delay = 0.02 + 0.12 * (coin - 1),
				seconds = 0.33,
				height = 5.5 + coin,
				turn = MoveKit.profile(),
				flip = 1,
				scale = function(t: number): number
					return 0.6 + 0.65 * math.sin(math.min(t * 1.25, 1) * math.pi / 2) - 0.4 * math.max(t - 0.8, 0) * 5
				end,
				onLand = function()
					Audio.play("coin", 0.8 + coin * 0.25)
					Audio.play("double", 0.8 + coin * 0.2)
					Effects.burst(show.at + Vector3.new(0, 1, 0), { GOLD }, 3, 4)
				end,
			})
		end
	end,
}

-- Buvard boit la jauge d'encre, gorgée par gorgée, puis recrache le tout en pièces dans l'autre jauge
Carriers.buvard = {
	play = function(show)
		local color = Hud.inkColor()
		local mouth = show.at
		Hud.swell("ink")
		for gulp = 1, 5 do
			MoveKit.launch({
				model = "glob",
				color = color,
				from = mouth,
				delay = 0.05 * (gulp - 1),
				seconds = 0.3,
				stretch = 1.5,
				path = function(t: number): Vector3
					return MoveKit.across(gauge("ink"), MoveKit.seen(mouth), t ^ 1.4, 0.03 * (gulp - 3))
				end,
				scale = function(t: number): number
					return 0.45 + 0.4 * t
				end,
				onLand = function()
					Audio.play("splash", 1.2 + gulp * 0.12)
				end,
			})
		end
		MoveKit.after(0.52, function()
			Audio.play("bass", 1.7)
			Effects.burst(mouth, { color, show.color }, 6, 5)
		end)
		for coin = 1, 3 do
			MoveKit.launch({
				model = "coin",
				color = GOLD,
				from = mouth,
				delay = 0.5 + 0.09 * coin,
				seconds = 0.6,
				turn = MoveKit.profile(),
				flip = 1,
				path = function(t: number): Vector3
					return MoveKit.across(MoveKit.seen(mouth), gauge("coins"), t * t * (3 - 2 * t), 0.05 * (coin - 2))
				end,
				scale = function(t: number): number
					return 0.9 - 0.45 * t
				end,
				onLand = function()
					Hud.swell("coins")
					Audio.play("coin", 0.8 + coin * 0.2)
				end,
			})
		end
	end,
}

return table.freeze(Carriers)
