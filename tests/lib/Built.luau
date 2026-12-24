-- Le décor commun, bâti pour de vrai hors Roblox (server/World) : ses pièces solides, et ce qu'on trouve en laissant tomber un fil à plomb.
local roblox = require("@lune/roblox")

local Loader = require("./Loader")

local Built = {}

-- Cette méthode permet d'obtenir un hasard reproductible à la place de Random.
local function fakeRandom()
	return {
		new = function(first: number?)
			local seed = first or 1
			local function roll(): number
				seed = (seed * 1103515245 + 12345) % 2147483648
				return seed / 2147483648
			end
			return {
				NextNumber = function(_, from: number?, to: number?)
					return (from or 0) + ((to or 1) - (from or 0)) * roll()
				end,
				NextInteger = function(_, from: number, to: number)
					return from + math.floor(roll() * (to - from + 1))
				end,
			}
		end,
	}
end

-- Cette méthode permet de bâtir le monde ; renvoie le chargeur, le dossier du monde et le module. `deep` : le chiffre à donner à la porte de The Deep
-- End, pour la bâtir avant l'heure ; celui du jeu sinon.
function Built.world(deep: number?)
	local workspace = roblox.Instance.new("Folder")
	local globals: { [string]: any } = { workspace = workspace, Random = fakeRandom() }
	for _, name in { "UDim2", "UDim", "Vector2", "NumberSequence", "NumberSequenceKeypoint" } do
		globals[name] = (roblox :: any)[name]
	end
	-- `CFrame.lookAt` de Lune tourne le dos à sa cible, à l'inverse de Roblox
	globals.CFrame = setmetatable({
		lookAt = function(at: any, target: any)
			local back = (at - target).Unit
			local side = (roblox :: any).Vector3.yAxis:Cross(back)
			local right = if side.Magnitude > 1e-4 then side.Unit else (roblox :: any).Vector3.xAxis
			return roblox.CFrame.fromMatrix(at, right, back:Cross(right), back)
		end,
	}, { __index = roblox.CFrame })
	local loader = Loader.new({
		Lighting = {
			FindFirstChildOfClass = function()
				return nil
			end,
		},
		CollectionService = {
			AddTag = function(_, part: any, tag: string)
				part:AddTag(tag)
			end,
		},
	}, globals)
	local zone = loader:require("src/shared/Zones").BY_ID.deep
	zone.need = deep or zone.need
	local World = loader:require("src/server/World")
	World.build()
	return loader, workspace:FindFirstChild("World") :: any, World
end

-- Côté des cases où l'on range les pièces, pour ne regarder que celles qui sont près du fil à plomb
local BUCKET = 16

-- Cette méthode permet de relever les pièces solides d'un dossier, sauf les murs invisibles du monde : { name, model, at, half, shape, reach }.
function Built.solids(folder: any)
	local list = {}
	for _, part in folder:GetDescendants() do
		if part:IsA("BasePart") and part.CanCollide and part.Parent.Name ~= "Walls" then
			local size = part.Size
			table.insert(list, {
				name = part.Name,
				isSeen = part.Transparency < 0.25,
				model = part.Parent.Name,
				at = part.CFrame,
				inverse = part.CFrame:Inverse(),
				half = size / 2,
				shape = part.Shape.Name,
				x = part.CFrame.X,
				z = part.CFrame.Z,
				reach = size.Magnitude / 2,
			})
		end
	end
	-- Rangées par case : la recherche ne dépend plus de la taille du monde
	local buckets = {}
	for _, solid in list do
		for column = math.floor((solid.x - solid.reach) / BUCKET), math.floor((solid.x + solid.reach) / BUCKET) do
			for row = math.floor((solid.z - solid.reach) / BUCKET), math.floor((solid.z + solid.reach) / BUCKET) do
				local key = column * 10000 + row
				buckets[key] = buckets[key] or {}
				table.insert(buckets[key], solid)
			end
		end
	end
	return { list = list, buckets = buckets }
end

-- Cette méthode permet de couper une pièce par une verticale ; renvoie le haut et le bas de ce qu'elle y occupe, ou nil.
local function pierce(solid, x: number, z: number): (number?, number?)
	if (x - solid.x) ^ 2 + (z - solid.z) ^ 2 > solid.reach ^ 2 then
		return nil, nil
	end
	local V = (roblox :: any).Vector3
	local origin = solid.inverse * V.new(x, 0, z)
	local up = solid.inverse:VectorToWorldSpace(V.yAxis)
	local low, high = -math.huge, math.huge
	-- Cette méthode permet de garder la part du fil d'un côté d'un plan : `a + b * y <= 0`.
	local function clip(a: number, b: number): boolean
		if math.abs(b) < 1e-9 then
			return a <= 1e-6
		elseif b > 0 then
			high = math.min(high, -a / b)
		else
			low = math.max(low, -a / b)
		end
		return low <= high
	end
	local half = solid.half
	if solid.shape == "Cylinder" then
		-- Son axe est X ; on ne s'en sert que debout ou couché : la boîte suffit couché, le disque debout
		if math.abs(up.X) > 0.99 and origin.Y ^ 2 + origin.Z ^ 2 > half.Y ^ 2 then
			return nil, nil
		end
	end
	for _, axis in { "X", "Y", "Z" } do
		if
			not clip((origin :: any)[axis] - (half :: any)[axis], (up :: any)[axis])
			or not clip(-(origin :: any)[axis] - (half :: any)[axis], -(up :: any)[axis])
		then
			return nil, nil
		end
	end
	if solid.shape == "Wedge" then
		-- Sa pente monte vers +Z : y / haut <= z / fond
		if not clip(origin.Y / half.Y - origin.Z / half.Z, up.Y / half.Y - up.Z / half.Z) then
			return nil, nil
		end
	end
	return high, low
end

-- Cette méthode permet de trouver ce que le fil à plomb traverse en (x, z) : { top, low, solid }, du plus haut au plus bas.
function Built.drill(solids, x: number, z: number)
	local hits = {}
	for _, solid in solids.buckets[math.floor(x / BUCKET) * 10000 + math.floor(z / BUCKET)] or {} do
		local top, low = pierce(solid, x, z)
		if top then
			table.insert(hits, { top = top, low = low, solid = solid })
		end
	end
	table.sort(hits, function(a, b)
		return a.top > b.top
	end)
	return hits
end

-- Cette méthode permet de trouver les pièces d'un dossier, solides ou non, qui coupent le segment de `from` à `to` : ce qui se dessine entre une caméra
-- et ce qu'elle regarde. Les images découpées comptent en entier, vides compris.
function Built.between(folder: any, from: any, to: any): { string }
	local names = {}
	for _, part in folder:GetDescendants() do
		if part:IsA("BasePart") and part.Parent.Name ~= "Walls" then
			local a, b = part.CFrame:PointToObjectSpace(from), part.CFrame:PointToObjectSpace(to)
			local first, last = 0, 1
			for _, axis in { "X", "Y", "Z" } do
				local start, way, half = (a :: any)[axis], (b :: any)[axis] - (a :: any)[axis], part.Size[axis] / 2
				if math.abs(way) < 1e-9 then
					last = if math.abs(start) > half then -1 else last
				else
					local one, two = (-half - start) / way, (half - start) / way
					first, last = math.max(first, math.min(one, two)), math.min(last, math.max(one, two))
				end
			end
			if first <= last then
				table.insert(names, `{part.Parent.Name}/{part.Name}`)
			end
		end
	end
	return names
end

return Built
