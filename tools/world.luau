-- Coût du décor commun, bâti hors Roblox : pièces, cartes et images par zone, et ce qui reste toujours chargé. `lune run tools/world.luau`
-- Un ordre de grandeur, pour comparer deux versions : les images par seconde se mesurent dans Studio (tools/studio/perf.luau).
local Built = require("../tests/lib/Built")

local _, folder = Built.world()

-- Cette méthode permet de compter ce que contient un paquet.
local function count(root: any)
	local sum = { parts = 0, outlines = 0, images = 0, texts = 0, solids = 0 }
	for _, item in root:GetDescendants() do
		if item:IsA("BasePart") then
			sum.parts += 1
			sum.solids += if item.CanCollide then 1 else 0
		elseif item:IsA("SpecialMesh") then
			sum.outlines += 1
		elseif item:IsA("Decal") then
			sum.images += 1
		elseif item:IsA("SurfaceGui") then
			sum.texts += 1
		end
	end
	return sum
end

print(string.format("%-16s %7s %7s %7s %7s %7s", "", "pièces", "traits", "images", "textes", "solides"))
local total = count(folder)
for _, child in folder:GetChildren() do
	local sum = count(child)
	if sum.parts > 1 then
		print(
			string.format(
				"%-16s %6d %7d %7d %7d %7d",
				child.Name,
				sum.parts,
				sum.outlines,
				sum.images,
				sum.texts,
				sum.solids
			)
		)
	end
end
print(
	string.format(
		"%-16s %6d %7d %7d %7d %7d",
		"total",
		total.parts,
		total.outlines,
		total.images,
		total.texts,
		total.solids
	)
)
