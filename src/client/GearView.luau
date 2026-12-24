-- Équipement porté par chaque joueur : bocaux sur le dos (niveau d'encre visible, et son compte écrit dessus) et pinceau géant, toujours en main, qui
-- balaie le sol quand il peint. Tout se déduit des attributs du joueur ; rien n'est enregistré ni répliqué.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Layout = require(Shared:WaitForChild("Layout"))
local ModelKit = require(Shared:WaitForChild("ModelKit"))
local Upgrades = require(Shared:WaitForChild("Upgrades"))
local Models = Shared:WaitForChild("Models")
local BrushModel = require(Models:WaitForChild("BrushModel"))
local PotModel = require(Models:WaitForChild("PotModel"))
local Paper = require(Shared:WaitForChild("Paper"))
local Format = require(script.Parent:WaitForChild("Format"))
local Ui = require(script.Parent:WaitForChild("Ui"))

local CARRY = CFrame.new(1.35, -0.1, -0.7) * CFrame.Angles(math.rad(62), 0, math.rad(-14))
-- Le compte d'encre écrit au dos des bocaux : hauteur du texte en studs et distance où il disparaît, pour son porteur puis pour les autres
-- joueurs, qui n'ont pas à le lire ; pixels de toile par stud
local COUNT = { mine = { tall = 1.2, far = 90, fade = 0 }, theirs = { tall = 0.7, far = 34, fade = 0.3 } }
local COUNT_DENSITY = 64
-- Le sien grossit tant qu'il ferait moins de tant de pixels à l'écran, jusqu'à ce nombre de fois : sur un petit téléphone, 9 px ne se lisaient pas
local COUNT_PIXELS, COUNT_MOST = 16, 1.9

-- Le pinceau géant de Méduz (attribut `WideLeft`) : sa taille, et la vitesse à laquelle il grandit puis rapetisse
local GIANT, GROW = 2.1, 9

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

-- Cette méthode permet d'écrire le compte d'encre au dos des bocaux lorsqu'ils viennent d'être construits : « 90/150 », dans le trait du jeu,
-- lisible de dos par son porteur, plus petit et coupé de loin pour les autres.
local function buildCount(gear, torso: BasePart, tier: number, isMine: boolean)
	if gear.count then
		gear.count.part:Destroy()
	end
	local style = if isMine then COUNT.mine else COUNT.theirs
	local reach, wide, tall = PotModel.back(tier)
	-- Assez large pour le plus long compte (« 29.9k/30k »), quels que soient les bocaux
	local width = math.max(wide + 1.4, style.tall * 5.6)
	local part = Paper.part("InkCount", Vector3.new(width, style.tall * 1.5, 0.05))
	part.Anchored = false
	part.Massless = true
	local weld = Instance.new("Weld")
	weld.Part0, weld.Part1 = torso, part
	-- Juste derrière le verre, au tiers haut des bocaux : le niveau d'encre reste visible dessous
	weld.C0 = CFrame.new(0, 0.15 + tall * 0.18, torso.Size.Z / 2 + reach + 0.08)
	weld.Parent = part
	local gui = Instance.new("SurfaceGui")
	gui.Name = "InkCount"
	gui.Face = Enum.NormalId.Back
	gui.SizingMode = Enum.SurfaceGuiSizingMode.FixedSize
	gui.CanvasSize = Vector2.new(width * COUNT_DENSITY, style.tall * 1.5 * COUNT_DENSITY)
	gui.LightInfluence = 0
	gui.MaxDistance = style.far
	gui.Parent = part
	local label = Ui.text({
		Size = UDim2.fromScale(1, 1),
		TextSize = math.round(style.tall * COUNT_DENSITY),
		TextTransparency = style.fade,
	}, gui, true)
	local stroke = label:FindFirstChildOfClass("UIStroke") :: UIStroke
	stroke.Thickness, stroke.Transparency = style.tall * COUNT_DENSITY * 0.11, style.fade
	part.Parent = gear.character
	gear.count = { part = part, label = label, text = "", size = part.Size, grown = 1, isMine = isMine }
end

-- Cette méthode permet de grossir le compte de notre joueur quand l'écran est petit ou la caméra loin, pour qu'il se lise toujours.
local function growCount(count)
	local camera = workspace.CurrentCamera
	local distance = math.max((camera.CFrame.Position - count.part.Position).Magnitude, 1)
	local perStud = camera.ViewportSize.Y / (2 * math.tan(math.rad(camera.FieldOfView) / 2) * distance)
	local grown = math.clamp(COUNT_PIXELS / (COUNT.mine.tall * perStud), 1, COUNT_MOST)
	if math.abs(grown - count.grown) > 0.04 then
		count.grown = grown
		count.part.Size = Vector3.new(count.size.X * grown, count.size.Y * grown, count.size.Z)
	end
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
		wide = 1,
		color = ModelKit.PAINTS[1],
	}
