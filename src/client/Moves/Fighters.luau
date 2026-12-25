-- Les coups des Bagarreurs : Grumpf, Krok, Piko, Mégalo, Plouf, Bizou. Même forme que Painters.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Balance = require(Shared:WaitForChild("Balance"))
local Framing = require(Shared:WaitForChild("Framing"))
local ModelKit = require(Shared:WaitForChild("ModelKit"))

local Client = script.Parent.Parent
local Audio = require(Client:WaitForChild("Audio"))
local DrawingView = require(Client:WaitForChild("DrawingView"))
local Effects = require(Client:WaitForChild("Effects"))
local MonsterView = require(Client:WaitForChild("MonsterView"))
local TroopView = require(Client:WaitForChild("TroopView"))
local Dash = require(script.Parent:WaitForChild("Dash"))
local MoveKit = require(script.Parent:WaitForChild("MoveKit"))
local Target = require(script.Parent:WaitForChild("Target"))

local LANDS = Balance.moves.lands
-- Mégalo : sa taille de géant, celle qu'il prend s'il cache le joueur, et le temps que ses empreintes restent
local GIANT, POLITE, PRINT_SECONDS = 4.2, 1.7, 2.6
-- Onde de Plouf : ses segments, l'instant où il s'écrase (Gestures.plouf) et le temps qu'elle met à s'ouvrir
local WAVE, SLAM, SPREAD = 24, 0.3, 0.34
-- Piqûres de Bizou : hauteur de ses bonds, taille des taches qu'il laisse, et leur temps au sol
local HOP, STING, STING_SECONDS = 4.5, 3.4, 1.8
local WHITE = Color3.new(1, 1, 1)

local Fighters = {}

-- Grumpf envoie son gant cogner le grand dessin
Fighters.grumpf = {
	play = function(show)
		local index = show.hits[1]
		if not index then
			return
		end
		local delay = 0.17
		MoveKit.launch({
			model = "glove",
			color = show.color,
			from = show.at,
			to = function()
				return MoveKit.target(index)
			end,
			delay = delay,
			seconds = LANDS - delay,
			height = 1.2,
			onLand = function()
				Target.splash(index, show.color)
				Audio.play("bass", 1.4)
			end,
		})
	end,
}

-- Krok : sa gueule d'agrafeuse bondit sur chaque petit dessin, claque dessus et en arrache un bout
Fighters.krok = {
	play = function(show)
		local right = MoveKit.right()
		for order, index in show.hits do
			local goal = MoveKit.target(index)
			local side = if (goal - show.at):Dot(right) >= 0 then 1 else -1
			local delay = 0.04 * (order - 1)
			local seconds = LANDS - 0.06 - delay
			MoveKit.launch({
				model = "jaws",
				color = show.color,
				from = show.at,
				-- La charnière s'arrête avant le dessin : c'est la gueule qui tombe dessus
				to = function()
					return MoveKit.target(index) - right * side * 2.6 + Vector3.new(0, 1, 0)
				end,
				delay = delay,
				seconds = seconds,
				height = 4,
				turn = MoveKit.profile(side),
				stay = 0.42,
				scale = function(t: number): number
					return 0.5 + 0.6 * t
				end,
				joints = function(t: number, late: number)
					-- Grande ouverte en l'air, elle claque, mâche une fois, et reste fermée
					local open = if t < 1 then math.min(t * 3, 1) else math.max(1 - late / 0.05, 0)
					open = math.max(open, 0.45 * math.sin(math.clamp((late - 0.14) / 0.16, 0, 1) * math.pi))
					return {
						upper = CFrame.Angles(0, 0, math.rad(48) * open),
						lower = CFrame.Angles(0, 0, -math.rad(16) * open),
					}
				end,
				onLand = function()
					Target.mark(index, "bite", ModelKit.PAGE, 0)
					Audio.play("bass", 1.8 + order * 0.15)
					Effects.burst(MoveKit.target(index), { Target.color(index), WHITE }, 5, 5)
				end,
			})
		end
	end,
}

