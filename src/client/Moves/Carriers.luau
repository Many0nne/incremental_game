-- Les coups des Porteurs : Plume, Radin, Buvard, Kado. Même forme que Painters.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Balance = require(Shared:WaitForChild("Balance"))
local ModelKit = require(Shared:WaitForChild("ModelKit"))

local Client = script.Parent.Parent
local Audio = require(Client:WaitForChild("Audio"))
local Effects = require(Client:WaitForChild("Effects"))
local GearView = require(Client:WaitForChild("GearView"))
local Hud = require(Client:WaitForChild("Hud"))
local TroopView = require(Client:WaitForChild("TroopView"))
local MoveKit = require(script.Parent:WaitForChild("MoveKit"))
local Target = require(script.Parent:WaitForChild("Target"))

-- Instant où Plume lâche ses avions (Gestures.plume)
local THROW = 0.32
local GOLD = ModelKit.GOLD

local Carriers = {}

-- Plume lance un avion par dessin commencé au loin : il file en cloche au-dessus de la troupe, pique dessus, et le dessin se finit
Carriers.plume = {
	play = function(show)
		if #show.hits == 0 then
			return
		end
		MoveKit.after(THROW, function()
			Audio.play("rise", 1.5)
		end)
		for rank, index in show.hits do
			local gap = (MoveKit.target(index) - show.at).Magnitude
			MoveKit.launch({
				model = "plane",
				color = Target.color(index),
				from = show.at,
				to = function()
					return MoveKit.target(index)
				end,
				delay = THROW + 0.08 * (rank - 1),
				seconds = Balance.moves.plume.lands - THROW - 0.08 * (rank - 1),
				height = 4 + gap * 0.16,
				-- L'avion montre ses ailes à la caméra : à plat, on ne verrait que sa tranche
				up = function(at: Vector3): Vector3
					return (workspace.CurrentCamera.CFrame.Position - at).Unit + Vector3.new(0, 0.3, 0)
				end,
				scale = function(t: number): number
					return math.min(0.4 + t * 5, 1)
				end,
				onLand = function()
					Target.splash(index, show.color)
					Audio.play("pop", 1.4)
				end,
			})
		end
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

-- Buvard arrache une feuille de son papier et la lance sur les pots : elle boit ce qui déborde, et la jauge a plus de place
Carriers.buvard = {
	play = function(show)
		local player = Players.LocalPlayer
		Audio.play("page", 1.4)
		MoveKit.launch({
			model = "sheet",
			color = Hud.inkColor(),
			from = show.at,
			to = function()
				return GearView.potTop(player)
			end,
			delay = 0.24,
			seconds = 0.5,
			height = 5,
			turn = MoveKit.profile(),
			spin = 1,
			scale = function(t: number): number
				return 0.5 + 0.6 * math.sin(math.min(t * 1.4, 1) * math.pi / 2) - 0.5 * math.max(t - 0.85, 0) * 4
			end,
			onLand = function()
				Hud.swell("ink")
				Audio.play("splash", 1.3)
				Effects.burst(GearView.potTop(player), { Hud.inkColor(), ModelKit.PAPER }, 5, 4)
			end,
		})
	end,
}

-- Kado vide son pot : crayons et gommettes en jaillissent. Ses taches d'encre à ramasser viennent avec (DropView, événement "drop")
Carriers.kado = {
	play = function(show)
		MoveKit.after(0.24, function()
			Audio.play("spray", 0.9)
			Effects.burst(show.at, { show.color, ModelKit.PAINTS[3], ModelKit.PAPER }, 7, 6)
		end)
		for pen = 1, 3 do
			local angle = math.rad(200 + pen * 70)
			local goal = show.at + Vector3.new(math.cos(angle) * 6, -show.at.Y, math.sin(angle) * 4)
			goal = Vector3.new(goal.X, (TroopView.place(show.owner, show.id) or show.at).Y + 0.4, goal.Z)
			MoveKit.launch({
				model = "pencil",
				color = ModelKit.PAINTS[pen],
				from = show.at,
				to = function()
					return goal
				end,
				delay = 0.22 + 0.04 * pen,
				seconds = 0.5,
				height = 5 + pen,
				turn = MoveKit.profile(),
				spin = if pen % 2 == 0 then 1.4 else -1.2,
				stay = 0.35,
				scale = function(): number
					return 0.42
				end,
			})
		end
	end,
}

return table.freeze(Carriers)
