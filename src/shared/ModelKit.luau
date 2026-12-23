-- Construction de modèles « dessinés au feutre » avec des pièces simples : chaque volume reçoit un gros contour sombre,
-- une copie un peu plus grande et retournée dont seule la face intérieure se voit. Roblox ne retourne pas ses formes de
-- base (une échelle négative y est ignorée) : la copie emploie des têtes classiques livrées avec le moteur, dont trois
-- sont exactement une sphère, une boîte et un cylindre. Rien à publier, aucun réglage à activer.
local ModelKit = {}
ModelKit.__index = ModelKit

ModelKit.INK = Color3.fromRGB(38, 32, 58)
ModelKit.PAPER = Color3.fromRGB(255, 252, 244)
-- La page de carnet, un peu plus jaune que le papier blanc du monde
ModelKit.PAGE = Color3.fromRGB(255, 238, 196)
-- La rivière, avant et après que son pont a été colorié
ModelKit.RIVER_PAPER = Color3.fromRGB(214, 234, 255)
ModelKit.RIVER = Color3.fromRGB(96, 186, 255)

-- Rouge, bleu, jaune : l'ordre sert de numéro de couleur aux dessins (Drawings, champ `ink`)
ModelKit.PAINTS = {
	Color3.fromRGB(255, 77, 94),
	Color3.fromRGB(48, 128, 255),
	Color3.fromRGB(255, 184, 0),
}
ModelKit.GOLD = Color3.fromRGB(255, 214, 51)

-- Mesh retourné de chaque forme : dimensions et centre d'origine ; `turn` aligne l'axe Y du cylindre sur l'axe X des tubes
local HULLS = {
	ball = { id = "rbxasset://avatar/heads/headL.mesh", size = Vector3.new(1.5, 1.45, 1.45), center = Vector3.zero },
	box = {
		id = "rbxasset://avatar/heads/headB.mesh",
		size = Vector3.new(1.12, 1.1, 1.1),
		center = Vector3.new(0, 0.05, 0),
	},
	tube = {
		id = "rbxasset://avatar/heads/headF.mesh",
		size = Vector3.new(1.25, 1.25, 1.25),
		center = Vector3.new(0, 0.1, 0),
		turn = CFrame.Angles(0, 0, math.pi / 2),
	},
}
-- Un `drum` est un tube ovale. Le cylindre de Roblox reste rond : il lui faut le même mesh que son contour, à l'endroit
HULLS.drum = HULLS.tube

-- Rotations usuelles d'un `tube` : debout (axe Y) et couché vers l'avant (axe Z)
ModelKit.UPRIGHT = CFrame.Angles(0, 0, math.pi / 2)
ModelKit.FORWARD = CFrame.Angles(0, math.pi / 2, 0)

-- Cette méthode permet de commencer un modèle vide lorsqu'on va lui ajouter des volumes ; `anchored` vaut faux pour
-- un objet porté par un personnage.
function ModelKit.new(name: string, anchored: boolean?)
	local model = Instance.new("Model")
	model.Name = name
	return setmetatable({ model = model, pieces = {}, anchored = anchored ~= false }, ModelKit)
end

-- Cette méthode permet de créer une pièce inerte (sans collision ni ombre) lorsqu'on assemble un modèle.
local function rawPart(self, name: string, shape: string, size: Vector3, cframe: CFrame, color: Color3): Part
	local part = Instance.new("Part")
	part.Name = name
	part.Size = size
	part.CFrame = cframe
	part.Color = color
	part.Material = Enum.Material.SmoothPlastic
	part.TopSurface = Enum.SurfaceType.Smooth
	part.BottomSurface = Enum.SurfaceType.Smooth
	part.Anchored = self.anchored
	part.CanCollide = false
	part.CanTouch = false
	part.CanQuery = false
	part.CastShadow = false
	part.Massless = true
	if shape == "tube" then
		part.Shape = Enum.PartType.Cylinder
	elseif shape == "wedge" then
		part.Shape = Enum.PartType.Wedge
	elseif shape == "ball" then
		-- Seul un mesh de sphère peut s'étirer en ellipsoïde
		local mesh = Instance.new("SpecialMesh")
		mesh.MeshType = Enum.MeshType.Sphere
		mesh.Parent = part
	end
	return part
end

