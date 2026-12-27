-- Ce qui agit sur le joueur (shared/Buffs), en petits carrés peints en haut à droite : une image, ses crans dans le coin, et un voile qui descend à
-- mesure que le temps passe. Souris dessus, appui du doigt ou sélection à la manette : une bulle dit ce que ça fait. Rien ne clignote ni ne bat.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local UserInputService = game:GetService("UserInputService")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Art = require(Shared:WaitForChild("Art"))
local Buffs = require(Shared:WaitForChild("Buffs"))
local HudLayout = require(Shared:WaitForChild("HudLayout"))
local ModelKit = require(Shared:WaitForChild("ModelKit"))
local Paper = require(Shared:WaitForChild("Paper"))
local Premium = require(Shared:WaitForChild("Premium"))
local Ui = require(script.Parent:WaitForChild("Ui"))

local BuffView = {}

local INK, PAPER, GOLD, SOFT = ModelKit.INK, ModelKit.PAPER, ModelKit.GOLD, Color3.fromRGB(110, 100, 145)
-- Largeur de la bulle, en unités, et temps qu'elle reste après un appui du doigt
local BUBBLE, TOLD = 330, 5
-- Hauteur d'une ligne de sa phrase, et lettres qui y tiennent à coup sûr
local LINE, LETTERS = 27, 25
-- Coins d'un carré
local ROUND = 14

local holder: Frame, bubble: Frame
local ui: any = {}
-- [id] = le carré d'un effet, construit la première fois qu'il sert
local squares: { [string]: any } = {}
local clock, closeAt = 0, math.huge
-- L'effet dont la bulle est ouverte
local chosen: string? = nil
local width, scale = 1060, 1
local shownKey = ""

-- Cette méthode permet d'ouvrir la bulle d'un effet, ou de la fermer (nil) ; `seconds` : elle se ferme seule après ce temps.
local function choose(id: string?, seconds: number?)
	chosen = id
	closeAt = if seconds then clock + seconds else math.huge
end

-- Cette méthode permet de fermer la bulle d'un effet que la souris ou la manette vient de quitter, sauf si une autre est déjà ouverte.
local function leave(id: string)
	if chosen == id then
		choose(nil)
	end
end

-- Cette méthode permet de savoir si le joueur joue au doigt : une bulle s'y ouvre d'un appui et se referme d'un autre.
local function isTouch(): boolean
	return UserInputService.PreferredInput == Enum.PreferredInput.Touch
end

-- Cette méthode permet de construire le carré d'un effet : papier, image, voile du temps passé, crans.
local function newSquare(id: string)
	local button = Ui.new("TextButton", {
		Name = id,
		AnchorPoint = Vector2.new(1, 0),
		BackgroundColor3 = PAPER,
		AutoButtonColor = false,
		Selectable = true,
		Text = "",
		Visible = false,
	}, holder)
	Ui.felt(button, ROUND, 4)
	local icon = Paper.image(button, "", 2)
	icon.AnchorPoint, icon.Position = Vector2.new(0.5, 0.5), UDim2.fromScale(0.5, 0.5)
	icon.Size = UDim2.fromScale(0.84, 0.84)
	icon.ScaleType = Enum.ScaleType.Fit
	local veil = Ui.new("Frame", {
		Name = "Veil",
		Size = UDim2.fromScale(1, 1),
		BackgroundColor3 = INK,
		BackgroundTransparency = 0.42,
		BorderSizePixel = 0,
		ZIndex = 3,
	}, button)
	Ui.new("UICorner", { CornerRadius = UDim.new(0, ROUND) }, veil)
	local wipe = Paper.gradient(veil, "wipe")
	wipe.Rotation = 90
	local stacks = Ui.text({
		AnchorPoint = Vector2.new(1, 1),
		Position = UDim2.new(1, 5, 1, 7),
		Size = UDim2.fromOffset(40, 32),
		TextColor3 = GOLD,
		TextSize = 30,
		TextXAlignment = Enum.TextXAlignment.Right,
		ZIndex = 4,
	}, button, true)
	-- Le temps d'un effet de plusieurs minutes, au bas du carré
	local timer = Ui.text({
		Name = "Timer",
		AnchorPoint = Vector2.new(0.5, 1),
		Position = UDim2.new(0.5, 0, 1, 8),
		Size = UDim2.new(1, 12, 0, 28),
		TextSize = 25,
		Visible = false,
		ZIndex = 5,
	}, button, true)
	button.MouseEnter:Connect(function()
		-- Au doigt aussi, Roblox annonce une entrée juste avant l'appui : elle ouvrirait la bulle, et l'appui la refermerait
		if not isTouch() then
			choose(id)
		end
	end)
	button.MouseLeave:Connect(function()
		if not isTouch() then
			leave(id)
		end
	end)
	button.SelectionGained:Connect(function()
		choose(id)
	end)
	button.SelectionLost:Connect(function()
		leave(id)
	end)
	button.Activated:Connect(function()
		if isTouch() then
			choose(if chosen == id then nil else id, TOLD)
		end
	end)
	return {
		button = button,
		icon = icon,
		veil = veil,
		wipe = wipe,
		stacks = stacks,
		timer = timer,
		known = -1,
		endAt = 0,
	}
