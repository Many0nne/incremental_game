-- Volumes : un dessin fini se décolle de la page, prend de l'épaisseur, se lève sur ses petites jambes, puis éclate ou
-- s'envole. L'épaisseur est une pile de découpes de son image, sombres au milieu, comme un jouet en mousse. Un mesh gonflé
-- serait plus rond, mais EditableMesh demande un réglage de sécurité de l'expérience (voir docs/design/prototype.md).
-- Un volume près de la caméra rapetisse, et s'écarte du joueur s'il passe devant lui (voir Framing).
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Art = require(Shared:WaitForChild("Art"))
local Coverage = require(Shared:WaitForChild("Coverage"))
local Framing = require(Shared:WaitForChild("Framing"))
local ModelKit = require(Shared:WaitForChild("ModelKit"))
local Paper = require(Shared:WaitForChild("Paper"))

local PuffView = {}

-- Découpes empilées : assez serrées pour ne pas voir le jour entre elles de trois quarts
local LAYERS = 11

local folder = Instance.new("Folder")
folder.Name = "Puffs"
folder.Parent = workspace

-- Couleur de la tranche : multiplie celle de l'image
local EDGE = Color3.fromRGB(112, 100, 140)

local puffs = {}
local pool: { [string]: { { BasePart } } } = {}
local clock = 0

-- Cette méthode permet de découper les couches d'un dessin : l'image nette devant, la tranche assombrie derrière. Une pile
-- rendue par un dessin précédent ressert. Seule la face avant existe : un volume regarde toujours la caméra.
local function takeLayers(name: string): { BasePart }
	local free = pool[name]
	if free and #free > 0 then
		local layers = table.remove(free) :: { BasePart }
		for _, layer in layers do
			layer.Parent = folder
		end
		return layers
	end
	local layers = {}
	local pixels = Art.size(name)
	for index = 1, LAYERS do
		local part = Paper.part("Layer", Vector3.new(1, 1, 0.05))
		local canvas = Paper.canvas(part, Enum.NormalId.Front, pixels.X / 50, pixels.Y / 50)
		local image = Paper.image(canvas, name, 1)
		image.ImageColor3 = if index > 1 then EDGE else Color3.new(1, 1, 1)
		part.Parent = folder
		layers[index] = part
	end
	return layers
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
-- `flyTo` (altitude où il reste flotter pendant `hold`), `noLegs` (sans jambes), `onBurst` (appelée quand il éclate).
function PuffView.rise(name: string, options)
	local limbs = if options.flyTo or options.noLegs then {} else addLimbs(options.width, options.height)
	for _, limb in limbs do
		limb.kit.model.Parent = folder
	end
	table.insert(puffs, {
		name = name,
		layers = takeLayers(name),
		limbs = limbs,
		options = options,
		age = 0,
		depth = math.min(options.width, options.height) * 0.2,
		-- Surface vraiment dessinée : c'est elle qui cache l'écran, pas le carré de l'image
		area = options.width * options.height * Coverage.solid(name),
	})
end

-- Cette méthode permet de placer un volume selon son âge : couché et plat, puis debout et gonflé, avec un rebond.
local function pose(puff, view)
	local options, camera = puff.options, view.at
	local rise = math.clamp(puff.age / 0.38, 0, 1)
	local eased = 1 - (1 - rise) ^ 3
	local bounce = 1 + 0.28 * math.sin(math.min(puff.age / 0.38, 1.6) * math.pi) * math.max(1 - puff.age * 0.9, 0)
	local joy = math.sin(puff.age * 13) * math.min(puff.age, 0.4) * 0.35

	local lift = math.abs(math.sin(puff.age * 6.5)) * 1.1 * eased
	if options.flyTo then
		local climb = math.clamp((puff.age - 0.2) / 0.9, 0, 1)
		lift = options.flyTo * climb * climb * (3 - 2 * climb) + math.sin(clock * 2) * 0.5
	end
	-- À sa taille sur la page, il prend en se levant celle que permet la caméra
	local settled = math.min(puff.age / 0.15, 1)
	local foot = options.at + Vector3.new(0, lift, 0)
	local fit = 1 + (Framing.fit(view, foot, puff.area, options.height) - 1) * settled
	local height, width = options.height * fit, options.width * fit
	-- Sa danse le fait pencher : la marge en tient compte
	local aside, side = Framing.aside(view, foot, width * 0.5 + height * 0.14, puff.side)
	puff.side = side
	local legs = if options.flyTo then 0 elseif options.noLegs then 1.5 * eased else height * 0.2 * eased
	-- Tourné vers la caméra depuis là où il est vraiment : de biais, sa tranche sombre le ferait paraître énorme
	local at = foot + aside * settled + Vector3.new(0, legs, 0)
	local look = Vector3.new(camera.X - at.X, 0, camera.Z - at.Z)
	local yaw = if look.Magnitude > 0.1 then CFrame.lookAt(Vector3.zero, look) else CFrame.new()
	local base = CFrame.new(at) * yaw
	-- Couché : dos au sol, tête au nord ; debout : face à la caméra
	local tilt = CFrame.Angles(math.rad(90) * (1 - eased), 0, joy)
	local tall, wide = height * bounce, width / math.sqrt(bounce)
	local middle = base * tilt * CFrame.new(0, tall * 0.5 * eased, 0)
	puff.center = middle.Position
	for index, layer in puff.layers do
		local along = (index - 1) / (LAYERS - 1) - 0.5
		-- Le milieu est un peu plus large que les faces : la silhouette s'arrondit
		local swell = 1 + 0.035 * (1 - (along * 2) ^ 2)
		layer.Size = Vector3.new(wide * swell, tall * swell, 0.05)
		layer.CFrame = middle * CFrame.new(0, 0, along * puff.depth * fit * eased)
	end

	for _, limb in puff.limbs do
		local swing = math.sin(puff.age * 13 + limb.side) * 0.25
		local hip = base * CFrame.new(limb.x * fit, height * 0.12 * eased, 0) * CFrame.Angles(swing, 0, 0)
		local length = height * 0.28
		local leg, shoe = limb.kit.pieces[1], limb.kit.pieces[2]
		ModelKit.resize(leg, leg.size * fit)
		ModelKit.resize(shoe, shoe.size * fit)
		leg.part.CFrame = hip * CFrame.new(0, -length * 0.5 + 0.2 * fit, 0) * ModelKit.UPRIGHT
		shoe.part.CFrame = hip * CFrame.new(0, -length + 0.4 * fit, -0.3 * fit)
	end
end

-- Cette méthode permet de retirer un volume lorsqu'il éclate ou que la page tourne.
local function destroy(puff)
	pool[puff.name] = pool[puff.name] or {}
	table.insert(pool[puff.name], puff.layers)
	for _, layer in puff.layers do
		layer.Parent = nil
	end
	for _, limb in puff.limbs do
		limb.kit.model:Destroy()
	end
end

-- Cette méthode permet d'animer tous les volumes à chaque image ; `view` : la caméra et le joueur (voir Framing).
function PuffView.step(dt: number, view)
	clock += dt
	for index = #puffs, 1, -1 do
		local puff = puffs[index]
		puff.age += dt
		if puff.age >= puff.options.hold then
			local at = puff.center or puff.options.at
			destroy(puff)
			table.remove(puffs, index)
			if puff.options.onBurst then
				puff.options.onBurst(at)
			end
		else
			pose(puff, view)
		end
	end
end

return PuffView
