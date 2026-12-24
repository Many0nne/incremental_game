-- Ce que voit la caméra du joueur dans le monde entier : le décor commun (Built), celui que bâtit le client, colorié ou non, et les images dressées,
-- tournées vers elle comme en jeu (CardView, PropView). Figées, elles laissaient croire visible ce qu'un arbre cachait.
local roblox = require("@lune/roblox")

local Built = require("./Built")
local Client = require("./Client")
local Stage = require("./Stage")

local V = roblox.Vector3.new

local Sight = {}

-- La caméra du joueur : derrière lui, au-dessus de son sol, à la distance d'origine
Sight.BACK, Sight.UP = 24.5, 16.5

-- Décors du client bâtis avec les vraies classes de Roblox, et ceux qui demandent la scène imitée (dégradés, rayons)
local REAL = { "QuayView", "PigeonCorner", "WallView", "DispenserView", "WorkshopView", "SlingView" }
local STAGED = { "SluiceView", "SiloView", "SketCorner" }
-- Un personnage : assez pour le plus large d'entre eux
local BODY = V(7, 8, 0.05)

-- Cette méthode permet de savoir si une pièce se voit : pleine, ou transparente mais imprimée d'une image.
local function isDrawn(part: any): boolean
	if part.Transparency < 1 then
		return true
	end
	for _, child in part:GetChildren() do
		if child.ClassName == "Decal" or child.ClassName == "Texture" or child.ClassName == "SurfaceGui" then
			return true
		end
	end
	return false
end

-- Cette méthode permet de relever le décor à regarder ; renvoie de quoi interroger `Sight.between`, avec le dossier et le chargeur du décor commun.
-- `deep` : le chiffre à donner à la porte de The Deep End (Built.world).
function Sight.survey(deep: number?)
	local loader, folder = Built.world(deep)
	local Art = loader:require("src/shared/Art")
	local CardModel = loader:require("src/shared/Models/CardModel")
	local Layout = loader:require("src/shared/Layout")
	local pieces = {}

	-- Cette méthode permet d'ajouter une boîte ; `low`, `high` : ses coins dans son repère. `turn` : son angle au repos si elle pivote. `isOneSided` : de
	-- dos, elle ne cache rien.
	local function add(name: string, at: any, low: any, high: any, turn: number?, isOneSided: boolean?)
		local reach = math.max(low.Magnitude, high.Magnitude)
		table.insert(pieces, {
			name = name,
			at = at.Position,
			x = at.X,
			y = at.Y,
			z = at.Z,
			inverse = at:Inverse(),
			low = low,
			high = high,
			reach = reach,
			turn = turn,
			isOneSided = isOneSided,
		})
	end

	-- Cette méthode permet d'ajouter une image dressée, sans ses marges vides ; `at` : son milieu.
	local function addImage(image: string, at: any, wide: number, tall: number, turn: number?, isOneSided: boolean?)
		local box = Art.box(image)
		local low = V((box.x - 0.5) * wide, (0.5 - box.y - box.height) * tall, -0.03)
		local high = V((box.x + box.width - 0.5) * wide, (0.5 - box.y) * tall, 0.03)
		add(image, at, low, high, turn, isOneSided)
	end

	-- Cette méthode permet d'ajouter tout ce qui se voit dans un dossier.
	local function addAll(root: any)
		for _, part in root:GetDescendants() do
			if not part:IsA("BasePart") or part.ClassName == "Terrain" or not isDrawn(part) then
				continue
			end
			local decals, faces = {}, {}
			for _, child in part:GetChildren() do
				if child.ClassName == "Decal" then
					table.insert(decals, child.Name)
					faces[string.match(tostring(child.Face), "%a+$")] = true
				end
			end
			if part.Name == "Card" and #decals > 0 then
				local turn = part:GetAttribute(CardModel.TURN)
				local at = if turn then roblox.CFrame.new(part.CFrame.Position) else part.CFrame
				addImage(decals[1], at, part.Size.X, part.Size.Y, turn and math.rad(turn), not faces.Front)
			else
				add(`{part.Parent.Name}/{part.Name}`, part.CFrame, part.Size / -2, part.Size / 2)
			end
		end
	end

	addAll(folder)
	local client, workspace = Client.world({ Client.newPlayer(1, "Lina", { Workshop = 3 }) })
	local zone = client:require("src/shared/Zones").BY_ID.deep
	zone.need = deep or zone.need
	for _, name in REAL do
		client:require("src/client/" .. name).start(function() end)
	end
	addAll(workspace)
	-- Avant et après leurs couleurs : une silhouette de papier, puis un volume. Les deux comptent
	for _, isColored in { false, true } do
		local stage = Stage.new({ PagesTurned = 0, Ink = 0 }, 1280, 720, { "Audio", "Effects", "TroopView" }) :: any
		stage.loader.globals.ColorSequence = (roblox :: any).ColorSequence
		local SceneryView = stage.loader:require("src/client/SceneryView")
		SceneryView.start()
		if isColored then
			local done = {}
			for index in Layout.SCENERY do
				table.insert(done, { index, 1 })
			end
			SceneryView.apply(done, true)
			for _ = 1, 3 do
				SceneryView.step(1, nil, 0)
			end
		else
			for _, name in STAGED do
				stage.loader:require("src/client/" .. name).start()
			end
		end
		addAll(stage.world)
	end
	-- Les découpes du client, posées comme le fait PropView
	for _, spot in Layout.PROPS do
		local image = "ambiance/" .. spot.image
		local wide = Art.size(image).X / 64 * spot.scale
		local tall, lift = CardModel.measure(image, wide)
		local foot = V(spot.x, (spot.y or Layout.floorAt(spot.x, spot.z)) + lift, spot.z)
		addImage(image, roblox.CFrame.new(foot), wide, tall, math.rad(spot.turn))
	end
	for id, spot in Layout.CHARACTERS do
		local at = roblox.CFrame.new(spot.x, Layout.floorAt(spot.x, spot.z) + BODY.Y / 2, spot.z)
		add("personnage/" .. id, at, BODY / -2, BODY / 2, 0)
	end
	return { pieces = pieces, swivel = loader:require("src/shared/Framing").swivel }, folder, loader