end

-- Cette méthode permet de compter les lignes que prend une phrase dans la bulle. À la main : sous une échelle, Roblox mesure mal un texte qui passe à
-- la ligne, et la deuxième disparaissait.
local function linesOf(words: string): number
	local lines, used = 1, 0
	for word in string.gmatch(words, "%S+") do
		if used > 0 and used + 1 + #word > LETTERS then
			lines, used = lines + 1, #word
		else
			used += #word + (if used > 0 then 1 else 0)
		end
	end
	return lines
end

-- Cette méthode permet de construire la rangée, vide, et sa bulle, dans l'interface (`root`, déjà à l'échelle).
function BuffView.start(root: Instance)
	holder = Ui.new("Frame", {
		Name = "Buffs",
		AnchorPoint = Vector2.new(1, 0),
		Position = UDim2.new(1, -HudLayout.BUFF_EDGE, 0, HudLayout.BUFF_TOP),
		Size = UDim2.fromOffset(0, 0),
		BackgroundTransparency = 1,
	}, root)
	bubble = Ui.new("Frame", {
		Name = "Bubble",
		AnchorPoint = Vector2.new(1, 0),
		AutomaticSize = Enum.AutomaticSize.Y,
		Size = UDim2.fromOffset(BUBBLE, 0),
		BackgroundColor3 = PAPER,
		Visible = false,
		ZIndex = 10,
	}, holder)
	Ui.felt(bubble, 16, 4)
	Ui.new("UIListLayout", { SortOrder = Enum.SortOrder.LayoutOrder, Padding = UDim.new(0, 2) }, bubble)
	Ui.new("UIPadding", {
		PaddingTop = UDim.new(0, 10),
		PaddingBottom = UDim.new(0, 12),
		PaddingLeft = UDim.new(0, 16),
		PaddingRight = UDim.new(0, 14),
	}, bubble)
	-- Cette méthode permet d'ajouter une ligne à la bulle.
	local function line(order: number, size: number, color: Color3): TextLabel
		return Ui.text({
			LayoutOrder = order,
			Size = UDim2.new(1, 0, 0, size + 4),
			TextColor3 = color,
			TextSize = size,
			TextWrapped = true,
			TextXAlignment = Enum.TextXAlignment.Left,
			ZIndex = 11,
		}, bubble)
	end
	ui.name, ui.words, ui.left = line(1, 29, INK), line(2, 25, INK), line(3, 25, SOFT)
end

