-- Les vols de la cité du ciel à l'écran : la feuille au pied du haricot, qui emporte dans les nuages, le toboggan de nuage, à côté de la cuve de
-- là-haut, qui ramène devant son atelier, l'avion en papier de Loopy (PaperPlane), qui dépose au plus haut étage peint du château, et le toboggan géant, de la terrasse à la cuve. On monte sur le disque, « E ». Le serveur accepte (server/City), le client de son joueur le fait voler, par la
-- courbe de shared/Lift ; sa troupe vole derrière lui.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Balance = require(Shared:WaitForChild("Balance"))
local Castle = require(Shared:WaitForChild("Castle"))
local City = require(Shared:WaitForChild("City"))
local Layout = require(Shared:WaitForChild("Layout"))
local Lift = require(Shared:WaitForChild("Lift"))
local CardModel = require(Shared:WaitForChild("Models"):WaitForChild("CardModel"))
local ModelKit = require(Shared:WaitForChild("ModelKit"))
local Paper = require(Shared:WaitForChild("Paper"))
local Sky = require(Shared:WaitForChild("Sky"))

local Audio = require(script.Parent:WaitForChild("Audio"))
local Effects = require(script.Parent:WaitForChild("Effects"))
local PaperPlane = require(script.Parent:WaitForChild("PaperPlane"))
local RoofView = require(script.Parent:WaitForChild("RoofView"))
local TroopView = require(script.Parent:WaitForChild("TroopView"))
local WakeView = require(script.Parent:WaitForChild("WakeView"))
local ZoneView = require(script.Parent:WaitForChild("ZoneView"))

local LiftView = {}
local player = Players.LocalPlayer

local WAIST = 3
local GREEN, LIGHT = Color3.fromRGB(75, 200, 75), Color3.fromRGB(150, 232, 120)
local CLOUD, BLUE = Color3.fromRGB(255, 255, 255), Color3.fromRGB(120, 200, 255)
local ORANGE = Color3.fromRGB(255, 138, 31)
local WAYS = {
	up = { words = "The Sky", does = "Ride the leaf!", tint = GREEN },
	down = { words = "Home", does = "Slide home!", tint = BLUE },
	top = { words = "Giant Slide", does = "Slide down!", tint = BLUE },
	plane = { words = "Loopy's plane", does = "Fly to the castle!", tint = ORANGE },
}
-- La feuille du bas, à plat : largeur, profondeur
local LEAF_WIDE, LEAF_DEEP = 10, 5.6
-- Le toboggan géant : autant de morceaux, où le dessin se répète tous les `GIANT_TILE` studs ; les `GIANT_OVER` premiers passent au-dessus des salles
local GIANT, GIANT_TILE, GIANT_OVER = 16, 11, 4
-- La rigole du toboggan, du disque au vide : morceaux, longueur et largeur de chacun ; elle ne plonge qu'une fois passé le bord de l'île
local CHUTE, CHUTE_LONG, CHUTE_WIDE, CHUTE_EDGE, CHUTE_DIP = 6, 5.5, 11, 0.24, 2.4

local folder = Instance.new("Folder")
folder.Name = "Lifts"
local pads: { [string]: any } = {}
-- Les morceaux du toboggan géant : { bed, middle, half }
local chutes: { any } = {}
local plane: any = nil
local flight: any = nil
-- Secondes depuis le départ de notre joueur, au pas de la physique ; elles courent encore après lui, le temps que toute sa troupe arrive
local aloft = 0

-- Cette méthode permet de situer un point de la rigole, à la part `part` de sa longueur.
local function chuteAt(spot, part: number): Vector3
	local dip = math.sin(math.clamp((part - CHUTE_EDGE) / (1 - CHUTE_EDGE), 0, 1) * math.pi)
	return Vector3.new(spot.x, Sky.Y + 0.4 - CHUTE_DIP * dip, spot.z + 4 + part * CHUTE * CHUTE_LONG)
end

