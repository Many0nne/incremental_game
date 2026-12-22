-- Volumes : un dessin fini gonfle comme un ballon, se lève sur ses petites jambes, puis éclate ou s'envole. La forme est
-- calculée une fois par dessin à partir du relief de Puffs.luau, puis clonée ; son image est celle du dessin peint.
local AssetService = game:GetService("AssetService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Art = require(Shared:WaitForChild("Art"))
local ModelKit = require(Shared:WaitForChild("ModelKit"))
local Paper = require(Shared:WaitForChild("Paper"))
local Puffs = require(Shared:WaitForChild("Puffs"))

local PuffView = {}

local folder = Instance.new("Folder")
folder.Name = "Puffs"
folder.Parent = workspace

local templates: { [string]: BasePart } = {}
local puffs = {}
local clock = 0

-- Cette méthode permet de construire la forme gonflée d'un dessin : une grille devant, la même derrière, relevées par le
-- relief et cousues au bord. Profondeur 1 : c'est la taille de la pièce qui donne l'épaisseur.
local function buildMesh(name: string): BasePart
	local relief = Puffs[name]
	local mesh = AssetService:CreateEditableMesh()
	local columns, rows = relief.columns, relief.rows
	-- Cette méthode permet de lire une donnée d'un nœud de la grille, de 0 à 74.
	local function read(data: string, column: number, row: number): number
		return string.byte(data, row * (columns + 1) + column + 1) - 48
	end
	-- Cette méthode permet de lire le relief (0 à 1) d'un nœud de la grille.
	local function height(column: number, row: number): number
		return read(relief.heights, column, row) / 74
	end
	for _, side in { -1, 1 } do
		local vertices, uvs = {}, {}
		for row = 0, rows do
			for column = 0, columns do
				-- Les nœuds voisins du dessin sont tirés sur son contour (décalage en mailles, voir tools/art/import.mjs)
				local u = (column + (read(relief.shiftX, column, row) - 37) / 23) / columns
				local v = (row + (read(relief.shiftY, column, row) - 37) / 23) / rows
				-- Vue de face (vers -Z), la droite de l'image est du côté des X négatifs
				local at = Vector3.new(0.5 - u, 0.5 - v, side * 0.5 * height(column, row))
				table.insert(vertices, mesh:AddVertex(at))
				table.insert(uvs, mesh:AddUV(Vector2.new(u, v)))
			end
		end
		for row = 0, rows - 1 do
			for column = 0, columns - 1 do
				local a = row * (columns + 1) + column + 1
				local b, c, d = a + 1, a + columns + 2, a + columns + 1
				-- Une maille entièrement hors du dessin n'existe pas
				local filled = height(column, row)
					+ height(column + 1, row)
					+ height(column, row + 1)
					+ height(column + 1, row + 1)
				if filled > 0 then
					for _, corners in { { a, b, c }, { a, c, d } } do
						if side > 0 then
							corners[2], corners[3] = corners[3], corners[2]
						end
						local face = mesh:AddTriangle(vertices[corners[1]], vertices[corners[2]], vertices[corners[3]])
						mesh:SetFaceUVs(face, { uvs[corners[1]], uvs[corners[2]], uvs[corners[3]] })
					end
				end
			end
		end
	end
	local part = AssetService:CreateMeshPartAsync(Content.fromObject(mesh), {
		CollisionFidelity = Enum.CollisionFidelity.Box,
	})
	part.TextureContent = Content.fromUri(Art.id(name))
	-- Ce que l'image laisse transparent, au ras du contour, prend la couleur du feutre
	part.Color = ModelKit.INK
	return part
end

-- Cette méthode permet de remplacer la forme gonflée par une pile d'images lorsque le moteur refuse les meshes
-- calculés (réglage « Allow Mesh / Image APIs » coupé dans une expérience publiée).
local function buildStack(name: string): BasePart
	local part = Paper.part("Stack", Vector3.one)
	for _, face in { Enum.NormalId.Front, Enum.NormalId.Back } do
		local decal = Instance.new("Decal")
		decal.Face = face
		decal.ColorMapContent = Content.fromUri(Art.id(name))
		decal.Parent = part
	end
	return part
end

-- Cette méthode permet de préparer un volume avant d'en avoir besoin (cède) : le premier dessin fini ne doit pas saccader.
function PuffView.prepare(names: { string })
	for _, name in names do
		if not templates[name] then
			local ok, result = pcall(buildMesh, name)
			if not ok then
				warn(`[PuffView] {name} : {result}`)
			end
			local part = if ok then result else buildStack(name)
			part.Name = name
			part.Anchored = true
			part.CanCollide = false
			part.CanTouch = false
			part.CanQuery = false
			part.CastShadow = false
			part.Material = Enum.Material.SmoothPlastic
			templates[name] = part
		end
	end
end

-- Cette méthode permet d'ajouter jambes et bras au feutre lorsqu'un dessin se lève ; `width`, `height` : sa taille.
local function addLimbs(width: number, height: number)
	local limbs = {}
	local thick = math.clamp(height * 0.045, 0.35, 0.9)
	for _, side in { -1, 1 } do
		local leg = ModelKit.new("Limb")
		leg:add({ shape = "tube", size = Vector3.new(height * 0.28, thick, thick), color = ModelKit.INK, name = "Leg" })
		leg:add({
			shape = "ball",
			size = Vector3.new(thick * 2, thick * 1.2, thick * 3),
			color = ModelKit.INK,
			name = "Shoe",
		})
		table.insert(limbs, { kit = leg, side = side, x = side * width * 0.13 })
	end
	return limbs
end

-- Cette méthode permet de faire se lever un dessin fini. Options : `at` (sol), `width`, `height`, `hold` (secondes debout),
-- `flyTo` (altitude où il reste flotter pendant `hold`), `onBurst` (appelée quand il éclate).
function PuffView.rise(name: string, options)
	local template = templates[name]
	if not template then
		if options.onBurst then
			options.onBurst(options.at)
		end
		return
	end
	local part = template:Clone()
	part.Parent = folder
	local limbs = if options.flyTo then {} else addLimbs(options.width, options.height)
	for _, limb in limbs do
		limb.kit.model.Parent = folder
	end
	table.insert(puffs, {
		part = part,
		limbs = limbs,
		options = options,
		age = 0,
		depth = math.min(options.width, options.height) * 0.5,
	})
end

-- Cette méthode permet de placer un volume selon son âge : couché et plat, puis debout et gonflé, avec un rebond.
local function pose(puff, camera: Vector3)
	local options = puff.options
	local rise = math.clamp(puff.age / 0.38, 0, 1)
	local eased = 1 - (1 - rise) ^ 3
	local bounce = 1 + 0.28 * math.sin(math.min(puff.age / 0.38, 1.6) * math.pi) * math.max(1 - puff.age * 0.9, 0)
	local joy = math.sin(puff.age * 13) * math.min(puff.age, 0.4) * 0.35

	local look = Vector3.new(camera.X - options.at.X, 0, camera.Z - options.at.Z)
	local yaw = if look.Magnitude > 0.1 then CFrame.lookAt(Vector3.zero, look) else CFrame.new()
	local legs = if options.flyTo then 0 else options.height * 0.2 * eased
	local lift = math.abs(math.sin(puff.age * 6.5)) * 1.1 * eased
	if options.flyTo then
		local climb = math.clamp((puff.age - 0.2) / 0.9, 0, 1)
		lift = options.flyTo * climb * climb * (3 - 2 * climb) + math.sin(clock * 2) * 0.5
	end
	local base = CFrame.new(options.at + Vector3.new(0, legs + lift, 0)) * yaw
	-- Couché : dos au sol, tête au nord ; debout : face à la caméra
	local tilt = CFrame.Angles(math.rad(90) * (1 - eased), 0, joy)
	local tall, wide = options.height * bounce, options.width / math.sqrt(bounce)
	puff.part.Size = Vector3.new(wide, tall, math.max(puff.depth * eased, 0.1))
	puff.part.CFrame = base * tilt * CFrame.new(0, tall * 0.5 * eased, 0)

	for _, limb in puff.limbs do
		local swing = math.sin(puff.age * 13 + limb.side) * 0.25
		local hip = base * CFrame.new(limb.x, options.height * 0.12 * eased, 0) * CFrame.Angles(swing, 0, 0)
		local length = options.height * 0.28
		limb.kit.pieces[1].part.CFrame = hip * CFrame.new(0, -length * 0.5 + 0.2, 0) * ModelKit.UPRIGHT
		limb.kit.pieces[2].part.CFrame = hip * CFrame.new(0, -length + 0.4, -0.3)
	end
end

-- Cette méthode permet de retirer un volume lorsqu'il éclate ou que la page tourne.
local function destroy(puff)
	puff.part:Destroy()
	for _, limb in puff.limbs do
		limb.kit.model:Destroy()
	end
end

-- Cette méthode permet d'animer tous les volumes à chaque image.
function PuffView.step(dt: number)
	clock += dt
	local camera = workspace.CurrentCamera.CFrame.Position
	for index = #puffs, 1, -1 do
		local puff = puffs[index]
		puff.age += dt
		if puff.age >= puff.options.hold then
			local at = puff.part.Position
			destroy(puff)
			table.remove(puffs, index)
			if puff.options.onBurst then
				puff.options.onBurst(at)
			end
		else
			pose(puff, camera)
		end
	end
end

return PuffView