-- Piko lâche un piquant dans chaque dessin autour de lui ; il s'y plante et vibre
Fighters.piko = {
	play = function(show)
		MoveKit.after(0.12, function()
			Audio.play("rise", 1.7)
		end)
		for order, index in show.hits do
			local delay = 0.12 + 0.015 * (order % 4)
			MoveKit.launch({
				model = "spike",
				color = show.color,
				from = show.at,
				to = function()
					return MoveKit.target(index) + Vector3.new(0, 0.6, 0)
				end,
				delay = delay,
				seconds = LANDS - delay,
				height = 5,
				stay = 0.5,
				scale = function(t: number): number
					return 1 + 0.9 * t
				end,
				onLand = function()
					Target.splash(index, show.color)
					Target.jolt(index)
					Audio.play("pop", 0.7 + order * 0.08)
				end,
			})
		end
	end,
}

-- Cette méthode permet d'imprimer un pas de Mégalo : un talon et trois orteils, et tout ce qui est autour sursaute.
local function stomp(at: Vector3, color: Color3, heading: Vector3)
	local ahead = if heading.Magnitude > 0.1 then heading.Unit else Vector3.zAxis
	local across = Vector3.new(-ahead.Z, 0, ahead.X)
	MoveKit.stamp(at.X, at.Z, 6, color, PRINT_SECONDS)
	for toe = -1, 1 do
		local spot = at + ahead * (4.1 - 0.6 * math.abs(toe)) + across * toe * 2.5
		MoveKit.stamp(spot.X, spot.Z, 2.5, color, PRINT_SECONDS)
	end
	Audio.play("bass", 0.9)
	Effects.burst(at, { color, WHITE }, 5, 7)
	for index, drawing in DrawingView.drawings do
		local away = math.sqrt((drawing.x - at.X) ^ 2 + (drawing.z - at.Z) ^ 2)
		if not drawing.zone and away < Balance.moves.megalo.radius + 5 then
			DrawingView.jolt(index)
		end
	end
	for _, id in MonsterView.around(at, Balance.moves.megalo.radius) do
		MonsterView.jolt(id)
	end
end

-- Mégalo grandit en trois à-coups, et reste vraiment géant : chaque pas s'imprime. Il attend son tour, jamais en goutte
Fighters.megalo = {
	waits = true,
	-- Il grandit déjà pour de bon : pas besoin du grossissement commun à tous les gestes
	isBig = true,
	play = function(show)
		local seconds = Balance.moves.seconds + (show.event.seconds or Balance.moves.megalo.seconds)
		local size, scale, isGiant = 1, 1, false
		for step = 1, 3 do
			MoveKit.after(0.06 + step * 0.14, function()
				size = 1 + (GIANT - 1) * step / 3
				isGiant = step == 3
				Audio.play("rise", 1.3 - step * 0.25)
			end)
		end
		TroopView.onStep(show.owner, show.id, function(at, heading)
			if isGiant then
				stomp(at, show.color:Lerp(ModelKit.INK, 0.18), heading)
			end
		end)
		MoveKit.run(function(age, dt, isCut): boolean
			local at = TroopView.place(show.owner, show.id)
			local character = Players.LocalPlayer.Character
			local root = character and character.PrimaryPart
			-- Le serveur l'arrête aussi quand son joueur quitte la page
			local isAway = root and not DrawingView.covers(root.Position.X, root.Position.Z, 6)
			if not at or isCut or isAway or age >= seconds then
				TroopView.onStep(show.owner, show.id, nil)
				TroopView.setSize(show.owner, show.id, 1)
				if at then
					-- Il se dégonfle d'un coup
					Audio.play("deny", 1.8)
					Effects.burst(at + Vector3.new(0, 6, 0), { show.color, WHITE }, 16, 9)
				end
				return false
			end
			local view = show.view()
			local goal = size
			if view and view.player then
				local isNearer = (at - view.player):Dot(view.look) < 4
				if isNearer and Framing.blocks(view, at, at + Vector3.new(0, 5 * GIANT, 0)) > 0 then
					goal = math.min(goal, POLITE)
				end
			end
			-- Un petit dépassement à chaque à-coup ; il s'efface vite devant le joueur, et regrandit doucement
			scale += (goal - scale) * math.min(dt * (if goal < scale then 16 else 11), 1)
			TroopView.setSize(show.owner, show.id, scale)
			return true
		end)
	end,
}

