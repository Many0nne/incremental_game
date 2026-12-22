-- Décor à colorier, vu par son seul joueur : une silhouette de papier debout, la peinture qui monte, puis le vrai volume,
-- pour toujours, avec sa couleur qui déborde sur le sol. L'état vient du serveur (canal Scenery).
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Art = require(Shared:WaitForChild("Art"))
local Balance = require(Shared:WaitForChild("Balance"))
local Layout = require(Shared:WaitForChild("Layout"))
local ModelKit = require(Shared:WaitForChild("ModelKit"))
local Paper = require(Shared:WaitForChild("Paper"))
local SceneryModel = require(Shared:WaitForChild("Models"):WaitForChild("SceneryModel"))

local Audio = require(script.Parent:WaitForChild("Audio"))
local Effects = require(script.Parent:WaitForChild("Effects"))

local SceneryView = {}

local GROW_SECONDS, SPILL_SECONDS = 0.7, 1.6
-- Largeur du papier (studs), images, couleur et rayon de la tache qui déborde
local STYLES = {
	ramp = {
		width = 25,
		line = "decor/rampe_trait",
		fill = "decor/rampe_rempli",
		spill = Color3.fromRGB(255, 220, 160),
		reach = 17,
	},
	bus = {
		width = 28,
		line = "decor/bus_trait",
		fill = "decor/bus_rempli",
		spill = Color3.fromRGB(255, 226, 130),
		reach = 19,
	},
	bridge = {
		width = 25,
		line = "decor/pont_trait",
		fill = "decor/pont_rempli",
		spill = Color3.fromRGB(255, 206, 170),
		reach = 13,
		-- La silhouette se dresse sur la berge sud, le vrai pont enjambe la rivière
		forward = 9,
	},
}

local player = Players.LocalPlayer
local items = {}
local gate: BasePart, river: BasePart
local folder = Instance.new("Folder")
folder.Name = "Scenery"
folder.Parent = workspace

-- Cette méthode permet de créer l'étiquette d'une silhouette : son nom et ce qu'il lui manque.
local function buildTag(anchor: BasePart, height: number)
	local gui = Instance.new("BillboardGui")
	gui.Size = UDim2.fromScale(11, 3.6)
	gui.StudsOffsetWorldSpace = Vector3.new(0, height / 2 + 2.6, 0)
	gui.LightInfluence = 0
	gui.MaxDistance = 170
	gui.Adornee = anchor
	gui.ResetOnSpawn = false
	local card = Instance.new("Frame")
	card.Size = UDim2.fromScale(1, 1)
	card.BackgroundColor3 = ModelKit.PAPER
	card.Parent = gui
	local corner = Instance.new("UICorner")
	corner.CornerRadius = UDim.new(0.3, 0)
	corner.Parent = card
	local edge = Instance.new("UIStroke")
	edge.ApplyStrokeMode = Enum.ApplyStrokeMode.Border
	edge.Thickness = 3
	edge.Color = ModelKit.INK
	edge.Parent = card
	local text = Instance.new("TextLabel")
	text.Position = UDim2.fromScale(0.06, 0.14)
	text.Size = UDim2.fromScale(0.88, 0.72)
	text.BackgroundTransparency = 1
	text.Font = Enum.Font.FredokaOne
	text.TextScaled = true
	text.TextColor3 = ModelKit.INK
	text.Parent = card
	gui.Parent = player:WaitForChild("PlayerGui")
	return { gui = gui, text = text, card = card }
end

