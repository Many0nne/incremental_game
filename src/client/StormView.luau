-- Le nuage d'orage du ciel : Big Grumble, face à la caméra, et la pluie qui tombe sur la route qu'il abîme. Il guette ; quand un joueur vient vers lui sur
-- la route, ou passe dessous, il tonne. Il se voit de loin, et son disque dit jusqu'où il pleut. Rien n'y clignote. Où il est : shared/Sky ; ce qu'il fait : Road.weather.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Balance = require(Shared:WaitForChild("Balance"))
local Layout = require(Shared:WaitForChild("Layout"))
local CardModel = require(Shared:WaitForChild("Models"):WaitForChild("CardModel"))
local ModelKit = require(Shared:WaitForChild("ModelKit"))
local Paper = require(Shared:WaitForChild("Paper"))
local Sky = require(Shared:WaitForChild("Sky"))

local StormView = {
	-- Big Grumble en visite (client/GrumbleView) : `isAway`, le nuage a quitté la route, mais il y pleut encore ; `isDry`, il n'y pleut plus
	isAway = false,
	isDry = false,
	-- Pour les essais : sa taille et sa hauteur
	SIZE = { wide = 31, tall = 20.2, high = 37.6 },
}

local RADIUS = Balance.road.storm.radius
-- Son image : largeur, hauteur, et milieu au-dessus de la route. En approchant, ses yeux et sa bouche passent sous la barre du haut de l'écran (CloudCity.spec) ;
-- plus grand et plus haut, on n'en voyait que le menton
local WIDE, TALL, HIGH = StormView.SIZE.wide, StormView.SIZE.tall, StormView.SIZE.high
-- La caméra passe dessous et derrière lui : il s'efface entre ces deux distances, sans quoi il remplirait l'écran
local FADE_FAR, FADE_NEAR = 34, 20
-- D'où tombe la pluie, et à quelle profondeur est son disque, juste sous la route
local RAIN_TOP, LOW = 32, 1.6
local DARK, RAIN = Color3.fromRGB(70, 74, 104), Color3.fromRGB(134, 178, 255)
-- Traits de pluie, leur longueur, et leur chute en studs par seconde
local DROPS, LONG, FALL = 22, 7, 60
-- Aucun trait à moins de tant de studs de la caméra : de si près, il barrerait l'écran
local CLOSE = 22
-- Juste dessous, on ne le voit plus : il est plus haut que l'écran. Il se fâche donc dès qu'un joueur, sur la route, est à tant de studs de lui
local WARY = 64
-- Il gronde encore tant de secondes après le dernier passant : au bord de la pluie, son visage n'hésite pas
local GRUDGE = 1.2

-- De la ville, il ne ferait qu'une tache sur la façade du château : sous cette hauteur, et au sud de ce bord, la caméra est en ville
local ALOFT, TOWN = 66, -338

local clock, angryUntil = 0, 0
local home: Instance? = nil
local cloud: Model? = nil
local place = Vector3.new(0, -300, 0)
-- Ce qui ne se voit pas se range à cette hauteur : pas plus bas, Roblox détruit ce qui passe sous -500 studs, et le disque ne reviendrait jamais
local SUNK = -300
local parts, frames = {}, {}
local drops = {}
-- Ses deux visages : { guette, tonne }
local faces: { Decal } = {}

-- Cette méthode permet de bâtir le nuage lorsque le client démarre.
function StormView.start(folder: Instance)
	local kit = ModelKit.new("Storm")
	local card = Paper.part("Grumble", Vector3.new(WIDE, TALL, 0.05))
	for index, image in { "cite/orage_guet", "cite/orage_tonne" } do
		faces[index] = CardModel.print(card, Enum.NormalId.Back, image)
		faces[index].Transparency = if index == 1 then 0 else 1
	end
	card.Parent = kit.model
	table.insert(parts, card)
	table.insert(
		parts,
		kit:add({
			shape = "tube",
			size = Vector3.new(0.1, RADIUS * 2, RADIUS * 2),
			color = DARK,
			transparency = 0.6,
			name = "Wet",
		})
	)
	for index = 1, DROPS do
		-- Répartis en tournesol : partout sous le nuage, sans grumeau
		local angle, away = index * 2.4, math.sqrt((index - 0.5) / DROPS) * RADIUS * 0.94
		drops[index] = { x = math.cos(angle) * away, z = math.sin(angle) * away, start = (index * 0.37) % 1 }
		table.insert(
			parts,
			kit:add({
				shape = "box",
				size = Vector3.new(0.18, LONG, 0.18),
				-- Opaque : tous les traits se dessinent en un seul appel, transparents il en faut un chacun
				color = RAIN,
				name = "Rain",
			})
		)
	end
	kit.model.Parent = folder
	cloud, home = kit.model, folder
end

-- Cette méthode permet de savoir si un joueur est sous le nuage, ou vient vers lui sur la route.
local function hasPrey(x: number, z: number): boolean
	for _, player in Players:GetPlayers() do
		local root = player.Character and player.Character:FindFirstChild("HumanoidRootPart") :: BasePart?
		if root then
			local at = root.Position
			local far = math.sqrt((at.X - x) ^ 2 + (at.Z - z) ^ 2)
			if far < RADIUS or far < WARY and Sky.covers(at.X, at.Z) and not Layout.hasFloor(at.X, at.Z) then
				return true
			end
		end
	end
	return false
end

-- Cette méthode permet de situer le ventre du nuage : le phare l'éclaire.
function StormView.at(): Vector3
	return place
end

-- Cette méthode permet de poser le nuage en (x, z), de lui donner son visage et de faire tomber sa pluie, à chaque image.
function StormView.step(dt: number, x: number, z: number)
	clock += dt
	if hasPrey(x, z) then
		angryUntil = clock + GRUDGE
	end
	local at, eye = Vector3.new(x, Sky.Y, z), workspace.CurrentCamera.CFrame.Position
	local isAngry = clock < angryUntil
	local far = math.sqrt((eye.X - x) ^ 2 + (eye.Z - z) ^ 2)
	local gone = math.clamp((FADE_FAR - far) / (FADE_FAR - FADE_NEAR), 0, 1)
	for index, face in faces do
		local veil = if (index == 2) == isAngry and not StormView.isAway then gone else 1
		if face.Transparency ~= veil then
			face.Transparency = veil
		end
	end
	place = at + Vector3.new(0, HIGH, 0)
	local isSeen = eye.Y > ALOFT or eye.Z < TOWN;
	(cloud :: Model).Parent = if isSeen then home else nil
	if not isSeen then
		return
	end
	frames[1] = CFrame.new(place) * CFrame.Angles(0, math.atan2(eye.X - x, eye.Z - z), 0)
	frames[2] = CFrame.new(x, if StormView.isDry then SUNK else Sky.Y - LOW, z) * ModelKit.UPRIGHT
	for index, drop in drops do
		local down = (drop.start * RAIN_TOP + clock * FALL) % RAIN_TOP
		local spot = at + Vector3.new(drop.x, RAIN_TOP - LONG / 2 - down, drop.z)
		local isClose = (spot.X - eye.X) ^ 2 + (spot.Z - eye.Z) ^ 2 < CLOSE * CLOSE
		frames[index + 2] = CFrame.new(spot.X, if isClose or StormView.isDry then SUNK else spot.Y, spot.Z)
	end
	workspace:BulkMoveTo(parts, frames, Enum.BulkMoveMode.FireCFrameChanged)
end

return StormView
