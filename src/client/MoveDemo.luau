-- Le coup d'un gribouillis joué en boucle dans le carnet, sur trois petits dessins. Son geste est celui du monde (Moves/Gestures) ; ce qui
-- part de lui est redessiné à plat : des ronds, des traits, des jauges. Chaque image se redessine en entier : `scene.ball`, `scene.bar`…
-- prennent dans une réserve, et ce qui n'a pas servi attend hors de l'écran.
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Characters = require(Shared:WaitForChild("Characters"))
local Drawings = require(Shared:WaitForChild("Drawings"))
local ModelKit = require(Shared:WaitForChild("ModelKit"))
local Paper = require(Shared:WaitForChild("Paper"))

local Gestures = require(script.Parent:WaitForChild("Moves"):WaitForChild("Gestures"))
local Ui = require(script.Parent:WaitForChild("Ui"))

local MoveDemo = {}

local INK, GOLD, WHITE = ModelKit.INK, ModelKit.GOLD, Color3.new(1, 1, 1)
local RED, BLUE, YELLOW = ModelKit.PAINTS[1], ModelKit.PAINTS[2], ModelKit.PAINTS[3]
local WATER = Color3.fromRGB(143, 211, 255)
local VIOLET, SKIN, WOOD = Color3.fromRGB(168, 92, 255), Color3.fromRGB(255, 206, 160), Color3.fromRGB(230, 164, 92)
-- Une boucle : on voit les dessins, le geste (plus lent que dans le monde), puis le résultat
local LOOP, WAIT, GESTURE = 2.9, 0.45, 0.95
-- Instant du geste où les dessins sont touchés
local LANDS = 0.66
-- Pieds et taille du gribouillis ; milieu et côté des dessins (pixels de la fiche)
local FEET_X, FEET_Y, SIDE = 64, 152, 104
local SPOTS, SIZE = { { 158, 112 }, { 212, 46 }, { 250, 118 } }, 62
local BALLS, BARS = 12, 26
local UNSEEN = 0.99
-- Ce qui ne sert pas attend loin de l'écran. Caché (`Visible`), il se remontrerait une image avec sa place et sa taille d'avant
local AWAY = UDim2.fromOffset(-9000, 0)

local scene: any = { drawings = {}, balls = {}, bars = {}, minis = {}, ball = nil }
local clock = 0
local shown = nil :: string?

-- Cette méthode permet de situer ce qui vole en cloche entre deux instants du geste ; nil hors de cet intervalle.
local function fly(g: number, from: number, to: number, a, b, height: number): (number?, number?)
	local t = (g - from) / (to - from)
	if t < 0 or t > 1 then
		return nil, nil
	end
	return a[1] + (b[1] - a[1]) * t, a[2] + (b[2] - a[2]) * t - height * 4 * t * (1 - t)
end

-- Cette méthode permet de dessiner un rond cerné d'encre.
function scene.ball(x: number?, y: number?, size: number, color: Color3)
	if not x or not y then
		return
	end
	scene.usedBalls += 1
	local ball = scene.balls[scene.usedBalls]
	if ball then
		ball.Position, ball.Size = UDim2.fromOffset(x, y), UDim2.fromOffset(size, size)
		ball.BackgroundColor3 = color
	end
end

-- Cette méthode permet de tirer un trait entre deux points ; `isBare` : sans bord d'encre ; `layer` : son étage (5, devant tout ; 1,
-- sous les dessins).
function scene.bar(
	x1: number,
	y1: number,
	x2: number,
	y2: number,
	thick: number,
	color: Color3,
	isBare: boolean?,
	layer: number?
)
	scene.usedBars += 1
	local bar = scene.bars[scene.usedBars]
	if bar then
		local length = math.sqrt((x2 - x1) ^ 2 + (y2 - y1) ^ 2)
		bar.frame.Position = UDim2.fromOffset((x1 + x2) / 2, (y1 + y2) / 2)
		bar.frame.Size = UDim2.fromOffset(length + thick * 0.5, thick)
		bar.frame.Rotation = math.deg(math.atan2(y2 - y1, x2 - x1))
		bar.frame.BackgroundColor3 = color
		bar.edge.Enabled = not isBare
		bar.frame.ZIndex = layer or 5
	end
end