-- Cette méthode permet de ranger les carrés lorsque l'écran change ; `room` : largeur de l'interface en unités, `ratio` : son échelle.
function BuffView.layout(room: number, ratio: number)
	width, scale, shownKey = room, ratio, ""
end

-- Cette méthode permet de placer les carrés du moment, de droite à gauche, et leurs images ; seulement quand la liste change.
local function arrange(list)
	local grid = HudLayout.buffs(#list, width, scale)
	for _, square in squares do
		square.button.Visible = false
	end
	for index, buff in list do
		local square = squares[buff.id] or newSquare(buff.id)
		squares[buff.id] = square
		local place = grid.places[index]
		square.button.Visible = true
		square.button.Size = UDim2.fromOffset(grid.side, grid.side)
		square.button.Position = UDim2.new(1, -place.x, 0, place.y)
		Paper.setImage(square.icon, buff.icon)
		local rect = buff.rect
		if not rect then
			-- Sans ses marges, le dessin remplit son carré
			local pixels, box = Art.size(buff.icon), Art.box(buff.icon)
			rect = { box.x * pixels.X, box.y * pixels.Y, box.width * pixels.X, box.height * pixels.Y }
		end
		square.icon.ImageRectOffset = Vector2.new(rect[1], rect[2])
		square.icon.ImageRectSize = Vector2.new(rect[3], rect[4])
		square.veil.Visible = buff.lasts ~= nil
		square.stacks.Visible = buff.stacks ~= nil and buff.stacks > 1
		square.stacks.Text = `x{buff.stacks or 1}`
		square.timer.Visible = buff.isLong
		square.button.BackgroundColor3 = if chosen == buff.id then GOLD else PAPER
	end
	bubble.Position = UDim2.new(1, 0, 0, grid.tall + 10)
end

-- Cette méthode permet de suivre le temps d'un effet entre deux secondes annoncées par le serveur : le voile descend sans à-coups.
local function secondsLeft(square, left: number): number
	if square.known ~= left then
		-- Le nombre vient de changer : il reste exactement ce temps
		square.known, square.endAt = left, clock + left
	end
	return math.clamp(square.endAt - clock, left - 1, left)
end

-- Cette méthode permet de rafraîchir les carrés à chaque image ; `get` lit un attribut du joueur, `isHidden` : un écran ouvert prend leur place.
function BuffView.step(dt: number, get: (name: string) -> any, isHidden: boolean)
	clock += dt
	holder.Visible = not isHidden
	if isHidden then
		choose(nil)
		return
	end
	if clock >= closeAt then
		choose(nil)
	end
	local list = Buffs.read(get)
	local told = nil
	for _, buff in list do
		told = if buff.id == chosen then buff else told
	end
	if chosen and not told then
		-- L'effet vient de finir
		choose(nil)
	end
	local key = tostring(chosen)
	for _, buff in list do
		-- Ses mots aussi : Big Grumble garde son image quand ce qu'il fait change
		key ..= `|{buff.id} {buff.icon} {buff.stacks} {buff.words}`
	end
	if key ~= shownKey then
		shownKey = key
		arrange(list)
		bubble.Visible = told ~= nil
		if told then
			ui.name.Text, ui.words.Text = told.name, told.words
			ui.words.Size = UDim2.new(1, 0, 0, linesOf(told.words) * LINE)
			ui.left.Visible = told.left ~= nil
		end
	end
	for _, buff in list do
		if buff.left and buff.lasts then
			local square = squares[buff.id]
			local left = secondsLeft(square, buff.left)
			local passed = 1 - math.clamp(left / buff.lasts, 0, 1)
			square.wipe.Offset = Vector2.new(0, -0.52 + 1.04 * passed)
			if buff.isLong then
				square.timer.Text = Premium.clock(left)
			end
			if buff == told then
				ui.left.Text = if buff.isLong
					then `{Premium.clock(left)} left`
					else `{math.max(math.ceil(left), 1)} s left`
			end
		end
	end
end

return BuffView