-- Cette méthode permet de redimensionner une pièce lorsqu'elle s'écrase, s'étire ou grandit ; un contour change
-- l'échelle de son mesh, une pièce colorée sa taille.
function ModelKit.resize(piece, size: Vector3)
	local hull = piece.hull
	if not hull then
		piece.part.Size = size
		return
	end
	-- `turn` échange les axes X et Y : le mesh du cylindre est debout, le tube est couché
	local fitted = if hull.turn then Vector3.new(size.Y, size.X, size.Z) else size
	local side = if piece.isSolid then 1 else -1
	local scale = Vector3.new(fitted.X / hull.size.X, fitted.Y / hull.size.Y, fitted.Z / hull.size.Z) * side
	piece.mesh.Scale = scale
	piece.mesh.Offset = -(hull.center * scale)
end

-- Cette méthode permet d'habiller une pièce du mesh de sa forme : son contour, retourné, ou le tambour lui-même (`isSolid`).
local function addMesh(
	self,
	name: string,
	shape,
	size: Vector3,
	at: CFrame,
	color: Color3,
	group: string,
	isSolid: boolean?
): Part
	local offset = if shape.turn then at * shape.turn else at
	local extent = if shape.turn then Vector3.new(size.Y, size.X, size.Z) else size
	local part = rawPart(self, name, "box", extent, offset, color)
	local mesh = Instance.new("SpecialMesh")
	mesh.MeshType = Enum.MeshType.FileMesh
	mesh.MeshId = shape.id
	mesh.Parent = part
	local piece =
		{ part = part, offset = offset, size = size, group = group, hull = shape, mesh = mesh, isSolid = isSolid }
	ModelKit.resize(piece, size)
	part.Parent = self.model
	table.insert(self.pieces, piece)
	return part
end

-- Cette méthode permet d'ajouter un volume lorsqu'on dessine un modèle ; champs : shape ("ball", "box", "tube", "drum", ou "wedge" : une
-- cale sans trait, qui monte vers +Z), size, at, color, outline (épaisseur du trait, absente = sans trait), name, group (partie animée), material, transparency,
-- collide, shadow. Renvoie la pièce colorée.
function ModelKit:add(spec): Part
	local at = spec.at or CFrame.new()
	local name = spec.name or "Piece"
	local group = spec.group or "body"
	local part
	if spec.shape == "drum" then
		part = addMesh(self, name, HULLS.drum, spec.size, at, spec.color, group, true)
	else
		part = rawPart(self, name, spec.shape, spec.size, at, spec.color)
		part.Parent = self.model
		table.insert(self.pieces, { part = part, offset = at, size = spec.size, group = group })
	end
	part.Material = spec.material or Enum.Material.SmoothPlastic
	part.Transparency = spec.transparency or 0
	part.CanCollide = spec.collide == true
	part.CanQuery = spec.collide == true
	part.CastShadow = spec.shadow == true

	if spec.outline then
		local size = spec.size + Vector3.new(1, 1, 1) * (spec.outline * 2)
		addMesh(self, name .. "Line", HULLS[spec.shape], size, at, spec.lineColor or ModelKit.INK, group)
	end
	return part
end

-- Cette méthode permet de cerner d'un seul trait plusieurs volumes collés (les étages d'un immeuble) : `size` et `at` les englobent tous.
function ModelKit:edge(shape: string, size: Vector3, at: CFrame, width: number, color: Color3?)
	addMesh(self, "Edge", HULLS[shape], size + Vector3.one * (width * 2), at, color or ModelKit.INK, "body")
end

-- Cette méthode permet de créer une pastille d'ombre à poser sous un personnage : les ombres du moteur sont coupées,
-- 3 à 5 % de la cadence (à la limite du bruit de mesure), pour un style qui vit d'aplats.
function ModelKit.blob(diameter: number): Part
	local part = Instance.new("Part")
	part.Name = "Blob"
	part.Shape = Enum.PartType.Cylinder
	part.Size = Vector3.new(0.05, diameter, diameter)
	part.Color = ModelKit.INK
	part.Transparency = 0.78
	part.Material = Enum.Material.SmoothPlastic
	part.Anchored = true
	part.CanCollide = false
	part.CanTouch = false
	part.CanQuery = false
	part.CastShadow = false
	return part
end

-- Cette méthode permet de souder toutes les pièces à une racine invisible lorsque le modèle est porté par un personnage.
function ModelKit:weld(): Part
	local root = rawPart(self, "Root", "box", Vector3.new(0.2, 0.2, 0.2), CFrame.new(), ModelKit.INK)
	root.Transparency = 1
	root.Parent = self.model
	for _, piece in self.pieces do
		local weld = Instance.new("Weld")
		weld.Part0 = root
		weld.Part1 = piece.part
		weld.C0 = piece.offset
		weld.Parent = piece.part
		piece.weld = weld
	end
	self.model.PrimaryPart = root
	return root
end

return ModelKit
