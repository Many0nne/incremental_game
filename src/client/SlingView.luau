-- Les lance-pierres : une fourche et son élastique sur un disque. On monte dessus, « E », l'élastique se tend, et l'on retombe pile à l'arrivée ; la
-- troupe suit en file. Le serveur a accepté le vol (Sim:sling) ; le client de son joueur le fait voler. Zone encore fermée : une ligne, sur le
-- disque, et rien d'autre.
-- L'éternuement de la baleine (WhaleView) fait voler de la même façon, sans élastique, d'où que l'on soit.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Layout = require(Shared:WaitForChild("Layout"))
local ModelKit = require(Shared:WaitForChild("ModelKit"))
local Sling = require(Shared:WaitForChild("Sling"))
local Zones = require(Shared:WaitForChild("Zones"))
local CardModel = require(Shared:WaitForChild("Models"):WaitForChild("CardModel"))

local Audio = require(script.Parent:WaitForChild("Audio"))
local Effects = require(script.Parent:WaitForChild("Effects"))
local NearTag = require(script.Parent:WaitForChild("NearTag"))
local TroopView = require(script.Parent:WaitForChild("TroopView"))
local Ui = require(script.Parent:WaitForChild("Ui"))
local ZoneView = require(script.Parent:WaitForChild("ZoneView"))

-- Largeur de la fourche (studs), et recul du disque où l'on monte
local WIDTH = 9
-- Largeur d'un chiffre de la porte, planté derrière
local DIGIT = 3.6
local BACK = 2.6
-- Du sol au milieu du corps d'un joueur debout
local WAIST = 3
local TINTS = {
	fair = Color3.fromRGB(143, 91, 255),
	hill = Color3.fromRGB(75, 224, 75),
}

local SlingView = {}
local player = Players.LocalPlayer
local slings: { [string]: any } = {}
local flight

-- Cette méthode permet de poser le disque d'un lance-pierres, cerclé de la couleur de sa destination.
local function addDisc(kit, at: Vector3, radius: number, tint: Color3)
	for index, ring in { { 0, ModelKit.INK }, { 0.3, tint }, { radius * 0.26, ModelKit.PAPER } } do
		local wide = (radius - (ring[1] :: number)) * 2
		kit:add({
			shape = "tube",
			size = Vector3.new(0.1, wide, wide),
			at = CFrame.new(at + Vector3.new(0, 0.08 + index * 0.03, 0)) * ModelKit.UPRIGHT,
			color = ring[2],
			name = "SlingDisc",
		})
	end
end

-- Cette méthode permet d'écrire sur le disque ce qui manque pour partir ; elle ne se lit que dessus.
local function newLine(at: Vector3, radius: number, words: string)
	local anchor = Instance.new("Attachment")
	anchor.WorldPosition = at + Vector3.new(0, 6.6, 0)
	anchor.Parent = workspace.Terrain
	local gui = Ui.new("BillboardGui", {
		Name = "SlingLine",
		Size = UDim2.fromOffset(250, 38),
		LightInfluence = 0,
		Adornee = anchor,
		ResetOnSpawn = false,
	}, player:WaitForChild("PlayerGui"))
	local text = Ui.text({
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.fromScale(0.5, 0.5),
		Size = UDim2.new(1, -8, 1, -8),
		BackgroundTransparency = 0,
		BackgroundColor3 = ModelKit.PAPER,
		TextSize = 20,
		Text = words,
	}, gui)
	Ui.new("UICorner", { CornerRadius = UDim.new(0.4, 0) }, text)
	Ui.new("UIStroke", { Thickness = 3, Color = ModelKit.INK, ApplyStrokeMode = Enum.ApplyStrokeMode.Border }, text)
	return NearTag.new(gui, radius, radius + 1.5)
end

