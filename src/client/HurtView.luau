-- Le joueur vient d'être touché par un monstre : le bord de l'écran rougit, moins d'une demi-seconde. Rien ne secoue la caméra, le milieu reste
-- net : on voit toujours où l'on va. Sa vie est dans LifeGauge, sa chute dans KoView.
local Players = game:GetService("Players")

local Ui = require(script.Parent:WaitForChild("Ui"))

local HurtView = {}

local RED = Color3.fromRGB(255, 40, 60)
-- Il arrive d'un coup, puis s'efface
local RISE, SECONDS = 0.05, 0.42

local gui: ScreenGui? = nil
local veil: Frame
local age = math.huge

-- Cette méthode permet de construire le voile rouge, transparent au milieu, la première fois qu'il sert.
local function build(): ScreenGui
	local screen = Ui.new("ScreenGui", {
		Name = "Hurt",
		DisplayOrder = -2,
		IgnoreGuiInset = true,
		ResetOnSpawn = false,
		Enabled = false,
	}, Players.LocalPlayer:WaitForChild("PlayerGui"))
	-- Plus grand que l'écran : le dégradé, rond, ne touche que les bords
	veil = Ui.new("Frame", {
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.fromScale(0.5, 0.5),
		Size = UDim2.fromScale(1.15, 1.15),
		BackgroundColor3 = RED,
		BorderSizePixel = 0,
	}, screen)
	local gradient = Instance.new("UIGradient")
	gradient.Type = Enum.GradientType.Radial
	gradient.TileMode = Enum.GradientTileMode.Clamp
	gradient.Transparency = NumberSequence.new({
		NumberSequenceKeypoint.new(0, 1),
		NumberSequenceKeypoint.new(0.74, 1),
		NumberSequenceKeypoint.new(1, 0.45),
	})
	gradient.Parent = veil
	return screen
end

-- Cette méthode permet de faire rougir l'écran lorsqu'un coup a touché.
function HurtView.flash()
	gui = gui or build()
	age = 0
end

-- Cette méthode permet d'effacer le voile à chaque image.
function HurtView.step(dt: number)
	if not gui or age >= SECONDS then
		return
	end
	age += dt
	gui.Enabled = age < SECONDS
	local shown = math.min(age / RISE, 1) * (1 - math.clamp((age - RISE) / (SECONDS - RISE), 0, 1))
	veil.BackgroundTransparency = 1 - shown
end

return HurtView
