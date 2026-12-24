-- Les coups des Supporters : Zippy, Boucan, Volt, Méduz, Ouate. Même forme que Painters.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Balance = require(Shared:WaitForChild("Balance"))
local ModelKit = require(Shared:WaitForChild("ModelKit"))
local Paper = require(Shared:WaitForChild("Paper"))

local Client = script.Parent.Parent
local Audio = require(Client:WaitForChild("Audio"))
local Effects = require(Client:WaitForChild("Effects"))
local GearView = require(Client:WaitForChild("GearView"))
local TroopView = require(Client:WaitForChild("TroopView"))
local MoveKit = require(script.Parent:WaitForChild("MoveKit"))
local Target = require(script.Parent:WaitForChild("Target"))

local LANDS = Balance.moves.lands
-- Arcs de son de Zippy : pixels de toile, taille au départ et à l'arrivée, distance parcourue (studs)
local ARC_PIXELS, ARC_FROM, ARC_TO, ARC_REACH = 220, 3.5, 11, 13
-- Éclair de Volt : segments entre deux dessins, instant où tous sont reliés, durée, temps entre deux tressaillements, épaisseur, et sa couleur.
-- Fin, bref et mat : il traverse l'écran, il ne doit que dire quels dessins il touche
local BOLT, BOLT_LINKED, BOLT_SECONDS, BOLT_JITTER, BOLT_THICK = 6, 0.28, 0.41, 0.07, 0.42
local LIGHTNING = Color3.fromRGB(255, 232, 110)
-- Durée de la décharge de Méduz
local ZAP = 0.5
-- Dessins qu'il relie et tache, les plus proches ; les autres sursautent : à 17, toute la page devenait jaune
local BOLT_MOST = 6
-- Brume de Ouate : hauteur du nuage au-dessus des dessins, instants où il arrive puis s'en va, gouttes qui en tombent, dessins qui ont leur flaque (les
-- autres brillent seulement), et couleur de l'eau
local CLOUD_HIGH, CLOUD_IN, CLOUD_OUT, RAIN, PUDDLES = 8, 0.35, 1.8, 10, 6
-- Taille du nuage, et écart entre deux gouttes : assez gros pour qu'on le voie à l'autre bout de la page
local CLOUD_SIZE, RAIN_GAP = 1.9, 1.35
local WATER = Color3.fromRGB(143, 211, 255)
local WHITE = Color3.new(1, 1, 1)

-- Seul le bord droit d'un cercle reste : c'est un arc
local SLICE = NumberSequence.new({
	NumberSequenceKeypoint.new(0, 1),
	NumberSequenceKeypoint.new(0.7, 1),
	NumberSequenceKeypoint.new(0.71, 0),
	NumberSequenceKeypoint.new(1, 0),
})

local random = Random.new()
local arcs = {}

local Supporters = {}

-- Cette méthode permet de tracer un arc de cercle au feutre : un gros trait d'encre, et la couleur par-dessus.
local function newArc()
	local part = Paper.part("Arc", Vector3.new(4, 4, 0.05))
	local canvas = Paper.canvas(part, Enum.NormalId.Front, 4, 4)
	canvas.CanvasSize = Vector2.new(ARC_PIXELS, ARC_PIXELS)
	local strokes = {}
	for layer, thick in { 26, 14 } do
		local circle = Instance.new("Frame")
		circle.AnchorPoint = Vector2.new(0.5, 0.5)
		circle.Position = UDim2.fromScale(0.5, 0.5)
		circle.Size = UDim2.fromScale(0.84, 0.84)
		circle.BackgroundTransparency = 1
		circle.ZIndex = layer
		local corner = Instance.new("UICorner")
		corner.CornerRadius = UDim.new(0.5, 0)
		corner.Parent = circle
		local stroke = Instance.new("UIStroke")
		stroke.Thickness = thick
		-- Les deux traits ont le même milieu
		stroke.BorderStrokePosition = Enum.BorderStrokePosition.Center
		stroke.Color = ModelKit.INK
		stroke.Parent = circle
		local slice = Instance.new("UIGradient")
		slice.Transparency = SLICE
		slice.Parent = stroke
		circle.Parent = canvas
		strokes[layer] = stroke
	end
	return { part = part, color = strokes[2] }
end

