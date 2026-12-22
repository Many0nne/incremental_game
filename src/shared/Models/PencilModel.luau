-- Un crayon de couleur, au trait de feutre. Mine à l'origine, pointée vers +X ; le corps s'étend vers -X.
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local ModelKit = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("ModelKit"))

local PencilModel = {}

-- Cette méthode permet de construire un crayon : dans `kit` s'il est donné (décor, à `at`), sinon dans un modèle à lui.
-- `solid` : le corps arrête les joueurs.
function PencilModel.build(length: number, color: Color3, kit: any?, at: CFrame?, solid: boolean?)
	local target = kit or ModelKit.new("Pencil")
	local base = at or CFrame.new()
	local width = math.clamp(length * 0.125, 1.6, 2.4)
	local line = width * 0.12
	local cone = width * 1.9
	local body = length - cone - width * 0.8

	-- La mine et le bois taillé : des disques de plus en plus larges, serrés, qui se lisent comme un cône
	local steps = 7
	for step = 1, steps do
		local t = step / steps
		local thick = cone / steps
		target:add({
			shape = "tube",
			size = Vector3.new(thick * 1.05, width * t, width * t),
			at = base * CFrame.new(-thick * (step - 0.5), 0, 0),
			color = if step <= 2 then color else Color3.fromRGB(255, 226, 178),
			outline = line,
			name = if step <= 2 then "Lead" else "Wood",
		})
	end
	target:add({
		shape = "tube",
		size = Vector3.new(body, width, width),
		at = base * CFrame.new(-cone - body / 2, 0, 0),
		color = color,
		outline = line,
		name = "Pencil",
		collide = solid,
	})
	target:add({
		shape = "tube",
		size = Vector3.new(width * 0.4, width * 1.06, width * 1.06),
		at = base * CFrame.new(-cone - body - width * 0.15, 0, 0),
		color = Color3.fromRGB(214, 220, 232),
		outline = line,
		name = "Ring",
	})
	target:add({
		shape = "ball",
		size = Vector3.new(width, width, width),
		at = base * CFrame.new(-cone - body - width * 0.45, 0, 0),
		color = Color3.fromRGB(255, 150, 160),
		outline = line,
		name = "Eraser",
	})
	return target
end

return table.freeze(PencilModel)
