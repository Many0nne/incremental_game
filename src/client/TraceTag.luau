-- Le papier calque dans l'écran de l'équipe, à cheval sur le bas de la fiche : un bouton pour le coller sur le gribouillis qu'on regarde, puis où il en est.
-- Rien d'autre, et rien du tout tant qu'on n'a pas de calque. Les règles sont au serveur (server/Clips).
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Balance = require(Shared:WaitForChild("Balance"))
local ClipArt = require(Shared:WaitForChild("ClipArt"))
local Clips = require(Shared:WaitForChild("Clips"))
local ModelKit = require(Shared:WaitForChild("ModelKit"))
local Paper = require(Shared:WaitForChild("Paper"))
local Upgrades = require(Shared:WaitForChild("Upgrades"))

local Ui = require(script.Parent:WaitForChild("Ui"))

local TraceTag = {}

local GREEN = Color3.fromRGB(86, 214, 110)
-- Étiquette, en unités de l'album : assez haute pour un pouce
local WIDE, TALL = 214, 60

-- Cette méthode permet de savoir quoi montrer pour le gribouillis `id`, dont on a `copies` exemplaires ; `clips` : voir Clips.read. Renvoie les mots, la part
-- déjà faite (0 à 1), et vrai s'il faut un bouton ; nil : rien à montrer.
function TraceTag.describe(clips, id: string?, copies: number?): (string?, number, boolean)
	if not id or not copies then
		return nil, 0, false
	elseif clips.trace then
		local trace = clips.trace
		if trace.id ~= id then
			return nil, 0, false
		end
		return `{trace.count} / {trace.target} to a copy`, trace.count / trace.target, false
	elseif clips.sheets > 0 and Upgrades.stars(copies) < #Balance.stars.at then
		return "Trace me!", 0, true
	end
	return nil, 0, false
end

-- Cette méthode permet de fabriquer l'étiquette, cachée, sur la fiche `card` ; `onStick` reçoit l'appui.
function TraceTag.new(card: Instance, onStick: () -> ())
	local button = Ui.new("TextButton", {
		Name = "Trace",
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.fromScale(0.5, 1),
		Size = UDim2.fromOffset(WIDE, TALL),
		BackgroundColor3 = ModelKit.PAPER,
		AutoButtonColor = false,
		Text = "",
		Rotation = 2,
		Visible = false,
		SelectionOrder = 45,
		ZIndex = 9,
	}, card)
	Ui.felt(button, 14, 3)
	local clip = Ui.new("Frame", {
		Size = UDim2.fromScale(1, 1),
		BackgroundTransparency = 1,
		ClipsDescendants = true,
		ZIndex = 9,
	}, button)
	local fill =
		Ui.new("Frame", { Size = UDim2.fromScale(0, 1), BackgroundColor3 = ModelKit.GOLD, BorderSizePixel = 0 }, clip)
	fill.ZIndex = 9
	Ui.new("UICorner", { CornerRadius = UDim.new(0, 14) }, fill)
	local icon = Paper.image(button, ClipArt.sheet, 10)
	icon.AnchorPoint, icon.Position = Vector2.new(0, 0.5), UDim2.new(0, 6, 0.5, 0)
	icon.Size, icon.ScaleType = UDim2.fromOffset(TALL - 14, TALL - 14), Enum.ScaleType.Fit
	local words = Ui.text({
		Position = UDim2.fromOffset(TALL - 4, 6),
		Size = UDim2.new(1, -TALL - 4, 1, -12),
		TextScaled = true,
		ZIndex = 10,
	}, button)
	Ui.new("UITextSizeConstraint", { MaxTextSize = 24, MinTextSize = 12 }, words)
	button.Activated:Connect(onStick)
	return { button = button, fill = fill, words = words, shown = "", canStick = false }
end

-- Cette méthode permet de tenir l'étiquette à jour, l'écran de l'équipe ouvert, pour celui qu'on regarde.
function TraceTag.step(tag, id: string?, copies: number?)
	local player = Players.LocalPlayer
	local text, part, canStick = TraceTag.describe(
		Clips.read(function(name: string)
			return player:GetAttribute(name)
		end),
		id,
		copies
	)
	local key = `{text}|{canStick}`
	if tag.shown == key then
		return
	end
	tag.shown, tag.canStick = key, canStick
	tag.button.Visible = text ~= nil
	tag.words.Text = text or ""
	tag.fill.Size = UDim2.fromScale(part, 1)
	tag.fill.Visible = part > 0
	tag.button.BackgroundColor3 = if canStick then GREEN else ModelKit.PAPER
end

return TraceTag