-- Cette méthode permet de poser le disque d'un vol, son invite, et ce qui l'annonce : une grande feuille, un avion en papier, ou un toboggan de nuage.
local function newPad(way: string, ask: (string) -> ())
	local spot, style = Lift.spot(way), (WAYS :: any)[way]
	local at = Vector3.new(spot.x, Layout.floorAt(spot.x, spot.z), spot.z)
	local kit = ModelKit.new("Lift_" .. way)
	for index, ring in { { 0, ModelKit.INK }, { 0.3, style.tint }, { spot.radius * 0.3, ModelKit.PAPER } } do
		local wide = (spot.radius - (ring[1] :: number)) * 2
		kit:add({
			shape = "tube",
			size = Vector3.new(0.1, wide, wide),
			at = CFrame.new(at + Vector3.new(0, 0.08 + index * 0.03, 0)) * ModelKit.UPRIGHT,
			color = ring[2],
			name = "LiftDisc",
		})
	end
	if way == "up" then
		-- La feuille du bas, sur laquelle on saute
		local leaf = Paper.part("Leaf", Vector3.new(LEAF_WIDE, 0.05, LEAF_DEEP))
		leaf.CFrame = CFrame.new(at + Vector3.new(0, 0.6, 0))
		CardModel.print(leaf, Enum.NormalId.Top, "cite/haricot_feuille_rempli")
		leaf.Parent = kit.model
	elseif way == "top" then
		for index = 1, GIANT do
			local from, to = Lift.slide((index - 1) / GIANT), Lift.slide(index / GIANT)
			local long = (to - from).Magnitude
			local bed = Paper.part("Chute", Vector3.new(CHUTE_WIDE, 0.05, long + 0.3))
			bed.CFrame = CFrame.lookAt(from:Lerp(to, 0.5), from)
			-- Vu aussi d'en dessous : de la cour, il passe au-dessus des maisons
			for _, face in { Enum.NormalId.Top, Enum.NormalId.Bottom } do
				local print = Paper.tile(bed, face, "cite/toboggan", CHUTE_WIDE)
				print.StudsPerTileV = long / math.max(math.round(long / GIANT_TILE), 1)
			end
			bed.Parent = kit.model
			chutes[index] = { bed = bed, middle = from:Lerp(to, 0.5), half = long / 2 }
		end
	elseif way == "plane" then
		plane = PaperPlane.new(at, kit.model)
	else
		for index = 1, CHUTE do
			local from, to = chuteAt(spot, (index - 1) / CHUTE), chuteAt(spot, index / CHUTE)
			local bed = Paper.part("Chute", Vector3.new(CHUTE_WIDE, 0.05, (to - from).Magnitude + 0.05))
			-- Le haut de l'image vers le disque, le bas vers l'arrivée
			bed.CFrame = CFrame.lookAt(from:Lerp(to, 0.5), from)
			local print = CardModel.print(bed, Enum.NormalId.Top, "cite/toboggan")
			Paper.crop(print, "cite/toboggan", { 0, if index % 2 == 1 then 0 else 256, 512, 256 })
			bed.Parent = kit.model
		end
	end
	local seat = Instance.new("Part")
	seat.Name = "Seat"
	seat.Size = Vector3.new(1, 1, 1)
	seat.CFrame = CFrame.new(at + Vector3.new(0, 2, 0))
	seat.Transparency = 1
	seat.Anchored, seat.CanCollide, seat.CanTouch, seat.CanQuery = true, false, false, false
	seat.Parent = kit.model
	local prompt = Instance.new("ProximityPrompt")
	prompt.ObjectText, prompt.ActionText = style.words, style.does
	prompt.MaxActivationDistance = spot.radius + 2
	prompt.RequiresLineOfSight = false
	prompt.KeyboardKeyCode = Enum.KeyCode.E
	prompt.GamepadKeyCode = Enum.KeyCode.ButtonX
	prompt.Enabled = false
	prompt.Triggered:Connect(function()
		if not flight then
			ask(way)
		end
	end)
	prompt.Parent = seat
	return { spot = spot, at = at, prompt = prompt, model = kit.model }
end

