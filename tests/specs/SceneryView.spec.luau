-- Le décor à colorier, construit puis affiché une image sans Studio : un champ oublié sur un seul élément arrêtait tout l'affichage du client (#73).
local FakeClient = require("../lib/FakeClient")

return function(T, Loader)
	local roblox = require("@lune/roblox")

	T.describe("Décor à colorier", function()
		T.it("chaque élément, dressé ou à plat, passe ses premières images", function()
			local loader = FakeClient.new(Loader)
			local Layout = loader:require("src/shared/Layout")
			local SceneryView = loader:require("src/client/SceneryView")
			SceneryView.start()
			local flat = 0
			for _, spot in Layout.SCENERY do
				flat += if spot.flat then 1 else 0
			end
			T.expect(flat > 0 and flat < #Layout.SCENERY, "il faut des deux sortes pour que ce test serve")
			SceneryView.step(1 / 60, nil, 0)
			SceneryView.step(1 / 60, roblox.Vector3.new(0, 3, 0), 0)
		end)
	end)
end
