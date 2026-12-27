-- Les chances de la prochaine boulette, avant de la payer : tous les gribouillis possibles, chacun avec sa chance exacte, garanties comprises (shared/Odds). S'ouvre
-- par le bouton « Odds » de sa fiche, au kiosque (ShopPanel). La règle de Roblox le demande dès que des Robux peuvent aider à payer un tirage.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Album = require(Shared:WaitForChild("Album"))
local Balance = require(Shared:WaitForChild("Balance"))
local Characters = require(Shared:WaitForChild("Characters"))
local ModelKit = require(Shared:WaitForChild("ModelKit"))
local Odds = require(Shared:WaitForChild("Odds"))
local Rarity = require(Shared:WaitForChild("Rarity"))

local Audio = require(script.Parent:WaitForChild("Audio"))
local LeaveButton = require(script.Parent:WaitForChild("LeaveButton"))
local ScrollCue = require(script.Parent:WaitForChild("ScrollCue"))
local Ui = require(script.Parent:WaitForChild("Ui"))

local OddsView = { isOpen = false }

local INK, PAPER, SOFT = ModelKit.INK, ModelKit.PAPER, Color3.fromRGB(110, 100, 145)
-- Panneau, en unités ; colonnes et taille d'un gribouillis ; hauteur du titre d'une rareté
local WIDE, PAD, HEAD, COLUMNS, CELL, TIER, GAP = 690, 16, 88, 3, 58, 36, 8
-- La ligne du total, toujours à l'écran sous la liste, et la marge sous elle
local FOOT, BOTTOM = 26, 10

local gui, scale, panel, list, rules, total, cue
local rows: { Instance } = {}
-- Le carnet dessiné : rien n'est refait tant qu'il n'a pas changé
local shown: any = nil
-- Hauteur de la liste écrite
local content = 0

