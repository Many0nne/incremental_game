-- La ronde d'étoiles au-dessus de qui est sonné : notre joueur KO (KoView), un monstre étourdi par Plouf (MonsterView).
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Framing = require(Shared:WaitForChild("Framing"))
local Paper = require(Shared:WaitForChild("Paper"))

-- Combien d'étoiles, et tours par seconde
local COUNT, SPEED = 3, 0.8

local DizzyStars = {}
DizzyStars.__index = DizzyStars

-- Cette méthode permet de préparer une ronde ; `side` : côté d'une étoile, `radius` : celui de la ronde. Rien n'est construit avant de servir.
function DizzyStars.new(side: number, radius: number)
	return setmetatable({ side = side, radius = radius, stars = {} :: { Part } }, DizzyStars)
end

-- Cette méthode permet de faire tourner les étoiles autour de `at`, `age` secondes après le début.
function DizzyStars.pose(self: any, at: Vector3, age: number)
	for index = #self.stars + 1, COUNT do
		local part = Paper.part("KoStar", Vector3.new(self.side, self.side, 0.05))
		Paper.image(Paper.canvas(part, Enum.NormalId.Front, self.side, self.side), "interface/etoile", 1)
		self.stars[index] = part
	end
	local facingCamera = Framing.standing(workspace.CurrentCamera.CFrame)
	for index, star in self.stars do
		local angle = (age * SPEED + index / COUNT) * math.pi * 2
		star.CFrame = CFrame.new(at + Vector3.new(math.cos(angle) * self.radius, 0, math.sin(angle) * self.radius))
			* facingCamera
		star.Parent = workspace
	end
end

-- Cette méthode permet de ranger les étoiles.
function DizzyStars.hide(self: any)
	for _, star in self.stars do
		star.Parent = nil
	end
end

return DizzyStars
