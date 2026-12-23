-- L'élan : franchir une rampe coloriée, ou entrer dans la gueule du panier, fait décoller le joueur, qui tourne sur lui-même et
-- retombe dans une gerbe de peinture.
-- Le client de son joueur le lance tout de suite (Boost) ; le serveur fait le même calcul pour accepter ses coups de pinceau.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Balance = require(Shared:WaitForChild("Balance"))
local Boost = require(Shared:WaitForChild("Boost"))
local Layout = require(Shared:WaitForChild("Layout"))
local ModelKit = require(Shared:WaitForChild("ModelKit"))

local Audio = require(script.Parent:WaitForChild("Audio"))
local Effects = require(script.Parent:WaitForChild("Effects"))
local GearView = require(script.Parent:WaitForChild("GearView"))
local SceneryView = require(script.Parent:WaitForChild("SceneryView"))
local TroopView = require(script.Parent:WaitForChild("TroopView"))
local ZoneView = require(script.Parent:WaitForChild("ZoneView"))

local settings = Balance.boost
-- Figures, l'une après l'autre : tours en avant (X), sur soi (Y), sur le côté (Z), et le cri qui va avec
local TRICKS = {
	{ x = -1, y = 0, z = 0, cry = "WOOSH!" },
	{ x = 0, y = 2, z = 0, cry = "SPIN!" },
	{ x = -2, y = 0, z = 0, cry = "DOUBLE FLIP!" },
	{ x = 0, y = 0, z = 1, cry = "BARREL ROLL!" },
}
-- La méga rampe et le panier ont chacun la leur
local MEGA = { x = -3, y = 1, z = 0, cry = "MEGA AIR!" }
local SPIT = { x = -3, y = 0, z = 0, cry = "PTOOEY!" }
-- Deux sauts à moins de tant de secondes s'enchaînent
local CHAIN_SECONDS = 9
local FOV_KICK = 13
-- Centre de la rotation : les hanches, sous le centre du personnage
local HIPS = CFrame.new(0, -0.9, 0)

local BoostView = {}
local player = Players.LocalPlayer
local last: Vector3?
local flight
local jumps, landedAt = 0, -100
local baseFov: number?
local joint: any, jointOwner: Model?

-- Cette méthode permet de trouver l'articulation des hanches, quel que soit le type de personnage.
local function hipsOf(character: Model): any
	if jointOwner ~= character then
		jointOwner, joint = character, nil
	end
	if not joint or not joint.Parent then
		for _, item in character:GetDescendants() do
			if
				(item:IsA("Motor6D") or item:IsA("AnimationConstraint"))
				and (item.Name == "Root" or item.Name == "RootJoint")
			then
				joint = item
			end
		end
	end
	return joint
end

-- Après l'animation, avant la physique : c'est là que Roblox laisse tordre une pose
RunService.PreSimulation:Connect(function()
	local character = player.Character
	if flight and flight.spin and character then
		local hips = hipsOf(character)
		if hips then
			hips.Transform = flight.spin * hips.Transform
		end
	end
end)

-- Cette méthode permet d'ouvrir ou de refermer les murs invisibles : ceux de la rivière le temps d'un saut qui la franchit, tous (`isAll`) le
-- temps d'un vol de lance-pierres.
local function openWalls(isOpen: boolean, isAll: boolean)
	for _, wall in workspace.World.Walls:GetChildren() do
		if isAll or wall.Name == "Bank" then
			wall.CanCollide = not isOpen
		end
	end
end

-- Cette méthode permet de lancer le personnage à la vitesse `jump` (Boost.launch ou Boost.fling) ; renvoie de quoi suivre son vol.
local function takeOff(root: BasePart, humanoid: Humanoid, jump)
	local attachment = Instance.new("Attachment")
	attachment.Name = "BoostAttachment"
	attachment.Parent = root
	-- Dans le plan du sol seulement : la gravité fait le reste. Sans lui, le personnage freinerait dès le décollage
	local push = Instance.new("LinearVelocity")
	push.Attachment0 = attachment
	push.RelativeTo = Enum.ActuatorRelativeTo.World
	push.VelocityConstraintMode = Enum.VelocityConstraintMode.Plane
	push.PrimaryTangentAxis = Vector3.xAxis
	push.SecondaryTangentAxis = Vector3.zAxis
	push.PlaneVelocity = Vector2.new(jump.x, jump.z)
	push.ForceLimitsEnabled = false
	push.Parent = root
	humanoid:ChangeState(Enum.HumanoidStateType.Freefall)
	root.AssemblyLinearVelocity = Vector3.new(jump.x, jump.y, jump.z)
	return attachment, push
end