-- Cette méthode permet d'écrire une rareté : son nom, sa chance en tout, puis chacun de ses gribouillis ; ceux qui manquent au joueur restent une ombre. Renvoie la
-- hauteur suivante.
local function drawTier(tier, y: number): number
	local title = Ui.text({
		Position = UDim2.fromOffset(2, y + 2),
		Size = UDim2.new(1, -16, 0, TIER - 6),
		BackgroundTransparency = 0,
		BackgroundColor3 = tier.rarity.color,
		Text = `{tier.rarity.name}: {tier.text}`,
		TextSize = 23,
	}, list, true)
	Ui.new("UICorner", { CornerRadius = UDim.new(0, 9) }, title)
	table.insert(rows, title)
	y += TIER
	local wide = (WIDE - 2 * PAD - 14) / COLUMNS
	for index, row in tier.rows do
		local column, line = (index - 1) % COLUMNS, (index - 1) // COLUMNS
		local cell = Ui.new("Frame", {
			Name = row.id,
			Position = UDim2.fromOffset(column * wide, y + line * (CELL + 4)),
			Size = UDim2.fromOffset(wide - 6, CELL),
			BackgroundTransparency = 1,
		}, list)
		local sticker = Ui.sticker(cell, false, 2)
		sticker.frame.Position, sticker.frame.Size = UDim2.fromOffset(CELL / 2, CELL / 2), UDim2.fromOffset(CELL, CELL)
		Ui.showSticker(sticker, row.id, row.isNew)
		Ui.text({
			Position = UDim2.fromOffset(CELL + 6, 3),
			Size = UDim2.new(1, -CELL - 6, 0, 26),
			Text = Characters.BY_ID[row.id].name .. (if row.isNew then " (new)" else ""),
			TextSize = 21,
			TextXAlignment = Enum.TextXAlignment.Left,
		}, cell)
		Ui.text({
			Position = UDim2.fromOffset(CELL + 6, 28),
			Size = UDim2.new(1, -CELL - 6, 0, 26),
			Text = row.text,
			TextSize = 23,
			TextColor3 = SOFT,
			TextXAlignment = Enum.TextXAlignment.Left,
		}, cell)
		table.insert(rows, cell)
	end
	return y + math.ceil(#tier.rows / COLUMNS) * (CELL + 4) + GAP
end

-- Cette méthode permet d'adapter le panneau à l'écran : il ne dépasse jamais, sa liste défile.
local function relayout()
	local size = gui.AbsoluteSize
	scale.Scale = LeaveButton.scaleOf(size)
	-- Pas plus haut que ce qu'il y a à lire
	local rest = HEAD + FOOT + BOTTOM
	local tall = math.min(size.Y / scale.Scale - 24, rest + content)
	panel.Size = UDim2.fromOffset(WIDE, tall)
	list.Size = UDim2.new(1, -2 * PAD, 0, tall - rest)
end

-- Cette méthode permet de réécrire les chances de ce carnet.
local function draw(album)
	for _, row in rows do
		row:Destroy()
	end
	table.clear(rows)
	local odds = Odds.read(album)
	local y = 0
	for _, tier in odds.tiers do
		-- Une rareté qui ne peut pas sortir cette fois le dit aussi : 0%
		y = drawTier(tier, y)
	end
	total.Text = "Total: 100%" .. (if odds.isRounded then `. {Odds.ROUNDED}` else "")
	list.CanvasSize = UDim2.fromOffset(0, y)
	list.CanvasPosition = Vector2.zero
	content = y
	relayout()
	local sure = Rarity.BY_ID[Balance.boulettes.sure].name
	local left = Balance.boulettes.sureAfter - album.pity
	local promise = Album.promise(album)
	rules.Text = (
		if left <= 1 then `This ball: {sure} or better for sure!` else `{sure} or better for sure in {left} balls.`
	) .. (if promise ~= "" then " " .. promise else "")
end

-- Cette méthode permet de construire le panneau, fermé, lorsque le client démarre.
function OddsView.start()
	gui = Ui.new("ScreenGui", {
		Name = "Odds",
		ResetOnSpawn = false,
		DisplayOrder = 10,
		Enabled = false,
		ZIndexBehavior = Enum.ZIndexBehavior.Sibling,
		ScreenInsets = Enum.ScreenInsets.CoreUISafeInsets,
	})
	local veil = Ui.new("TextButton", {
		Name = "Veil",
		Size = UDim2.fromScale(1, 1),
		BackgroundColor3 = INK,
		BackgroundTransparency = 0.6,
		AutoButtonColor = false,
		Selectable = false,
		Text = "",
	}, gui)
	veil.Activated:Connect(OddsView.close)
	local root = Ui.new("Frame", {
		Position = UDim2.fromScale(0.5, 0.5),
		Size = UDim2.fromOffset(0, 0),
		BackgroundTransparency = 1,
		ZIndex = 2,
	}, gui)
	scale = Ui.new("UIScale", {}, root)
	panel = Ui.new("Frame", {
		Name = "Panel",
		AnchorPoint = Vector2.new(0.5, 0.5),
		BackgroundColor3 = PAPER,
	}, root)
	Ui.stopPresses(panel)
	Ui.felt(panel, 20, 5)
	Ui.text({
		Position = UDim2.fromOffset(PAD, 8),
		Size = UDim2.new(1, -2 * PAD - 60, 0, 40),
		Text = "Odds of your next paper ball",
		TextSize = 32,
		TextXAlignment = Enum.TextXAlignment.Left,
	}, panel)
	rules = Ui.text({
		Name = "Rules",
		Position = UDim2.fromOffset(PAD, 48),
		Size = UDim2.new(1, -2 * PAD, 0, 30),
		TextSize = 21,
		TextXAlignment = Enum.TextXAlignment.Left,
	}, panel)
	Ui.close(panel, 60, OddsView.close)
	list = Ui.new("ScrollingFrame", {
		Name = "List",
		Position = UDim2.fromOffset(PAD, HEAD),
		BackgroundTransparency = 1,
		BorderSizePixel = 0,
		ScrollBarImageColor3 = INK,
		ScrollBarThickness = 8,
		ScrollingDirection = Enum.ScrollingDirection.Y,
		Selectable = true,
	}, panel)
	cue = ScrollCue.new(list)
	total = Ui.text({
		Name = "Total",
		AnchorPoint = Vector2.new(0, 1),
		Position = UDim2.new(0, PAD, 1, -BOTTOM),
		Size = UDim2.new(1, -2 * PAD, 0, FOOT),
		TextColor3 = INK,
		TextScaled = true,
	}, panel)
	Ui.new("UITextSizeConstraint", { MaxTextSize = 22, MinTextSize = 12 }, total)
	gui:GetPropertyChangedSignal("AbsoluteSize"):Connect(relayout)
	gui.Parent = Players.LocalPlayer:WaitForChild("PlayerGui")
	relayout()
end

-- Cette méthode permet d'ouvrir ou de fermer les chances lorsque le joueur le demande.
function OddsView.toggle()
	if OddsView.isOpen then
		OddsView.close()
		return
	end
	OddsView.isOpen, gui.Enabled, shown = true, true, nil
	Audio.play("page", 1.4)
end

-- Cette méthode permet de fermer les chances.
function OddsView.close()
	if OddsView.isOpen then
		OddsView.isOpen, gui.Enabled = false, false
		Audio.play("page", 1.7)
	end
end

-- Cette méthode permet de tenir les chances à jour tant qu'elles sont ouvertes ; `album` : le carnet (Album.read), le même objet tant que rien n'y a changé.
function OddsView.step(album)
	if OddsView.isOpen and album ~= shown then
		shown = album
		draw(album)
	end
	if OddsView.isOpen then
		cue(scale.Scale)
	end
end

return OddsView