-- Plouf s'écrase de tout son long : une onde s'ouvre au sol jusqu'au bout de sa portée, tout ce qu'elle touche est éclaboussé
Fighters.plouf = {
	play = function(show)
		local at = TroopView.place(show.owner, show.id) or show.at
		local line = MoveKit.takeLine(WAVE)
		MoveKit.after(SLAM, function()
			Audio.play("bass", 0.8)
			Audio.play("splash", 0.9)
			Effects.burst(at, { show.color, WHITE }, 10, 9)
		end)
		MoveKit.run(function(age): boolean
			local t = (age - SLAM) / SPREAD
			if t >= 1 then
				MoveKit.give(line)
				return false
			elseif t > 0 then
				local radius = 2 + (Balance.moves.plouf.radius - 2) * (1 - (1 - t) ^ 2)
				local thick = 1.1 * math.min((1 - t) * 3, 1)
				local last = at + Vector3.new(radius, 0.7, 0)
				for part = 1, WAVE do
					local angle = part / WAVE * math.pi * 2
					local spot = at + Vector3.new(math.cos(angle) * radius, 0.7, math.sin(angle) * radius)
					MoveKit.segment(line, part, last, spot, math.max(thick, 0.1), show.color)
					last = spot
				end
			end
			return true
		end)
		for _, index in show.hits do
			MoveKit.after(LANDS, function()
				Target.splash(index, show.color)
				Target.jolt(index)
			end)
		end
	end,
}

-- Cette méthode permet de tracer les bonds de Bizou : toujours vers le plus proche de ceux qui restent. Renvoie aussi les dessins dans cet ordre.
local function stingsOf(hits: { number }, at: Vector3)
	local left, order, points = table.clone(hits), {}, { at }
	while #left > 0 do
		local best, bestAway = 1, math.huge
		for index, hit in left do
			local away = (MoveKit.target(hit) - points[#points]).Magnitude
			if away < bestAway then
				best, bestAway = index, away
			end
		end
		local hit = table.remove(left, best) :: number
		local heart = MoveKit.target(hit)
		table.insert(order, hit)
		table.insert(points, Vector3.new(heart.X, at.Y, heart.Z))
	end
	return Dash.course(points, true), order
end

-- Bizou bondit de dessin en dessin, trompe en bas : chaque piqûre laisse une petite tache
Fighters.bizou = {
	ride = function(event, at: Vector3)
		return Dash.ride((stingsOf(Target.list(event), at)), HOP)
	end,
	play = function(show)
		local course, order = stingsOf(show.hits, TroopView.place(show.owner, show.id) or show.at)
		local stung = 0
		MoveKit.run(function(age, _, isCut): boolean
			local share = Dash.share(age)
			while stung < #order and share >= course.marks[stung + 2] - 0.02 do
				stung += 1
				local spot = course.points[stung + 1]
				MoveKit.stamp(spot.X, spot.Z, STING, show.color, STING_SECONDS)
				Target.splash(order[stung], show.color)
				Target.jolt(order[stung])
				Audio.play("pop", 0.9 + stung * 0.12)
			end
			return stung < #order and not isCut
		end)
		Dash.home(show)
	end,
}

return table.freeze(Fighters)
