-- Les coups des Peintres : Blot, Mine, Skwiz, Tako, Splaf, Vrill, Flash. `play(show)` : ce qui part du gribouillis ; `show` = { event, at (sa bouche),
-- color, hits (dessins touchés, tels que le client les connaît), id, owner }. Les gestes sont dans Gestures.
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Balance = require(Shared:WaitForChild("Balance"))
local Layout = require(Shared:WaitForChild("Layout"))
local ModelKit = require(Shared:WaitForChild("ModelKit"))

local Client = script.Parent.Parent
local Audio = require(Client:WaitForChild("Audio"))
local DrawingView = require(Client:WaitForChild("DrawingView"))
local Effects = require(Client:WaitForChild("Effects"))
local MarkView = require(Client:WaitForChild("MarkView"))
local TroopView = require(Client:WaitForChild("TroopView"))
local Dash = require(script.Parent:WaitForChild("Dash"))
local MoveKit = require(script.Parent:WaitForChild("MoveKit"))
local Target = require(script.Parent:WaitForChild("Target"))

local LANDS = Balance.moves.lands
-- Copeaux de Mine
local WOOD = Color3.fromRGB(255, 214, 150)
-- Bras de Tako : segments de chacun, longueur (studs) et couleur du pinceau qui le termine. Huit, comme une pieuvre : au-delà, les dessins
-- sursautent sans bras, qui barraient la page
local ARM, TIP, ARMS = 6, 2.4, 8
local TIPS = { ModelKit.PAINTS[1], ModelKit.PAINTS[3], Color3.fromRGB(86, 214, 110), Color3.fromRGB(255, 120, 200) }
-- Traînée de Skwiz : une tache tous les `STEP` studs, son temps au sol, et attente au plus de sa course
local STEP, TRAIL_SECONDS, PATIENCE = 1.5, 2.2, 7

-- Vague de Splaf : elle part à `START` et traverse la page en `CROSS` secondes, le temps de son geste ; une tache tous les `WASH` studs, et leur temps ;
-- hauteur où il surfe
local START, CROSS, WASH, WASH_SECONDS, CREST = 0.05, 0.53, 6.5, 1.5, 6.4
-- Trait que laissent Vrill (parfaitement droit) et Flash (en zigzag) : épaisseurs, écart des dents de l'éclair, hauteur au-dessus de la page, et instant
-- où il est effacé. Sous zéro, il s'enfonce à moitié : de la peinture à plat, pas une barrière
local DRILL_THICK, FLASH_THICK, TOOTH, LIFT, LINE_SECONDS = 1.7, 1.5, 3, -0.45, 1.5

local Painters = {}

-- Blot crache une grosse goutte sur chaque dessin voisin
Painters.blot = {
	play = function(show)
		local delay = 0.15
		MoveKit.after(delay, function()
			Audio.play("splash", 1.5)
		end)
		for _, index in show.hits do
			MoveKit.launch({
				model = "glob",
				color = show.color,
				from = show.at,
				to = function()
					return MoveKit.target(index)
				end,
				delay = delay,
				seconds = LANDS - delay,
				height = 3.5,
				stretch = 1.35,
				onLand = function()
					Target.splash(index, show.color)
					Audio.play("splash", 1.1)
				end,
			})
		end
	end,
}

