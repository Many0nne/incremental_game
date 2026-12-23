-- Notre joueur est KO (server/Health) : il fait une galipette, s'étale à plat ventre dans son encre, voit des étoiles, puis se relève devant son
-- atelier. Moins de deux secondes, ni écran de mort ni voile : seul son corps joue la scène. Le serveur décide quand il tombe et quand il se relève ;
-- s'il ne répond plus, le joueur reprend la main quand même. C'est lui aussi qui tient la caméra du téléphone pendant ce temps (steadyCamera). Une vraie mort (réinitialisation, chute hors du monde) garde celle de Roblox.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Framing = require(Shared:WaitForChild("Framing"))
local Layout = require(Shared:WaitForChild("Layout"))
local ModelKit = require(Shared:WaitForChild("ModelKit"))
local Paper = require(Shared:WaitForChild("Paper"))

local Audio = require(script.Parent:WaitForChild("Audio"))
local Effects = require(script.Parent:WaitForChild("Effects"))

local KoView = {
	-- La galipette, en secondes : à la fin, il s'étale (la flaque l'attend, voir DropView)
	TUMBLE = 0.55,
}

-- Hauteur de la galipette, puis du petit rebond ; celle de son corps couché ; un tour complet et un quart
local HOP, BOUNCE, BOUNCE_SECONDS, LYING = 6, 1.1, 0.22, 1
local TURN = math.pi * 2.5
-- Étoiles au-dessus de lui : combien, leur côté, leur ronde, et tours par seconde
local STARS, STAR_SIDE, STAR_RADIUS, STAR_SPEED = 3, 1.3, 2.1, 0.8
-- Sans nouvelles du serveur tant de secondes après la fin, il se relève sur place
local PATIENCE = 2
-- Temps pendant lequel la caméra est tournée vers le parc, à son réveil, s'il ne bouge pas ; et où elle regarde : au nord, un peu plongeante
local LOOK_SECONDS, LOOK = 0.3, Vector3.new(0, -0.35, -1).Unit

local player = Players.LocalPlayer
local fall: any = nil
local stars: { Part } = {}
local look: any = nil

-- Cette méthode permet de savoir si notre joueur est à terre : ni pinceau, ni saut, ni rampe.
function KoView.isDown(): boolean
	return fall ~= nil
end

-- Cette méthode permet de ranger les étoiles.
local function hideStars()
	for _, star in stars do
		star.Parent = nil
	end
end

-- Cette méthode permet de rendre son corps au joueur.
local function release()
	local humanoid = fall.humanoid
	fall = nil
	hideStars()
	if humanoid.Parent then
		humanoid.PlatformStand = false
	end
end

-- Cette méthode permet de faire tomber notre joueur lorsque le serveur le dit KO ; `root` : son corps.
function KoView.onKo(event, root: BasePart?)
	local humanoid = root and (root.Parent :: Instance):FindFirstChildOfClass("Humanoid")
	if event.isDead or fall or not root or not humanoid or humanoid.Health <= 0 then
		return
	end
	humanoid.PlatformStand = true
	local ahead = root.CFrame.LookVector
	fall = {
		root = root,
		humanoid = humanoid,
		from = root.Position,
		ground = Layout.groundAt(root.Position.X, root.Position.Z),
		turn = math.atan2(-ahead.X, -ahead.Z),
		seconds = event.seconds,
		age = 0,
		hasLanded = false,
	}
	Audio.play("rise", 0.6)
end

-- Cette méthode permet de relever notre joueur devant son atelier, face au parc ; sa caméra se tourne avec lui.
function KoView.onWake(event, root: BasePart?)
	if fall then
		release()
	end
	local humanoid = root and (root.Parent :: Instance):FindFirstChildOfClass("Humanoid")
	if not root or not humanoid or humanoid.Health <= 0 then
		return
	end
	-- Le serveur l'y pose aussi : ici, sans attendre que sa physique arrive
	root.CFrame = CFrame.new(event.x, event.y + humanoid.HipHeight + root.Size.Y / 2, event.z)
	root.AssemblyLinearVelocity, root.AssemblyAngularVelocity = Vector3.zero, Vector3.zero
	look = { root = root, humanoid = humanoid, left = LOOK_SECONDS }
	Audio.play("pop", 0.8)
end

-- Cette méthode permet de poser les étoiles qui tournent au-dessus du joueur étalé.
local function poseStars(at: Vector3, age: number)
	for index = #stars + 1, STARS do
		local part = Paper.part("KoStar", Vector3.new(STAR_SIDE, STAR_SIDE, 0.05))
		Paper.image(Paper.canvas(part, Enum.NormalId.Front, STAR_SIDE, STAR_SIDE), "interface/etoile", 1)
		stars[index] = part
	end
	local facingCamera = Framing.standing(workspace.CurrentCamera.CFrame)
	for index, star in stars do
		local angle = (age * STAR_SPEED + index / STARS) * math.pi * 2
		star.CFrame = CFrame.new(at + Vector3.new(math.cos(angle) * STAR_RADIUS, 2.6, math.sin(angle) * STAR_RADIUS))
			* facingCamera
		star.Parent = workspace
	end
end

-- Le corps suit la scène image par image, juste avant la physique, comme au lance-pierres
RunService.PreSimulation:Connect(function(dt)
	if not fall then
		return
	end
	local root, humanoid = fall.root, fall.humanoid
	fall.age += dt
	if not root.Parent or humanoid.Health <= 0 or fall.age > fall.seconds + PATIENCE then
		release()
		return
	end
	local t = math.min(fall.age / KoView.TUMBLE, 1)
	local floor = Vector3.new(fall.from.X, fall.ground + LYING, fall.from.Z)
	local after = math.clamp((fall.age - KoView.TUMBLE) / BOUNCE_SECONDS, 0, 1)
	local lift = HOP * 4 * t * (1 - t) + BOUNCE * 4 * after * (1 - after)
	-- La tête en avant : il finit à plat ventre, ses pots sur le dos
	root.CFrame = CFrame.new(fall.from:Lerp(floor, t * t) + Vector3.new(0, lift, 0))
		* CFrame.Angles(0, fall.turn, 0)
		* CFrame.Angles(-TURN * t, 0, 0)
	root.AssemblyLinearVelocity, root.AssemblyAngularVelocity = Vector3.zero, Vector3.zero
	if t >= 1 and not fall.hasLanded then
		fall.hasLanded = true
		local ground = Vector3.new(floor.X, fall.ground, floor.Z)
		Audio.play("splash", 0.7)
		Effects.burst(ground, ModelKit.PAINTS, 14, 8)
	end
end)

-- Cette méthode permet d'animer les étoiles, puis de tourner la caméra vers le parc au réveil ; à chaque image.
function KoView.step(dt: number)
	if fall and fall.hasLanded then
		poseStars(fall.root.Position, fall.age)
	end
	if not look then
		return
	end
	look.left -= dt
	if look.left <= 0 or not look.root.Parent or look.humanoid.MoveDirection.Magnitude > 0.1 then
		look = nil
		return
	end
	local camera = workspace.CurrentCamera
	camera.CFrame = CFrame.lookAt(camera.CFrame.Position, camera.CFrame.Position + LOOK)
end

-- Cette méthode permet de connaître la scène en cours, pour les tests : secondes écoulées, ou nil.
function KoView.age(): number?
	return if fall then fall.age else nil
end

player.CharacterRemoving:Connect(function()
	if fall then
		release()
	end
end)

return KoView