-- Cette méthode permet de bâtir un lance-pierres ; `ask` demande le vol au serveur.
local function newSling(spot, ask: (string) -> ())
	local zone = Zones.BY_ID[spot.to]
	local tint = TINTS[spot.to]
	local at = Vector3.new(spot.x, Layout.floorAt(spot.x, spot.z), spot.z)
	local kit = ModelKit.new("Sling_" .. spot.id)
	addDisc(kit, at, spot.radius, tint)
	-- La fourche regarde là où elle envoie
	local goal = Sling.landing(spot)
	local turn = math.atan2(goal.X - at.X, goal.Z - at.Z)
	local foot = CFrame.new(at) * CFrame.Angles(0, turn, 0) * CFrame.new(0, 0, spot.radius - 1.6)
	local fork = CardModel.build({ image = "monde/lancepierre_support", at = foot, width = WIDTH })
	fork.Parent = kit.model
	local band = CardModel.build({ image = "monde/lancepierre_elastique", at = foot, width = WIDTH })
	band.Name = "Band"
	band.Parent = kit.model
	-- Son nombre, planté derrière : le même que sur la porte
	local text = tostring(zone.need)
	for index = 1, #text do
		local side = (index - (#text + 1) / 2) * DIGIT * 0.84
		local card = CardModel.build({
			image = "porte/chiffre_" .. string.sub(text, index, index),
			at = foot * CFrame.new(side, WIDTH * 1.2, 0),
			width = DIGIT,
			hangs = true,
		})
		card.Parent = kit.model
	end
	local seat = Instance.new("Part")
	seat.Name = "Seat"
	seat.Size = Vector3.new(1, 1, 1)
	seat.CFrame = CFrame.new(at + Vector3.new(0, 2, 0))
	seat.Transparency = 1
	seat.Anchored, seat.CanCollide, seat.CanTouch, seat.CanQuery = true, false, false, false
	seat.Parent = kit.model
	local prompt = Instance.new("ProximityPrompt")
	prompt.ObjectText = zone.name
	prompt.ActionText = "Fly!"
	prompt.MaxActivationDistance = spot.radius + 1
	prompt.RequiresLineOfSight = false
	prompt.KeyboardKeyCode = Enum.KeyCode.E
	prompt.GamepadKeyCode = Enum.KeyCode.ButtonX
	prompt.Enabled = false
	prompt.Triggered:Connect(function()
		if not flight then
			ask(spot.id)
		end
	end)
	prompt.Parent = seat
	kit.model.Parent = workspace
	return {
		spot = spot,
		at = at,
		prompt = prompt,
		line = newLine(at, spot.radius, `Find {zone.need} scribbles to fly here`),
	}
end

-- Cette méthode permet de poser tous les lance-pierres lorsque le client démarre.
function SlingView.start(ask: (string) -> ())
	for _, spot in Layout.SLINGS do
		slings[spot.id] = newSling(spot, ask)
	end
end

-- Cette méthode permet de connaître l'invite d'un lance-pierres, pour les tests.
function SlingView.prompt(id: string): ProximityPrompt
	return slings[id].prompt
end

-- Cette méthode permet de savoir si le joueur est en vol : rampes et panier ne le relancent pas.
function SlingView.isFlying(): boolean
	return flight ~= nil
end

-- Cette méthode permet de rendre la main au joueur, à l'arrivée ou s'il n'est plus là.
local function finish()
	local humanoid = flight.humanoid
	flight = nil
	if humanoid.Parent then
		humanoid.PlatformStand = false
	end
end

-- Cette méthode permet d'arrêter le vol en cours lorsque son joueur tombe KO.
function SlingView.cancel()
	if flight then
		finish()
	end
end

-- Cette méthode permet de lancer un joueur lorsque le serveur l'a accepté : sa troupe vole derrière lui, chez tout le monde. `isBlown` : la baleine
-- l'a soufflé, il part d'un coup.
function SlingView.onEvent(event, root: BasePart?, isBlown: boolean?)
	local from = Vector3.new(event.x, event.y, event.z)
	local to = Vector3.new(event.toX, event.toY, event.toZ)
	TroopView.ride(event.playerId, from, to, isBlown)
	if event.playerId ~= player.UserId or not root or flight then
		return
	end
	local humanoid = (root.Parent :: Instance):FindFirstChildOfClass("Humanoid")
	if not humanoid or humanoid.Health <= 0 then
		return
	end
	if not isBlown then
		Audio.play("rise", 0.7)
	end
	humanoid.PlatformStand = true
	local ahead = to - from
	flight = {
		root = root,
		humanoid = humanoid,
		from = root.Position,
		to = to + Vector3.new(0, humanoid.HipHeight + root.Size.Y / 2, 0),
		turn = math.atan2(-ahead.X, -ahead.Z),
		back = Vector3.new(ahead.X, 0, ahead.Z).Unit * -BACK,
		pull = if isBlown then 0 else Sling.PULL,
		age = 0,
		nextDrop = 0,
	}
end

-- Le corps suit la courbe image par image, juste avant la physique : il arrive au stud près, quel que soit ce qu'il survole
RunService.PreSimulation:Connect(function(dt)
	if not flight then
		return
	end
	local root, humanoid = flight.root, flight.humanoid
	if not root.Parent or humanoid.Health <= 0 then
		finish()
		return
	end
	flight.age += dt
	local t = (flight.age - flight.pull) / Sling.FLIGHT
	if t < 0 then
		-- L'élastique se tend : il recule et s'accroupit
		local pull = math.sin(flight.age / Sling.PULL * math.pi / 2)
		root.CFrame = CFrame.new(flight.from + flight.back * pull) * CFrame.Angles(0, flight.turn, 0)
		root.AssemblyLinearVelocity = Vector3.zero
		return
	end
	local at = Sling.at(flight.from, flight.to, t)
	local isLast = t >= 1
	-- Un seul tour en l'air ; il retombe debout, face à sa route
	local eased = math.clamp(t * 1.15, 0, 1)
	local flip = eased * eased * (3 - 2 * eased) * math.pi * 2
	root.CFrame = CFrame.new(at) * CFrame.Angles(0, flight.turn, 0) * CFrame.Angles(-flip, 0, 0)
	root.AssemblyAngularVelocity = Vector3.zero
	root.AssemblyLinearVelocity = if isLast
		then Vector3.zero
		else (Sling.at(flight.from, flight.to, t + 0.01) - at) / (0.01 * Sling.FLIGHT)
	flight.nextDrop -= dt
	if flight.nextDrop <= 0 then
		flight.nextDrop = 0.05
		local ground = Vector3.new(at.X, Layout.groundAt(at.X, at.Z), at.Z)
		Effects.drop(at, function()
			return ground
		end, ModelKit.PAINTS[math.random(1, 3)], 0.7, 1, 0.8)
	end
	if isLast then
		local ground = at - Vector3.new(0, WAIST, 0)
		finish()
		Audio.play("splash")
		Effects.ring(ground, ModelKit.PAINTS[2], 9)
		Effects.burst(ground, ModelKit.PAINTS, 18, 8)
	end
end)

-- Cette méthode permet de tenir à jour les disques à chaque image ; `from` : position du joueur.
function SlingView.step(dt: number, from: Vector3?)
	local open = ZoneView.open()
	for _, sling in slings do
		local isOn = from ~= nil
			and Layout.inside(sling.spot, from.X, from.Z)
			and math.abs(from.Y - WAIST - sling.at.Y) < 4
		local canFly = open[sling.spot.to] == true
		sling.prompt.Enabled = canFly and isOn and flight == nil
		NearTag.step(sling.line, dt, from, sling.at, if isOn and not canFly then true else false)
	end
end

return SlingView
