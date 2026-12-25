-- Le nuage d'orage du ciel, en formes simples : un gros nuage sombre, lent, et la pluie qui tombe sur la route qu'il abîme. Il se voit de loin, et son
-- disque dit jusqu'où il pleut. Rien n'y clignote. Où il est : shared/Sky ; ce qu'il fait : Road.weather.
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Balance = require(Shared:WaitForChild("Balance"))
local ModelKit = require(Shared:WaitForChild("ModelKit"))
local Sky = require(Shared:WaitForChild("Sky"))

-- Big Grumble en visite (client/GrumbleView) : `isAway`, le nuage a quitté la route, mais il y pleut encore ; `isDry`, il n'y pleut plus
local StormView = { isAway = false, isDry = false }

local RADIUS = Balance.road.storm.radius
-- Au-dessus de la caméra du joueur, même relevée ; le disque de pluie, juste sous la route
local HIGH, LOW = 48, 1.6
local DARK, DARKER = Color3.fromRGB(92, 98, 128), Color3.fromRGB(70, 74, 104)
local RAIN = Color3.fromRGB(96, 150, 255)
-- Traits de pluie, leur longueur, et leur chute en studs par seconde
local DROPS, LONG, FALL = 22, 7, 60
-- Aucun trait à moins de tant de studs de la caméra : de si près, il barrerait l'écran
local CLOSE = 22
-- Boules du nuage, en part du rayon : place, puis taille
local PUFFS = {
	{ Vector3.new(0, 0, 0), Vector3.new(1.3, 0.5, 1.1) },
	{ Vector3.new(-0.62, -0.05, 0.12), Vector3.new(0.9, 0.42, 0.85) },
	{ Vector3.new(0.62, -0.04, -0.1), Vector3.new(0.95, 0.44, 0.9) },
	{ Vector3.new(0.1, 0.02, 0.55), Vector3.new(0.9, 0.38, 0.75) },
	{ Vector3.new(-0.1, 0.02, -0.55), Vector3.new(0.95, 0.4, 0.75) },
}

local clock = 0
local place = Vector3.new(0, -300, 0)
-- Là où l'on range ce qui ne se voit pas : pas plus bas, Roblox détruit ce qui passe sous -500 studs, et le disque ne reviendrait jamais
local SUNK = Vector3.new(0, -300, 0)
local parts, offsets, frames = {}, {}, {}
local drops = {}

-- Cette méthode permet de bâtir le nuage lorsque le client démarre.
function StormView.start(folder: Instance)
	local kit = ModelKit.new("Storm")
	for index, puff in PUFFS do
		kit:add({
			shape = "ball",
			size = puff[2] * RADIUS,
			at = CFrame.new(puff[1] * RADIUS + Vector3.new(0, HIGH, 0)),
			color = if index % 2 == 0 then DARKER else DARK,
			name = "Puff",
		})
	end
	kit:add({
		shape = "tube",
		size = Vector3.new(0.1, RADIUS * 2, RADIUS * 2),
		at = CFrame.new(0, -LOW, 0) * ModelKit.UPRIGHT,
		color = DARKER,
		transparency = 0.6,
		name = "Wet",
	})
	for _, piece in kit.pieces do
		table.insert(parts, piece.part)
		table.insert(offsets, piece.offset)
	end
	for index = 1, DROPS do
		-- Répartis en tournesol : partout sous le nuage, sans grumeau
		local angle, away = index * 2.4, math.sqrt((index - 0.5) / DROPS) * RADIUS * 0.94
		drops[index] = { x = math.cos(angle) * away, z = math.sin(angle) * away, start = (index * 0.37) % 1 }
		table.insert(
			parts,
			kit:add({
				shape = "box",
				size = Vector3.new(0.18, LONG, 0.18),
				color = RAIN,
				transparency = 0.25,
				name = "Rain",
			})
		)
	end
	kit.model.Parent = folder
end

-- Cette méthode permet de situer le ventre du nuage.
function StormView.at(): Vector3
	return place
end

-- Cette méthode permet de poser le nuage en (x, z) et de faire tomber sa pluie, à chaque image.
function StormView.step(dt: number, x: number, z: number)
	clock += dt
	local at = Vector3.new(x, Sky.Y, z)
	place = at + Vector3.new(0, HIGH, 0)
	for index, offset in offsets do
		-- Le dernier est le disque de pluie
		local isHidden = if index == #offsets then StormView.isDry else StormView.isAway
		frames[index] = CFrame.new(if isHidden then SUNK else at) * offset
	end
	local tall, eye = HIGH - LONG, workspace.CurrentCamera.CFrame.Position
	for index, drop in drops do
		local down = (drop.start * tall + clock * FALL) % tall
		local spot = at + Vector3.new(drop.x, HIGH - LONG / 2 - down, drop.z)
		local isClose = (spot.X - eye.X) ^ 2 + (spot.Z - eye.Z) ^ 2 < CLOSE * CLOSE
		frames[#offsets + index] = CFrame.new(if isClose or StormView.isDry then spot + SUNK else spot)
	end
	workspace:BulkMoveTo(parts, frames, Enum.BulkMoveMode.FireCFrameChanged)
end

return StormView
