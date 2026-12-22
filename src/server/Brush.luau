-- Zone touchée par un coup de pinceau : règles pures, sans service Roblox.
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Balance = require(Shared:WaitForChild("Balance"))
local Grid = require(Shared:WaitForChild("Grid"))

local Brush = {}

-- Cette méthode permet de lister les fleurs touchées par un coup lorsque le joueur est en (x, z) et regarde vers
-- (dirX, dirZ), direction normalisée. Seules les fleurs vivantes comptent : un coup ne se perd pas dans un trou.
function Brush.targets(field, tier: number, x: number, z: number, dirX: number, dirZ: number): { number }
	local brush = Balance.brushes[tier]
	local tipX, tipZ = x + dirX * Balance.stroke.offset, z + dirZ * Balance.stroke.offset
	local targets = {}
	if brush.shape == "nearest" then
		for _, near in field:near(tipX, tipZ, brush.reach) do
			table.insert(targets, near.index)
			if #targets == brush.cells then
				break
			end
		end
	else
		for _, near in field:near(tipX, tipZ, brush.width) do
			local cx, cz = Grid.position(Balance.field, near.index)
			local forward = (cx - tipX) * dirX + (cz - tipZ) * dirZ
			local side = (cx - tipX) * -dirZ + (cz - tipZ) * dirX
			if math.abs(forward) <= brush.depth / 2 and math.abs(side) <= brush.width / 2 then
				table.insert(targets, near.index)
			end
		end
	end
	return targets
end

return table.freeze(Brush)
