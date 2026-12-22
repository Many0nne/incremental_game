-- Affichage des fleurs du joueur : esquisse, coloriage par pétales, brillance de la peinture fraîche, éclatement, repousse.
-- L'état vient du serveur (canal Cells) ; ce module ne décide de rien.
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Balance = require(Shared:WaitForChild("Balance"))
local Grid = require(Shared:WaitForChild("Grid"))
local Layout = require(Shared:WaitForChild("Layout"))
local ModelKit = require(Shared:WaitForChild("ModelKit"))
local FlowerModel = require(Shared:WaitForChild("Models"):WaitForChild("FlowerModel"))

local UPRIGHT = ModelKit.UPRIGHT
local DRAW_SECONDS, BUMP_SECONDS, POP_SECONDS = 0.55, 0.28, 0.2

local FieldView = { cells = {} }

local folder = Instance.new("Folder")
folder.Name = "Flowers"
folder.Parent = workspace

-- Fleurs dont l'image change en ce moment : les seules recalculées à chaque image
local active: { [number]: boolean } = {}
local clock = 0

-- Cette méthode permet de créer un disque lumineux ou une tache lorsqu'une fleur en a besoin.
local function groundDisc(name: string, color: Color3, material: Enum.Material): Part
	local part = Instance.new("Part")
	part.Name = name
	part.Shape = Enum.PartType.Cylinder
	part.Color = color
	part.Material = material
	part.Anchored = true
	part.CanCollide = false
	part.CanTouch = false
	part.CanQuery = false
	part.CastShadow = false
	return part
end

-- Cette méthode permet de connaître le centre d'une fleur au sol lorsqu'un effet doit partir de là.
function FieldView.position(index: number): Vector3
	local x, z = Grid.position(Balance.field, index)
	return Vector3.new(x, Layout.FIELD_Y, z)
end

-- Cette méthode permet de savoir si une fleur brille lorsqu'un gribouillis s'élance vers elle.
function FieldView.isFresh(index: number): boolean
	local cell = FieldView.cells[index]
	return cell ~= nil and cell.fresh
end

-- Cette méthode permet de connaître la couleur d'une fleur lorsque son encre part dans les bocaux.
function FieldView.color(index: number): Color3
	return FieldView.cells[index].color
end

-- Cette méthode permet de préparer une case vide lorsque le champ s'affiche pour la première fois. Les couleurs sont
-- groupées en massifs (bruit), pour que le champ se lise de loin.
local function newCell(index: number)
	local x, z = Grid.position(Balance.field, index)
	local noise = math.noise(x * 0.035 + 11.3, z * 0.035 + 4.7) + math.noise(x * 0.4, z * 0.4, 9) * 0.22
	local paint = if noise < -0.12 then 1 elseif noise < 0.16 then 2 else 3
	return {
		index = index,
		x = x,
		z = z,
		base = CFrame.new(x, Layout.FIELD_Y, z) * CFrame.Angles(0, index * 2.399, 0),
		color = ModelKit.PAINTS[paint],
		models = {},
		alive = false,
		fresh = false,
		painted = 0,
		drawnAt = -1,
		bumpAt = -1,
		popAt = -1,
	}
end

-- Cette méthode permet de choisir le dessin d'une fleur selon son nombre de couches lorsqu'elle (re)pousse ; les dessins
-- déjà construits resservent.
local function useModel(cell, layers: number)
	local model = cell.models[layers]
	if not model then
		local holder = Instance.new("Folder")
		holder.Name = `Flower{cell.index}`
		model = { holder = holder, pieces = FlowerModel.build(layers, holder), shape = FlowerModel.SHAPES[layers] }
		cell.models[layers] = model
	end
	if cell.model and cell.model ~= model then
		cell.model.holder.Parent = nil
	end
	cell.model = model
	cell.layers = layers
end

-- Cette méthode permet de colorier les pétales déjà peints et de dorer le trait d'une fleur fraîche lorsque son état change.
local function recolor(cell)
	for _, piece in cell.model.pieces do
		local part = piece.part
		if piece.line then
			part.Color = if cell.fresh then ModelKit.GOLD else cell.color
			part.Material = if cell.fresh then Enum.Material.Neon else Enum.Material.SmoothPlastic
		elseif piece.coat == 0 then
			part.Color = if cell.fresh then ModelKit.GOLD else FlowerModel.BLANK
		else
			part.Color = if piece.coat <= cell.painted then cell.color else FlowerModel.BLANK
		end
	end
end