end

-- Cette méthode permet de changer les bocaux ou le pinceau affichés lorsque le palier du joueur a changé.
local function refresh(gear, player: Player)
	local potTier, brushTier = player:GetAttribute("PotTier"), player:GetAttribute("BrushTier")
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
		buildCount(gear, torso, potTier, player == Players.LocalPlayer)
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

-- Cette méthode permet de connaître le bout du pinceau d'un joueur lorsqu'un effet doit l'atteindre ; nil s'il n'en a pas.
function GearView.brushTip(player: Player): Vector3?
	local gear = GearView.gears[player]
	local root = gear and gear.brush and gear.brush.model.PrimaryPart
	return root and (root.CFrame * CFrame.new(0, 0, -3.8 * gear.wide)).Position
end

-- Cette méthode permet de faire grandir le pinceau tant que Méduz l'électrise, puis de le ramener à sa taille.
local function growBrush(gear, isGiant: boolean, dt: number)
	local goal = if isGiant then GIANT else 1
	if gear.wide == goal and gear.wideBrush == gear.brush then
		return
	end
	gear.wide += (goal - gear.wide) * math.min(dt * GROW, 1)
	if math.abs(goal - gear.wide) < 0.01 then
		gear.wide = goal
	end
	-- Un pinceau acheté entre-temps prend la même taille
	gear.wideBrush = gear.brush
	for _, piece in gear.brush.pieces do
		ModelKit.resize(piece, piece.size * gear.wide)
		piece.weld.C0 = CFrame.new(piece.offset.Position * gear.wide) * piece.offset.Rotation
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
		if character and root and (not gear or gear.character ~= character or gear.root ~= root) then
			gear = newGear(character, root)
			GearView.gears[player] = gear
		end
		if gear and character and root then
			refresh(gear, player)
			local at = root.Position
			local ground = Layout.groundAt(at.X, at.Z) + 0.08
			gear.shadow.CFrame = CFrame.new(at.X, ground + 0.03, at.Z) * ModelKit.UPRIGHT
			local blend = math.min(dt * 9, 1)

			-- Niveau d'encre, et son compte au dos des bocaux
			local ink, capacity = player:GetAttribute("Ink") or 0, math.max(player:GetAttribute("Capacity") or 1, 1)
			local level = ink / capacity
			local count = gear.count
			local words = `{Format.short(ink)}/{Format.short(capacity)}`
			if count and count.text ~= words then
				count.text, count.label.Text = words, words
			end
			if count and count.isMine then
				growCount(count)
			end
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
				or (if isLocal then GearView.isPainting else player:GetAttribute("Painting") == true)
			if isPainting and not isLocal and os.clock() - gear.sweepAt > interval then
				GearView.swing(player)
			end
			gear.painting += ((if isPainting then 1 else 0) - gear.painting) * math.min(dt * 14, 1)
			local t = math.clamp((os.clock() - gear.sweepAt) / (interval * 0.8), 0, 1)
			local eased = t * t * (3 - 2 * t)
			local yaw = gear.sweep * (0.95 - 1.9 * eased)
			growBrush(gear, (player:GetAttribute("WideLeft") or 0) > 0, dt)
			-- Géant, il se couche : sa pointe reste au ras du papier
			local dip = (-0.62 - 0.12 * math.sin(t * math.pi)) / (1 + 0.85 * (gear.wide - 1))
			local paint = CFrame.new(0.75, -0.55, -1.35) * CFrame.Angles(0, yaw, 0) * CFrame.Angles(dip, 0, 0)
			if gear.brushWeld then
				local held = CARRY:Lerp(paint, gear.painting)
				gear.brushWeld.C0 = if gear.spin then gear.spin * held else held
			end
		end
	end
end

return GearView
