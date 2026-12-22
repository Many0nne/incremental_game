-- Fleur esquissée vue de dessus : des disques de couleur (le trait) sous des disques de papier (l'intérieur à colorier).
-- Le champ en affiche plus de 300 : les pétales d'une même couche sont fusionnés une fois au chargement, puis clonés.
local GeometryService = game:GetService("GeometryService")

local FlowerModel = {
	-- Par nombre de couches (2 à 4) : pétales, multiple des couches car chacune en colorie une part égale ; rayon ;
	-- taille d'un pétale. Plus de couches = fleur plus grosse
	SHAPES = {
		[2] = { petals = 4, radius = 1.6, petal = 0.84 },
		[3] = { petals = 6, radius = 2.05, petal = 0.86 },
		[4] = { petals = 8, radius = 2.35, petal = 0.86 },
	},
	-- Couche de papier avant peinture
	BLANK = Color3.fromRGB(250, 247, 238),
}

local LINE = 0.26
local UPRIGHT = CFrame.Angles(0, 0, math.pi / 2)

-- Pièces modèles de chaque fleur, prêtes à cloner
local templates: { [number]: { any } } = {}

-- Cette méthode permet de rendre une pièce inerte lorsqu'elle ne sert qu'à l'affichage.
local function inert(part: BasePart)
	part.Material = Enum.Material.SmoothPlastic
	part.Anchored = true
	part.CanCollide = false
	part.CanTouch = false
	part.CanQuery = false
	part.CastShadow = false
end

-- Cette méthode permet de créer un disque posé à plat, centré en (x, y, z) par rapport à la fleur.
local function disc(x: number, y: number, z: number, radius: number, thickness: number): Part
	local part = Instance.new("Part")
	part.Shape = Enum.PartType.Cylinder
	part.Size = Vector3.new(thickness, radius * 2, radius * 2)
	part.CFrame = CFrame.new(x, y, z) * UPRIGHT
	inert(part)
	return part
end

-- Cette méthode permet de fusionner des disques en une seule pièce lorsque le moteur l'accepte ; sinon ils restent séparés
-- (même image, plus lourde).
local function merge(discs: { Part }): { BasePart }
	local ok, result = pcall(function()
		return GeometryService:UnionAsync(discs[1], { table.unpack(discs, 2) }, {
			CollisionFidelity = Enum.CollisionFidelity.Box,
			RenderFidelity = Enum.RenderFidelity.Performance,
			SplitApart = false,
		})
	end)
	if ok and result and result[1] then
		local union = result[1]
		inert(union)
		union.UsePartColor = true
		return { union }
	end
	return discs :: any
end

-- Cette méthode permet de préparer les fleurs de 2 à 4 couches lorsque le client démarre (à appeler avant `build` ; cède).
function FlowerModel.prepare()
	for layers, shape in FlowerModel.SHAPES do
		local pieces = {}
		-- Cette méthode permet d'ajouter des pièces au modèle ; `coat` : couche qui les colorie (0 : le cœur).
		local function add(parts: { BasePart }, coat: number, line: boolean)
			for _, part in parts do
				table.insert(pieces, { part = part, offset = part.CFrame, size = part.Size, coat = coat, line = line })
			end
		end

		local reach = shape.radius - shape.petal
		local outline, coats = {}, {}
		for petal = 0, shape.petals - 1 do
			local angle = petal / shape.petals * math.pi * 2
			local x, z = math.cos(angle) * reach, math.sin(angle) * reach
			table.insert(outline, disc(x, 0.07, z, shape.petal + LINE, 0.14))
			local coat = petal // (shape.petals / layers) + 1
			coats[coat] = coats[coat] or {}
			-- Décalage infime par couche : deux couches qui se chevauchent ne scintillent pas
			table.insert(coats[coat], disc(x, 0.13 + coat * 0.006, z, shape.petal, 0.22))
		end
		add(merge(outline), 0, true)
		for coat, discs in coats do
			add(merge(discs), coat, false)
		end
		add({ disc(0, 0.2, 0, shape.radius * 0.36 + LINE, 0.14) }, 0, true)
		add({ disc(0, 0.26, 0, shape.radius * 0.36, 0.22) }, 0, false)
		templates[layers] = pieces
	end
end

-- Cette méthode permet de construire une fleur lorsqu'une case se dessine. Renvoie ses pièces :
-- { part, offset (CFrame dans la fleur), size, coat (0 pour le trait et le cœur), line (est un trait) }.
function FlowerModel.build(layers: number, parent: Instance)
	local pieces = {}
	for index, template in templates[layers] do
		local part = template.part:Clone()
		part.Name = if template.line then "Line" else "Fill"
		part.Parent = parent
		pieces[index] = {
			part = part,
			offset = template.offset,
			size = template.size,
			coat = template.coat,
			line = template.line,
		}
	end
	return pieces
end

return FlowerModel
