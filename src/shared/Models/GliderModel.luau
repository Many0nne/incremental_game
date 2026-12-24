-- Le planeur du Fossil Shop : un avion en papier de cahier, plié à la main. Des feuilles très fines, chacune d'un seul pli, et le trait du jeu le long de
-- chaque arête : jamais un volume. Deux états : ouvert, au-dessus de la tête, le nez vers -Z et le dessus vers +Y, la barre qu'on tient à l'origine ;
-- plié, contre le dos, nez en l'air, le dessous vers le dos (-Z).
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local ModelKit = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("ModelKit"))

local GliderModel = {
	-- Ouvert, il se cabre de tant de degrés : à plat, son joueur, derrière et au-dessus, ne le verrait que par la tranche
	RISE = 20,
	-- Degrés dont son joueur se penche en avant
	LEAN = 22,
	-- Là où on le porte : plié, depuis le haut du dos ; ouvert, la barre au-dessus du milieu du corps
	BACK = CFrame.new(-1.3, 1.4, 0.12) * CFrame.Angles(0, 0, math.rad(22)),
	HELD = CFrame.new(0, 3, -0.3) * CFrame.Angles(math.rad(42), 0, 0),
	-- Envergure et longueur ouvert, pour l'étagère
	WIDE = 11,
	LONG = 7.6,
}

local WHITE, SHADE, KEEL = ModelKit.PAPER, Color3.fromRGB(226, 231, 244), Color3.fromRGB(205, 213, 234)
local RED, BLUE, WOOD = ModelKit.PAINTS[1], Color3.fromRGB(120, 176, 255), Color3.fromRGB(230, 164, 92)
-- Épaisseur d'une feuille, d'un trait du bord, d'un pli, et d'une ligne du cahier
local SHEET, EDGE, FOLD, RULE = 0.08, 0.2, 0.11, 0.07

-- Cette méthode permet de poser une feuille en triangle : deux cales dos à dos, de part et d'autre de la hauteur du plus long côté.
local function sheet(kit, a: Vector3, b: Vector3, c: Vector3, color: Color3)
	-- Le plus long côté devient la base `a`-`b`
	if (b - c).Magnitude > (a - b).Magnitude and (b - c).Magnitude >= (a - c).Magnitude then
		a, b, c = b, c, a
	elseif (a - c).Magnitude > (a - b).Magnitude then
		a, b, c = a, c, b
	end
	local way = (b - a).Unit
	local foot = a + way * (c - a):Dot(way)
	local tall = c - foot
	local up = tall.Unit
	for _, corner in { a, b } do
		local base = foot - corner
		if base.Magnitude > 0.02 then
			local out = base.Unit
			kit:add({
				name = "Sheet",
				shape = "wedge",
				size = Vector3.new(SHEET, tall.Magnitude, base.Magnitude),
				at = CFrame.fromMatrix((corner + c) / 2, up:Cross(out), up, out),
				color = color,
			})
		end
	end
end

-- Cette méthode permet de tracer un trait d'un point à un autre, au bout rond.
local function stroke(kit, a: Vector3, b: Vector3, wide: number, color: Color3?)
	local way = b - a
	local side = way.Unit
	local other = if math.abs(side.Y) < 0.9 then Vector3.new(0, 1, 0) else Vector3.new(1, 0, 0)
	local back = side:Cross(other).Unit
	kit:add({
		name = "Stroke",
		shape = "tube",
		size = Vector3.new(way.Magnitude, wide, wide),
		at = CFrame.fromMatrix((a + b) / 2, side, back:Cross(side), back),
		color = color or ModelKit.INK,
	})
end

