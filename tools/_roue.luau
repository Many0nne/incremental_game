-- TEMPORAIRE (non versionné) : ce qui cache le moyeu de la roue, de la porte de la fête et des ateliers, et de combien.
local Built = require("../tests/lib/Built")
local V = require("@lune/roblox").Vector3.new
local loader, folder = Built.world()
local Layout = loader:require("src/shared/Layout")
local solids = Built.solids(folder)
local hub = folder:FindFirstChild("Axle", true).CFrame.Position
print("moyeu", hub)
local function look(name: string, eye: any)
	local length = (hub - eye).Magnitude
	local seen = {}
	for along = 3, length - 8, 1 do
		local at = eye:Lerp(hub, along / length)
		for _, hit in Built.drill(solids, at.X, at.Z) do
			if hit.solid.isSeen and hit.top > at.Y and hit.low < at.Y then
				local key = `{hit.solid.name} x={math.round(at.X)} z={math.round(at.Z)} rayon={math.round(at.Y * 10) / 10} pièce={math.round(hit.low * 10) / 10}..{math.round(hit.top * 10) / 10}`
				table.insert(seen, key)
			end
		end
	end
	print(name, if #seen == 0 then "VU" else table.concat(seen, " | "))
end
for x = 250, 280, 6 do
	look(`porte +{x - 250}`, V(x - 24.5, 32.5, 62))
end
for index, shop in Layout.WORKSHOPS do
	look(`atelier {index}`, V(shop.x - 13, 16, shop.spawn + 21))
end
