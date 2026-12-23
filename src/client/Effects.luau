-- Effets ponctuels, tous puisés dans des réserves fixes : gouttes d'encre, nombres, éclaboussure, confettis.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Layout = require(Shared:WaitForChild("Layout"))
local ModelKit = require(Shared:WaitForChild("ModelKit"))

local Words = require(script.Parent:WaitForChild("Words"))

local DROPS, LABELS = 140, 22

local Effects = {}

local folder = Instance.new("Folder")
folder.Name = "Effects"
folder.Parent = workspace

local screen = Players.LocalPlayer:WaitForChild("PlayerGui")
local random = Random.new()
local drops, labels, rings, rains = {}, {}, {}, {}
local dropCursor, labelCursor = 0, 0
local clock = 0
-- Grands mots déjà dits (voir Words), et gains de l'instant : { group, label }
local memory = Words.new()
local gains = nil :: any
-- Petits comptes en cours, par sorte : { group, label }
local tallies: { [string]: any } = {}
-- Durée d'un grand mot, et d'un petit ; taille du texte dans son cadre : grand mot, cri d'un effet (« PAINT RAIN! »), petit mot, compte
local LONG, SHORT = 1.05, 0.75
local BIG, CRY, SMALL, TINY = 0.78, 0.55, 0.5, 0.26
-- L'encre gagnée : en grand le temps d'apprendre le « x2 », puis en petit. La jauge la dit déjà
local GAIN_BIG, GAIN = 0.55, 0.35
-- Une goutte de pluie qui manque la page tombe jusqu'au sol, s'il est au moins à tant de studs plus bas ou plus haut
local DROP_OFF = 1
-- Plus près de la caméra que tant de studs, une goutte rapetisse : elle boucherait la vue
local CLOSE = 20

-- Cette méthode permet de créer une pièce d'effet inerte lorsqu'une réserve se remplit.
local function effectPart(shape: Enum.PartType): Part
	local part = Instance.new("Part")
	part.Shape = shape
	part.Material = Enum.Material.SmoothPlastic
	part.Anchored = true
	part.CanCollide = false
	part.CanTouch = false
	part.CanQuery = false
	part.CastShadow = false
	part.Size = Vector3.new(0.4, 0.4, 0.4)
	return part
end

for index = 1, DROPS do
	local part = effectPart(Enum.PartType.Ball)
	part.Name = "Drop"
	drops[index] = { part = part, life = 0 }
end

for index = 1, LABELS do
	local anchor = effectPart(Enum.PartType.Ball)
	anchor.Name = "Label"
	anchor.Transparency = 1
	local gui = Instance.new("BillboardGui")
	-- Taille en pixels : lisible de loin, et jamais géante près de la caméra. C'est le texte qui grandit, pas le cadre
	gui.Adornee = anchor
	gui.ResetOnSpawn = false
	gui.LightInfluence = 0
	gui.MaxDistance = 130
	gui.Enabled = false
	local text = Instance.new("TextLabel")
	text.AnchorPoint = Vector2.new(0.5, 0.5)
	text.Position = UDim2.fromScale(0.5, 0.5)
	text.Size = UDim2.fromScale(0.5, 0.5)
	text.BackgroundTransparency = 1
	text.Font = Enum.Font.FredokaOne
	text.TextScaled = true
	text.Parent = gui
	local stroke = Instance.new("UIStroke")
	stroke.Thickness = 3
	stroke.Color = ModelKit.INK
	stroke.Parent = text
	anchor.Parent = folder
	gui.Parent = screen
	labels[index] = { anchor = anchor, gui = gui, text = text, stroke = stroke, life = 0 }
end

-- Cette méthode permet de lancer une goutte en cloche lorsqu'un dessin éclate ou que l'encre se verse ;
-- `target` est une fonction, car le dos du joueur bouge pendant le vol.
function Effects.drop(
	from: Vector3,
	target: () -> Vector3,
	color: Color3,
	seconds: number,
	height: number,
	size: number
)
	dropCursor = dropCursor % DROPS + 1
	local drop = drops[dropCursor]
	drop.from, drop.target, drop.seconds, drop.height, drop.size = from, target, seconds, height, size
	drop.life, drop.age, drop.isShrunk = seconds, 0, false
	drop.part.Color = color
	drop.part.Size = Vector3.new(size, size, size)
	drop.part.CFrame = CFrame.new(from)
	drop.part.Parent = folder
end