-- Cette méthode permet de faire décoller le personnage lorsqu'il franchit un décor dans le sens `side`.
local function launch(root: BasePart, humanoid: Humanoid, spot, side: number)
	local open = ZoneView.open()
	local jump = Boost.launch(spot, side, open, root.Position.X, root.Position.Z)
	local isOver = Boost.leap(spot, side, open) ~= nil
	jumps = if os.clock() - landedAt < CHAIN_SECONDS then jumps + 1 else 1
	local attachment, push = takeOff(root, humanoid, jump)

	local isHoop = spot.kind == "hoop"
	local trick = TRICKS[(jumps - 1) % #TRICKS + 1]
	if isHoop then
		trick = SPIT
	elseif isOver and spot.id == "ramp3" then
		trick = MEGA
		Audio.play("bass", 1.2)
		Effects.ring(Vector3.new(root.Position.X, 0.4, root.Position.Z), ModelKit.PAINTS[1], 22)
	end
	if isOver then
		openWalls(true, false)
	end
	if isHoop then
		SceneryView.bounce(spot.id, 0.16)
		Audio.play("bass", 1.8)
	end
	flight = {
		root = root,
		humanoid = humanoid,
		attachment = attachment,
		push = push,
		jump = jump,
		trick = trick,
		isOver = isOver,
		age = 0,
		nextDrop = 0,
	}
	local at = root.Position
	-- Un souffle, et rien à l'atterrissage : on saute souvent, le splash était insupportable
	Audio.play("rise", 0.85)
	Effects.ring(Vector3.new(at.X, 0.4, at.Z), ModelKit.GOLD, 11)
	Effects.burst(at, ModelKit.PAINTS, 16, 8)
	Effects.label(
		at + Vector3.new(0, 4, 0),
		if jumps > 1 then `{trick.cry}  x{jumps}` else trick.cry,
		ModelKit.GOLD,
		true
	)
	TroopView.leap(player.UserId, jump.seconds)
end

-- Cette méthode permet de catapulter le personnage lorsque le serveur accepte un lance-pierres ; `id` : lequel (Layout.SLINGS).
function BoostView.fling(id: string, root: BasePart?)
	local humanoid = root and root.Parent and root.Parent:FindFirstChildOfClass("Humanoid")
	local sling = Boost.sling(id)
	if not root or not humanoid or not sling or flight then
		return
	end
	local jump = Boost.fling(sling, player:GetAttribute("Workshop"), root.Position.X, root.Position.Z)
	openWalls(true, true)
	local attachment, push = takeOff(root, humanoid, jump)
	flight = {
		root = root,
		humanoid = humanoid,
		attachment = attachment,
		push = push,
		jump = jump,
		trick = MEGA,
		isOver = true,
		age = 0,
		nextDrop = 0,
	}
	Audio.play("bass", 1.2)
	Effects.burst(root.Position, ModelKit.PAINTS, 16, 8)
	TroopView.leap(player.UserId, jump.seconds)
end

-- Cette méthode permet de rendre la main au joueur lorsqu'il touche le sol, dans une gerbe de peinture.
local function land()
	local at = flight.root.Position
	flight.push:Destroy()
	flight.attachment:Destroy()
	if flight.isOver then
		openWalls(false, true)
	end
	flight = nil
	landedAt = os.clock()
	GearView.spin(player, nil)
	local ground = Vector3.new(at.X, Layout.groundAt(at.X, at.Z), at.Z)
	Effects.ring(ground, ModelKit.PAINTS[jumps % 3 + 1], 9)
	Effects.burst(ground, ModelKit.PAINTS, 22, 9)
end

-- Cette méthode permet de suivre le vol à chaque image : direction, figure, gouttes derrière lui, champ de vision.
local function fly(dt: number)
	flight.age += dt
	local root, jump = flight.root, flight.jump
	if not root.Parent then
		if flight.isOver then
			openWalls(false, true)
		end
		flight = nil
		return
	end
	local steer = flight.humanoid.MoveDirection * settings.steer
	flight.push.PlaneVelocity = Vector2.new(jump.x + steer.X, jump.z + steer.Z)
	local t = math.clamp(flight.age / (jump.seconds * 0.92), 0, 1)
	local eased = t * t * (3 - 2 * t) * math.pi * 2
	local trick = flight.trick
	local spin = CFrame.Angles(trick.x * eased, trick.y * eased, trick.z * eased)
	flight.spin = spin
	GearView.spin(player, HIPS * spin * HIPS:Inverse())
	flight.nextDrop -= dt
	if flight.nextDrop <= 0 then
		flight.nextDrop = 0.035
		local at = root.Position
		local landing = Vector3.new(at.X, Layout.groundAt(at.X, at.Z), at.Z)
		Effects.drop(at, function()
			return landing
		end, ModelKit.PAINTS[math.random(1, 3)], 0.6, 1, 0.7)
	end
	local touched = flight.age > 0.2 and flight.humanoid.FloorMaterial ~= Enum.Material.Air
	if touched or flight.age > jump.seconds + 0.5 then
		land()
	end
end

-- Cette méthode permet de guetter les décors à élan et d'animer le saut à chaque image ; `root` : corps du joueur.
function BoostView.step(dt: number, root: BasePart?)
	local camera = workspace.CurrentCamera
	baseFov = baseFov or camera.FieldOfView
	local wide = (baseFov :: number) + (if flight then FOV_KICK else 0)
	if math.abs(camera.FieldOfView - wide) > 0.05 then
		camera.FieldOfView += (wide - camera.FieldOfView) * math.min(dt * (if flight then 9 else 5), 1)
	end
	if flight then
		fly(dt)
	end
	local humanoid = root and root.Parent and root.Parent:FindFirstChildOfClass("Humanoid")
	if not root or not humanoid then
		last = nil
		return
	end
	local at = root.Position
	if last and not flight and humanoid.Health > 0 then
		for index, spot in Layout.SCENERY do
			local side = if SceneryView.isColored(index) then Boost.enters(spot, last.X, last.Z, at.X, at.Z) else nil
			if side then
				launch(root, humanoid, spot, side)
				break
			end
		end
	end
	last = at
end

return BoostView
