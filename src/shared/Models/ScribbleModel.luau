-- Les trois gribouillis du prototype. Pieds à l'origine, regard vers -Z, environ 3 studs de haut.
-- Groupes animés par le client : body, eyes, pupils, mouth, footL, footR, armL, armR, top.
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local ModelKit = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("ModelKit"))

local ScribbleModel = {}

local WHITE = Color3.fromRGB(255, 255, 255)
local LINE, THIN = 0.13, 0.07

-- Blot est une goutte d'encre, Zippy un ressort surexcité, Smudge une boule à la mèche gribouillée.
ScribbleModel.STYLES = {
	{
		name = "Blot",
		color = Color3.fromRGB(64, 146, 255),
		belly = Color3.fromRGB(150, 205, 255),
		feet = Color3.fromRGB(28, 82, 190),
		body = Vector3.new(2.5, 2.3, 2.3),
	},
	{
		name = "Zippy",
		color = Color3.fromRGB(255, 196, 30),
		belly = Color3.fromRGB(255, 234, 150),
		feet = Color3.fromRGB(240, 120, 20),
		body = Vector3.new(2.1, 2.7, 2.0),
	},
	{
		name = "Smudge",
		color = Color3.fromRGB(164, 112, 255),
		belly = Color3.fromRGB(214, 190, 255),
		feet = Color3.fromRGB(92, 44, 190),
		body = Vector3.new(2.8, 2.2, 2.5),
	},
}

-- Cette méthode permet de dessiner le visage lorsque le corps est posé : grands yeux, joues et bouche ouverte.
-- C'est lui qui rend le personnage attachant, donc il occupe la moitié haute du corps.
local function addFace(kit, height: number, front: number, spread: number)
	for _, side in { -1, 1 } do
		local x = side * spread
		local turn = CFrame.Angles(0, -side * 0.22, 0)
		local eye = CFrame.new(x, height, -front) * turn
		kit:add({
			shape = "ball",
			size = Vector3.new(0.86, 1.06, 0.5),
			at = eye,
			color = WHITE,
			outline = THIN,
			name = "Eye",
			group = "eyes",
		})
		kit:add({
			shape = "ball",
			size = Vector3.new(0.5, 0.66, 0.24),
			at = eye * CFrame.new(-side * 0.06, -0.03, -0.19),
			color = ModelKit.INK,
			name = "Pupil",
			group = "pupils",
		})
		kit:add({
			shape = "ball",
			size = Vector3.new(0.2, 0.24, 0.12),
			at = eye * CFrame.new(-side * 0.06 + 0.09, 0.14, -0.29),
			color = WHITE,
			name = "Shine",
			group = "pupils",
		})
		kit:add({
			shape = "ball",
			size = Vector3.new(0.46, 0.28, 0.2),
			at = CFrame.new(side * (spread + 0.36), height - 0.62, -front + 0.1) * CFrame.Angles(0, -side * 0.5, 0),
			color = Color3.fromRGB(255, 130, 150),
			name = "Cheek",
		})
	end
	kit:add({
		shape = "ball",
		size = Vector3.new(0.52, 0.38, 0.24),
		at = CFrame.new(0, height - 0.72, -front - 0.05),
		color = Color3.fromRGB(120, 24, 48),
		outline = THIN,
		name = "Mouth",
		group = "mouth",
	})
	kit:add({
		shape = "ball",
		size = Vector3.new(0.32, 0.18, 0.2),
		at = CFrame.new(0, height - 0.82, -front - 0.12),
		color = Color3.fromRGB(255, 120, 140),
		name = "Tongue",
		group = "mouth",
	})
end

-- Cette méthode permet d'ajouter pieds et bras lorsque le corps est posé.
local function addLimbs(kit, style, width: number)
	for side, group in { [-1] = "footL", [1] = "footR" } do
		kit:add({
			shape = "ball",
			size = Vector3.new(0.85, 0.5, 1.15),
			at = CFrame.new(side * 0.55, 0.25, -0.15),
			color = style.feet,
			outline = LINE,
			name = "Foot",
			group = group,
		})
	end
	for side, group in { [-1] = "armL", [1] = "armR" } do
		kit:add({
			shape = "ball",
			size = Vector3.new(0.5, 1.0, 0.5),
			at = CFrame.new(side * (width / 2 + 0.08), 1.25, -0.15) * CFrame.Angles(0.3, 0, side * 0.55),
			color = style.color,
			outline = LINE,
			name = "Arm",
			group = group,
		})
	end
end

-- Cette méthode permet de mettre un petit pinceau dans la main droite lorsque le gribouillis est peintre.
local function addBrush(kit, x: number, paint: Color3)
	local grip = CFrame.new(x, 1.15, -0.75) * CFrame.Angles(0.9, 0, 0)
	kit:add({
		shape = "tube",
		size = Vector3.new(1.9, 0.24, 0.24),
		at = grip * ModelKit.UPRIGHT,
		color = Color3.fromRGB(222, 158, 92),
		outline = THIN,
		name = "Handle",
		group = "armR",
	})
	kit:add({
		shape = "tube",
		size = Vector3.new(0.35, 0.36, 0.36),
		at = grip * CFrame.new(0, -1.05, 0) * ModelKit.UPRIGHT,
		color = Color3.fromRGB(205, 212, 226),
		outline = THIN,
		name = "Ferrule",
		group = "armR",
	})
	kit:add({
		shape = "ball",
		size = Vector3.new(0.56, 0.95, 0.56),
		at = grip * CFrame.new(0, -1.55, 0),
		color = paint,
		outline = THIN,
		name = "Bristle",
		group = "armR",
	})
