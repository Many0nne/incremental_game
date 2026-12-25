-- Ce qu'on fait dans les salles du château (docs/design/ciel.md, partie 2) : à l'étage 4, on rebondit sur le lit, jusqu'à l'étagère ; à l'étage 5, « E » à la
-- longue-vue montre toute la ville, et l'on revient en marchant, par la même touche ou par le bouton « Leave ». Chez leur seul joueur, et seulement une fois l'étage peint. Ce qu'on
-- voit : client/CastleView ; les places : shared/Castle.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Castle = require(Shared:WaitForChild("Castle"))
local City = require(Shared:WaitForChild("City"))
local ModelKit = require(Shared:WaitForChild("ModelKit"))
local Sky = require(Shared:WaitForChild("Sky"))

local Audio = require(script.Parent:WaitForChild("Audio"))
local Effects = require(script.Parent:WaitForChild("Effects"))
local LeaveButton = require(script.Parent:WaitForChild("LeaveButton"))
local ShopCamera = require(script.Parent:WaitForChild("ShopCamera"))

local CastleToys = {}
local player = Players.LocalPlayer

local BED_STOREY, SPY_STOREY = 4, 5
-- Du milieu du corps au sol ; au-dessus de tant de studs, il est encore en l'air
local WAIST, TOUCH = 3, 1.4
-- Deux rebonds sont à tant de secondes l'un de l'autre au moins
local REST = 0.3
local FEATHERS = { Color3.fromRGB(250, 250, 252), Color3.fromRGB(214, 198, 255), Color3.fromRGB(143, 91, 255) }
-- Ce que montre la longue-vue : la ville entière, vue d'au-dessus du bord des nuages ; la caméra y va et en revient en tant de secondes
local TOWN_EYE, TOWN_LOOK = Vector3.new(0, 150, -300), Vector3.new(0, 0, 40)
local GO, BACK = 0.8, 0.6
-- Il revient dès qu'il a marché de tant de studs
local WALKED = 3
-- L'appui qui l'ouvre ne la referme pas : une sortie ne compte qu'après tant de secondes
local DEAF = 0.25
-- Le tube de la longue-vue, autour de l'image : épaisseur de son bord, en part de la hauteur de l'écran
local ROUND = 0.92

local clock, bouncedAt = 0, -1
local prompt: ProximityPrompt? = nil
-- La visite à la longue-vue : { from : là où était son joueur, at : depuis quand }
local spying: any = nil
local lens: ScreenGui? = nil
-- L'écran de son bouton de sortie
local exit: ScreenGui? = nil

-- Cette méthode permet de fabriquer le tube noir de la longue-vue : un rond clair au milieu, tout le reste sombre.
local function newLens(): ScreenGui
	local gui = Instance.new("ScreenGui")
	gui.Name = "Spyglass"
	gui.IgnoreGuiInset, gui.ResetOnSpawn, gui.Enabled = true, false, false
	gui.DisplayOrder = -2
	local round = Instance.new("Frame")
	round.AnchorPoint, round.Position = Vector2.new(0.5, 0.5), UDim2.fromScale(0.5, 0.5)
	round.Size = UDim2.fromScale(ROUND, ROUND)
	round.SizeConstraint = Enum.SizeConstraint.RelativeYY
	round.BackgroundTransparency = 1
	local corner = Instance.new("UICorner")
	corner.CornerRadius = UDim.new(0.5, 0)
	corner.Parent = round
	local tube = Instance.new("UIStroke")
	-- Bien plus large que ce qui reste de l'écran, de chaque côté
	tube.Thickness, tube.Color, tube.Transparency = 2400, ModelKit.INK, 0.06
	tube.ApplyStrokeMode = Enum.ApplyStrokeMode.Border
	tube.Parent = round
	round.Parent = gui
	gui.Parent = player:WaitForChild("PlayerGui")
	return gui
end

-- Cette méthode permet de savoir si le joueur regarde dans la longue-vue : c'est un écran ouvert, il ne peint pas.
function CastleToys.isSpying(): boolean
	return spying ~= nil
end

-- Cette méthode permet de fermer la longue-vue ; la caméra revient à son joueur.
local function close()
	spying = nil
	(lens :: ScreenGui).Enabled, (exit :: ScreenGui).Enabled = false, false
	ShopCamera.leave(BACK)
	Audio.play("page", 1.4)