end

-- Cette méthode permet de trouver ce qui coupe la vue de `eye`, tournée vers `focus`, jusqu'au point `to` : les noms, sans doublon.
function Sight.between(sight, eye: any, focus: any, to: any): { string }
	local camera = { Position = eye, LookVector = (focus - eye).Unit }
	local way = to - eye
	local long, seen, names = way.Magnitude, {}, {}
	-- En nombres : les vecteurs de Lune sont lents, et presque tout s'écarte ici
	local x, y, z = eye.X, eye.Y, eye.Z
	local wayX, wayY, wayZ = way.X / long, way.Y / long, way.Z / long
	for _, piece in sight.pieces do
		-- D'abord grossièrement : assez près du rayon ?
		local gapX, gapY, gapZ = piece.x - x, piece.y - y, piece.z - z
		local along = math.clamp(gapX * wayX + gapY * wayY + gapZ * wayZ, 0, long)
		gapX, gapY, gapZ = gapX - wayX * along, gapY - wayY * along, gapZ - wayZ * along
		if gapX * gapX + gapY * gapY + gapZ * gapZ > piece.reach * piece.reach or seen[piece.name] then
			continue
		end
		local inverse = piece.inverse
		if piece.turn then
			local turn = sight.swivel(camera, piece.at, piece.turn, nil, 1)
			inverse = (roblox.CFrame.new(piece.at) * roblox.CFrame.Angles(0, turn, 0)):Inverse()
		end
		local a, b = inverse * eye, inverse * to
		if piece.isOneSided and a.Z < 0 then
			continue
		end
		local first, last = 0, 1
		for _, axis in { "X", "Y", "Z" } do
			local start, step = (a :: any)[axis], (b :: any)[axis] - (a :: any)[axis]
			local low, high = piece.low[axis], piece.high[axis]
			if math.abs(step) < 1e-9 then
				last = if start < low or start > high then -1 else last
			else
				local one, two = (low - start) / step, (high - start) / step
				first, last = math.max(first, math.min(one, two)), math.min(last, math.max(one, two))
			end
		end
		if first <= last then
			seen[piece.name] = true
			table.insert(names, piece.name)
		end
	end
	return names
end

return Sight
