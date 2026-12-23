-- Coût du décor bâti hors Roblox. `lune run tools/world.luau` : pièces, contours, images et triangles par paquet. `lune run tools/world.luau arrivee` : ce qui
-- pèse dans le cadre de l'arrivée, du plus lourd au plus léger (ou `x,y,z vers x,y,z`).
-- Triangles des contours lus dans les fichiers de Roblox (rbxasset://avatar/heads) ; ceux des cylindres et des boules sont estimés. Les images par
-- seconde se mesurent dans Studio (tools/studio/perf.luau).
local process = require("@lune/process")

local Built = require("../tests/lib/Built")

local HULLS = { headL = 432, headB = 12, headF = 240 }
local TUBE, BALL, WEDGE, BOX = 96, 432, 8, 12

local _, folder = Built.world()

-- Cette méthode permet de compter les triangles d'une pièce, et ses images ; rien si elle est invisible et sans image.
local function weigh(part: any): (number, number)
	local images, triangles = 0, nil
	for _, child in part:GetChildren() do
		if child:IsA("SpecialMesh") then
			local file = string.match(child.MeshId, "(%w+)%.mesh$")
			triangles = if child.MeshType.Name == "Sphere" then BALL else HULLS[file or ""] or BOX
		elseif child:IsA("Decal") or child:IsA("SurfaceGui") then
			images += 1
		end
	end
	if part.Transparency >= 1 then
		return 0, images
	end
	local shape = part.Shape.Name
	return triangles or (if shape == "Cylinder"
		then TUBE
		elseif shape == "Ball" then BALL
		elseif shape == "Wedge" then WEDGE
		else BOX),
		images
end

local view = process.args[1]
if view then
	local eye, look
	if view == "arrivee" then
		eye, look = { -4, 14.4, 124 }, { 15, 4.5, 92 }
	else
		local n = {}
		for number in string.gmatch(table.concat(process.args, ","), "%-?[%d%.]+") do
			table.insert(n, tonumber(number))
		end
		eye, look = { n[1], n[2], n[3] }, { n[4], n[5], n[6] }
	end
	local dx, dy, dz = look[1] - eye[1], look[2] - eye[2], look[3] - eye[3]
	local length = math.sqrt(dx * dx + dy * dy + dz * dz)
	dx, dy, dz = dx / length, dy / length, dz / length
	-- Demi-angle qui contient la diagonale d'un écran 16/9 à 70 degrés de champ
	local widest = math.cos(math.rad(55))
	local sums, total = {}, { triangles = 0, parts = 0, images = 0 }
	for _, part in folder:GetDescendants() do
		if not part:IsA("BasePart") then
			continue
		end
		local at, reach = part.CFrame, part.Size.Magnitude / 2
		local x, y, z = at.X - eye[1], at.Y - eye[2], at.Z - eye[3]
		local far = math.sqrt(x * x + y * y + z * z)
		if far > reach and (x * dx + y * dy + z * dz + reach) / far < widest then
			continue
		end
		local triangles, images = weigh(part)
		if triangles == 0 and images == 0 then
			continue
		end
		local key = `{part.Parent.Name} / {part.Name}`
		local sum = sums[key] or { key = key, triangles = 0, parts = 0, images = 0 }
		sums[key] = sum
		for _, one in { sum, total } do
			one.triangles += triangles
			one.parts += 1
			one.images += images
		end
	end
	local list = {}
	for _, sum in sums do
		table.insert(list, sum)
	end
	table.sort(list, function(a, b)
		return a.triangles > b.triangles
	end)
	print(string.format("%-34s %9s %7s %7s", "dans le cadre", "triangles", "pièces", "images"))
	for index = 1, math.min(#list, 22) do
		local sum = list[index]
		print(string.format("%-34s %9d %7d %7d", sum.key, sum.triangles, sum.parts, sum.images))
	end
	print(string.format("%-34s %9d %7d %7d", "total", total.triangles, total.parts, total.images))
	return
end

print(string.format("%-16s %7s %9s %7s", "", "pièces", "triangles", "images"))
for _, child in { folder, table.unpack(folder:GetChildren()) } do
	local parts, triangles, images = 0, 0, 0
	for _, part in child:GetDescendants() do
		if part:IsA("BasePart") then
			local own, printed = weigh(part)
			parts, triangles, images = parts + 1, triangles + own, images + printed
		end
	end
	if parts > 1 then
		print(
			string.format(
				"%-16s %7d %9d %7d",
				if child == folder then "total" else child.Name,
				parts,
				triangles,
				images
			)
		)
	end
end