-- Mine se taille, des copeaux volent, et un crayon tout neuf file hachurer chaque dessin identique
Painters.mine = {
	play = function(show)
		for burst = 0, 2 do
			MoveKit.after(burst * 0.08, function()
				Audio.play("spray", 1.2 + burst * 0.15)
				Effects.burst(show.at + Vector3.new(0, 1.5, 0), { WOOD, show.color }, 4, 4)
			end)
		end
		for _, index in show.hits do
			Target.mark(index, "hatch", show.color, 0.22)
			local kit = MoveKit.take("pencil", show.color)
			MoveKit.run(function(age): boolean
				local side = Target.sideOf(index)
				if age > 0.72 or not side then
					MoveKit.give(kit)
					return false
				end
				local goal = MoveKit.target(index)
				local at, scale = goal, 0.8
				if age < 0.2 then
					local t = math.max(age, 0.02) / 0.2
					at, scale = show.at:Lerp(goal, t) + Vector3.new(0, 6 * t * (1 - t), 0), 0.8 * t
				else
					-- Il suit ses propres hachures, du haut du dessin vers le bas
					local x, z = MarkView.hatchAt(math.min((age - 0.2) / 0.3, 1))
					at = goal + Vector3.new(x * side, 0, z * side)
					scale = 0.8 * math.clamp((0.72 - age) / 0.14, 0, 1)
				end
				-- Penché en arrière et vers la droite : sa pointe touche le papier
				local tilt = CFrame.Angles(0, math.rad(200), 0) * CFrame.Angles(0, 0, math.rad(-52))
				MoveKit.place(kit, CFrame.new(at) * tilt, math.max(scale, 0.01))
				return true
			end)
		end
		MoveKit.after(0.22, function()
			Audio.play(if #show.hits > 0 then "double" else "pop", 1.4)
		end)
	end,
}

-- Skwiz hoquette, puis toute sa course laisse une large bande de peinture
Painters.skwiz = {
	play = function(show)
		MoveKit.after(0.27, function()
			Audio.play("cheer", 2.1)
			Effects.burst(show.at, { show.color, Color3.new(1, 1, 1) }, 10, 6)
		end)
		local last, hasRun = nil, false
		MoveKit.run(function(age, _, isCut): boolean
			local at, mode = TroopView.place(show.owner, show.id), TroopView.modeOf(show.owner, show.id)
			local isOver = hasRun and mode ~= "run"
			if isCut or not at or age > PATIENCE or isOver then
				return false
			end
			if mode == "run" and age > Balance.moves.seconds then
				if not hasRun then
					hasRun = true
					Audio.play("splash", 0.9)
				end
				last = last or at
				-- Une tache tous les `STEP`, même si l'image a tardé : la bande reste d'un seul tenant
				while (at - last).Magnitude >= STEP do
					last += (at - last).Unit * STEP
					local wave = 1 + 0.12 * math.sin(last.X + last.Z)
					MoveKit.stamp(last.X, last.Z, Balance.moves.skwiz.width * 1.35 * wave, show.color, TRAIL_SECONDS)
				end
			end
			return true
		end)
	end,
}

-- Tako allonge un bras jusqu'aux dessins les plus proches, y donne un coup de pinceau, et le ramène
Painters.tako = {
	play = function(show)
		local count = math.min(#show.hits, ARMS)
		if count == 0 then
			return
		end
		Audio.play("rise", 0.8)
		for order = count + 1, #show.hits do
			MoveKit.after(LANDS, function()
				Target.jolt(show.hits[order])
			end)
		end
		local line = MoveKit.takeLine(count * ARM)
		local wet = {}
		MoveKit.run(function(age): boolean
			if age > 0.85 then
				MoveKit.give(line)
				return false
			end
			for arm = 1, count do
				local index = show.hits[arm]
				-- Ils partent en éventail, l'un après l'autre
				local own = age - 0.02 * arm
				local reach = math.clamp(own / 0.3, 0, 1)
				reach = 1 - (1 - reach) ^ 2
				if own > 0.5 then
					reach = math.clamp(1 - (own - 0.5) / 0.22, 0, 1)
				end
				local goal = MoveKit.target(index)
				-- Le dernier segment est le pinceau : toujours aussi long, que le bras soit court ou étiré
				local tip = math.min(TIP / math.max((goal - show.at).Magnitude, 1), 0.5 * reach)
				local middle = show.at:Lerp(goal, 0.5) + Vector3.new(0, 4 + 1.2 * math.sin(age * 16 + arm), 0)
				local from = show.at
				for part = 1, ARM do
					local u = if part == ARM then reach else part / (ARM - 1) * (reach - tip)
					local to = show.at:Lerp(middle, u):Lerp(middle:Lerp(goal, u), u)
					local isTip = part == ARM
					MoveKit.segment(
						line,
						(arm - 1) * ARM + part,
						if reach > 0.02 then from else nil,
						to,
						if isTip then 1.15 else 1.3 - part * 0.13,
						if isTip then TIPS[arm % #TIPS + 1] else show.color
					)
					from = to
				end
				if own >= 0.3 and not wet[arm] then
					wet[arm] = true
					Target.splash(index, show.color)
					Audio.play("splash", 1.3 + arm * 0.06)
				end
			end
			return true
		end)
	end,
}

-- Cette méthode permet de situer la vague de Splaf : elle traverse la page à la hauteur du dessin qu'il vient de finir, depuis le bord le plus proche de lui
-- (`at`). `x(age)` : où elle est, `side` : son sens, `share(age)` : part du chemin faite, de 0 à 1.
local function waveOf(event, at: Vector3)
	local field = DrawingView.here.field
	local index = event.index
	local side = if at.X <= field.x then 1 else -1
	local from, long = field.x - side * field.halfX, field.halfX * 2
	local wave = {
		side = side,
		from = from,
		long = long,
		z = if index and DrawingView.drawings[index] then DrawingView.heart(index).Z else event.z,
		ground = Layout.groundAt(field.x, field.z),
	}
	function wave.share(age: number): number
		return math.clamp((age - START) / CROSS, 0, 1)
	end
	function wave.x(age: number): number
		return from + side * long * wave.share(age)
	end
	return wave
end

-- Splaf lance une vague d'un bord à l'autre de la page ; elle le prend au passage, il surfe jusqu'au bout, et elle laisse une bande mouillée
Painters.splaf = {
	ride = function(event, at: Vector3)
		local wave = waveOf(event, at)
		return {
			toward = Vector3.new(wave.from + wave.side * wave.long, at.Y, wave.z),
			at = function(age: number): (Vector3, number)
				local x = wave.x(age)
				if (x - at.X) * wave.side <= 0 then
					return Vector3.zero, 1
				end
				-- Au bout, il plonge avec elle
				local left = math.clamp((1 - wave.share(age)) * 8, 0.05, 1)
				-- Il grimpe sur la crête en quelques studs
				local up = math.min(math.abs(x - at.X) / 8, 1)
				return Vector3.new(x - at.X, CREST * up * left, (wave.z - at.Z) * up), left
			end,
		}
	end,
	play = function(show)
		local wave = waveOf(show.event, TroopView.place(show.owner, show.id) or show.at)
		local kit = MoveKit.take("wave", show.color)
		MoveKit.place(kit, CFrame.new(0, -500, 0), 1)
		local washed = 0
		local wet = {}
		MoveKit.after(START, function()
			Audio.play("splash", 0.75)
			Audio.play("rise", 0.8)
		end)
		MoveKit.run(function(age, _, isCut): boolean
			local t = wave.share(age)
			if t >= 1 or isCut then
				MoveKit.give(kit)
				return false
			elseif t <= 0 then
				return true
			end
			local at = Vector3.new(wave.x(age), wave.ground, wave.z)
			-- Elle sort du papier, roule, et y rentre
			local size = math.clamp(math.min(t, 1 - t) * 8, 0.05, 1)
			local turn = CFrame.Angles(0, if wave.side > 0 then 0 else math.pi, 0.06 * math.sin(age * 26))
			MoveKit.place(kit, CFrame.new(at) * turn, size)
			while washed * WASH < wave.long * t do
				MoveKit.stamp(wave.from + wave.side * washed * WASH, wave.z, 11, show.color, WASH_SECONDS)
				washed += 1
			end
			for _, hit in show.hits do
				if not wet[hit] and (MoveKit.target(hit).X - at.X) * wave.side <= 0 then
					wet[hit] = true
					Target.splash(hit, show.color)
				end
			end
			return true
		end)
		Dash.home(show)
	end,
}

-- Cette méthode permet de tirer derrière un gribouillis le trait de son chemin, et d'éclabousser chaque dessin quand il l'atteint (`marks[dessin]` : part du
-- chemin) ; puis le trait s'amincit et disparaît. `first` : étape où le trait commence, la première s'il n'est pas dit.
local function trace(show, course, thick: number, marks: { [number]: number }, first: number?)
	local legs = #course.points - 1
	local line = MoveKit.takeLine(math.max(legs, 1))
	local lift, wet = Vector3.new(0, LIFT, 0), {}
	MoveKit.run(function(age, _, isCut): boolean
		if age >= LINE_SECONDS or isCut then
			MoveKit.give(line)
			return false
		end
		local share = Dash.share(age)
		if share <= 0 then
			return true
		end
		local head, at = course.at(share)
		local wide = thick * math.min((LINE_SECONDS - age) / 0.3, 1)
		for leg = first or 1, math.min(at, legs) do
			local to = if leg == at then head else course.points[leg + 1]
			MoveKit.segment(line, leg, course.points[leg] + lift, to + lift, wide, show.color)
		end
		for hit, mark in marks do
			if not wet[hit] and share >= mark then
				wet[hit] = true
				Target.splash(hit, show.color)
				Target.jolt(hit)
			end
		end
		return true
	end)
	Dash.home(show)
end

-- Cette méthode permet de situer les deux bouts du couloir que donne le serveur, à la hauteur de `at` ; sans couloir, il ne va nulle part.
local function laneOf(event, at: Vector3): (Vector3, Vector3)
	local from, to = event.from, event.to
	if not from or not to then
		return at, at
	end
	return Vector3.new(from.x, at.Y, from.z), Vector3.new(to.x, at.Y, to.z)
end

-- Cette méthode permet de tracer le chemin de Vrill : il rejoint le début du couloir, au milieu du dessin fini, puis file tout droit jusqu'au bout.
local function drillOf(event, at: Vector3)
	local from, to = laneOf(event, at)
	return Dash.course({ at, from, to })
end

-- Vrill se couche, foret en avant, et perce la page d'un trait parfaitement droit
Painters.vrill = {
	ride = function(event, at: Vector3)
		return Dash.ride(drillOf(event, at), 0)
	end,
	play = function(show)
		local course = drillOf(show.event, TroopView.place(show.owner, show.id) or show.at)
		local from, way = course.points[2], course.points[3] - course.points[2]
		local marks = {}
		for _, hit in show.hits do
			local along = math.clamp((MoveKit.target(hit) - from):Dot(way) / math.max(way:Dot(way), 1), 0, 1)
			marks[hit] = course.marks[2] + (1 - course.marks[2]) * along
		end
		Audio.play("spray", 0.8)
		MoveKit.after(0.1, function()
			Audio.play("rise", 1.6)
			Effects.burst(from + Vector3.new(0, 1, 0), { WOOD, show.color }, 6, 5)
		end)
		-- Le trait ne commence qu'au couloir : il reste parfaitement droit
		trace(show, course, DRILL_THICK, marks, 2)
	end,
}

-- Cette méthode permet de tracer le chemin de Flash : d'une cible à la suivante, avec une dent d'éclair entre deux. Elles sont rangées le long de son
-- couloir : `hits` donne les monstres d'abord, et il reviendrait sur ses pas. Renvoie aussi, par cible, la part du chemin où il l'atteint.
local function boltOf(hits: { number }, event, at: Vector3)
	local from, to = laneOf(event, at)
	local along, line = {}, table.clone(hits)
	for _, hit in hits do
		along[hit] = (MoveKit.target(hit) - from):Dot(to - from)
	end
	table.sort(line, function(a, b)
		return if along[a] == along[b] then a < b else along[a] < along[b]
	end)
	local points, stops = { at }, {}
	for order, hit in line do
		local last, heart = points[#points], MoveKit.target(hit)
		local goal = Vector3.new(heart.X, at.Y, heart.Z)
		local way = goal - last
		if way.Magnitude > 1 then
			local side = Vector3.new(-way.Z, 0, way.X).Unit * TOOTH * (if order % 2 == 0 then 1 else -1)
			table.insert(points, last:Lerp(goal, 0.5) + side)
			table.insert(points, goal)
		end
		stops[hit] = #points
	end
	local course, marks = Dash.course(points), {}
	for hit, stop in stops do
		marks[hit] = course.marks[stop]
	end
	return course, marks
end

-- Flash tremble, puis file en éclair d'un dessin à l'autre : un zigzag de peinture reste derrière lui
Painters.flash = {
	ride = function(event, at: Vector3)
		return Dash.ride((boltOf(Target.list(event), event, at)), 0)
	end,
	play = function(show)
		local course, marks = boltOf(show.hits, show.event, TroopView.place(show.owner, show.id) or show.at)
		MoveKit.after(0.1, function()
			Audio.play("bass", 2.4)
			Audio.play("rise", 1.9)
		end)
		trace(show, course, FLASH_THICK, marks)
	end,
}

return table.freeze(Painters)