-- Cette méthode permet de poser les trois disques lorsque le client démarre, s'il y a un ciel ; `ask` demande le vol au serveur.
function LiftView.start(ask: (string) -> ())
	if not Sky.isOn() then
		return
	end
	for way in WAYS do
		pads[way] = newPad(way, ask)
	end
	pads.down.model.Parent = folder
	folder.Parent = workspace
	-- Les premiers morceaux sont au-dessus des salles : ils s'effacent s'ils passent devant leur joueur
	for index, chute in chutes do
		if index <= GIANT_OVER then
			RoofView.watch(`chute{index}`, function()
				return chute.bed:GetDescendants()
			end, function(eye: Vector3, body: Vector3, wasAway: boolean)
				local at, half = chute.middle, chute.half + (if wasAway then 2 else 1)
				local box = {
					minX = at.X - CHUTE_WIDE,
					maxX = at.X + CHUTE_WIDE,
					minY = at.Y - half * 0.6,
					maxY = at.Y + half * 0.6,
					minZ = at.Z - half,
					maxZ = at.Z + half,
				}
				return flight == nil
					and (
						Castle.cuts(box, eye, body + Vector3.new(0, 2, 0), 1)
						or Castle.cuts(box, eye, body - Vector3.new(0, 2.5, 0), 1)
					)
			end)
		end
	end
end

-- Cette méthode permet de savoir si l'avion de Loopy porte notre joueur : celui du hangar est alors parti, il n'y en a qu'un (CastleView).
function LiftView.isOnPlane(): boolean
	return flight ~= nil and flight.way == "plane"
end

-- Cette méthode permet de savoir si notre joueur est en vol.
function LiftView.isFlying(): boolean
	return flight ~= nil
end

-- Cette méthode permet de montrer que l'avion refuse des pots trop pleins (raison "heavy" du serveur).
function LiftView.refuse()
	if plane then
		PaperPlane.refuse(plane)
	end
end

-- Cette méthode permet de savoir si une flèche au sol doit mener à la cuve de l'île : l'avion vient de refuser, les pots sont encore trop pleins,
-- et l'on est toujours sur l'île.
function LiftView.isGuiding(): boolean
	return plane ~= nil and PaperPlane.isGuiding(plane)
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
function LiftView.cancel()
	if flight then
		finish()
	end
end

-- Cette méthode permet de faire partir un joueur que le serveur a accepté ; sa troupe le suit, chez tout le monde.
function LiftView.onLift(event)
	local from, to = Vector3.new(event.x, event.y, event.z), Vector3.new(event.toX, event.toY, event.toZ)
	local isOurs = event.playerId == player.UserId
	aloft = if isOurs then 0 else aloft
	-- Par la même courbe que lui, et aussi longtemps : l'un après l'autre, derrière lui
	TroopView.ride(event.playerId, from, to, false, {
		seconds = event.seconds,
		age = if isOurs
			then function(): number
				return aloft
			end
			else nil,
		at = function(a: Vector3, b: Vector3, t: number): Vector3
			return Lift.at(event.way, a, b, t)
		end,
	})
	local character = player.Character
	local root = character and character:FindFirstChild("HumanoidRootPart") :: BasePart?
	local humanoid = character and character:FindFirstChildOfClass("Humanoid")
	if event.playerId ~= player.UserId or flight or not root or not humanoid or humanoid.Health <= 0 then
		return
	end
	humanoid.PlatformStand = true
	Audio.play("rise", if event.way == "down" or event.way == "top" then 1.2 else 0.8)
	flight = {
		root = root,
		humanoid = humanoid,
		way = event.way,
		from = root.Position,
		to = to + Vector3.new(0, humanoid.HipHeight + root.Size.Y / 2, 0),
		seconds = event.seconds,
		age = 0,
		nextDrop = 0,
	}
end

