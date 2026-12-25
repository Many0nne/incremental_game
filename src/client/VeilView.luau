-- Le nuage que l'on traverse entre la ville et la cité (client/LiftView) : de grosses touffes dessinées défilent devant l'écran, de haut en bas quand on monte,
-- de bas en haut quand on descend, et le blanc se referme derrière elles, puis se rouvre. C'est sous ce blanc que l'on change de lieu. La barre d'encre
-- reste au-dessus : ce n'est pas un écran de chargement.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Art = require(Shared:WaitForChild("Art"))

local Ui = require(script.Parent:WaitForChild("Ui"))

local VeilView = {}

local WHITE = Color3.fromRGB(250, 252, 255)
-- Un vol arrêté en plein nuage (KO) : le blanc s'en va en tant de secondes
local CLEAR = 0.3
-- Les touffes : { image, de côté, en hauteur, largeur, vitesse }, en parts de l'écran ; les plus vites passent devant
local PUFFS = {
	{ "cite/nuage_panse", 0.3, 0.35, 0.95, 1.1 },
	{ "cite/nuage_panse", 0.85, 0.6, 0.9, 1.2 },
	{ "cite/nuage_touffe_a", 0.05, 0.75, 0.7, 1.35 },
	{ "cite/nuage_touffe_b", 0.62, 0.15, 0.75, 1.45 },
	{ "cite/nuage_touffe_a", 0.98, 0.1, 0.6, 1.65 },
	{ "cite/nuage_touffe_b", 0.42, 0.88, 0.8, 1.8 },
}

local gui: ScreenGui? = nil
local sheet: Frame
local labels: { ImageLabel } = {}
-- Part de l'écran couverte ; sens du voyage : 1 on monte, -1 on descend ; on est déjà de l'autre côté
local cover, way, isPast = 0, 1, false
-- Bientôt utile : ses images sont déjà là, presque invisibles. Au premier voyage, elles arrivaient après le blanc, tout nu
local isReady = false
local READY = 0.985

-- Cette méthode permet de construire le nuage, la première fois qu'il sert ; sous tout le reste de l'interface.
local function build(): ScreenGui
	local screen = Ui.new("ScreenGui", {
		Name = "Veil",
		-- Au-dessus des signes de ceux à qui parler (TalkView)
		DisplayOrder = -1,
		IgnoreGuiInset = true,
		ResetOnSpawn = false,
		Enabled = false,
	}, Players.LocalPlayer:WaitForChild("PlayerGui"))
	sheet = Ui.new("Frame", {
		Size = UDim2.fromScale(1, 1),
		BackgroundColor3 = WHITE,
		BorderSizePixel = 0,
	}, screen)
	for index, puff in PUFFS do
		local pixels = Art.size(puff[1] :: string)
		local wide = puff[4] :: number
		labels[index] = Ui.new("ImageLabel", {
			AnchorPoint = Vector2.new(0.5, 0.5),
			Size = UDim2.fromScale(wide, wide * pixels.Y / pixels.X),
			SizeConstraint = Enum.SizeConstraint.RelativeXX,
			BackgroundTransparency = 1,
			Image = Art.id(puff[1] :: string),
			ZIndex = index + 1,
		}, screen)
	end
	return screen
end

-- Cette méthode permet de peindre le nuage à sa part du moment.
local function paint()
	local screen = gui or build()
	gui = screen
	screen.Enabled = cover > 0 or isReady
	if cover <= 0 then
		sheet.BackgroundTransparency = 1
		for index, puff in PUFFS do
			labels[index].Position = UDim2.fromScale(puff[2] :: number, puff[3] :: number)
			labels[index].ImageTransparency = READY
		end
		return
	end
	-- Le blanc arrive après les premières touffes
	sheet.BackgroundTransparency = 1 - math.clamp((cover - 0.25) / 0.75, 0, 1)
	-- D'un bord de l'écran à l'autre : avant, elles viennent de là où l'on va ; après, elles s'en vont derrière
	local shift = (if isPast then 1 else -1) * (1 - cover) * way
	for index, puff in PUFFS do
		labels[index].Position = UDim2.fromScale(puff[2] :: number, (puff[3] :: number) + shift * (puff[5] :: number))
		labels[index].ImageTransparency = 1 - math.min(cover * 3, 1)
	end
end

-- Cette méthode permet de couvrir l'écran d'une part `part`, de 0 à 1 ; `isUp` : on monte ; `isAfter` : on ressort du nuage.
function VeilView.show(part: number, isUp: boolean, isAfter: boolean)
	if part == 0 and cover == 0 then
		return
	end
	cover, way, isPast = part, if isUp then 1 else -1, isAfter
	paint()
end

-- Cette méthode permet de tenir ses images prêtes lorsque notre joueur est sur le disque d'un vol qui passe par lui.
function VeilView.ready(isSoon: boolean)
	if isReady ~= isSoon then
		isReady = isSoon
		paint()
	end
end

-- Cette méthode permet de dissiper le nuage à chaque image où plus personne ne le traverse.
function VeilView.clear(dt: number)
	if cover > 0 then
		cover, isPast = math.max(cover - dt / CLEAR, 0), true
		paint()
	end
end

return VeilView