end

-- Cette méthode permet de creuser le pavillon du porte-voix lorsqu'il est monté : un disque sombre et une pastille rouge.
local function addHornMouth(kit, grip: CFrame)
	kit:add({
		shape = "tube",
		size = Vector3.new(0.1, 0.86, 0.86),
		at = grip * CFrame.new(0, 0, -1.2) * ModelKit.FORWARD,
		color = Color3.fromRGB(150, 30, 52),
		name = "HornInside",
		group = "armR",
	})
	kit:add({
		shape = "ball",
		size = Vector3.new(0.34, 0.34, 0.34),
		at = grip * CFrame.new(0, 0, -1.2),
		color = ModelKit.GOLD,
		name = "HornCore",
		group = "armR",
	})
end

-- Cette méthode permet de mettre un porte-voix dans la main droite lorsque le gribouillis encourage la troupe.
local function addMegaphone(kit, x: number)
	local grip = CFrame.new(x, 1.45, -0.7) * CFrame.Angles(0.25, 0, 0)
	for step, radius in { 0.42, 0.62, 0.84, 1.1 } do
		local color = if step % 2 == 0 then WHITE else Color3.fromRGB(255, 86, 86)
		kit:add({
			shape = "tube",
			size = Vector3.new(0.3, radius, radius),
			at = grip * CFrame.new(0, 0, -0.27 * step) * ModelKit.FORWARD,
			color = color,
			outline = THIN,
			name = "Horn",
			group = "armR",
		})
	end
	addHornMouth(kit, grip)
end

-- Cette méthode permet de coiffer chaque gribouillis lorsque son corps est posé : c'est sa silhouette.
local function addTop(kit, index: number, style, crown: number)
	if index == 1 then
		-- Pointe de goutte, recourbée vers l'arrière
		for step, piece in { { 1.5, 0.95, 0 }, { 0.98, 0.85, 0.06 }, { 0.6, 0.72, 0.22 }, { 0.34, 0.5, 0.46 } } do
			kit:add({
				shape = "ball",
				size = Vector3.new(piece[1], piece[2], piece[1]),
				at = CFrame.new(0, crown - 0.32 + step * 0.32, piece[3]),
				color = style.color,
				outline = LINE,
				name = "Tip",
				group = "top",
			})
		end
	elseif index == 2 then
		-- Deux antennes en ressort
		for _, side in { -1, 1 } do
			for step = 0, 9 do
				local angle = step * 1.25
				local at = CFrame.new(
					side * (0.42 + step * 0.035) + math.cos(angle) * 0.17,
					crown - 0.05 + step * 0.11,
					math.sin(angle) * 0.17
				)
				kit:add({
					shape = "ball",
					size = Vector3.new(0.2, 0.2, 0.2),
					at = at,
					color = ModelKit.INK,
					name = "Spring",
					group = "top",
				})
			end
			kit:add({
				shape = "ball",
				size = Vector3.new(0.52, 0.52, 0.52),
				at = CFrame.new(side * 0.8, crown + 1.2, 0),
				color = Color3.fromRGB(255, 86, 86),
				outline = THIN,
				name = "Bobble",
				group = "top",
			})
		end
	else
		-- Tignasse gribouillée : un trait de feutre qui part dans tous les sens
		for step = 0, 54 do
			local t = step / 54
			local angle = t * math.pi * 7
			local radius = 0.35 + 0.5 * math.sin(t * math.pi)
			local at = CFrame.new(
				math.cos(angle) * radius + (t - 0.5) * 1.1,
				crown - 0.02 + math.sin(angle) * radius * 0.62 + 0.4,
				math.sin(angle * 0.5) * 0.3
			)
			kit:add({
				shape = "ball",
				size = Vector3.new(0.27, 0.27, 0.27),
				at = at,
				color = style.feet,
				name = "Hair",
				group = "top",
			})
		end
	end
end

-- Cette méthode permet de construire le n-ième gribouillis lorsqu'il doit s'afficher, dans la troupe ou au présentoir.
function ScribbleModel.build(index: number)
	local style = ScribbleModel.STYLES[index]
	local kit = ModelKit.new(style.name)
	local center = 0.35 + style.body.Y / 2
	kit:add({
		shape = "ball",
		size = style.body,
		at = CFrame.new(0, center, 0),
		color = style.color,
		outline = LINE,
		name = "Body",
		shadow = true,
	})
	kit:add({
		shape = "ball",
		size = Vector3.new(style.body.X * 0.62, style.body.Y * 0.5, 0.5),
		at = CFrame.new(0, center - style.body.Y * 0.2, -style.body.Z / 2 + 0.28) * CFrame.Angles(-0.25, 0, 0),
		color = style.belly,
		name = "Belly",
	})
	addFace(kit, center + style.body.Y * 0.17, style.body.Z / 2 - 0.12, 0.47)
	addLimbs(kit, style, style.body.X)
	addTop(kit, index, style, 0.35 + style.body.Y)
	if index == 2 then
		addMegaphone(kit, style.body.X / 2 + 0.3)
	else
		addBrush(kit, style.body.X / 2 + 0.3, if index == 1 then ModelKit.PAINTS[3] else ModelKit.PAINTS[2])
	end
	return kit
end

return table.freeze(ScribbleModel)