-- Cette méthode permet de projeter des gouttes tout autour d'un point lorsqu'il faut un éclat franc ; `size` : leur grosseur, 1 sinon.
function Effects.burst(center: Vector3, colors: { Color3 }, count: number, radius: number, size: number?)
	for _ = 1, count do
		local angle, distance = random:NextNumber(0, math.pi * 2), random:NextNumber(0.4, 1) * radius
		local landing = center + Vector3.new(math.cos(angle) * distance, 0.1, math.sin(angle) * distance)
		Effects.drop(
			center + Vector3.new(0, 0.6, 0),
			function()
				return landing
			end,
			colors[random:NextInteger(1, #colors)],
			random:NextNumber(0.35, 0.65),
			random:NextNumber(2.5, 5.5),
			random:NextNumber(0.3, 0.7) * (size or 1)
		)
	end
end

-- Cette méthode permet de faire monter un nombre ou un mot, puis de l'effacer ; renvoie son étiquette.
local function float(at: Vector3, message: string, color: Color3, big: boolean?)
	labelCursor = labelCursor % LABELS + 1
	local label = labels[labelCursor]
	local height = math.max(workspace.CurrentCamera.ViewportSize.Y * 0.15, 64)
	label.gui.Size = UDim2.fromOffset(height * 3.4, height)
	label.life, label.age, label.big = if big then LONG else SHORT, 0, big == true
	label.size = if big then BIG else SMALL
	label.isNumber, label.owner = false, nil
	label.from = at + Vector3.new(random:NextNumber(-0.7, 0.7), 2, random:NextNumber(-0.7, 0.7))
	label.text.Text = message
	label.text.TextColor3 = color
	label.anchor.CFrame = CFrame.new(label.from)
	label.gui.Enabled = true
	return label
end

-- Cette méthode permet d'afficher un nombre ou un mot ; `big` : en grand, il passe toujours mais compte parmi les grands mots.
function Effects.label(at: Vector3, message: string, color: Color3, big: boolean?)
	if big then
		Words.allow(memory, message, clock, LONG, true)
	end
	float(at, message, color, big)
end

-- Cette méthode permet de pousser le cri d'un effet (« PAINT RAIN! »), sauf s'il y a déjà deux grands mots ou s'il vient d'être dit.
function Effects.word(at: Vector3, message: string, color: Color3)
	if Words.allow(memory, message, clock, LONG) then
		float(at, message, color, true).size = CRY
	end
end

-- Cette méthode permet de savoir si un point est dans l'écran.
local function isSeen(at: Vector3): boolean
	local _, isOnScreen = workspace.CurrentCamera:WorldToViewportPoint(at)
	return isOnScreen
end

-- Cette méthode permet de compter les nombres à l'écran.
local function countNumbers(): number
	local count = 0
	for _, label in labels do
		count += if label.life > 0 and label.isNumber then 1 else 0
	end
	return count
end

-- Cette méthode permet de savoir si une étiquette montre encore ce qu'on y a écrit : elle a pu s'effacer, ou servir à autre chose.
local function isShowing(entry): boolean
	return entry ~= nil and entry.label.life > 0 and entry.label.owner == entry
end

-- Cette méthode permet d'afficher l'encre gagnée ; les gains d'un même instant font un seul chiffre, là où est tombé le premier que
-- le joueur voit. `times` : 1, 2 ou 7 ; `big` : en grand, pour apprendre le « x2 », s'il reste de la place pour un grand mot ; `isJoined` :
-- la suite d'un même coup, qui s'ajoute au chiffre affiché même un peu plus tard.
function Effects.gain(at: Vector3, ink: number, times: number, big: boolean?, isJoined: boolean?)
	local isFull = isShowing(gains) and (isJoined or countNumbers() >= Words.NUMBERS)
	local group, isNew = Words.gain(gains and gains.group, ink, times, clock, isFull)
	local color = if group.most > 1 then ModelKit.GOLD else Color3.new(1, 1, 1)
	local isBig = big == true and Words.allow(memory, "x2", clock, LONG)
	if isNew then
		gains = { group = group, label = float(at, Words.write(group), color, isBig) }
		gains.label.owner, gains.label.isNumber = gains, true
		gains.label.size = if isBig then GAIN_BIG else GAIN
		return
	end
	local label = gains.label
	label.text.Text, label.text.TextColor3 = Words.write(group), color
	-- Le chiffre regonfle à chaque gain
	label.big = label.big or isBig
	label.size = if label.big then GAIN_BIG else GAIN
	label.life, label.age = if label.big then LONG else SHORT, 0
	if not isSeen(label.from) and isSeen(at) then
		label.from = at + Vector3.new(0, 2, 0)
	end
end

-- Cette méthode permet de compter en tout petit ce qui revient sans cesse (coups portés à un monstre, pièces ramassées) : les nombres d'une même
-- sorte (`key`) et d'un même instant n'en font qu'un, deux au plus se croisent. `sign` : « + », ou rien.
function Effects.tally(key: string, at: Vector3, amount: number, sign: string, color: Color3)
	local tally = tallies[key]
	local group, isNew = Words.gain(tally and tally.group, amount, 1, clock)
	-- Les coups comptent des fractions : au moins 1
	local text = sign .. math.max(math.round(group.ink), 1)
	if not isNew then
		if isShowing(tally) then
			tally.label.text.Text = text
		end
		return
	elseif countNumbers() >= Words.NUMBERS - 1 and not isShowing(tally) then
		-- La dernière place reste à l'encre gagnée
		return
	end
	local label = if isShowing(tally) and countNumbers() >= Words.NUMBERS - 1
		then tally.label
		else float(at, text, color)
	label.text.Text, label.life, label.age = text, SHORT, 0
	label.size, label.isNumber = TINY, true
	tallies[key] = { group = group, label = label }
	label.owner = tallies[key]
end

-- Cette méthode permet de faire grandir un anneau de couleur au sol lorsqu'un effet se déclenche ; `veil` : sa transparence au
-- départ, pour laisser voir les dessins dessous.
function Effects.ring(center: Vector3, color: Color3, radius: number, veil: number?)
	local part = effectPart(Enum.PartType.Cylinder)
	part.Name = "Ring"
	part.Color = color
	part.Material = Enum.Material.Neon
	part.Parent = folder
	table.insert(rings, { part = part, center = center, radius = radius, veil = veil or 0.25, age = 0 })
end

-- Cette méthode permet de faire pleuvoir de la peinture sous une bombe : `center` au sol, `height` d'où tombent les gouttes ; `size` : leur
-- grosseur, 1 sinon.
function Effects.rain(
	center: Vector3,
	height: number,
	radius: number,
	colors: { Color3 },
	delay: number,
	seconds: number,
	size: number?
)
	table.insert(rains, {
		center = center,
		height = height,
		radius = radius,
		colors = colors,
		age = -delay,
		seconds = seconds,
		size = size or 1,
		nextAt = 0,
	})
end

-- Cette méthode permet d'arrêter les pluies à l'écran lorsque le joueur quitte leur page : elles y reprendront à son retour.
function Effects.stopRains()
	table.clear(rains)
end

-- Cette méthode permet de lâcher les gouttes d'une pluie lorsque leur heure est venue ; renvoie faux quand elle est finie.
local function stepRain(rain, dt: number): boolean
	rain.age += dt
	while rain.age >= rain.nextAt and rain.nextAt < rain.seconds do
		rain.nextAt += 0.045
		local angle = random:NextNumber(0, math.pi * 2)
		local reach = math.sqrt(random:NextNumber()) * rain.radius
		local landing = rain.center + Vector3.new(math.cos(angle) * reach, 0.2, math.sin(angle) * reach)
		local ground = Layout.groundAt(landing.X, landing.Z)
		if math.abs(ground - rain.center.Y) > DROP_OFF then
			landing = Vector3.new(landing.X, ground + 0.2, landing.Z)
		end
		local from = rain.center
			+ Vector3.new(math.cos(angle) * reach * 0.3, rain.height, math.sin(angle) * reach * 0.3)
		Effects.drop(from, function()
			return landing
		end, rain.colors[random:NextInteger(1, #rain.colors)], 0.55, 0, random:NextNumber(0.6, 1) * rain.size)
	end
	return rain.age < rain.seconds
end

-- Cette méthode permet d'avancer tous les effets à chaque image.
function Effects.step(dt: number)
	clock += dt
	for index = #rains, 1, -1 do
		if not stepRain(rains[index], dt) then
			table.remove(rains, index)
		end
	end
	local eye = workspace.CurrentCamera.CFrame.Position
	for _, drop in drops do
		if drop.life > 0 then
			drop.life -= dt
			drop.age += dt
			local t = math.min(drop.age / drop.seconds, 1)
			local at = drop.from:Lerp(drop.target(), t * t) + Vector3.new(0, 4 * drop.height * t * (1 - t), 0)
			drop.part.CFrame = CFrame.new(at)
			local near = math.min((at - eye).Magnitude / CLOSE, 1)
			if near < 1 or drop.isShrunk then
				local side = math.max(drop.size * near, 0.05)
				drop.part.Size = Vector3.new(side, side, side)
				drop.isShrunk = near < 1
			end
			if drop.life <= 0 then
				drop.part.Parent = nil
			end
		end
	end
	for _, label in labels do
		if label.life > 0 then
			label.life -= dt
			label.age += dt
			local rise = 1 - math.exp(-label.age * 5)
			label.anchor.CFrame = CFrame.new(label.from + Vector3.new(0, rise * (if label.big then 3 else 2), 0))
			local pop = math.min(label.age / 0.12, 1)
			local scale = label.size * (pop + 0.35 * math.sin(pop * math.pi))
			label.text.Size = UDim2.fromScale(scale, scale)
			local fade = math.clamp(1 - label.life / 0.25, 0, 1)
			label.text.TextTransparency = fade
			label.stroke.Transparency = fade
			if label.life <= 0 then
				label.gui.Enabled = false
			end
		end
	end
	for index = #rings, 1, -1 do
		local ring = rings[index]
		ring.age += dt
		local t = ring.age / 0.45
		if t >= 1 then
			ring.part:Destroy()
			table.remove(rings, index)
		else
			local diameter = ring.radius * 2 * (1 - (1 - t) ^ 3)
			ring.part.Size = Vector3.new(0.1, diameter, diameter)
			ring.part.CFrame = CFrame.new(ring.center + Vector3.new(0, 0.5, 0)) * ModelKit.UPRIGHT
			ring.part.Transparency = ring.veil + (1 - ring.veil) * t
		end
	end
end

return Effects
