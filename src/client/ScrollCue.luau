-- La barre qui dit qu'une liste continue plus bas. À part de Ui, que tout le client charge : elle seule a besoin de savoir si l'on joue au doigt.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local UserInputService = game:GetService("UserInputService")

local ModelKit = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("ModelKit"))
local Ui = require(script.Parent:WaitForChild("Ui"))

local INK = ModelKit.INK

local ScrollCue = {}

-- Cette méthode permet de montrer qu'une liste continue plus bas : au doigt, Roblox ne dessine sa barre que pendant le geste, et rien ne disait qu'on pouvait
-- défiler. La liste et sa toile sont mesurées en unités (`Offset`). Renvoie de quoi la tenir à jour, à rappeler tant que la liste est à l'écran ; `scale` : son échelle.
function ScrollCue.new(list: ScrollingFrame): (scale: number) -> ()
	local track = Ui.new("Frame", {
		Name = "ScrollCue",
		AnchorPoint = Vector2.new(1, 0),
		BackgroundColor3 = INK,
		BackgroundTransparency = 0.82,
		BorderSizePixel = 0,
		Visible = false,
		ZIndex = 6,
	}, list.Parent)
	Ui.new("UICorner", { CornerRadius = UDim.new(0.5, 0) }, track)
	local thumb = Ui.new("Frame", { Name = "Thumb", BackgroundColor3 = INK, BorderSizePixel = 0, ZIndex = 7 }, track)
	Ui.new("UICorner", { CornerRadius = UDim.new(0.5, 0) }, thumb)
	return function(scale: number)
		local seen, all = list.Size.Y.Offset, list.CanvasSize.Y.Offset
		local isTouch = UserInputService.PreferredInput == Enum.PreferredInput.Touch
		track.Visible = isTouch and all > seen + 1
		if not track.Visible then
			return
		end
		local at, size = list.Position, list.Size
		track.Position = UDim2.new(at.X.Scale + size.X.Scale, at.X.Offset + size.X.Offset, at.Y.Scale, at.Y.Offset)
		track.Size = UDim2.fromOffset(9, seen)
		thumb.Size = UDim2.fromScale(1, seen / all)
		-- `CanvasPosition` est en pixels
		thumb.Position = UDim2.fromScale(0, math.clamp(list.CanvasPosition.Y / scale / all, 0, 1 - seen / all))
	end
end

return table.freeze(ScrollCue)