-- Zippy crache trois arcs de son vers la troupe ; chacun sursaute quand le cri l'atteint, puis file (TroopView.hurry)
Supporters.zippy = {
	play = function(show)
		local center = TroopView.center(show.owner, show.id) or show.at
		local way = Vector3.new(center.X - show.at.X, 0, center.Z - show.at.Z)
		way = if way.Magnitude > 1 then way.Unit else MoveKit.right()
		for wave = 1, 3 do
			local arc = arcs[wave] or newArc()
			arcs[wave] = arc
			MoveKit.after(0.06 + (wave - 1) * 0.14, function()
				Audio.play("cheer", 1.35 + wave * 0.15)
				arc.color.Color = if wave == 2 then WHITE else show.color
				MoveKit.run(function(age): boolean
					local t = age / 0.5
					if t >= 1 then
						arc.part.Parent = nil
						return false
					end
					local out = 1 - (1 - t) ^ 2
					local side = (ARC_FROM + (ARC_TO - ARC_FROM) * out) * math.clamp((1 - t) / 0.2, 0.2, 1)
					arc.part.Size = Vector3.new(side, side, 0.05)
					-- Son bord droit est l'arc : le centre du cercle suit une demi-largeur derrière
					local at = show.at + way * (2 + ARC_REACH * out - side * 0.42)
					arc.part.CFrame = MoveKit.card(at, way)
					arc.part.Parent = workspace
					return true
				end)
			end)
		end
	end,
}

-- Boucan envoie une fausse note sur chaque dessin commencé : il sursaute, et se rallume
Supporters.boucan = {
	play = function(show)
		for beat = 0, 2 do
			MoveKit.after(0.04 + beat * 0.18, function()
				Audio.play("bass", 1.1)
				Audio.play("cheer", 2.2 - beat * 0.5)
			end)
		end
		for order, index in show.hits do
			local delay = 0.03 * order
			MoveKit.launch({
				model = "note",
				color = show.color,
				from = show.at,
				to = function()
					return MoveKit.target(index)
				end,
				delay = delay,
				seconds = LANDS - delay,
				height = 4,
				turn = MoveKit.profile(),
				spin = 0.12 * (if order % 2 == 0 then 1 else -1),
				stay = 0.12,
				onLand = function()
					Target.jolt(index)
					Target.splash(index, show.color)
				end,
			})
		end
	end,
}

