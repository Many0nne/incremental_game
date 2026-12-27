-- Ce qu'on voit dans le monde des achats en Robux (shared/Premium) : la cuve volante au-dessus de l'épaule, la traînée arc-en-ciel du pack, la troupe qui
-- éclabousse quand elle est en fête, et la fête d'un achat. Tout se lit dans les attributs des joueurs (server/Purchases) : les autres le voient aussi.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local CardModel = require(Shared:WaitForChild("Models"):WaitForChild("CardModel"))
local ModelKit = require(Shared:WaitForChild("ModelKit"))
local Paper = require(Shared:WaitForChild("Paper"))
local Premium = require(Shared:WaitForChild("Premium"))

local Audio = require(script.Parent:WaitForChild("Audio"))
local Effects = require(script.Parent:WaitForChild("Effects"))
local TroopView = require(script.Parent:WaitForChild("TroopView"))

local PerkShow = {}

local WHITE = Color3.new(1, 1, 1)
-- La cuve volante : largeur de son image et de son nuage, sa place par rapport au joueur (à droite de l'écran, en haut), et comme elle flotte
local VAT, CLOUD, SIDE, HIGH, FLOAT, CHASE = 5, 5.6, 7.5, 7.5, 0.35, 6
-- Plus loin que cela, elle rejoint son joueur d'un coup
local LOST = 60
-- La traînée, un ruban par couleur côte à côte : demi-largeur de l'ensemble, durée, et hauteur au-dessus du sol
local HALF, LASTS, LOW = 1.5, 1.8, 0.3
-- La troupe en fête : une éclaboussure toutes les tant de secondes, chacun son tour
local SPLASH_EVERY = 0.2
-- Ce que crie un achat
local CRIES = {
	pay = "2x COINS!",
	party = "CREW PARTY!",
	vat = "FLYING VAT!",
	pour = "QUICK POUR!",
	jars = "BIG JARS!",
	pack = "STARTER PACK!",
}

local player = Players.LocalPlayer
local clock, nextSplash, turn = 0, 0, 0
-- [joueur] = { root, vat, cloud, at, streak }
local shows: { [Player]: any } = {}

-- Cette méthode permet d'enlever ce qu'un joueur montrait : il s'en va, ou change de corps.
local function clear(owner: Player)
	local show = shows[owner]
	for _, name in { "vat", "cloud" } do
		if show and show[name] then
			show[name]:Destroy()
		end
	end
	for _, piece in show and show.streak or {} do
		piece:Destroy()
	end
	shows[owner] = nil
end

-- Cette méthode permet de poser ou de ranger la cuve volante d'un joueur.
local function setVat(show, isOn: boolean)
	if isOn == (show.vat ~= nil) then
		return
	elseif not isOn then
		show.vat:Destroy()
		show.cloud:Destroy()
		show.vat, show.cloud, show.at = nil, nil, nil
		return
	end
	for name, spec in
		{
			vat = { image = "atelier/cuve", width = VAT },
			cloud = { image = "cite/nuage_touffe_a", width = CLOUD },
		}
	do
		local part = Paper.part("FlyingVat", Vector3.new(spec.width, CardModel.measure(spec.image, spec.width), 0.05))
		CardModel.print(part, Enum.NormalId.Back, spec.image)
		part.Parent = workspace
		show[name] = part
	end
end

-- Cette méthode permet de faire flotter la cuve à côté de son joueur, face à la caméra.
local function stepVat(show, dt: number)
	local camera = workspace.CurrentCamera.CFrame
	local right = Vector3.new(camera.RightVector.X, 0, camera.RightVector.Z).Unit
	local goal = show.root.Position + right * SIDE + Vector3.new(0, HIGH + math.sin(clock * 2) * FLOAT, 0)
	show.at = if show.at and (show.at - goal).Magnitude < LOST
		then show.at:Lerp(goal, 1 - math.exp(-dt * CHASE))
		else goal
	-- L'image est au dos de la pièce : +Z vers la caméra
	local face = CFrame.lookAt(show.at, show.at - (camera.Position - show.at))
	show.vat.CFrame = face
	show.cloud.CFrame = face * CFrame.new(0, -VAT * 0.6, 0.12)
end

-- Cette méthode permet d'accrocher aux pieds d'un joueur la traînée de son pack, un ruban par couleur, ou de l'enlever.
local function setStreak(show, isOn: boolean)
	if isOn == (show.streak ~= nil) then
		return
	elseif not isOn then
		for _, piece in show.streak do
			piece:Destroy()
		end
		show.streak = nil
		return
	end
	show.streak = {}
	local humanoid = show.root.Parent and show.root.Parent:FindFirstChildOfClass("Humanoid")
	local feet = -show.root.Size.Y / 2 - (if humanoid then humanoid.HipHeight else 2) + LOW
	local colors = Premium.pack.streak
	local wide = 2 * HALF / #colors
	for index, color in colors do
		local ends = {}
		for edge = 1, 2 do
			local hold = Instance.new("Attachment")
			hold.Name = "Streak"
			hold.Position = Vector3.new(-HALF + (index + edge - 2) * wide, feet, 0.4)
			hold.Parent = show.root
			ends[edge] = hold
			table.insert(show.streak, hold)
		end
		local trail = Instance.new("Trail")
		trail.Name = "RainbowTrail"
		trail.Attachment0, trail.Attachment1 = ends[1], ends[2]
		trail.Color = ColorSequence.new(color)
		-- Franche presque jusqu'au bout : à demi effacée, elle se perdait sur le papier
		trail.Transparency = NumberSequence.new({
			NumberSequenceKeypoint.new(0, 0),
			NumberSequenceKeypoint.new(0.75, 0),
			NumberSequenceKeypoint.new(1, 1),
		})
		trail.Lifetime, trail.MinLength = LASTS, 0.2
		trail.LightInfluence, trail.LightEmission = 0, 0
		trail.FaceCamera = false
		trail.Parent = show.root
		table.insert(show.streak, trail)
	end
end

-- Cette méthode permet de faire éclabousser la troupe en fête, un gribouillis après l'autre.
local function stepParty()
	if clock < nextSplash or (player:GetAttribute("PartyLeft") or 0) <= 0 then
		return
	end
	nextSplash = clock + SPLASH_EVERY
	local troop = {}
	for id in TroopView.troops[player.UserId] or {} do
		table.insert(troop, id)
	end
	table.sort(troop)
	turn += 1
	local id = troop[turn % math.max(#troop, 1) + 1]
	local at = id and TroopView.place(player.UserId, id)
	if at then
		Effects.burst(at + Vector3.new(0, 2.5, 0), ModelKit.PAINTS, 4, 3, 1.1)
	end
end

-- Cette méthode permet de situer le dessus de la cuve volante de notre joueur, où tombe l'encre qu'il verse ; nil : elle n'est pas là.
function PerkShow.vatTop(): Vector3?
	local show = shows[player]
	return if show and show.vat then show.vat.Position + Vector3.new(0, VAT * 0.32, 0) else nil
end

-- Cette méthode permet de fêter un achat, ou un article pris dans la réserve, là où est le joueur. L'averse se crie toute seule en tombant.
function PerkShow.cheer(id: string)
	local character = player.Character
	local root = character and character:FindFirstChild("HumanoidRootPart") :: BasePart?
	Audio.play("buy")
	Audio.play("cheer")
	TroopView.cheer(player.UserId, 1.8)
	if not root then
		return
	end
	local ground = root.Position - Vector3.new(0, 2.8, 0)
	Effects.ring(ground, ModelKit.GOLD, 16)
	Effects.burst(ground, { ModelKit.GOLD, ModelKit.PAINTS[1], ModelKit.PAINTS[2], WHITE }, 26, 9)
	if CRIES[id] then
		Effects.label(root.Position + Vector3.new(0, 5, 0), CRIES[id], ModelKit.GOLD, true)
	end
end

-- Cette méthode permet de fêter l'encre payée par la cuve volante.
function PerkShow.burp()
	local top = PerkShow.vatTop()
	if top then
		Effects.burst(top, { ModelKit.GOLD, WHITE }, 14, 5)
	end
end

-- Cette méthode permet d'animer ce que montrent tous les joueurs à chaque image ; `isShopping` : notre joueur regarde une étagère, sa cuve boucherait la vue.
function PerkShow.step(dt: number, isShopping: boolean)
	clock += dt
	for owner in shows do
		if owner.Parent ~= Players then
			clear(owner)
		end
	end
	for _, owner in Players:GetPlayers() do
		local character = owner.Character
		local root = character and character:FindFirstChild("HumanoidRootPart") :: BasePart?
		local show = shows[owner]
		if show and show.root ~= root then
			clear(owner)
			show = nil
		end
		if root then
			show = show or { root = root }
			shows[owner] = show
			local isInTheWay = isShopping and owner == player
			setVat(show, (owner:GetAttribute("VatLeft") or 0) > 0 and not isInTheWay)
			setStreak(show, owner:GetAttribute("Streak") == true)
			if show.vat then
				stepVat(show, dt)
			end
		end
	end
	stepParty()
end

return PerkShow
