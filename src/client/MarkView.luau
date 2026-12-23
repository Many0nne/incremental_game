-- Ce que laissent certains coups sur un dessin, dans sa propre feuille : les hachures de Mine et la morsure de Krok. Rien ne dépasse du
-- dessin touché. Une marque s'efface vite : le dessin, lui, est déjà fini.
local DrawingView = require(script.Parent:WaitForChild("DrawingView"))

local MarkView = {}

-- Hachures : traits du zigzag, leur demi-largeur et leur demi-hauteur, épaisseur (parts du côté du dessin), et durée du tracé
local HATCHES, HATCH_WIDE, HATCH_TALL, HATCH_THICK, HATCH_SECONDS = 7, 0.36, 0.34, 0.085, 0.3
-- Morsure : ronds de papier qui mangent un bord, { x, y, diamètre }
local BITES = { { 0.96, 0.24, 0.36 }, { 0.84, 0.47, 0.4 }, { 0.98, 0.7, 0.36 } }
local HOLD, FADE = 0.75, 0.25

local marks = {}
local clock = 0

-- Cette méthode permet de connaître un coin du zigzag des hachures, depuis le centre du dessin (parts de son côté).
local function corner(at: number): (number, number)
	return if at % 2 == 0 then -HATCH_WIDE else HATCH_WIDE, -HATCH_TALL + 2 * HATCH_TALL * at / HATCHES
end

-- Cette méthode permet de situer la pointe du crayon le long des hachures ; `t` de 0 à 1, résultat en parts du côté du dessin.
function MarkView.hatchAt(t: number): (number, number)
	local along = math.clamp(t, 0, 0.9999) * HATCHES
	local at = math.floor(along)
	local fromX, fromY = corner(at)
	local toX, toY = corner(at + 1)
	return fromX + (toX - fromX) * (along - at), fromY + (toY - fromY) * (along - at)
end

-- Cette méthode permet de connaître le côté d'un dessin touché, en studs ; nil s'il n'est plus là.
function MarkView.sideOf(index: number): number?
	local _, _, side = DrawingView.host(index)
	return side
end

-- Cette méthode permet de créer un rond ou un trait arrondi dans une marque.
local function round(parent: Instance, color: Color3): Frame
	local frame = Instance.new("Frame")
	frame.AnchorPoint = Vector2.new(0.5, 0.5)
	frame.BackgroundColor3 = color
	frame.BorderSizePixel = 0
	local shape = Instance.new("UICorner")
	shape.CornerRadius = UDim.new(0.5, 0)
	shape.Parent = frame
	frame.Parent = parent
	return frame
end

-- Cette méthode permet de marquer un dessin : "hatch" (hachures qui se tracent) ou "bite" (morsure), dans `delay` secondes.
function MarkView.put(index: number, kind: string, color: Color3, delay: number)
	local parent, position, _, pixels = DrawingView.host(index)
	if not parent then
		return
	end
	local frame = Instance.new("Frame")
	frame.Name = "Mark"
	frame.AnchorPoint = Vector2.new(0.5, 0.5)
	frame.Position = position
	frame.Size = if pixels then UDim2.fromOffset(pixels, pixels) else UDim2.fromScale(1, 1)
	frame.BackgroundTransparency = 1
	frame.ZIndex = 9
	local pieces = {}
	if kind == "hatch" then
		for _ = 1, HATCHES do
			table.insert(pieces, round(frame, color))
		end
	else
		for _, bite in BITES do
			local piece = round(frame, color)
			piece.Position = UDim2.fromScale(bite[1], bite[2])
			piece.Size = UDim2.fromScale(bite[3], bite[3])
			table.insert(pieces, piece)
		end
	end
	frame.Visible = false
	frame.Parent = parent
	table.insert(marks, { frame = frame, pieces = pieces, kind = kind, from = clock + delay })
end

-- Cette méthode permet d'allonger les hachures jusqu'à la part `t` de leur tracé.
local function drawHatch(pieces, t: number)
	for at, piece in pieces do
		local own = math.clamp(t * HATCHES - (at - 1), 0, 1)
		piece.Visible = own > 0
		if own > 0 then
			local fromX, fromY = corner(at - 1)
			local toX, toY = corner(at)
			toX, toY = fromX + (toX - fromX) * own, fromY + (toY - fromY) * own
			local length = math.sqrt((toX - fromX) ^ 2 + (toY - fromY) ^ 2)
			piece.Position = UDim2.fromScale(0.5 + (fromX + toX) / 2, 0.5 + (fromY + toY) / 2)
			piece.Size = UDim2.fromScale(length + HATCH_THICK, HATCH_THICK)
			piece.Rotation = math.deg(math.atan2(toY - fromY, toX - fromX))
		end
	end
end

-- Cette méthode permet d'animer les marques à chaque image.
function MarkView.step(dt: number)
	clock += dt
	for at = #marks, 1, -1 do
		local mark = marks[at]
		local age = clock - mark.from
		if age >= HOLD + FADE then
			mark.frame:Destroy()
			table.remove(marks, at)
		elseif age >= 0 then
			mark.frame.Visible = true
			if mark.kind == "hatch" then
				drawHatch(mark.pieces, age / HATCH_SECONDS)
			end
			local fade = math.clamp((age - HOLD) / FADE, 0, 1)
			for _, piece in mark.pieces do
				piece.BackgroundTransparency = fade
			end
		end
	end
end

return MarkView
