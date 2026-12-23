-- La jauge d'encre : une traînée de pinceau à colorier, comme un décor. Vide, c'est du papier de cahier hachuré au crayon de la couleur
-- de l'encre ; la peinture le recouvre de gauche à droite, son bord effiloché comme des poils. Pleine, elle coule et un éclat s'y colle :
-- il arrive une fois, puis ne bouge plus.
-- Images de assets/art (interface/jauge_*), toutes au même cadrage : les blanches sont teintées de la couleur de l'encre.
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local HudLayout = require(Shared:WaitForChild("HudLayout"))
local Paper = require(Shared:WaitForChild("Paper"))
local Ui = require(script.Parent:WaitForChild("Ui"))

local InkGauge = {}

local WIDE, TALL = HudLayout.INK_WIDE, HudLayout.INK_TALL
-- Marge vide autour de la traînée dans son image, et abscisses où la peinture commence et finit (assets/art/src/hud.mjs)
local MARGIN, FROM, SPAN = 8, 14, 376
-- Haut et bas de la traînée le long de x, relevés sur son tracé (`reperes.profil` du manifeste) : le bout de la peinture s'y ajuste
local PROFILE = {
	{ 30, 15, 67 },
	{ 54, 12, 63 },
	{ 98, 16, 65 },
	{ 140, 21, 68 },
	{ 182, 20, 66 },
	{ 220, 16, 62 },
	{ 252, 13, 59 },
	{ 300, 9, 53 },
	{ 342, 9, 52 },
	{ 380, 10, 51 },
}
-- Épaisseur du trait d'encre, que le bout ne recouvre pas
local OUTLINE = 4.5
-- L'éclat « FULL! » arrive en grossissant, pendant tant de secondes
local POP = 0.28

-- Cette méthode permet de lire le haut et le bas de la traînée à une abscisse, entre deux relevés.
local function profile(x: number): (number, number)
	for index = 2, #PROFILE do
		local a, b = PROFILE[index - 1], PROFILE[index]
		if x <= b[1] or index == #PROFILE then
			local t = math.clamp((x - a[1]) / (b[1] - a[1]), 0, 1)
			return a[2] + (b[2] - a[2]) * t, a[3] + (b[3] - a[3]) * t
		end
	end
	return PROFILE[1][2], PROFILE[1][3]
end

-- Cette méthode permet de poser une image de la jauge, à son cadrage.
local function layer(parent: Instance, name: string, zIndex: number, tall: number?): ImageLabel
	local image = Paper.image(parent, name, zIndex)
	image.Size = UDim2.fromOffset(WIDE, tall or TALL)
	return image
end

-- Cette méthode permet de construire la jauge, vide, dans un cadre de 440 sur 90 unités ; `InkGauge.set` la met à jour.
function InkGauge.new(parent: Instance)
	local frame =
		Ui.new("Frame", { Name = "Ink", Size = UDim2.fromOffset(WIDE, TALL), BackgroundTransparency = 1 }, parent)
	local drips = layer(frame, "interface/jauge_coulures", 1, TALL * 260 / 180)
	drips.Visible = false
	layer(frame, "interface/jauge_papier", 2)
	local pencil = layer(frame, "interface/jauge_crayon", 3)
	local clip = Ui.new("Frame", {
		Name = "Paint",
		Size = UDim2.fromOffset(0, TALL),
		BackgroundTransparency = 1,
		ClipsDescendants = true,
		ZIndex = 4,
	}, frame)
	local paint = layer(clip, "interface/jauge_peinture", 1)
	layer(clip, "interface/jauge_reflets", 2)
	local tip = Paper.image(frame, "interface/jauge_bout", 5)
	tip.Visible = false
	local text = Ui.text({
		Position = UDim2.fromOffset(MARGIN + 70, MARGIN + 16),
		Size = UDim2.fromOffset(250, 46),
		TextSize = 34,
		Rotation = -2,
		ZIndex = 6,
	}, frame, true)
	local burst = Paper.image(frame, "interface/eclat", 7)
	burst.AnchorPoint = Vector2.new(0.5, 0.5)
	-- Sur le bout de la traînée, assez bas pour ne pas sortir par le haut de l'écran
	burst.Position = UDim2.fromOffset(MARGIN + 384, MARGIN + 36)
	burst.Rotation = 10
	burst.Visible = false
	local shout = Ui.text({
		Size = UDim2.fromScale(1, 1),
		Text = "FULL!",
		TextColor3 = Color3.fromRGB(255, 77, 94),
		TextScaled = true,
		ZIndex = 8,
	}, burst, true)
	Ui.new("UIPadding", {
		PaddingTop = UDim.new(0.27, 0),
		PaddingBottom = UDim.new(0.27, 0),
		PaddingLeft = UDim.new(0.16, 0),
		PaddingRight = UDim.new(0.16, 0),
	}, shout)
	return {
		frame = frame,
		drips = drips,
		pencil = pencil,
		clip = clip,
		paint = paint,
		tip = tip,
		text = text,
		burst = burst,
		fullAt = nil :: number?,
		part = -1,
	}
end

-- Cette méthode permet de montrer l'encre lorsqu'elle change : `part` de 0 à 1, `color` sa couleur, `isFull` les bocaux pleins, `words` le
-- compte à écrire. Rien ne bouge tant que rien ne change, sauf l'éclat pendant qu'il arrive.
function InkGauge.set(gauge, part: number, color: Color3, isFull: boolean, words: string)
	gauge.text.Text = words
	gauge.pencil.ImageColor3, gauge.paint.ImageColor3 = color, color
	gauge.tip.ImageColor3, gauge.drips.ImageColor3 = color, color
	part = if isFull then 1 else math.clamp(part, 0, 1)
	if math.abs(part - gauge.part) > 0.0005 then
		gauge.part = part
		local x = FROM + part * SPAN
		local cut = MARGIN + x
		gauge.clip.Size = UDim2.fromOffset(if part >= 1 then WIDE else if part <= 0 then 0 else cut, TALL)
		-- Le bout se pose sur la coupe, haut comme la traînée à cet endroit ; près de la fin, les poils du papier le remplacent
		local hasTip = part > 0.004 and part < 0.955
		gauge.tip.Visible = hasTip
		if hasTip then
			local top, bottom = profile(x)
			local tall = bottom - top - OUTLINE * 2
			gauge.tip.Size = UDim2.fromOffset(tall * 2, tall)
			gauge.tip.Position = UDim2.fromOffset(cut - tall * 0.3, MARGIN + top + OUTLINE)
		end
	end
	if isFull and not gauge.fullAt then
		gauge.fullAt = os.clock()
	elseif not isFull then
		gauge.fullAt = nil
	end
	gauge.drips.Visible, gauge.burst.Visible = isFull, isFull
	if gauge.fullAt then
		-- Il grossit, dépasse un peu, se pose : une seule fois
		local t = math.clamp((os.clock() - gauge.fullAt) / POP, 0, 1)
		local size = if t < 1 then t * (1 + 0.5 * math.sin(t * math.pi)) else 1
		gauge.burst.Size = UDim2.fromOffset(130 * size, 80 * size)
	end
end

return InkGauge
