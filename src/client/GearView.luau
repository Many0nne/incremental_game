-- Équipement porté par chaque joueur : bocaux sur le dos (niveau d'encre visible) et pinceau géant, qui balaie le sol tant qu'il l'a en
-- main (BrushTool). Tout se déduit des attributs du joueur et de son outil ; rien n'est enregistré ni répliqué.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local BrushTool = require(Shared:WaitForChild("BrushTool"))
local Layout = require(Shared:WaitForChild("Layout"))
local ModelKit = require(Shared:WaitForChild("ModelKit"))
local Upgrades = require(Shared:WaitForChild("Upgrades"))
local Models = Shared:WaitForChild("Models")
local BrushModel = require(Models:WaitForChild("BrushModel"))
local PotModel = require(Models:WaitForChild("PotModel"))

local CARRY = CFrame.new(1.35, -0.1, -0.7) * CFrame.Angles(math.rad(62), 0, math.rad(-14))

-- `isPainting` : notre joueur peint en ce moment (les autres : attribut `Painting`)
local GearView = { gears = {}, isPainting = false }

-- Cette méthode permet de souder un modèle au personnage lorsqu'il en change ou réapparaît.
local function attach(kit, part: BasePart, offset: CFrame, parent: Instance): Weld
	local root = kit:weld()
	local weld = Instance.new("Weld")
	weld.Part0 = part
	weld.Part1 = root
	weld.C0 = offset
	weld.Parent = root
	kit.model.Parent = parent
	return weld
end

-- Cette méthode permet de préparer l'équipement d'un personnage, et la pastille d'ombre à ses pieds, lorsqu'il apparaît.
local function newGear(character: Model, root: BasePart)
	local shadow = ModelKit.blob(3)
	shadow.Parent = character
	return {
		character = character,
		root = root,
		shadow = shadow,
		level = 0,
		sweep = 1,
		sweepAt = -10,
		painting = 0,
		color = ModelKit.PAINTS[1],
	}
end

-- Cette méthode permet de changer les bocaux ou le pinceau affichés lorsque le palier du joueur a changé, ou qu'il range son pinceau.
local function refresh(gear, player: Player)
	local potTier, brushTier = player:GetAttribute("PotTier"), player:GetAttribute("BrushTier")
	local isHeld = BrushTool.find(gear.character) ~= nil
	if potTier and gear.potTier ~= potTier then
		if gear.pots then
			gear.pots.model:Destroy()
		end
		local torso = (
			gear.character:FindFirstChild("UpperTorso")
			or gear.character:FindFirstChild("Torso")
			or gear.root
		) :: BasePart
		gear.pots, gear.liquids = PotModel.build(potTier, false)
		attach(gear.pots, torso, CFrame.new(0, 0.15, torso.Size.Z / 2), gear.character)
		gear.potTier = potTier
		gear.shownLevel = nil
	end
	if brushTier and gear.brushTier ~= brushTier then
		if gear.brush then
			gear.brush.model:Destroy()
		end
		gear.brush = BrushModel.build(brushTier, false)
		gear.brushWeld = attach(gear.brush, gear.root, CARRY, gear.character)
		gear.brushTier = brushTier

		local humanoid = gear.character:FindFirstChildOfClass("Humanoid")
		local hand, arm = gear.character:FindFirstChild("RightHand"), gear.character:FindFirstChild("RightUpperArm")
		if humanoid and hand and arm then
			local reach = gear.reach or Instance.new("IKControl")
			reach.Name = "HoldBrush"
			reach.Type = Enum.IKControlType.Position
			reach.EndEffector = hand
			reach.ChainRoot = arm
			reach.Target = gear.brush.model.PrimaryPart
			reach.SmoothTime = 0
			reach.Parent = humanoid
			gear.reach = reach
		end
		gear.isHeld = nil
	end
	if gear.brush and gear.isHeld ~= isHeld then
		gear.isHeld = isHeld
		gear.brush.model.Parent = if isHeld then gear.character else nil
		if gear.reach then
			gear.reach.Enabled = isHeld
		end
	end
end

-- Cette méthode permet de teindre les poils et l'encre des bocaux lorsqu'un dessin vient d'être fini.
function GearView.tint(player: Player, color: Color3)
	local gear = GearView.gears[player]
	if gear then
		gear.color = color
	end
end

-- Cette méthode permet de lancer un balayage du pinceau, une fois à droite, une fois à gauche, lorsqu'un coup part.
function GearView.swing(player: Player)
	local gear = GearView.gears[player]
	if gear then
		gear.sweep = -gear.sweep
		gear.sweepAt = os.clock()
	end
end

-- Cette méthode permet de faire tourner le pinceau avec son joueur pendant un saut (nil : fini) ; les bocaux, eux, sont
-- soudés à son dos et suivent d'eux-mêmes.
function GearView.spin(player: Player, spin: CFrame?)
	local gear = GearView.gears[player]
	if gear then
		gear.spin = spin
	end
end

-- Cette méthode permet de connaître le haut des bocaux lorsqu'une goutte d'encre doit y tomber.
function GearView.potTop(player: Player): Vector3
	local gear = GearView.gears[player]
	if gear and gear.pots and gear.pots.model.PrimaryPart then
		return (gear.pots.model.PrimaryPart.CFrame * CFrame.new(0, 1.2, 1)).Position
	end
	return Vector3.zero
end

-- Cette méthode permet d'oublier l'équipement d'un joueur lorsqu'il quitte le serveur.
function GearView.remove(player: Player)
	GearView.gears[player] = nil
end

-- Cette méthode permet d'animer l'équipement de tous les joueurs à chaque image.
function GearView.step(dt: number)
	for _, player in Players:GetPlayers() do
		local character = player.Character
		local root = character and character:FindFirstChild("HumanoidRootPart") :: BasePart?
		local gear = GearView.gears[player]
		if character and root and (not gear or gear.character ~= character) then
			gear = newGear(character, root)
			GearView.gears[player] = gear
		end
		if gear and character and root then
			refresh(gear, player)
			local at = root.Position
			local ground = Layout.groundAt(at.X, at.Z) + 0.08
			gear.shadow.CFrame = CFrame.new(at.X, ground + 0.03, at.Z) * ModelKit.UPRIGHT
			local blend = math.min(dt * 9, 1)

			-- Niveau d'encre
			local level = (player:GetAttribute("Ink") or 0) / math.max(player:GetAttribute("Capacity") or 1, 1)
			gear.level += (level - gear.level) * blend
			if gear.liquids and (not gear.shownLevel or math.abs(gear.shownLevel - gear.level) > 0.004) then
				gear.shownLevel = gear.level
				PotModel.setLevel(gear.liquids, gear.level)
			end
			for _, kit in { gear.pots, gear.brush } do
				for _, piece in kit.pieces do
					if piece.part.Name == "Paint" then
						piece.part.Color = piece.part.Color:Lerp(gear.color, blend * 0.5)
					end
				end
			end

			-- Pinceau : porté à l'épaule, ou balayant devant soi. Les autres joueurs sont animés sur leur seul attribut
			local interval = Upgrades.strokeInterval(player:GetAttribute("BrushNotch") or 0)
			local isLocal = player == Players.LocalPlayer
			-- Bouton relâché : le balayage commencé se finit, aucun autre ne part
			local isPainting = os.clock() - gear.sweepAt < interval * 0.8
				or (if isLocal then GearView.isPainting else gear.isHeld and player:GetAttribute("Painting") == true)
			if isPainting and not isLocal and os.clock() - gear.sweepAt > interval then
				GearView.swing(player)
			end
			gear.painting += ((if isPainting then 1 else 0) - gear.painting) * math.min(dt * 14, 1)
			local t = math.clamp((os.clock() - gear.sweepAt) / (interval * 0.8), 0, 1)
			local eased = t * t * (3 - 2 * t)
			local yaw = gear.sweep * (0.95 - 1.9 * eased)
			local dip = -0.62 - 0.12 * math.sin(t * math.pi)
			local paint = CFrame.new(0.75, -0.55, -1.35) * CFrame.Angles(0, yaw, 0) * CFrame.Angles(dip, 0, 0)
			if gear.brushWeld then
				local held = CARRY:Lerp(paint, gear.painting)
				gear.brushWeld.C0 = if gear.spin then gear.spin * held else held
			end
		end
	end
end

return GearView