-- Cette méthode permet de fermer un contour au feutre : un trait par côté, et un point à chaque coin.
local function contour(kit, points: { Vector3 }, wide: number)
	for index, point in points do
		stroke(kit, point, points[index % #points + 1], wide)
		kit:add({
			name = "Dot",
			shape = "ball",
			size = Vector3.one * wide,
			at = CFrame.new(point),
			color = ModelKit.INK,
		})
	end
end

-- Cette méthode permet de construire l'aile ouverte. `noBar` : sans la barre ni ses fils, pour l'étagère. `anchored` : faux, portée.
function GliderModel.open(anchored: boolean?, noBar: boolean?)
	local kit = ModelKit.new("GliderOpen", anchored)
	local lift = Vector3.new(0, 1.5, 0)
	local nose, notch = lift + Vector3.new(0, 0, -4.4), lift + Vector3.new(0, 0, 2.1)
	for _, side in { -1, 1 } do
		-- L'aile monte un peu vers son bout, puis le bout se relève : trois feuilles, deux plis
		local fold = lift + Vector3.new(side * 1.9, 0.34, 2.75)
		local front = lift + Vector3.new(side * 3.7, 0.78, 1.0)
		local back = lift + Vector3.new(side * 4.0, 0.8, 3.2)
		local tip = lift + Vector3.new(side * 5.4, 2.0, 3.0)
		sheet(kit, nose, notch, fold, WHITE)
		sheet(kit, nose, fold, front, SHADE)
		sheet(kit, fold, front, back, SHADE)
		sheet(kit, front, back, tip, RED)
		contour(kit, { nose, front, tip, back, fold, notch }, EDGE)
		stroke(kit, nose, fold, FOLD)
		stroke(kit, front, back, FOLD)
		-- Les lignes du cahier, en travers des deux feuilles blanches
		for _, part in { 0.45, 0.62, 0.79 } do
			local up = Vector3.new(0, SHEET / 2, 0)
			stroke(kit, nose:Lerp(notch, part) + up, nose:Lerp(fold, part) + up, RULE, BLUE)
			stroke(kit, nose:Lerp(fold, part) + up, nose:Lerp(back, part) + up, RULE, BLUE)
		end
	end
	stroke(kit, nose, notch, FOLD)
	-- Le nez, trempé dans la même peinture que les bouts
	for _, side in { -1, 1 } do
		local up = Vector3.new(0, 0.05, 0)
		local fold = lift + Vector3.new(side * 3.7, 0.78, 1.0)
		sheet(kit, nose + up, nose:Lerp(notch, 0.2) + up, nose:Lerp(fold, 0.2) + up, RED)
		stroke(kit, nose:Lerp(notch, 0.2) + up, nose:Lerp(fold, 0.2) + up, FOLD)
	end
	-- La quille : ce qu'on tient d'un avion en papier
	local heel = lift + Vector3.new(0, -1.15, 1.7)
	sheet(kit, nose, notch, heel, KEEL)
	contour(kit, { nose, notch, heel }, FOLD)
	if not noBar then
		local left, right = Vector3.new(-1.35, 0, 0), Vector3.new(1.35, 0, 0)
		stroke(kit, left, right, 0.34)
		stroke(kit, left * 0.97, right * 0.97, 0.36, WOOD)
		for _, grip in { left, right } do
			-- Là où se posent les mains (GearView)
			kit:add({
				name = if grip == left then "GripLeft" else "GripRight",
				shape = "box",
				size = Vector3.one * 0.2,
				at = CFrame.new(grip * 0.75),
				color = WOOD,
				transparency = 1,
			})
			stroke(kit, grip, lift + Vector3.new(grip.X * 0.55, 0.05, -1.4), 0.1)
			stroke(kit, grip, lift + Vector3.new(grip.X * 0.9, 0.15, 1.3), 0.1)
		end
	end
	return kit
end

-- Cette méthode permet de construire le planeur plié, à porter dans le dos : l'aile rabattue en longue flèche, sa quille vers l'extérieur.
function GliderModel.folded(anchored: boolean?)
	local kit = ModelKit.new("GliderFolded", anchored)
	local nose, notch = Vector3.new(0, 3.1, 0), Vector3.new(0, -1.9, 0.1)
	for _, side in { -1, 1 } do
		local front, back = Vector3.new(side * 1.75, -0.7, -0.14), Vector3.new(side * 1.7, -2.4, -0.14)
		sheet(kit, nose, notch, front, if side < 0 then WHITE else SHADE)
		sheet(kit, notch, front, back, RED)
		contour(kit, { nose, front, back, notch }, 0.19)
		stroke(kit, front, notch, FOLD)
		-- Le nez peint, comme ouvert, et deux lignes du cahier
		local out = Vector3.new(0, 0, 0.05)
		sheet(kit, nose + out, nose:Lerp(notch, 0.24) + out, nose:Lerp(front, 0.3) + out, RED)
		stroke(kit, nose:Lerp(notch, 0.24) + out, nose:Lerp(front, 0.3) + out, FOLD)
		for _, part in { 0.42, 0.56 } do
			stroke(kit, nose:Lerp(notch, part) + out, nose:Lerp(front, part * 1.2) + out, RULE, BLUE)
		end
	end
	stroke(kit, nose, notch, FOLD)
	return kit
end

return table.freeze(GliderModel)
