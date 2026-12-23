-- L'onglet des quêtes : un panneau de papier à gauche, qui ne s'ouvre que si le joueur le demande. Une ligne par quête acceptée : qui la
-- demande, ce qu'elle rapporte, l'image de ce qu'il faut peindre ou battre, et une barre où sont écrits la phrase d'action et l'avancée ; celles à rendre en haut (QuestLog).
-- Fermé, il ne montre rien : ni carte, ni rappel (le bouton porte seulement une pastille fixe, voir Hud).
local GuiService = game:GetService("GuiService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local UserInputService = game:GetService("UserInputService")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Art = require(Shared:WaitForChild("Art"))
local ClipArt = require(Shared:WaitForChild("ClipArt"))
local ModelKit = require(Shared:WaitForChild("ModelKit"))
local Paper = require(Shared:WaitForChild("Paper"))
local QuestLog = require(Shared:WaitForChild("QuestLog"))

local Audio = require(script.Parent:WaitForChild("Audio"))
local Ui = require(script.Parent:WaitForChild("Ui"))

local QuestPanel = { isOpen = false }

local INK, PAPER, GOLD = ModelKit.INK, ModelKit.PAPER, ModelKit.GOLD
local GREEN, SOFT = Color3.fromRGB(86, 214, 110), Color3.fromRGB(110, 100, 145)
-- Largeur du panneau et marge intérieure, en unités de l'interface
local WIDE, PAD = 494, 14
-- Portrait de celui qui demande
local FACE = 56

local gui, scale, panel, list, empty, purse
local rows = {}
local shownKey = ""
-- Donne l'image et le cadre du portrait d'un personnage ; posée par `QuestPanel.start`
local faceOf: any = nil

-- Cette méthode permet de fabriquer une ligne vide de la liste : portrait, nom, récompense, et la barre d'avancée où s'écrit la phrase.
local function newRow(index: number)
	local frame = Ui.new("Frame", {
		Name = `Quest{index}`,
		Position = UDim2.fromOffset(0, (index - 1) * (QuestLog.ROW + QuestLog.GAP)),
		Size = UDim2.new(1, -8, 0, QuestLog.ROW),
		BackgroundTransparency = 1,
	}, list)
	local portrait = Ui.new("Frame", { Size = UDim2.fromOffset(FACE, FACE), BackgroundColor3 = PAPER }, frame)
	Ui.felt(portrait, 12, 3)
	local face = Paper.image(portrait, "", 2)
	face.ScaleType = Enum.ScaleType.Fit
	local name = Ui.text({
		Position = UDim2.fromOffset(FACE + 10, 0),
		Size = UDim2.new(0.5, -FACE, 0, 26),
		TextSize = 22,
		TextXAlignment = Enum.TextXAlignment.Left,
	}, frame)
	local reward = Ui.text({
		AnchorPoint = Vector2.new(1, 0),
		Position = UDim2.new(1, 0, 0, 2),
		Size = UDim2.new(0.5, -10, 0, 24),
		TextSize = 19,
		TextColor3 = SOFT,
		TextXAlignment = Enum.TextXAlignment.Right,
	}, frame)
	local bar = Ui.new("Frame", {
		Position = UDim2.fromOffset(FACE + 10, 30),
		Size = UDim2.new(1, -FACE - 12, 0, QuestLog.ROW - 36),
		BackgroundColor3 = PAPER,
	}, frame)
	Ui.felt(bar, 12, 3)
	local clip =
		Ui.new("Frame", { Size = UDim2.fromScale(1, 1), BackgroundTransparency = 1, ClipsDescendants = true }, bar)
	local fill = Ui.new("Frame", { Size = UDim2.fromScale(0, 1), BackgroundColor3 = GOLD, BorderSizePixel = 0 }, clip)
	Ui.new("UICorner", { CornerRadius = UDim.new(0, 12) }, fill)
	-- Immobile, posée sur la barre comme un autocollant
	local icon = Paper.image(bar, "", 4)
	icon.AnchorPoint = Vector2.new(0, 0.5)
	icon.Position = UDim2.new(0, 3, 0.5, 0)
	icon.Size = UDim2.fromOffset(QuestLog.ICON, QuestLog.ICON)
	icon.ScaleType = Enum.ScaleType.Fit
	local words = Ui.text({
		Position = UDim2.fromOffset(QuestLog.ICON + 8, 3),
		Size = UDim2.new(1, -QuestLog.ICON - 81, 1, -6),
		TextSize = 20,
		TextWrapped = true,
		TextXAlignment = Enum.TextXAlignment.Left,
		ZIndex = 3,
	}, bar)
	local tally = Ui.text({
		AnchorPoint = Vector2.new(1, 0),
		Position = UDim2.new(1, -10, 0, 0),
		Size = UDim2.new(0, 70, 1, 0),
		TextSize = 22,
		TextXAlignment = Enum.TextXAlignment.Right,
		ZIndex = 3,
	}, bar)
	return {
		frame = frame,
		face = face,
		name = name,
		reward = reward,
		fill = fill,
		icon = icon,
		words = words,
		tally = tally,
	}
end

-- Cette méthode permet d'écrire la liste lorsque les quêtes ou leur avancée ont changé.
local function draw(entries)
	for index, entry in entries do
		local row = rows[index] or newRow(index)
		rows[index] = row
		row.frame.Visible = true
		local face = faceOf(entry.who)
		if face and row.face.Name ~= face.image then
			Paper.setImage(row.face, face.image)
		end
		if face then
			local rect = face.rect
			row.face.ImageRectOffset, row.face.ImageRectSize =
				Vector2.new(rect[1], rect[2]), Vector2.new(rect[3], rect[4])
		end
		if row.icon.Name ~= entry.icon then
			Paper.setImage(row.icon, entry.icon)
			-- Sans ses marges, le dessin remplit sa place
			local pixels, box = Art.size(entry.icon), Art.box(entry.icon)
			row.icon.ImageRectOffset = Vector2.new(box.x * pixels.X, box.y * pixels.Y)
			row.icon.ImageRectSize = Vector2.new(box.width * pixels.X, box.height * pixels.Y)
		end
		row.name.Text = entry.npc
		row.reward.Text = entry.reward
		row.words.Text = entry.words
		row.tally.Text = if entry.isReady then "" else entry.tally
		row.fill.Size = UDim2.fromScale(entry.part, 1)
		row.fill.BackgroundColor3 = if entry.isReady then GREEN else GOLD
		row.fill.Visible = entry.part > 0
	end
	for index = #entries + 1, #rows do
		rows[index].frame.Visible = false
	end
	empty.Visible = #entries == 0
end

-- Cette méthode permet d'adapter le panneau à l'écran et au nombre de quêtes : il ne dépasse jamais, sa liste défile s'il le faut.
local function relayout(count: number)
	local size = gui.AbsoluteSize
	scale.Scale = math.clamp(math.min(size.Y / 720, size.X / 1060), 0.58, 1.25)
	local fit = QuestLog.fit(count, size.Y / scale.Scale - 20)
	panel.Size = UDim2.fromOffset(WIDE, fit.height)
	list.Size = UDim2.new(1, -PAD * 2 + 8, 0, fit.shown)
	list.CanvasSize = UDim2.fromOffset(0, fit.list)
	list.ScrollBarThickness = if fit.isScrolling then 8 else 0
end

-- Cette méthode permet de construire le panneau, fermé, lorsque le client démarre ; `face` rend le portrait d'un personnage (Cast.face).
function QuestPanel.start(face: (npc: string) -> any)
	faceOf = face
	gui = Ui.new("ScreenGui", {
		Name = "Quests",
		ResetOnSpawn = false,
		DisplayOrder = 9,
		Enabled = false,
		ZIndexBehavior = Enum.ZIndexBehavior.Sibling,
		ScreenInsets = Enum.ScreenInsets.CoreUISafeInsets,
	})
	local root = Ui.new("Frame", { Size = UDim2.fromScale(1, 1), BackgroundTransparency = 1 }, gui)
	scale = Ui.new("UIScale", {}, root)
	panel = Ui.new("Frame", {
		Name = "Panel",
		Position = UDim2.fromOffset(12, 10),
		BackgroundColor3 = ModelKit.PAGE,
	}, root)
	Ui.stopPresses(panel)
	Ui.felt(panel, 20, 5)
	Ui.text({
		Position = UDim2.fromOffset(PAD + 4, 8),
		Size = UDim2.fromOffset(220, 42),
		Text = "Quests",
		TextSize = 36,
		TextXAlignment = Enum.TextXAlignment.Left,
		Rotation = -2,
	}, panel)
	-- Ses trombones, dès le premier trouvé
	purse = Ui.text({
		AnchorPoint = Vector2.new(1, 0),
		Position = UDim2.new(1, -66, 0, 12),
		Size = UDim2.fromOffset(150, 38),
		TextSize = 28,
		TextXAlignment = Enum.TextXAlignment.Right,
		Visible = false,
	}, panel)
	local clip = Paper.image(purse, ClipArt.clip, 2)
	clip.AnchorPoint, clip.Position = Vector2.new(1, 0.5), UDim2.new(1, 42, 0.5, 0)
	clip.Size, clip.ScaleType = UDim2.fromOffset(38, 38), Enum.ScaleType.Fit
	purse.Position -= UDim2.fromOffset(42, 0)
	Ui.close(panel, 60, QuestPanel.close)
	list = Ui.new("ScrollingFrame", {
		Name = "List",
		Position = UDim2.fromOffset(PAD, QuestLog.HEAD),
		BackgroundTransparency = 1,
		BorderSizePixel = 0,
		ScrollBarImageColor3 = INK,
		ScrollingDirection = Enum.ScrollingDirection.Y,
		Selectable = true,
	}, panel)
	empty = Ui.text({
		Position = UDim2.fromOffset(PAD, QuestLog.HEAD),
		Size = UDim2.new(1, -PAD * 2, 0, QuestLog.ROW),
		Text = "No quest yet.\nTalk to someone with a “!”",
		TextSize = 23,
		TextColor3 = SOFT,
		TextWrapped = true,
		Visible = false,
	}, panel)
	gui:GetPropertyChangedSignal("AbsoluteSize"):Connect(function()
		shownKey = ""
	end)
	gui.Parent = Players.LocalPlayer:WaitForChild("PlayerGui")
end

-- Cette méthode permet d'ouvrir le panneau lorsque le joueur le demande.
function QuestPanel.open()
	if QuestPanel.isOpen then
		return
	end
	QuestPanel.isOpen, gui.Enabled, shownKey = true, true, ""
	Audio.play("page", 1.4)
	if UserInputService.PreferredInput == Enum.PreferredInput.Gamepad then
		GuiService.SelectedObject = list
	end
end

-- Cette méthode permet de fermer le panneau : il ne reste rien à l'écran.
function QuestPanel.close()
	if not QuestPanel.isOpen then
		return
	end
	QuestPanel.isOpen, gui.Enabled = false, false
	if GuiService.SelectedObject and GuiService.SelectedObject:IsDescendantOf(gui) then
		GuiService.SelectedObject = nil
	end
	Audio.play("page", 1.7)
end

-- Cette méthode permet de tenir la liste à jour tant que le panneau est ouvert ; `quests` : celles que le joueur a acceptées (quest, count,
-- isReady) ; `clips` : ses trombones, nil tant qu'il n'en a jamais trouvé. Rien n'est réécrit tant que rien n'a changé.
function QuestPanel.step(quests, clips: number?)
	if not QuestPanel.isOpen then
		return
	end
	local key = ""
	for _, item in quests do
		-- Les commandes de Smudge ont toutes le même nom : leurs mots les distinguent
		key ..= `{item.quest.id}:{item.quest.task}:{item.count}:{item.isReady};`
	end
	purse.Visible, purse.Text = clips ~= nil, tostring(clips or 0)
	key ..= `{gui.AbsoluteSize.X}x{gui.AbsoluteSize.Y}`
	if key ~= shownKey then
		shownKey = key
		relayout(#quests)
		draw(QuestLog.entries(quests))
	end
end

return QuestPanel
