-- La tête de Pigeon, recrachée par la gomme éclatée (quête 5) : elle jaillit, regarde autour d'elle, puis file jusqu'à lui en laissant
-- une traînée de peinture, assez lentement pour qu'on la suive des yeux. Elle reste bas : plus haut, les jauges la cachaient.
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Framing = require(Shared:WaitForChild("Framing"))
local Layout = require(Shared:WaitForChild("Layout"))
local ModelKit = require(Shared:WaitForChild("ModelKit"))
local Paper = require(Shared:WaitForChild("Paper"))

local Audio = require(script.Parent:WaitForChild("Audio"))
local Effects = require(script.Parent:WaitForChild("Effects"))

local PigeonHead = {}

local IMAGE = "personnages/pigeon_tete_seule"
-- Côté de l'image en studs, et distance à la caméra au-delà de laquelle elle ne paraît plus rapetisser
local SIDE, FAR = 19, 40
-- Secondes pour jaillir, puis pour regarder autour d'elle
local LEAP_SECONDS, LOOK_SECONDS = 0.45, 0.9
-- Où elle s'arrête : à côté de l'encre gagnée, qui s'affiche au milieu, et à cette hauteur du sol ; hauteur de sa cloche, vitesse
-- (studs/s) et durée du vol, au moins et au plus
local BESIDE, HIGH, ARC, SPEED, LEAST, MOST = 12, 7.5, 1.5, 30, 1.4, 2.8
-- Annoncée mais jamais lancée (page emportée au même instant) : on ne l'attend pas plus longtemps
local PATIENCE = 3

local clock = 0
local sticker: any = nil
local flight: any = nil
local expectedUntil = -1

-- Cette méthode permet de fabriquer l'autocollant la première fois qu'elle vole.
local function build()
	local part = Paper.part("PigeonHead", Vector3.new(SIDE, SIDE, 0.05))
	local image = Paper.image(Paper.canvas(part, Enum.NormalId.Front, 20, 20), IMAGE, 1)
	return { part = part, image = image }
end

-- Cette méthode permet d'annoncer que la gomme qui enfle va la recracher : Pigeon l'attend, au lieu de l'avoir d'un coup.
function PigeonHead.expect()
	expectedUntil = clock + PATIENCE
end

-- Cette méthode permet de savoir si elle est en route, ou sur le point de partir.
function PigeonHead.isFlying(): boolean
	return flight ~= nil or clock < expectedUntil
end

-- Cette méthode permet de la faire jaillir de `from` et voler jusqu'à `target()`, qui peut bouger.
function PigeonHead.launch(from: Vector3, target: () -> Vector3)
	sticker = sticker or build()
	expectedUntil = -1
	local away = target() - from
	local right = Framing.view(workspace.CurrentCamera.CFrame, 70, 1, nil).right
	-- Du côté opposé à Pigeon : elle traverse ensuite l'écran
	local side = if away:Dot(right) >= 0 then -1 else 1
	local stop = Vector3.new(from.X, Layout.groundAt(from.X, from.Z) + HIGH, from.Z) + right * (side * BESIDE)
	local seconds = math.clamp(away.Magnitude / SPEED, LEAST, MOST)
	flight = { from = from, stop = stop, target = target, at = clock, seconds = seconds, dropAt = 0, isHeard = false }
	Audio.play("rise", 1.5)
end

-- Cette méthode permet de situer la tête à l'instant `t` (secondes) de son vol ; renvoie aussi son roulis, sa taille et son sens.
local function poseAt(t: number): (Vector3, number, number, number)
	local top = flight.stop
	local target = flight.target()
	local toward = if (target - top):Dot(workspace.CurrentCamera.CFrame.RightVector) >= 0 then 1 else -1
	if t < LEAP_SECONDS then
		local up = 1 - (1 - t / LEAP_SECONDS) ^ 3
		return flight.from:Lerp(top, up) + Vector3.new(0, 14 * up * (1 - up), 0),
			(1 - up) * math.pi * 4,
			0.3 + 0.7 * up,
			toward
	elseif t < LEAP_SECONDS + LOOK_SECONDS then
		-- À gauche, à droite… ah, là-bas
		local look = (t - LEAP_SECONDS) / LOOK_SECONDS
		local side = if look < 0.3 then -toward elseif look < 0.55 then toward elseif look < 0.75 then -toward else toward
		return top + Vector3.new(0, 0.5 * math.sin(look * 14), 0), 0, 1 + 0.12 * math.sin(look * 25) * (1 - look), side
	end
	local own = (t - LEAP_SECONDS - LOOK_SECONDS) / flight.seconds
	local eased = own * own * (3 - 2 * own)
	local at = top:Lerp(target, eased) + Vector3.new(0, 4 * ARC * eased * (1 - eased), 0)
	return at, -eased * math.pi * 6, 1, toward
end

-- Cette méthode permet de la faire avancer à chaque image, face à la caméra.
function PigeonHead.step(dt: number)
	clock += dt
	if not flight then
		return
	end
	local t = clock - flight.at
	if t >= LEAP_SECONDS + LOOK_SECONDS + flight.seconds then
		Effects.burst(flight.target(), { ModelKit.GOLD, ModelKit.PAINTS[1], ModelKit.PAINTS[2] }, 16, 7)
		Audio.play("pop", 0.6)
		sticker.part.Parent, flight = nil, nil
		return
	end
	local at, roll, scale, side = poseAt(t)
	if t > LEAP_SECONDS and not flight.isHeard then
		flight.isHeard = true
		Audio.play("rise", 2)
		Effects.word(at + Vector3.new(0, 3, 0), "COO?!", ModelKit.GOLD)
	end
	local camera = workspace.CurrentCamera.CFrame
	local facing = Framing.standing(camera)
	local depth = (at - camera.Position):Dot(camera.LookVector)
	local size = SIDE * scale * math.clamp(depth / FAR, 0.6, 2.2)
	sticker.part.Size = Vector3.new(size, size, 0.05)
	sticker.part.CFrame = CFrame.new(at) * facing * CFrame.Angles(0, 0, roll * side)
	Paper.mirror(sticker.image, IMAGE, side < 0)
	sticker.part.Parent = workspace
	if t > LEAP_SECONDS + LOOK_SECONDS and clock >= flight.dropAt then
		flight.dropAt = clock + 0.025
		local landing = at + Vector3.new(math.random() * 4 - 2, -3, math.random() * 4 - 2)
		Effects.drop(at, function()
			return landing
		end, ModelKit.PAINTS[math.random(1, 3)], 0.6, 0.5, 1.3 + math.random() * 0.8)
	end
end

return PigeonHead
