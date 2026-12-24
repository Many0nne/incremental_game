-- La queue de dinosaure du Fossil Shop : un costume cousu, accroché à la ceinture. Des boules très serrées ne font qu'une seule forme, cernée d'un seul
-- trait ; des plaques orange courent sur son dos. Elle part de la ceinture (l'origine) vers +Z, et chaque anneau tourne un peu plus que celui d'avant :
-- c'est ce qui la fait balancer.
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local ModelKit = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("ModelKit"))

local TailModel = {}

local SKIN, PLATE, BELT = Color3.fromRGB(92, 208, 92), Color3.fromRGB(255, 150, 40), Color3.fromRGB(150, 92, 46)
local LINE = 0.09
-- Anneaux, de la ceinture à la pointe : rayon, et ce qui le sépare du suivant ; combien il se relève par rapport au précédent (degrés) : `worn`, portée ;
-- `shown`, couchée sur l'étagère, la pointe qui rebique
local RINGS = {
	{ radius = 0.86, step = 0.5, worn = -26, shown = -6 },
	{ radius = 0.84, step = 0.52, worn = 0, shown = 1 },
	{ radius = 0.8, step = 0.54, worn = 2, shown = 2 },
	{ radius = 0.75, step = 0.56, worn = 3, shown = 4 },
	{ radius = 0.69, step = 0.57, worn = 5, shown = 8 },
	{ radius = 0.62, step = 0.57, worn = 7, shown = 13 },
	{ radius = 0.55, step = 0.56, worn = 9, shown = 17 },
	{ radius = 0.47, step = 0.54, worn = 11, shown = 20 },
	{ radius = 0.39, step = 0.5, worn = 12, shown = 22 },
	{ radius = 0.31, step = 0.44, worn = 13, shown = 22 },
	{ radius = 0.23, step = 0.36, worn = 13, shown = 20 },
	{ radius = 0.15, step = 0, worn = 13, shown = 16 },
}
-- Une plaque tous les deux anneaux, plus petite vers la pointe
local PLATES = { [2] = 1, [4] = 1.12, [6] = 1, [8] = 0.78, [10] = 0.52 }
-- Le balancement : d'un anneau au suivant, l'onde prend ce retard (radians)
local LAG = 0.42

-- Cette méthode permet de calculer la place de chaque anneau ; `swing` : ce qu'il tourne de côté par rapport au précédent, en radians, selon son rang.
local function chain(name: string, swing: (number) -> number): { CFrame }
	local list, at = {}, CFrame.new(0, 0, 0.2)
	for index, ring in RINGS do
		at *= CFrame.Angles(0, swing(index), 0) * CFrame.Angles(-math.rad((ring :: any)[name]), 0, 0)
		list[index] = at
		at *= CFrame.new(0, 0, ring.step)
	end
	return list
end

-- Cette méthode permet de construire la queue, avec ce qui la rattache à ses anneaux (`TailModel.sway`). `waist` : la taille du bassin qui la porte, pour
-- sa ceinture ; absent, elle est posée pour l'étagère, une manchette à la
-- place de la ceinture. `anchored` : faux, portée.
function TailModel.build(anchored: boolean?, waist: Vector3?)
	local isShown = waist == nil
	local kit = ModelKit.new("Tail", anchored)
	local rings = chain(if isShown then "shown" else "worn", function()
		return 0
	end)
	local owners = {}
	for index, ring in RINGS do
		local first = #kit.pieces + 1
		-- Un peu plus longs que larges : la file d'anneaux se fond en un cône lisse
		kit:add({
			name = "Ring",
			shape = "ball",
			size = Vector3.new(2, 2, 2.9) * ring.radius,
			at = rings[index],
			color = SKIN,
			outline = LINE,
		})
		local plate = PLATES[index]
		if plate then
			-- Un carré sur la pointe, à demi enfoncé dans le dos
			kit:add({
				name = "Plate",
				shape = "box",
				size = Vector3.new(0.2, plate, plate),
				at = rings[index] * CFrame.new(0, ring.radius * 0.95, 0) * CFrame.Angles(math.pi / 4, 0, 0),
				color = PLATE,
				outline = LINE,
			})
		end
		for piece = first, #kit.pieces do
			owners[piece] = { ring = index, offset = rings[index]:Inverse() * kit.pieces[piece].offset }
		end
	end
	if not waist then
		kit:add({
			name = "Cuff",
			shape = "tube",
			size = Vector3.new(0.5, 1.94, 1.94),
			at = CFrame.new(0, 0, -0.35) * ModelKit.FORWARD,
			color = BELT,
			outline = LINE,
		})
	else
		kit:add({
			name = "Belt",
			shape = "box",
			size = Vector3.new(waist.X + 0.16, 0.36, waist.Z + 0.2),
			at = CFrame.new(0, 0.1, -waist.Z / 2),
			color = BELT,
			outline = 0.07,
		})
	end
	return kit, owners
end

-- Cette méthode permet de faire balancer une queue portée : `beat` : où en est l'onde (radians), `wide` : son ampleur à chaque anneau (radians), `lean` :
-- ce qu'elle garde de côté quand son joueur tourne.
function TailModel.sway(kit, owners, beat: number, wide: number, lean: number)
	local rings = chain("worn", function(index: number)
		return math.sin(beat - index * LAG) * wide + lean
	end)
	for piece, owner in owners do
		local part = kit.pieces[piece]
		part.offset = rings[owner.ring] * owner.offset
		if part.weld then
			part.weld.C0 = part.offset
		end
	end
end

return table.freeze(TailModel)