-- Cette méthode permet de ranger les dessins touchés de proche en proche : l'éclair ne revient pas sur ses pas.
local function chain(from: Vector3, hits: { number }): { Vector3 }
	local left, points = table.clone(hits), { from }
	while #left > 0 do
		local best, bestAway = 1, math.huge
		for at, index in left do
			local away = (MoveKit.target(index) - points[#points]).Magnitude
			if away < bestAway then
				best, bestAway = at, away
			end
		end
		table.insert(points, MoveKit.target(table.remove(left, best) :: number))
	end
	return points
end

-- Volt : un éclair part de lui et relie les dessins les plus proches, l'un après l'autre
Supporters.volt = {
	play = function(show)
		if #show.hits == 0 then
			return
		end
		local points = chain(show.at, table.move(show.hits, 1, math.min(#show.hits, BOLT_MOST), 1, {}))
		local links = #points - 1
		local line = MoveKit.takeLine(links * BOLT)
		local bends, nextBend, lit = {}, 0, 0
		MoveKit.after(0.1, function()
			Audio.play("bass", 2.4)
		end)
		MoveKit.run(function(age): boolean
			if age > BOLT_SECONDS then
				MoveKit.give(line)
				return false
			end
			if age >= nextBend then
				nextBend = age + BOLT_JITTER
				for at = 1, links * BOLT do
					bends[at] = random:NextNumber(0.8, 1.6) * (if at % 2 == 0 then 1 else -1)
				end
			end
			-- Tous les dessins sont reliés juste avant que leur peinture arrive
			local head = math.clamp((age - 0.1) / (BOLT_LINKED - 0.1), 0, 1) * links
			local thick = BOLT_THICK * math.clamp((BOLT_SECONDS - age) / 0.13, 0.15, 1)
			for link = 1, links do
				local from, to = points[link], points[link + 1]
				local way = to - from
				-- Les dents de l'éclair s'écartent dans le plan de l'écran : on les voit d'où que l'on regarde
				local across = way:Cross(workspace.CurrentCamera.CFrame.LookVector)
				across = if across.Magnitude > 0.1 then across.Unit else Vector3.xAxis
				local last = from
				for part = 1, BOLT do
					local at = (link - 1) * BOLT + part
					local u = part / BOLT
					local bend = if part < BOLT then bends[at] else 0
					local spot = from:Lerp(to, u) + across * bend + Vector3.new(0, 1.4 + 6 * u * (1 - u), 0)
					local isLit = link - 1 + u <= head
					MoveKit.segment(line, at, if isLit then last else nil, spot, thick, LIGHTNING)
					last = spot
				end
			end
			while lit < math.floor(head) do
				lit += 1
				Audio.play("double", 1.2 + lit * 0.12)
				Effects.burst(points[lit + 1], { show.color, WHITE }, 5, 5)
			end
			return true
		end)
		for order, index in show.hits do
			MoveKit.after(0.1 + (LANDS - 0.1) * order / #show.hits, function()
				Target.jolt(index)
				if order <= BOLT_MOST then
					Target.splash(index, show.color)
				end
			end)
		end
	end,
}

-- Méduz décharge ses mèches dans le pinceau de son joueur, qui devient géant (GearView, attribut `WideLeft`) ; à la fin, il se dégonfle
Supporters.meduz = {
	play = function(show)
		local player = Players.LocalPlayer
		local line = MoveKit.takeLine(BOLT)
		local bends, nextBend, isLinked, wasWide = {}, 0, false, false
		MoveKit.after(0.12, function()
			Audio.play("bass", 2.4)
		end)
		MoveKit.run(function(age): boolean
			local tip = GearView.brushTip(player)
			if line and (age > ZAP or not tip) then
				MoveKit.give(line)
				line = nil
			elseif line and tip and age > 0.1 then
				if age >= nextBend then
					nextBend = age + BOLT_JITTER
					for at = 1, BOLT do
						bends[at] = random:NextNumber(0.5, 1.2) * (if at % 2 == 0 then 1 else -1)
					end
				end
				local last = show.at
				local across = MoveKit.right()
				for part = 1, BOLT do
					local u = part / BOLT
					local spot = show.at:Lerp(tip, u) + Vector3.new(0, 3 * u * (1 - u), 0)
					spot += if part < BOLT then across * bends[part] else Vector3.zero
					MoveKit.segment(line, part, last, spot, BOLT_THICK, LIGHTNING)
					last = spot
				end
			end
			if tip and not isLinked and age > 0.3 then
				isLinked = true
				Audio.play("rise", 1.3)
				Effects.burst(tip, { LIGHTNING, show.color, WHITE }, 8, 5)
			end
			local isWide = (player:GetAttribute("WideLeft") or 0) > 0
			if wasWide and not isWide then
				if tip then
					-- Il se dégonfle d'un coup, comme Mégalo
					Audio.play("deny", 1.8)
					Effects.burst(tip, { show.color, WHITE }, 8, 5)
				end
				return false
			end
			wasWide = wasWide or isWide
			-- L'attribut arrive un rien après le coup ; s'il ne vient pas, on n'attend pas pour rien
			return wasWide or age < 2
		end)
	end,
}

-- Ouate bêle dans son mégaphone : un nuage en sort, se pose au-dessus des dessins les plus proches et pleut dessus
Supporters.ouate = {
	play = function(show)
		local wet = table.move(show.hits, 1, math.min(#show.hits, PUDDLES), 1, {})
		local middle = Vector3.zero
		for _, index in wet do
			middle += MoveKit.target(index) / #wet
		end
		middle = if #wet > 0 then middle else show.at
		local over = Vector3.new(middle.X, show.at.Y + CLOUD_HIGH, middle.Z)
		local cloud, line = MoveKit.take("cloud", WHITE), MoveKit.takeLine(RAIN)
		Audio.play("cheer", 0.7)
		MoveKit.after(CLOUD_IN, function()
			Audio.play("spray", 0.7)
		end)
		MoveKit.run(function(age, _, isCut): boolean
			if age >= CLOUD_OUT or isCut then
				MoveKit.give(cloud)
				MoveKit.give(line)
				return false
			end
			local come = math.clamp(age / CLOUD_IN, 0, 1)
			local size = math.clamp(math.min(come, (CLOUD_OUT - age) / 0.25), 0.05, 1)
			local at = show.at:Lerp(over, 1 - (1 - come) ^ 2)
			MoveKit.place(cloud, CFrame.new(at) * MoveKit.profile(), size * CLOUD_SIZE * MoveKit.slim(at))
			for drop = 1, RAIN do
				-- Chacune sa colonne et son départ : une pluie, pas un rideau
				local fall = (age * 2.6 + drop * 0.37) % 1
				local x = (drop - (RAIN + 1) / 2) * RAIN_GAP
				local from = at + MoveKit.right() * x - Vector3.new(0, 1.2 + fall * (CLOUD_HIGH - 1), 0)
				local isFalling = come >= 1 and age < CLOUD_OUT - 0.25
				MoveKit.segment(line, drop, if isFalling then from else nil, from - Vector3.new(0, 1.6, 0), 0.65, WATER)
			end
			return true
		end)
		for order, index in show.hits do
			MoveKit.after(LANDS + 0.04 * math.min(order, PUDDLES), function()
				Target.jolt(index)
				if order <= PUDDLES then
					local spot = MoveKit.target(index)
					MoveKit.stamp(spot.X, spot.Z, 5, WATER, 1.6)
				end
			end)
		end
	end,
}

return table.freeze(Supporters)