-- Cette méthode permet de dresser une silhouette de papier à sa place lorsque le client démarre.
local function newItem(index: number)
	local spot = Layout.SCENERY[index]
	local style = STYLES[spot.kind]
	local pixels = Art.size(style.line)
	local width = style.width * spot.scale
	local height = width * pixels.Y / pixels.X
	local base = CFrame.new(spot.x, Layout.GROUND_Y, spot.z) * CFrame.Angles(0, math.rad(spot.turn), 0)
	local part = Paper.part(spot.id, Vector3.new(width, height, 0.05))
	-- Face avant (-Z) tournée vers le sud
	part.CFrame = base * CFrame.new(0, height / 2, style.forward or 0) * CFrame.Angles(0, math.pi, 0)
	local canvas = Paper.canvas(part, Enum.NormalId.Front, width, height)
	Paper.image(canvas, style.line, 1)
	local fill = Paper.image(canvas, style.fill, 2)
	local gradient = Paper.gradient(fill, "wipe")
	gradient.Rotation = -90
	fill.Visible = false
	part.Parent = folder
	return {
		index = index,
		spot = spot,
		style = style,
		cost = Balance.scenery[spot.id],
		base = base,
		sheet = part,
		fill = fill,
		gradient = gradient,
		tag = buildTag(part, height),
		level = 0,
		shown = 0,
		age = -1,
	}
end

-- Cette méthode permet de préparer toutes les silhouettes lorsque le client démarre (cède jusqu'à l'arrivée de la carte).
function SceneryView.start()
	local world = workspace:WaitForChild("World")
	gate = world:WaitForChild("Walls"):WaitForChild("BridgeGate") :: BasePart
	river = world:WaitForChild("Map"):WaitForChild("River") :: BasePart
	for index in Layout.SCENERY do
		items[index] = newItem(index)
	end
end

-- Cette méthode permet de connaître le sommet d'un élément lorsqu'un mot doit s'afficher au-dessus.
function SceneryView.position(index: number): Vector3
	local item = items[index]
	return item.sheet.Position
end

-- Cette méthode permet de trouver le premier élément à colorier que le joueur peut s'offrir (encre ou pages), pour la
-- consigne ; renvoie son numéro.
function SceneryView.affordable(ink: number, pages: number): number?
	for index, item in items do
		if item.level < 1 then
			local cost = item.cost
			if if cost.pages then pages >= cost.pages else ink >= cost.ink * (1 - item.level) then
				return index
			end
		end
	end
	return nil
end

-- Cette méthode permet de savoir si un élément payé en pages attend ses coups de pinceau, pour la consigne.
function SceneryView.isReady(id: string, pages: number): boolean
	for _, item in items do
		if item.spot.id == id then
			return item.level < 1 and item.cost.pages ~= nil and pages >= item.cost.pages
		end
	end
	return false
end

-- Cette méthode permet de faire surgir le volume et déborder sa couleur lorsqu'un élément vient d'être fini ; `silent` :
-- il l'était déjà quand le joueur a chargé.
local function finish(item, silent: boolean)
	item.kit = SceneryModel.build(item.spot.kind)
	item.kit.model.Parent = folder
	item.sheet.Parent = nil
	item.tag.gui.Enabled = false
	item.age = if silent then SPILL_SECONDS else 0
	local spill = Instance.new("Part")
	spill.Name = "Spill"
	spill.Shape = Enum.PartType.Cylinder
	spill.Color = item.style.spill
	spill.Material = Enum.Material.SmoothPlastic
	spill.Anchored = true
	spill.CanCollide = false
	spill.CanTouch = false
	spill.CanQuery = false
	spill.CastShadow = false
	spill.CFrame = CFrame.new(item.spot.x, Layout.GROUND_Y + 0.03, item.spot.z) * ModelKit.UPRIGHT
	spill.Parent = folder
	item.spill = spill
	if item.spot.kind == "bridge" then
		-- Le passage s'ouvre pour ce joueur seulement, et la rivière prend sa couleur
		spill.Parent = nil
		gate.CanCollide = false
		item.river = river
	end
	if silent then
		return
	end
	local at = item.sheet.Position
	Audio.play("rise")
	Effects.burst(at, ModelKit.PAINTS, 34, 13)
	Effects.label(
		at + Vector3.new(0, 7, 0),
		if item.spot.kind == "bridge" then "BRIDGE OPEN!" else "COLORED!",
		ModelKit.GOLD,
		true
	)
end

