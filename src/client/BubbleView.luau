-- Bulles de pouvoir lâchées par les gribouillis : visibles de leur joueur seul, attrapées en marchant (décidé par le serveur).
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Layout = require(Shared:WaitForChild("Layout"))
local ModelKit = require(Shared:WaitForChild("ModelKit"))

local BubbleView = { bubbles = {}, count = 0 }

BubbleView.STYLES = {
	splash = { color = Color3.fromRGB(58, 160, 255), text = "SPLASH" },
	cheer = { color = Color3.fromRGB(255, 176, 32), text = "HOORAY" },
}

local clock = 0

-- Cette méthode permet de dessiner l'intérieur de la bulle lorsqu'elle apparaît : une goutte, ou une étoile à branches.
local function addIcon(kit, kind: string)
	local white = Color3.new(1, 1, 1)
	if kind == "splash" then
		for step, size in { 1.15, 0.85, 0.55, 0.3 } do
			kit:add({
				shape = "ball",
				size = Vector3.new(size, size, 0.4),
				at = CFrame.new(0, step * 0.36 - 0.75, -1.35),
				color = white,
				name = "Icon",
			})
		end
	else
		for step = 0, 4 do
			local spin = CFrame.new(0, 0, -1.4) * CFrame.Angles(0, 0, step / 5 * math.pi * 2)
			kit:add({
				shape = "ball",
				size = Vector3.new(0.42, 1.0, 0.36),
				at = spin * CFrame.new(0, 0.42, 0),
				color = white,
				name = "Icon",
			})
		end
	end
end

-- Cette méthode permet de faire apparaître une bulle lorsque le serveur l'annonce.
function BubbleView.add(event)
	local style = BubbleView.STYLES[event.kind]
	local kit = ModelKit.new("Bubble")
	kit:add({ shape = "ball", size = Vector3.new(3, 3, 3), color = style.color, outline = 0.16, name = "Ball" })
	kit:add({
		shape = "ball",
		size = Vector3.new(0.7, 0.45, 0.4),
		at = CFrame.new(-0.7, 0.95, -0.95) * CFrame.Angles(0, 0, 0.6),
		color = Color3.new(1, 1, 1),
		name = "Shine",
	})
	addIcon(kit, event.kind)
	local beam = kit:add({
		shape = "tube",
		size = Vector3.new(16, 0.7, 0.7),
		color = style.color,
		material = Enum.Material.Neon,
		transparency = 0.55,
		name = "Beam",
	})
	local halo = kit:add({
		shape = "tube",
		size = Vector3.new(0.08, 5.5, 5.5),
		color = style.color,
		material = Enum.Material.Neon,
		transparency = 0.35,
		name = "Halo",
	})

	local gui = Instance.new("BillboardGui")
	gui.Size = UDim2.fromScale(6, 1.5)
	gui.StudsOffset = Vector3.new(0, 2.7, 0)
	gui.LightInfluence = 0
	local text = Instance.new("TextLabel")
	text.Size = UDim2.fromScale(1, 1)
	text.BackgroundTransparency = 1
	text.Font = Enum.Font.LuckiestGuy
	text.TextScaled = true
	text.TextColor3 = Color3.new(1, 1, 1)
	text.Text = style.text
	text.Parent = gui
	local stroke = Instance.new("UIStroke")
	stroke.Thickness = 3
	stroke.Color = ModelKit.INK
	stroke.Parent = text
	gui.Parent = kit.pieces[1].part
	kit.model.Parent = workspace

	BubbleView.bubbles[event.id] = {
		kit = kit,
		beam = beam,
		halo = halo,
		kind = event.kind,
		x = event.x,
		z = event.z,
		age = 0,
		seconds = event.seconds,
	}
	BubbleView.count += 1
end

-- Cette méthode permet de retirer une bulle lorsqu'elle est attrapée ou périmée ; renvoie son genre et sa position.
function BubbleView.remove(id: number): (string?, Vector3?)
	local bubble = BubbleView.bubbles[id]
	if not bubble then
		return nil, nil
	end
	bubble.kit.model:Destroy()
	BubbleView.bubbles[id] = nil
	BubbleView.count -= 1
	return bubble.kind, Vector3.new(bubble.x, Layout.FIELD_Y, bubble.z)
end

-- Cette méthode permet de faire flotter les bulles face à la caméra, et clignoter celles qui vont disparaître.
function BubbleView.step(dt: number)
	clock += dt
	local camera = workspace.CurrentCamera
	for id, bubble in BubbleView.bubbles do
		bubble.age += dt
		local grow = math.min(bubble.age / 0.25, 1)
		local scale = grow + 0.3 * math.sin(grow * math.pi)
		local at = Vector3.new(bubble.x, Layout.FIELD_Y + 2.7 + math.sin(clock * 3 + id) * 0.35, bubble.z)
		local facing = CFrame.lookAt(at, camera.CFrame.Position)
		local left = bubble.seconds - bubble.age
		local hidden = left < 2 and math.floor(left * 7) % 2 == 0
		for _, piece in bubble.kit.pieces do
			if piece.part == bubble.beam then
				piece.part.CFrame = CFrame.new(at + Vector3.new(0, 9, 0)) * ModelKit.UPRIGHT
			elseif piece.part == bubble.halo then
				piece.part.CFrame = CFrame.new(bubble.x, Layout.FIELD_Y + 0.3, bubble.z) * ModelKit.UPRIGHT
			else
				ModelKit.resize(piece, piece.size * scale)
				piece.part.CFrame = facing * CFrame.new(piece.offset.Position * scale) * piece.offset.Rotation
				piece.part.LocalTransparencyModifier = if hidden then 0.7 else 0
			end
		end
	end
end

return BubbleView