-- Cette méthode permet de placer tous les disques d'une fleur lorsque sa taille ou sa hauteur change ;
-- `growth` (0 à 1) fait apparaître le trait, puis les couches l'une après l'autre, comme tracés à la main.
local function place(cell, scale: number, lift: number, growth: number?)
	local base = cell.base + Vector3.new(0, lift, 0)
	for _, piece in cell.model.pieces do
		local own = scale
		if growth then
			local start = if piece.line then 0 else 0.15 + piece.coat / cell.layers * 0.45
			local t = math.clamp((growth - start) / 0.4, 0, 1)
			own *= math.max(t * (1 + 0.5 * math.sin(t * math.pi)), 0.03)
		end
		local offset = piece.offset
		piece.part.Size = piece.size * own
		piece.part.CFrame = base * CFrame.new(offset.Position * own) * offset.Rotation
	end
end

-- Cette méthode permet d'allumer ou d'éteindre le halo d'une fleur fraîche lorsque son état change.
local function setGlow(cell, on: boolean)
	if on and not cell.glow then
		cell.glow = groundDisc("Glow", ModelKit.GOLD, Enum.Material.Neon)
		cell.glow.Parent = folder
	elseif not on and cell.glow then
		cell.glow:Destroy()
		cell.glow = nil
	end
end

-- Cette méthode permet de laisser une tache de couleur sur la feuille lorsqu'une fleur éclate : la trace du joueur.
local function setStain(cell, on: boolean)
	if on and not cell.stain then
		cell.stain =
			groundDisc("Stain", cell.color:Lerp(Color3.fromRGB(205, 213, 244), 0.35), Enum.Material.SmoothPlastic)
		local radius = cell.model.shape.radius * 1.15
		cell.stain.Size = Vector3.new(0.06, radius * 2, radius * 2)
		cell.stain.CFrame = CFrame.new(cell.x, Layout.FIELD_Y + 0.03, cell.z) * UPRIGHT
		cell.stain.Parent = folder
	elseif not on and cell.stain then
		cell.stain:Destroy()
		cell.stain = nil
	end
end

-- Cette méthode permet de préparer les modèles de fleurs avant de demander le champ au serveur (cède).
function FieldView.prepare()
	FlowerModel.prepare()
end

-- Cette méthode permet d'appliquer les fleurs reçues du serveur : { numéro, vivante, couches, peintes, fraîche }.
function FieldView.apply(list)
	for _, data in list do
		local index, alive, layers, painted, fresh = data[1], data[2], data[3], data[4], data[5]
		local cell = FieldView.cells[index]
		if not cell then
			cell = newCell(index)
			FieldView.cells[index] = cell
		end
		if alive then
			if not cell.alive or cell.layers ~= layers then
				useModel(cell, layers)
				cell.drawnAt = clock
				cell.popAt = -1
				setStain(cell, false)
				place(cell, 1, 0, 0)
				cell.model.holder.Parent = folder
			elseif painted > cell.painted then
				cell.bumpAt = clock
			end
			cell.alive, cell.painted, cell.fresh = true, painted, fresh
			recolor(cell)
			setGlow(cell, fresh)
		elseif cell.alive then
			cell.alive, cell.painted, cell.fresh = false, cell.layers, false
			recolor(cell)
			setGlow(cell, false)
			setStain(cell, true)
			cell.popAt = clock
		end
		active[index] = true
	end
end

-- Cette méthode permet d'animer les fleurs qui bougent (dessin, coup reçu, halo, éclatement) à chaque image.
function FieldView.step(dt: number)
	clock += dt
	for index in active do
		local cell = FieldView.cells[index]
		local busy = false
		if cell.popAt >= 0 then
			local t = (clock - cell.popAt) / POP_SECONDS
			if t < 1 then
				place(cell, 1 + 0.4 * t, 1.2 * t)
				busy = true
			else
				cell.model.holder.Parent = nil
				cell.popAt = -1
			end
		elseif cell.alive then
			local drawn = (clock - cell.drawnAt) / DRAW_SECONDS
			local bump = (clock - cell.bumpAt) / BUMP_SECONDS
			if drawn < 1 then
				place(cell, 1, 0, drawn)
				busy = true
			elseif cell.bumpAt >= 0 then
				busy = bump < 1
				if not busy then
					cell.bumpAt = -1
				end
				place(cell, if busy then 1 + 0.2 * math.sin(bump * math.pi) else 1, 0)
			elseif cell.drawnAt >= 0 then
				place(cell, 1, 0)
				cell.drawnAt = -1
			end
			if cell.glow then
				local wave = 0.5 + 0.5 * math.sin(clock * 9 + index)
				local diameter = (cell.model.shape.radius + 0.55 + wave * 0.35) * 2
				cell.glow.Size = Vector3.new(0.05, diameter, diameter)
				cell.glow.CFrame = CFrame.new(cell.x, Layout.FIELD_Y + 0.05, cell.z) * UPRIGHT
				cell.glow.Transparency = 0.15 + wave * 0.4
				busy = true
			end
		end
		if not busy then
			active[index] = nil
		end
	end
end

return FieldView