-- Cette méthode permet d'appliquer l'état du décor reçu du serveur : { numéro, remplissage }. `first` : premier envoi.
function SceneryView.apply(list, first: boolean)
	for _, data in list do
		local item = items[data[1]]
		item.level = data[2]
		if first then
			item.shown = item.level
			item.dirty = true
		end
		if item.level >= 1 and not item.kit and first then
			finish(item, true)
		end
	end
end

-- Cette méthode permet de réagir à un coup de pinceau sur le décor : gouttes, ou explication de ce qui manque.
function SceneryView.onStroke(event, from: Vector3?)
	local item = items[event.index]
	local at = item.sheet.Position
	if event.result == "dry" then
		Audio.play("deny")
		Effects.label(at, "Bring ink in your jars!", Color3.fromRGB(255, 120, 90))
	elseif event.result == "pages" then
		Audio.play("deny")
		Effects.label(at, "Turn more pages first!", Color3.fromRGB(255, 120, 90))
	else
		Audio.play("pop", 0.7 + item.level * 0.7)
		if from then
			for _ = 1, 4 do
				Effects.drop(from, function()
					return at
				end, ModelKit.PAINTS[math.random(1, 3)], 0.35 + math.random() * 0.15, 3, 0.7)
			end
		end
	end
end

-- Cette méthode permet de poser le volume à la taille `scale` (rebond de l'apparition).
local function place(item, scale: number)
	local whole = scale * item.spot.scale
	for _, piece in item.kit.pieces do
		ModelKit.resize(piece, piece.size * whole)
		piece.part.CFrame = item.base * CFrame.new(piece.offset.Position * whole) * piece.offset.Rotation
	end
end

-- Cette méthode permet d'écrire ce qui manque à une silhouette lorsque l'encre ou les pages changent.
local function describe(item, pages: number): (string, boolean)
	local cost = item.cost
	if cost.pages then
		local left = cost.pages - pages
		if left > 0 then
			return `{cost.name}: turn {left} more page{if left > 1 then "s" else ""}`, false
		end
		return `{cost.name}: paint it!`, true
	end
	local left = math.ceil(cost.ink * (1 - item.level))
	return `{cost.name}: {left} ink`, (player:GetAttribute("Ink") or 0) >= left
end

-- Cette méthode permet d'animer le décor à chaque image : peinture qui monte, volume qui surgit, couleur qui déborde.
function SceneryView.step(dt: number)
	local camera = workspace.CurrentCamera.CFrame.Position
	local pages = player:GetAttribute("PagesTurned") or 0
	for _, item in items do
		if not item.kit then
			if item.shown ~= item.level or item.dirty then
				item.dirty = false
				item.shown += (item.level - item.shown) * math.min(dt * 8, 1)
				if math.abs(item.level - item.shown) < 0.004 then
					item.shown = item.level
				end
				item.fill.Visible = item.shown > 0
				Paper.wipe(item.gradient, item.shown)
			end
			if item.shown >= 1 then
				finish(item, false)
			else
				local text, ready = describe(item, pages)
				item.tag.text.Text = text
				item.tag.card.BackgroundColor3 = if ready then ModelKit.GOLD else ModelKit.PAPER
				item.tag.gui.Enabled = (camera - item.sheet.Position).Magnitude > 14
			end
		elseif item.age >= 0 then
			item.age += dt
			local t = math.min(item.age / GROW_SECONDS, 1)
			if not item.placed then
				place(item, 1 - (1 - t) ^ 3 + 0.22 * math.sin(t * math.pi) * (1 - t * 0.5))
				item.placed = t >= 1
			end
			local spilled = math.min(item.age / SPILL_SECONDS, 1)
			local radius = item.style.reach * item.spot.scale * (1 - (1 - spilled) ^ 3)
			item.spill.Size = Vector3.new(0.06, radius * 2, radius * 2)
			if item.river then
				item.river.Color = ModelKit.RIVER_PAPER:Lerp(ModelKit.RIVER, spilled)
			end
			if spilled >= 1 then
				item.age = -1
			end
		end
	end
end

return SceneryView