-- Cette méthode permet de mettre un dessin en couleur jusqu'à la part `share` ; `tilt` : son inclinaison, `scale` : sa taille.
function scene.paint(index: number, share: number, tilt: number?, scale: number?)
	local drawing = scene.drawings[index]
	drawing.fill.Visible = share > 0
	drawing.wipe.Enabled = share < 1
	Paper.wipe(drawing.wipe, share)
	drawing.frame.Rotation = tilt or 0
	drawing.scale = scale or 1
end

-- Cette méthode permet de finir un dessin touché à l'instant `at` du geste : il se remplit d'un coup, et bondit.
function scene.finish(index: number, g: number, at: number)
	local late = g - at
	local jump = if late > 0 and late < 0.4 then math.sin(late / 0.4 * math.pi) else 0
	scene.paint(index, math.clamp(late / 0.12, 0, 1), jump * 10, 1 + 0.22 * jump)
end

-- Cette méthode permet de montrer une jauge ("ink" ou "coins") à `y` pixels du haut, pleine à `share`.
function scene.gauge(name: string, y: number, share: number, bump: number)
	local gauge = scene.gauges[name]
	gauge.frame.Visible = true
	gauge.frame.Position = UDim2.fromOffset(222, y)
	gauge.fill.Size = UDim2.fromScale(share, 1)
	gauge.scale.Scale = 1 + 0.18 * bump
end

-- Cette méthode permet de tracer un zigzag entre deux points.
local function zigzag(a, b, steps: number, wide: number, thick: number, color: Color3, flip: number)
	local dx, dy = b[1] - a[1], b[2] - a[2]
	local length = math.max(math.sqrt(dx * dx + dy * dy), 1)
	local x, y = a[1], a[2]
	for step = 1, steps do
		local u = step / steps
		local bend = if step == steps then 0 elseif step % 2 == 0 then -wide * flip else wide * flip
		local nextX, nextY = a[1] + dx * u - dy / length * bend, a[2] + dy * u + dx / length * bend
		scene.bar(x, y, nextX, nextY, thick, color)
		x, y = nextX, nextY
	end
end

local MOUTH = { FEET_X + 26, FEET_Y - 56 }

-- Cette méthode permet de dessiner le joueur, tout petit, ses pieds en (`x`, `y`).
local function hero(x: number, y: number)
	local step = math.sin(clock * 16) * 5
	scene.bar(x, y - 14, x - step, y, 5, INK, true)
	scene.bar(x, y - 14, x + step, y, 5, INK, true)
	scene.bar(x, y - 27, x, y - 16, 15, RED)
	scene.ball(x, y - 41, 19, SKIN)
end

