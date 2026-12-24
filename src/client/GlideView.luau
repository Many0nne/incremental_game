-- Le planeur de notre joueur : un second saut, en l'air et loin du sol, l'ouvre ; le même geste le replie. Son client vole aussitôt, sans attendre le
-- serveur, qui juge (server/Glider). Il avance toujours, descend toujours, et tourne vers où l'on pousse. Il se replie seul au sol, ou contre un mur :
-- jamais accroché. Les autres joueurs se voient à l'attribut `Gliding` ; l'aile elle-même est dans GearView, la troupe dans TroopView.
local CollectionService = game:GetService("CollectionService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local UserInputService = game:GetService("UserInputService")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Balance = require(Shared:WaitForChild("Balance"))
local Glide = require(Shared:WaitForChild("Glide"))
local GliderModel = require(Shared:WaitForChild("Models"):WaitForChild("GliderModel"))

local Audio = require(script.Parent:WaitForChild("Audio"))
local BoostView = require(script.Parent:WaitForChild("BoostView"))
local GearView = require(script.Parent:WaitForChild("GearView"))
local TroopView = require(script.Parent:WaitForChild("TroopView"))

local settings = Balance.glide
-- Les touches du saut ; au doigt, son bouton. `JumpRequest` ne suffit pas : pour un appui en l'air, Roblox ne l'envoie qu'au clavier (vu sur Galaxy A06). Il
-- sert de secours ; un saut tenu y revient sans cesse, c'est un nouvel appui après tant de secondes de silence
local KEYS = { [Enum.KeyCode.Space] = true, [Enum.KeyCode.ButtonA] = true }
local QUIET = 0.1
-- Pas deux gestes à moins de tant de secondes, comme sur le serveur
local REST = 0.2
-- Sous ses pieds, à tant de studs, le sol : il se pose
local TOUCH = 0.7
-- Bloqué : il avance de moins que cette part de ce qu'il devrait, ou ne descend presque plus, pendant tant de secondes, une fois lancé. On compare ses
-- places : contre un mur, le moteur continue d'annoncer la vitesse demandée
local SLOW, FLAT, STUCK = 0.6, 0.3, 0.15
-- Champ de vision en plus, et roulis quand il tourne (radians)
local FOV, BANK = 8, 0.5
-- Les murs se referment quand il en est à tant de studs
local CLEAR = 1.5

local GlideView = {}
local player = Players.LocalPlayer
local ask: ((boolean, number?) -> ())?
local flight: any = nil
local clock, askedAt, toggledAt = 0, -10, -10
local isPressed = false
-- Vrai tant que les murs du vol sont ouverts
local areOpen = false
-- [joueur] = son planeur est ouvert à l'écran
local shown: { [Player]: any } = {}

-- Cette méthode permet de noter un appui sur le saut ; `isSure` : c'est la touche ou le bouton lui-même, donc un nouvel appui.
local function onJump(isSure: boolean)
	isPressed = isPressed or isSure or clock - askedAt > QUIET
	askedAt = clock
end

-- Cette méthode permet d'écouter le bouton de saut de Roblox dès qu'il apparaît à l'écran d'un téléphone.
local function listen(item: Instance)
	if item.Name == "JumpButton" and item:IsA("GuiObject") then
		item.InputBegan:Connect(function(input: InputObject)
			if input.UserInputType == Enum.UserInputType.Touch then
				onJump(true)
			end
		end)
	end
end

-- Cette méthode permet d'ouvrir ou de refermer les murs invisibles qu'un vol traverse. Pendant le vol, à chaque image : un morceau du monde peut arriver
-- en route.
local function setWalls(isOpen: boolean)
	for _, wall in CollectionService:GetTagged(Glide.TAG) do
		if wall.CanCollide == isOpen then
			wall.CanCollide = not isOpen
		end
	end
	areOpen = isOpen
end

-- Cette méthode permet de savoir si un point est dans un de ces murs, ou tout contre : le refermer l'y coincerait.
local function isInWall(at: Vector3): boolean
	for _, wall in CollectionService:GetTagged(Glide.TAG) do
		local seen, half = wall.CFrame:PointToObjectSpace(at), wall.Size / 2
		if math.abs(seen.X) < half.X + CLEAR and math.abs(seen.Z) < half.Z + CLEAR and math.abs(seen.Y) < half.Y then
			return true
		end
	end
	return false
end

-- Cette méthode permet de montrer le planeur d'un joueur, ouvert ou plié, et sa troupe avec lui.
local function show(who: Player, isOpen: boolean)
	if (shown[who] or false) ~= isOpen then
		shown[who] = isOpen or nil
		GearView.glide(who, isOpen)
		TroopView.glide(who.UserId, isOpen)
	end
end

-- Cette méthode permet de savoir si notre joueur vole en planeur.
function GlideView.isFlying(): boolean
	return flight ~= nil
end

-- Cette méthode permet de rendre la main au joueur : il tombe de là où il est, debout.
local function fold()
	local old = flight
	flight = nil
	BoostView.wide = 0
	old.push:Destroy()
	old.turn:Destroy()
	old.attachment:Destroy()
	if old.humanoid.Parent and old.root.Parent then
		old.humanoid.PlatformStand = false
		-- Debout face à sa route, sans le roulis
		old.root.CFrame = CFrame.new(old.root.Position) * CFrame.Angles(0, math.atan2(-old.dirX, -old.dirZ), 0)
		old.root.AssemblyAngularVelocity = Vector3.zero
		old.humanoid:ChangeState(Enum.HumanoidStateType.Freefall)
	end
	show(player, false)
end

-- Cette méthode permet de replier le planeur et de le dire au serveur.
local function close()
	fold()
	toggledAt = clock
	Audio.play("page", 1.5)
	if ask then
		ask(false)
	end
end

-- Cette méthode permet d'arrêter le vol en cours lorsque son joueur tombe KO, ou qu'un nuage l'emporte.
function GlideView.cancel()
	if flight then
		close()
	end
end

-- Cette méthode permet de replier le planeur lorsque le serveur a refusé ce vol.
function GlideView.onRefused()
	if flight then
		fold()
		toggledAt = clock
	end
end

-- Cette méthode permet d'ouvrir le planeur si l'endroit s'y prête.
local function open(root: BasePart, humanoid: Humanoid)
	local at, look, speed = root.Position, root.CFrame.LookVector, root.AssemblyLinearVelocity
	local way = if humanoid.MoveDirection.Magnitude > 0.1 then humanoid.MoveDirection else look
	local flat = Vector3.new(way.X, 0, way.Z)
	if flat.Magnitude < 0.01 then
		return
	end
	flat = flat.Unit
	local feet = at.Y - humanoid.HipHeight - root.Size.Y / 2
	if not Glide.canOpen(at.X, at.Z, feet, flat.X, flat.Z) then
		return
	end
	local attachment = Instance.new("Attachment")
	attachment.Name = "GlideAttachment"
	attachment.Parent = root
	local push = Instance.new("LinearVelocity")
	push.Attachment0 = attachment
	push.RelativeTo = Enum.ActuatorRelativeTo.World
	push.ForceLimitsEnabled = false
	push.VectorVelocity = Vector3.new(speed.X, -settings.sink, speed.Z)
	push.Parent = root
	local turn = Instance.new("AlignOrientation")
	turn.Attachment0 = attachment
	turn.Mode = Enum.OrientationAlignmentMode.OneAttachment
	turn.MaxTorque = math.huge
	turn.Responsiveness = 22
	turn.CFrame = root.CFrame.Rotation
	turn.Parent = root
	humanoid.PlatformStand = true
	local params = RaycastParams.new()
	params.FilterType = Enum.RaycastFilterType.Exclude
	params.FilterDescendantsInstances = { root.Parent :: Instance }
	params.RespectCanCollide = true
	flight = {
		root = root,
		humanoid = humanoid,
		attachment = attachment,
		push = push,
		turn = turn,
		params = params,
		dirX = flat.X,
		dirZ = flat.Z,
		from = Vector3.new(speed.X, 0, speed.Z).Magnitude,
		bank = 0,
		last = at,
		slow = 0,
		age = 0,
	}
	toggledAt = clock
	BoostView.wide = FOV
	setWalls(true)
	show(player, true)
	Audio.play("page", 1.1)
	Audio.play("rise", 1.2)
	if ask then
		ask(true, math.atan2(flat.X, flat.Z))
	end
end

-- Cette méthode permet de connaître la distance du sol sous un vol, de ses pieds.
local function gapBelow(): number
	local legs = flight.humanoid.HipHeight + flight.root.Size.Y / 2
	local hit = workspace:Raycast(flight.root.Position, Vector3.new(0, -legs - 20, 0), flight.params)
	return if hit then hit.Distance - legs else math.huge
end

-- Le vol avance juste avant la physique, comme au lance-pierres ; mais c'est elle qui déplace le corps : il ne traverse rien
RunService.PreSimulation:Connect(function(dt)
	if not flight then
		return
	end
	local root, humanoid = flight.root, flight.humanoid
	if not root.Parent or humanoid.Health <= 0 then
		fold()
		return
	end
	flight.age += dt
	local wish = humanoid.MoveDirection
	local wasX, wasZ = flight.dirX, flight.dirZ
	flight.dirX, flight.dirZ = Glide.steer(wasX, wasZ, wish.X, wish.Z, dt)
	local speed = Glide.speedAt(flight.age, flight.from)
	flight.push.VectorVelocity = Vector3.new(flight.dirX * speed, -settings.sink, flight.dirZ * speed)
	-- Il se penche dans le virage
	local turned = (wasX * flight.dirZ - wasZ * flight.dirX) / math.max(dt, 1e-3) / settings.turn
	flight.bank += (turned * BANK - flight.bank) * math.min(dt * 6, 1)
	flight.turn.CFrame = CFrame.Angles(0, math.atan2(-flight.dirX, -flight.dirZ), 0)
		* CFrame.Angles(-math.rad(GliderModel.LEAN), 0, 0)
		* CFrame.Angles(0, 0, -flight.bank)
	local moved = (root.Position - flight.last) / math.max(dt, 1e-3)
	flight.last = root.Position
	local isSlow = math.sqrt(moved.X ^ 2 + moved.Z ^ 2) < speed * SLOW or moved.Y > -settings.sink * FLAT
	flight.slow = if isSlow and flight.age > settings.launch + 0.1 then flight.slow + dt else 0
	if flight.slow > STUCK or flight.age > 0.3 and gapBelow() < TOUCH then
		close()
	end
end)

-- Cette méthode permet de brancher le planeur lorsque le client démarre ; `request` prévient le serveur : ouvert ou non, et le cap pris.
function GlideView.start(request: (boolean, number?) -> ())
	ask = request
	UserInputService.JumpRequest:Connect(function()
		onJump(false)
	end)
	UserInputService.InputBegan:Connect(function(input: InputObject)
		if KEYS[input.KeyCode] and not UserInputService:GetFocusedTextBox() then
			onJump(true)
		end
	end)
	local gui = player:WaitForChild("PlayerGui")
	gui.DescendantAdded:Connect(listen)
	for _, item in gui:GetDescendants() do
		listen(item)
	end
end

-- Cette méthode permet de suivre l'appui sur le saut, les murs et les autres joueurs à chaque image ; `root` : corps du joueur ; `canOpen` : ni rampe, ni
-- lance-pierres, ni nuage, ni écran ouvert.
function GlideView.step(dt: number, root: BasePart?, canOpen: boolean)
	clock += dt
	local wasPressed = isPressed
	isPressed = false
	local humanoid = root and (root.Parent :: Instance):FindFirstChildOfClass("Humanoid")
	if wasPressed and clock - toggledAt > REST and root and humanoid then
		if flight then
			close()
		else
			local isUp = humanoid.FloorMaterial == Enum.Material.Air and humanoid.Health > 0
			local owns = ((player:GetAttribute("GliderTier") :: number?) or 0) > 0
			if owns and canOpen and isUp and not humanoid.PlatformStand then
				open(root, humanoid)
			end
		end
	end
	if flight then
		setWalls(true)
	elseif areOpen and root and not isInWall(root.Position) then
		setWalls(false)
	end
	for _, other in Players:GetPlayers() do
		if other ~= player then
			show(other, other:GetAttribute("Gliding") == true)
		end
	end
end

return GlideView