end

-- Cette méthode permet de répondre à la touche ou au bouton de sortie, sans compter l'appui qui vient d'ouvrir.
function CastleToys.leave()
	if spying and clock - spying.at > DEAF then
		close()
	end
end

-- Cette méthode permet de regarder dans la longue-vue.
local function spy()
	local root = player.Character and player.Character:FindFirstChild("HumanoidRootPart") :: BasePart?
	if root and not spying and not ShopCamera.isOn() then
		spying = { from = root.Position, at = clock }
		lens, exit = lens or newLens(), exit or LeaveButton.screen("SpyglassExit", CastleToys.leave);
		(exit :: ScreenGui).Enabled = true
		ShopCamera.go(CFrame.lookAt(TOWN_EYE, TOWN_LOOK), root, GO)
		Audio.play("page", 1.2)
	end
end

-- Cette méthode permet de poser l'invite de la longue-vue lorsque le client démarre, s'il y a un ciel.
function CastleToys.start()
	if not Sky.isOn() then
		return
	end
	local own = Castle.BY_ID[`goods{SPY_STOREY}`].box
	local seat = Instance.new("Part")
	seat.Name = "SpyglassSeat"
	seat.Size = Vector3.one
	seat.CFrame = CFrame.new((own.minX + own.maxX) / 2, own.minY + 4, (own.minZ + own.maxZ) / 2)
	seat.Transparency = 1
	seat.Anchored, seat.CanCollide, seat.CanTouch, seat.CanQuery = true, false, false, false
	local ask = Instance.new("ProximityPrompt")
	ask.ObjectText, ask.ActionText = "Spyglass", "Look at the town"
	ask.MaxActivationDistance = 9
	ask.RequiresLineOfSight = false
	ask.KeyboardKeyCode = Enum.KeyCode.E
	ask.GamepadKeyCode = Enum.KeyCode.ButtonX
	ask.Enabled = false
	ask.Triggered:Connect(spy)
	ask.Parent = seat
	seat.Parent = workspace
	prompt = ask
end

-- Cette méthode permet de relancer en l'air le joueur qui retombe sur le lit.
local function bounce(root: BasePart)
	local bed, at = Castle.BED, Castle.bed()
	local dx, dz = math.abs(root.Position.X - at.X), math.abs(root.Position.Z - at.Z + bed.halfZ)
	local high = root.Position.Y - WAIST - at.Y
	if dx > bed.halfX or dz > bed.halfZ + 0.8 or high > TOUCH or high < -1 or clock - bouncedAt < REST then
		return
	end
	if root.AssemblyLinearVelocity.Y > 5 then
		return
	end
	bouncedAt = clock
	local humanoid = (root.Parent :: Instance):FindFirstChildOfClass("Humanoid")
	if humanoid then
		humanoid:ChangeState(Enum.HumanoidStateType.Freefall)
	end
	local speed = root.AssemblyLinearVelocity
	root.AssemblyLinearVelocity = Vector3.new(speed.X, bed.lift, speed.Z)
	Audio.play("pop", 0.7 + math.random() * 0.2)
	Effects.burst(at + Vector3.new(root.Position.X - at.X, 2.5, -bed.halfZ), FEATHERS, 8, 6, 1)
end

-- Cette méthode permet de faire vivre les salles à chaque image ; `root` : le corps du joueur, nil s'il n'en a plus.
function CastleToys.step(dt: number, root: BasePart?)
	if not Sky.isOn() then
		return
	end
	clock += dt
	local floors = City.read(player:GetAttribute("City") :: string?).castle.floors
	local storey = root and Sky.storeyAt(root.Position.X, root.Position.Z)
	if prompt then
		prompt.Enabled = floors >= SPY_STOREY and storey == SPY_STOREY and not ShopCamera.isOn()
	end
	if spying then
		-- Le tube n'apparaît qu'une fois la caméra arrivée
		(lens :: ScreenGui).Enabled = clock - spying.at > GO * 0.8
		if not root or (root.Position - spying.from).Magnitude > WALKED or not ShopCamera.isOn() then
			close()
		end
	elseif root and storey == BED_STOREY and floors >= BED_STOREY then
		bounce(root)
	end
end

return CastleToys