-- Un coup par gribouillis : `g`, l'avancement de son geste (sous 0 avant, au-delà de 1 après). Peut renvoyer { x, y, side, hidden } pour
-- déplacer le gribouillis
local PLAYS: { [string]: (number) -> any } = {
	blot = function(g)
		for index = 1, 2 do
			local x, y = fly(g, 0.26, LANDS, MOUTH, SPOTS[index], 22)
			scene.ball(x, y, 24, BLUE)
			scene.finish(index, g, LANDS)
		end
		return nil
	end,
	zippy = function(g)
		for wave = 0, 2 do
			local t = (g - 0.1 - wave * 0.2) / 0.6
			if t > 0 and t < 1 then
				-- Un arc : trois traits qui s'écartent en avançant
				local x, tall = MOUTH[1] + 12 + 70 * t, 10 + 22 * t
				local bow = tall * 0.35
				scene.bar(x - bow, MOUTH[2] - tall, x, MOUTH[2] - tall * 0.4, 7, YELLOW)
				scene.bar(x, MOUTH[2] - tall * 0.4, x, MOUTH[2] + tall * 0.4, 7, YELLOW)
				scene.bar(x, MOUTH[2] + tall * 0.4, x - bow, MOUTH[2] + tall, 7, YELLOW)
			end
		end
		for index, mini in scene.minis do
			-- Ils trottinent, sursautent au cri, puis traversent la scène à toute allure
			local rush = math.max(g - 0.62, 0)
			local x = 132 + (index - 1) * 58 + rush * 230
			x = if x > 320 then x - 230 else x
			local y = 80 + (index - 1) * 62
			local jump = if g > 0.35 and g < 0.62 then math.sin((g - 0.35) / 0.27 * math.pi) else 0
			local step = math.abs(math.sin(clock * (if rush > 0 then 24 else 7) + index))
			mini.frame.Visible = true
			Ui.poseSticker(mini, x - 140, y - 84, 46, {
				hop = step * 0.5 + jump * 2,
				roll = if rush > 0 then 0.3 else 0,
				squash = -0.3 * jump,
			})
			if rush > 0 then
				for line = 0, 2 do
					local length = 16 + 8 * math.sin(clock * 20 + line * 2)
					local from = x - 30 - line % 2 * 6
					scene.bar(from - length, y - 34 + line * 12, from, y - 34 + line * 12, 4, INK, true)
				end
			end
		end
		return nil
	end,
	grumpf = function(g)
		local x, y = fly(g, 0.28, LANDS, MOUTH, SPOTS[1], 6)
		if x and y then
			scene.bar(x - 26, y, x - 12, y, 20, WHITE)
			scene.ball(x, y, 34, RED)
		end
		-- Une seule zone, mais beaucoup de peinture : le dessin est grand
		scene.finish(1, g, LANDS)
		return nil
	end,
	plume = function(g)
		scene.finish(1, g, -0.1)
		for index = 2, 3 do
			-- Commencés, puis laissés là : un avion pour chacun
			local from, to = 0.42 + 0.08 * (index - 2), 1.05 + 0.08 * (index - 2)
			if g < to then
				scene.paint(index, 0.35)
			else
				scene.finish(index, g, to - 0.08)
			end
			local x, y = fly(g, from, to, MOUTH, SPOTS[index], 34)
			local nextX, nextY = fly(g + 0.02, from, to + 0.02, MOUTH, SPOTS[index], 34)
			if x and y and nextX and nextY then
				local angle = math.atan2(nextY - y, nextX - x)
				local cx, cy = math.cos(angle), math.sin(angle)
				local color = ModelKit.PAINTS[Drawings.KINDS[scene.drawings[index].kind].ink]
				scene.bar(x - cx * 14 - cy * 9, y - cy * 14 + cx * 9, x + cx * 14, y + cy * 14, 9, color)
				scene.bar(
					x - cx * 14 + cy * 9,
					y - cy * 14 - cx * 9,
					x + cx * 14,
					y + cy * 14,
					9,
					color:Lerp(WHITE, 0.45)
				)
			end
		end
		return nil
	end,
	mine = function(g)
		for index, spot in SPOTS do
			local t = math.clamp((g - 0.45) / 0.45, 0, 1)
			scene.finish(index, g, 0.9)
			if t > 0 and g < 1.25 then
				local x, y = spot[1] + 22, spot[2] - 22
				for line = 1, 5 do
					local own = math.clamp(t * 5 - (line - 1), 0, 1)
					local toX = spot[1] + (if line % 2 == 1 then -22 else 22)
					local toY = spot[2] - 22 + line * 9
					if own > 0 then
						scene.bar(x, y, x + (toX - x) * own, y + (toY - y) * own, 6, YELLOW, true)
					end
					x, y = toX, toY
				end
			end
		end
		return nil
	end,
	krok = function(g)
		for index, spot in SPOTS do
			local at = LANDS + 0.08 * (index - 1)
			local x, y = fly(g, 0.2, at, MOUTH, { spot[1] - 18, spot[2] }, 20)
			local late = g - at
			if late > 0 and late < 0.45 then
				x, y = spot[1] - 18, spot[2]
			end
			if x and y then
				local open = if late < 0 then 20 else 5
				scene.bar(x, y - 6, x + 38, y - 6 - open, 13, RED)
				scene.bar(x, y + 6, x + 38, y + 6 + open * 0.5, 11, RED:Lerp(INK, 0.35))
				scene.ball(x + 8, y - 17 - open * 0.3, 12, WHITE)
			end
			-- Avalé : il n'en reste rien
			scene.paint(index, 0, 0, if late < 0.1 then 1 elseif g > 2.2 then 1 else 0)
		end
		return nil
	end,
	skwiz = function(g)
		local t = math.clamp((g - 0.95) / 0.75, 0, 1)
		local x = FEET_X + 210 * t
		if t > 0 then
			scene.bar(FEET_X, 118, x, 118, 30, BLUE, false, 1)
		end
		for index, spot in { { 158, 112 }, { 250, 118 } } do
			local own = if index == 1 then 1 else 3
			scene.finish(own, g, 0.95 + 0.75 * (spot[1] - FEET_X) / 210)
		end
		return { x = x, y = if t > 0 then 138 else FEET_Y, side = if t > 0 then 78 else SIDE }
	end,
	radin = function(g)
		scene.finish(1, g, -0.1)
		for coin = 0, 2 do
			local x, y = fly(g, 0.1 + coin * 0.2, 0.58 + coin * 0.2, SPOTS[1], { FEET_X + 6, FEET_Y - 78 }, 26)
			scene.ball(x, y, 26, GOLD)
		end
		return nil
	end,
	boucan = function(g)
		for index, spot in SPOTS do
			local x, y = fly(g, 0.2, LANDS, MOUTH, spot, 18)
			if x and y then
				scene.bar(x + 7, y, x + 7, y - 22, 4, INK, true)
				scene.ball(x, y, 17, BLUE)
			end
			local late = g - LANDS
			local isLit = late > 0 and g < 2.3
			scene.drawings[index].glow.Visible = isLit
			scene.paint(index, 0.45, if isLit then 12 * math.sin(late * 30) * math.max(1 - late, 0) else 0)
		end
		return nil
	end,
	tako = function(g)
		for index, spot in SPOTS do
			local reach = math.clamp((g - 0.1 - index * 0.05) / 0.45, 0, 1)
			reach = if g > 0.85 then math.clamp(1 - (g - 0.85) / 0.35, 0, 1) else reach
			if reach > 0 then
				local x, y = MOUTH[1], MOUTH[2] + 14
				for part = 1, 4 do
					local u = part / 4 * reach
					local toX = MOUTH[1] + (spot[1] - MOUTH[1]) * u
					local toY = MOUTH[2] + 14 + (spot[2] - MOUTH[2] - 14) * u - 34 * u * (1 - u) * 2
					scene.bar(x, y, toX, toY, 12 - part * 1.5, if part == 4 then YELLOW else BLUE)
					x, y = toX, toY
				end
			end
			scene.drawings[index].glow.Visible = g > 0.62 and g < 2.3
			scene.paint(index, if g > 0.62 then 0.3 else 0)
		end
		return nil
	end,
	buvard = function(g)
		-- Pleine ; une feuille s'y pose, et la même encre laisse de la place ; puis elle se remplit encore
		local late = g - 0.85
		local share = if late < 0 then 1 else math.min(0.72 + math.max(late - 0.35, 0) * 0.35, 1)
		scene.gauge("ink", 28, share, if late > 0 and late < 0.35 then math.sin(late / 0.35 * math.pi) else 0)
		local x, y = fly(g, 0.35, 0.85, MOUTH, { 222, 34 }, 30)
		if x and y then
			scene.bar(x, y - 15, x, y + 15, 26, WHITE)
			scene.ball(x, y - 2, 13, BLUE)
		end
		return nil
	end,
	piko = function(g)
		for index, spot in SPOTS do
			local x, y = fly(g, 0.22, LANDS, MOUTH, spot, 10)
			if not x and g > LANDS and g < 1.3 then
				x, y = spot[1], spot[2]
			end
			if x and y then
				local dx, dy = spot[1] - MOUTH[1], spot[2] - MOUTH[2]
				local length = math.sqrt(dx * dx + dy * dy)
				scene.bar(x - dx / length * 26, y - dy / length * 26, x - dx / length * 8, y - dy / length * 8, 11, RED)
				scene.bar(x - dx / length * 10, y - dy / length * 10, x, y, 6, WHITE)
			end
			scene.finish(index, g, LANDS)
		end
		return nil
	end,
	volt = function(g)
		local last = MOUTH
		local flip = if clock * 14 % 2 < 1 then 1 else -1
		for index, spot in SPOTS do
			local at = 0.3 + index * 0.13
			if g > at and g < 1.15 then
				zigzag(last, spot, 5, 10, 9, GOLD, flip)
			end
			scene.finish(index, g, at)
			last = spot
		end
		return nil
	end,
	kado = function(g)
		-- Tout jaillit de son pot ; le joueur va ramasser les deux taches, et la jauge monte
		local spots = { { 164, 146 }, { 236, 146 } }
		local x = 108 + 160 * math.clamp((g - 0.95) / 1.1, 0, 1)
		local got, bump = 0, 0
		for _, spot in spots do
			-- Depuis qu'il est passé dessus : la goutte finit sa route même s'il s'arrête
			local since = g - 0.95 - (spot[1] - 108) / 160 * 1.1
			local flyX, flyY = fly(g, 0.42, 0.85, MOUTH, spot, 46)
			if flyX then
				scene.ball(flyX, flyY, 20, RED)
			elseif g >= 0.85 and since < 0 then
				scene.bar(spot[1] - 9, spot[2] + 2, spot[1] + 9, spot[2] + 2, 11, RED)
				scene.ball(spot[1], spot[2] - 7, 20, RED)
			elseif since >= 0 then
				got += 1
				local t = math.min(since / 0.3, 1)
				if t < 1 then
					scene.ball(spot[1] + (222 - spot[1]) * t, spot[2] - 7 - 105 * t, 18, RED)
				end
				bump = math.max(bump, math.sin(math.clamp((since - 0.2) / 0.3, 0, 1) * math.pi))
			end
		end
		for pen, color in { YELLOW, BLUE } do
			local penX, penY = fly(g, 0.4, 1, MOUTH, { 100 + pen * 34, 160 }, 60 + pen * 12)
			if penX and penY then
				local turn = g * 14 + pen * 2
				scene.bar(penX, penY, penX + math.cos(turn) * 20, penY + math.sin(turn) * 20, 7, color)
			end
		end
		if g > 0.6 then
			hero(x, 152)
		end
		scene.gauge("ink", 28, 0.25 + 0.3 * got, bump)
		return nil
	end,
	plouf = function(g)
		-- L'onde s'ouvre au sol, sous les dessins
		local t = (g - 0.54) / 0.5
		if t > 0 and t < 1 then
			local wide = 24 + 210 * (1 - (1 - t) ^ 2)
			local lastX, lastY = FEET_X + wide, FEET_Y - 6
			for part = 1, 14 do
				local angle = part / 14 * math.pi * 2
				local x, y = FEET_X + math.cos(angle) * wide, FEET_Y - 6 + math.sin(angle) * wide * 0.55
				scene.bar(lastX, lastY, x, y, 9 * math.min((1 - t) * 2.5, 1), YELLOW, false, 1)
				lastX, lastY = x, y
			end
		end
		for index, spot in SPOTS do
			local away = math.sqrt((spot[1] - FEET_X) ^ 2 + (spot[2] - FEET_Y) ^ 2)
			scene.finish(index, g, 0.54 + 0.0011 * away)
		end
		return nil
	end,
	meduz = function(g)
		-- Le pinceau du joueur, normal, puis géant : d'un seul geste, il finit les trois
		local grown = math.clamp((g - 0.6) / 0.16, 0, 1) * math.clamp((2.35 - g) / 0.16, 0, 1)
		local long, thick = 34 + 50 * grown, 7 + 7 * grown
		local sweep = math.clamp((g - 0.95) / 0.8, 0, 1)
		sweep = sweep * sweep * (3 - 2 * sweep)
		local angle = math.rad(-158 + 126 * sweep)
		local handX, handY = 196, 134
		local tipX, tipY = handX + math.cos(angle) * long, handY + math.sin(angle) * long
		hero(handX, 160)
		scene.bar(handX, handY, tipX, tipY, thick, WOOD)
		scene.ball(tipX, tipY, 17 + 25 * grown, BLUE)
		if g > 0.4 and g < 0.8 then
			zigzag(MOUTH, { tipX, tipY }, 5, 9, 7, GOLD, if clock * 14 % 2 < 1 then 1 else -1)
		end
		for index, at in { 1.1, 1.36, 1.6 } do
			scene.finish(index, g, at)
		end
		return nil
	end,
	splaf = function(g)
		local t = math.clamp((g - 0.5) / 1, 0, 1)
		local x = FEET_X + 196 * t
		if t > 0 then
			scene.bar(FEET_X, 128, x, 128, 34, VIOLET, false, 1)
		end
		if t > 0 and t < 1 then
			-- La vague est devant lui : son rouleau, sa crête, son écume
			local tall = 1 - math.max(t - 0.85, 0) / 0.15
			scene.ball(x + 26, 138, 46 * tall + 4, VIOLET)
			scene.ball(x + 36, 112, 26 * tall + 2, VIOLET:Lerp(WHITE, 0.35))
			for foam = 0, 2 do
				scene.ball(x + 44 + foam * 5, 104 + foam * 13, (15 - foam * 2) * tall + 2, WHITE)
			end
		end
		scene.finish(1, g, 0.5 + (SPOTS[1][1] - FEET_X - 30) / 196)
		scene.finish(3, g, 0.5 + (SPOTS[3][1] - FEET_X - 30) / 196)
		if g > 1.7 then
			-- De retour à sa place : au bout de sa course, il cachait le dernier dessin
			return nil
		end
		local rides = t > 0 and t < 1
		return {
			x = x,
			y = if rides then 134 else FEET_Y,
			side = if t > 0 then 82 else SIDE,
			hop = if rides then 0.35 * math.sin(g * 18) else 0,
		}
	end,
	vrill = function(g)
		-- Son trait est mince et parfaitement droit ; il perce les deux dessins qui sont dessus. Il arrive avant la fin de son geste : après, il
		-- reprendrait sa pose de repos en pleine course
		local t = math.clamp((g - 0.25) / 0.7, 0, 1)
		local x = FEET_X + 206 * t
		if t > 0 then
			scene.bar(FEET_X, 118, x, 118, 11, BLUE, false, 1)
		end
		scene.finish(1, g, 0.25 + 0.7 * (SPOTS[1][1] - FEET_X) / 206)
		scene.finish(3, g, 0.25 + 0.7 * (SPOTS[3][1] - FEET_X) / 206)
		if g >= 1 then
			return nil
		end
		return { x = x, y = if t > 0 then 150 else FEET_Y, side = if t > 0 then 74 else SIDE }
	end,
	ouate = function(g)
		-- Commencés par le joueur ; sous la pluie, ils restent mouillés jusqu'au bout de la scène
		local come = math.clamp((g - 0.3) / 0.35, 0, 1)
		local size = math.min(come, math.clamp((1.75 - g) / 0.2, 0, 1))
		local x, y = MOUTH[1] + (208 - MOUTH[1]) * come, MOUTH[2] + (16 - MOUTH[2]) * come
		if come >= 1 and size > 0 then
			for drop = 0, 8 do
				local fall = (clock * 1.7 + drop * 0.37) % 1
				local dropX, dropY = 132 + drop * 18, 30 + fall * 104
				scene.bar(dropX, dropY, dropX, dropY + 11, 5, WATER)
			end
		end
		if size > 0 then
			for _, puff in { { -30, 5, 34 }, { 30, 5, 34 }, { 0, -2, 48 } } do
				scene.ball(x + puff[1] * size, y + puff[2] * size, puff[3] * size, WHITE)
			end
		end
		for index in SPOTS do
			local late = g - 0.75
			scene.drawings[index].glow.Visible = late > 0
			local tilt = if late > 0 then 8 * math.sin(late * 28) * math.max(1 - late * 1.4, 0) else 0
			scene.paint(index, 0.4, tilt)
		end
		return nil
	end,
	bizou = function(g)
		-- D'un bond à l'autre : il pique, la tache s'étale, il repart
		local hop = math.clamp((g - 0.15) / 0.27, 0, 3)
		local stops = { { FEET_X, FEET_Y }, { SPOTS[1][1], 140 }, { SPOTS[2][1], 76 }, { SPOTS[3][1], 146 } }
		for index in SPOTS do
			scene.finish(index, g, 0.15 + 0.27 * index)
			if hop >= index and g < 2 then
				scene.ball(stops[index + 1][1], stops[index + 1][2], 15, RED)
			end
		end
		if hop <= 0 or g >= 1 then
			return nil
		end
		local leg = math.min(math.floor(hop), 2)
		local along = hop - leg
		local from, to = stops[leg + 1], stops[leg + 2]
		return {
			x = from[1] + (to[1] - from[1]) * along,
			y = from[2] + (to[2] - from[2]) * along - 26 * 4 * along * (1 - along),
			side = 76,
		}
	end,
	flash = function(g)
		local t = math.clamp((g - 0.3) / 0.66, 0, 1)
		-- Les dents de l'éclair passent par les trois dessins
		local stops = { { FEET_X, 130 }, { 118, 74 }, SPOTS[1], { 172, 92 }, SPOTS[2], { 254, 74 }, SPOTS[3] }
		local reach = t * (#stops - 1)
		local x, y = stops[1][1], stops[1][2]
		for leg = 1, #stops - 1 do
			local along = math.clamp(reach - leg + 1, 0, 1)
			if along > 0 then
				local from, to = stops[leg], stops[leg + 1]
				x, y = from[1] + (to[1] - from[1]) * along, from[2] + (to[2] - from[2]) * along
				scene.bar(from[1], from[2], x, y, 9, YELLOW, false, 1)
			end
		end
		for index in SPOTS do
			scene.finish(index, g, 0.3 + 0.22 * index)
		end
		if t <= 0 or g >= 1 then
			return nil
		end
		return { x = x, y = y + 32, side = 72 }
	end,
	megalo = function(g)
		local big = math.clamp(g / 0.8, 0, 1)
		-- Il grandit en trois à-coups, comme dans le monde
		local size = 58 + 82 * math.floor(big * 3 + 0.01) / 3
		local walk = math.clamp((g - 0.95) / 0.9, 0, 1)
		local x = FEET_X + 190 * walk
		for print = 1, 3 do
			local at = FEET_X + print * 56
			if x > at then
				scene.ball(at, 142, 22, RED:Lerp(INK, 0.2))
			end
		end
		scene.finish(1, g, 0.95 + 0.9 * (SPOTS[1][1] - FEET_X) / 190)
		scene.finish(3, g, 0.95 + 0.9 * (SPOTS[3][1] - FEET_X - 10) / 190)
		return { x = x, y = FEET_Y, side = if g > 2.15 then 58 else size, hop = math.abs(math.sin(walk * 9.4)) }
	end,
}

-- Cette méthode permet de fabriquer une jauge miniature : l'encre, ou les pièces.
local function newGauge(parent: Instance, back: Color3, color: Color3, text: string)
	local frame = Ui.new("Frame", {
		AnchorPoint = Vector2.new(0.5, 0.5),
		Size = UDim2.fromOffset(92, 30),
		BackgroundColor3 = back,
		Visible = false,
		ZIndex = 5,
	}, parent)
	Ui.felt(frame, 12, 3)
	local fill = Ui.new("Frame", { Size = UDim2.fromScale(1, 1), BackgroundColor3 = color, ZIndex = 5 }, frame)
	Ui.new("UICorner", { CornerRadius = UDim.new(0, 12) }, fill)
	Ui.text({ Size = UDim2.fromScale(1, 1), Text = text, TextSize = 20, ZIndex = 6 }, frame)
	return { frame = frame, fill = fill, scale = Ui.new("UIScale", {}, frame) }
end

-- Cette méthode permet de construire la scène, vide, dans un cadre de 280 sur 168 pixels.
function MoveDemo.start(parent: Instance)
	scene.root = Ui.new("Frame", {
		Name = "Scene",
		Size = UDim2.fromScale(1, 1),
		BackgroundTransparency = 1,
		ClipsDescendants = true,
	}, parent)
	for index = 1, #SPOTS do
		local frame = Ui.new("Frame", {
			AnchorPoint = Vector2.new(0.5, 0.5),
			Position = UDim2.fromOffset(SPOTS[index][1], SPOTS[index][2]),
			BackgroundTransparency = 1,
			ZIndex = 2,
		}, scene.root)
		local glow = Paper.disc(frame, "Glow", GOLD, 1)
		glow.Size = UDim2.fromScale(1.5, 1.5)
		local fill = Paper.image(frame, "", 3)
		scene.drawings[index] = {
			frame = frame,
			glow = glow,
			line = Paper.image(frame, "", 2),
			fill = fill,
			wipe = Paper.gradient(fill, "wipe"),
			scale = 1,
		}
	end
	for index = 1, BARS do
		local frame = Ui.new("Frame", {
			AnchorPoint = Vector2.new(0.5, 0.5),
			Position = AWAY,
			BorderSizePixel = 0,
			ZIndex = 5,
		}, scene.root)
		scene.bars[index] = { frame = frame, edge = Ui.felt(frame, 5, 2.5) }
	end
	for index = 1, BALLS do
		local ball = Ui.new("Frame", { AnchorPoint = Vector2.new(0.5, 0.5), Position = AWAY, ZIndex = 6 }, scene.root)
		Ui.new("UICorner", { CornerRadius = UDim.new(0.5, 0) }, ball)
		Ui.new("UIStroke", { Thickness = 2.5, Color = INK }, ball)
		scene.balls[index] = ball
	end
	scene.gauges = {
		ink = newGauge(scene.root, WHITE, BLUE, "ink"),
		coins = newGauge(scene.root, WHITE, GOLD, "coins"),
	}
	for index, id in { "blot", "grumpf" } do
		scene.minis[index] = Ui.sticker(scene.root, false, 4)
		Ui.showSticker(scene.minis[index], id)
	end
	scene.sticker = Ui.sticker(scene.root, true, 4)
	-- Une image demandée au moment du geste arriverait trop tard : celles du geste sont toutes là d'avance, presque transparentes
	scene.paints = {}
	for _, character in Characters.LIST do
		local image = Paper.image(scene.sticker.frame, (character :: any).paint, 3)
		image.ImageTransparency = UNSEEN
		scene.paints[character.id] = image
	end
end

-- Dessins de la scène, s'ils ne sont pas les trois ordinaires ; vide : le coup se montre sans eux
local KINDS = {
	mine = { "eye", "eye", "eye" },
	zippy = {},
	buvard = {},
	radin = { "skull" },
	grumpf = { "shark" },
	skwiz = { "banana", "", "eye" },
	megalo = { "skate", "", "skull" },
	kado = {},
	splaf = { "banana", "", "eye" },
	vrill = { "banana", "", "eye" },
}

-- Cette méthode permet de savoir si un gribouillis a sa propre animation, pour les tests.
function MoveDemo.knows(id: string): boolean
	return PLAYS[id] ~= nil
end

-- Cette méthode permet de choisir qui joue son coup ; la boucle repart du début.
function MoveDemo.show(id: string)
	if shown == id then
		return
	end
	shown, clock = id, 0
	Ui.showSticker(scene.sticker, id)
	for index, drawing in scene.drawings do
		local kinds = KINDS[id] or { "skull", "eye", "banana" }
		local kind = kinds[index]
		drawing.isUsed = kind ~= nil and kind ~= ""
		drawing.kind = kind
		drawing.big = if id == "grumpf" then 1.7 else 1
		drawing.glow.Visible = false
		if drawing.isUsed then
			Paper.setImage(drawing.line, Drawings.KINDS[kind].line)
			Paper.setImage(drawing.fill, Drawings.KINDS[kind].fill)
		end
	end
end

-- Cette méthode permet d'avancer la boucle à chaque image, tant que la fiche est visible.
function MoveDemo.step(dt: number)
	if not shown then
		return
	end
	clock = (clock + dt) % LOOP
	scene.usedBalls, scene.usedBars = 0, 0
	for _, gauge in scene.gauges do
		gauge.frame.Visible = false
	end
	for _, mini in scene.minis do
		mini.frame.Visible = false
	end
	for index in scene.drawings do
		scene.paint(index, 0)
	end
	local g = (clock - WAIT) / GESTURE
	-- Un gribouillis dont l'animation n'est pas encore écrite emprunte celle de Blot
	local place = (PLAYS[shown] or PLAYS.blot)(g) or {}
	local move: any = if g > 0 and g < 1 then (Gestures.MOVES[shown] or Gestures.MOVES.blot)(g) else {}
	if g <= 0 or g >= 1 then
		move.squash = 0.03 * math.sin(clock * 6)
	end
	move.hop = (move.hop or 0) + (place.hop or 0)
	local tall = (place.side or SIDE) * (move.scale or 1)
	Ui.poseSticker(scene.sticker, (place.x or FEET_X) - 140, (place.y or FEET_Y) - 84, tall, move)
	-- Pendant son geste, il prend sa pose de peinture ; le bord de rareté, découpé sur l'autre, s'efface
	local isActing = g > 0 and g < 1
	scene.sticker.image.Visible, scene.sticker.border.Visible = not isActing, not isActing
	for id, image in scene.paints do
		image.ImageTransparency = if isActing and id == shown then 0 else UNSEEN
	end
	for _, drawing in scene.drawings do
		local side = SIZE * drawing.scale * (drawing.big or 1)
		drawing.frame.Visible = drawing.isUsed and drawing.scale > 0
		drawing.frame.Size = UDim2.fromOffset(side, side)
	end
	for index = scene.usedBalls + 1, BALLS do
		scene.balls[index].Position = AWAY
	end
	for index = scene.usedBars + 1, BARS do
		scene.bars[index].frame.Position = AWAY
	end
end

return MoveDemo