-- Le corps suit la courbe image par image, juste avant la physique, comme au lance-pierres
RunService.PreSimulation:Connect(function(dt)
	aloft += dt
	if not flight then
		return
	end
	local root, humanoid = flight.root, flight.humanoid
	if not root.Parent or humanoid.Health <= 0 then
		finish()
		return
	end
	flight.age += dt
	local t = math.min(flight.age / flight.seconds, 1)
	local at = Lift.at(flight.way, flight.from, flight.to, t)
	-- Debout, face à sa route : au sud sur un toboggan, au nord sinon
	local isSliding = flight.way == "down" or flight.way == "top"
	root.CFrame = CFrame.new(at) * CFrame.Angles(0, if isSliding then math.pi else 0, 0)
	root.AssemblyLinearVelocity, root.AssemblyAngularVelocity = Vector3.zero, Vector3.zero
	flight.nextDrop -= dt
	if flight.nextDrop <= 0 then
		flight.nextDrop = 0.06
		local fall = at - Vector3.new(math.random() * 6 - 3, 14, math.random() * 6 - 3)
		Effects.drop(at, function()
			return fall
		end, if flight.way == "up" then LIGHT else CLOUD, 0.7, 1, 0.9)
	end
	if t >= 1 then
		local way = flight.way
		finish()
		Audio.play("pop", 0.8)
		local ground = at - Vector3.new(0, WAIST, 0)
		Effects.burst(ground, if way == "up" then { CLOUD, LIGHT } else { CLOUD, BLUE }, 16, 8)
	end
end)

-- Cette méthode permet de faire vivre l'avion : léger ou affaissé selon les pots, sous son joueur pendant le vol. `isOn` : il y a un étage où aller.
local function stepPlane(dt: number, from: Vector3?, isOn: boolean)
	pads.plane.model.Parent = if isOn then folder else nil
	if not isOn or not from or Sky.islandAt(from.X, from.Z) ~= "skyTown" then
		-- Tombé KO ou reparti, la flèche vers la cuve n'a plus rien à montrer
		PaperPlane.settle(plane)
	end
	if not isOn then
		return
	end
	local ink, capacity = player:GetAttribute("Ink") or 0, player:GetAttribute("Capacity") or 1
	local isHeavy = ink > capacity * Balance.plane.most
	if not isHeavy then
		PaperPlane.settle(plane)
	end
	local rider = if flight and flight.way == "plane" then flight.root.CFrame else nil
	PaperPlane.step(plane, dt, isHeavy, from, rider)
	local prompt, style = pads.plane.prompt, WAYS.plane
	prompt.ObjectText = if isHeavy then "Too heavy!" else style.words
	prompt.ActionText = if isHeavy then "Empty your jars first" else style.does
end

-- Cette méthode permet de tenir à jour les trois disques à chaque image : la feuille n'est là qu'une fois le haricot fini, l'avion qu'une fois peint un
-- étage du château. `from` : le joueur.
function LiftView.step(dt: number, from: Vector3?)
	if not Sky.isOn() then
		return
	end
	local state = City.read(player:GetAttribute("City") :: string?)
	local canClimb = City.canClimb(state, ZoneView.open())
	-- Le toboggan géant n'est là qu'une fois le château fini, et après son réveil ; de la ville, il ne serait pas à sa place
	local hasTop = canClimb and City.isDone(state, "castle") and not WakeView.isOn()
	local eye = workspace.CurrentCamera.CFrame.Position
	local canFly = canClimb and state.castle.floors > 0
	pads.up.model.Parent = if canClimb then folder else nil
	stepPlane(dt, from, canFly)
	-- De la ville, sa rigole ne ferait que quelques pixels
	pads.down.model.Parent = if Castle.swell(eye.X, eye.Z) < 1.6 then folder else nil
	pads.top.model.Parent = if hasTop and Castle.swell(eye.X, eye.Z) == 1 then folder else nil
	for way, pad in pads do
		local isOn = from ~= nil
			and Layout.inside({ x = pad.spot.x, z = pad.spot.z, radius = pad.spot.radius + 1 }, from.X, from.Z)
			and math.abs(from.Y - WAIST - pad.at.Y) < 5
		local isReady = if way == "plane" then canFly elseif way == "top" then hasTop else canClimb
		pad.prompt.Enabled = isReady and isOn and flight == nil
	end
end

return LiftView
