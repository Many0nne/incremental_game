-- La vie de notre joueur : la même traînée peinte que l'encre (InkGauge), plus petite, juste dessous, avec un cœur. Elle n'existe à l'écran que
-- tant qu'il lui manque de la vie : ni battement, ni couleur qui change.
-- Verte : aucune encre ne l'est, on ne la confond pas avec celle des pots.
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local HudLayout = require(Shared:WaitForChild("HudLayout"))
local ModelKit = require(Shared:WaitForChild("ModelKit"))
local InkGauge = require(script.Parent:WaitForChild("InkGauge"))
local Ui = require(script.Parent:WaitForChild("Ui"))

local LifeGauge = {
	-- Sa taille par rapport à celle de l'encre, et de combien elle est plus à droite, en unités de la jauge d'encre
	SCALE = 0.62,
	SHIFT = 84,
}

local RED, GREEN = Color3.fromRGB(255, 77, 94), Color3.fromRGB(76, 214, 84)
-- Côté du cœur, et épaisseur de son trait
local HEART, LINE = 62, 5
-- Vitesse à laquelle la peinture rattrape la vraie vie
local CATCH_UP = 10

-- Cette méthode permet de dessiner un cœur plein de côté `side`, au milieu de `parent` : un carré sur la pointe et deux ronds.
local function heart(parent: Instance, side: number, grow: number, color: Color3, zIndex: number)
	local box = side * 0.5
	for _, piece in
		{
			{ x = 0, y = 0.06, size = box, turn = 45, round = 0.12 },
			{ x = -0.177, y = -0.117, size = box, turn = 0, round = 0.5 },
			{ x = 0.177, y = -0.117, size = box, turn = 0, round = 0.5 },
		}
	do
		local part = Ui.new("Frame", {
			AnchorPoint = Vector2.new(0.5, 0.5),
			Position = UDim2.new(0.5, piece.x * side, 0.5, piece.y * side),
			Size = UDim2.fromOffset(piece.size + grow * 2, piece.size + grow * 2),
			Rotation = piece.turn,
			BackgroundColor3 = color,
			BorderSizePixel = 0,
			ZIndex = zIndex,
		}, parent)
		Ui.new("UICorner", { CornerRadius = UDim.new(piece.round, 0) }, part)
	end
end

-- Cette méthode permet de construire la jauge, cachée ; `LifeGauge.set` la met à jour.
function LifeGauge.new(parent: Instance)
	local gauge = InkGauge.new(parent)
	gauge.frame.Name, gauge.frame.Visible = "Life", false
	Ui.new("UIScale", { Scale = LifeGauge.SCALE }, gauge.frame)
	local icon = Ui.new("Frame", {
		Name = "Heart",
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.fromOffset(22, HudLayout.INK_TOP + HudLayout.INK_BODY / 2),
		Size = UDim2.fromOffset(HEART, HEART),
		Rotation = -8,
		BackgroundTransparency = 1,
		ZIndex = 9,
	}, gauge.frame)
	heart(icon, HEART, LINE, ModelKit.INK, 1)
	heart(icon, HEART, 0, RED, 2)
	return { gauge = gauge, frame = gauge.frame, shown = 1 }
end

-- Cette méthode permet de placer la jauge sous celle de l'encre, dont l'image commence à `left`, en unités de la ligne.
function LifeGauge.place(life, left: number)
	life.frame.Position = UDim2.fromOffset(
		left + LifeGauge.SHIFT,
		HudLayout.INK_TOP + HudLayout.INK_BODY + 4 - HudLayout.INK_TOP * LifeGauge.SCALE
	)
end

-- Cette méthode permet de montrer la vie à chaque image, seulement si elle n'est pas pleine ; elle glisse vers sa vraie valeur.
function LifeGauge.set(life, health: number, most: number, dt: number)
	local part = math.clamp(health / most, 0, 1)
	life.frame.Visible = part < 1
	if part >= 1 then
		life.shown = 1
		return
	end
	life.shown += (part - life.shown) * math.min(dt * CATCH_UP, 1)
	InkGauge.set(life.gauge, life.shown, GREEN, false, `{math.ceil(health)} / {most}`)
end

return table.freeze(LifeGauge)
