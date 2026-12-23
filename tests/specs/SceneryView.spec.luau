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

		T.it("un grand décor dit à quoi il sert, avec son prix tant qu'il est au trait, puis sans lui", function()
			local loader, _, gui = FakeClient.new(Loader)
			local Balance = loader:require("src/shared/Balance")
			local Layout = loader:require("src/shared/Layout")
			local SceneryView = loader:require("src/client/SceneryView")
			SceneryView.start()

			-- Cette méthode permet de lire l'étiquette visible près de (x, z), au bout d'une seconde.
			local function read(x: number, z: number, y: number): string
				for _ = 1, 60 do
					SceneryView.step(1 / 60, roblox.Vector3.new(x, y, z), 0)
				end
				local list = {}
				for _, item in gui:GetDescendants() do
					if item.ClassName == "BillboardGui" and item.Enabled then
						for _, label in item:GetDescendants() do
							if label.ClassName == "TextLabel" and label.Text ~= "" then
								table.insert(list, label.Text)
							end
						end
					end
				end
				return table.concat(list, " | ")
			end

			local all = {}
			for index, spot in Layout.SCENERY do
				local cost = Balance.scenery[spot.id]
				if cost.does then
					local does = table.concat(cost.does, "\n")
					for _, line in cost.does do
						T.expect(#line <= 24, `{spot.id} : {line}`)
					end
					local words = read(spot.x, spot.z + spot.radius + 2, 3)
					T.expect(string.find(words, does, 1, true), `{spot.id} : {words}`)
					T.expect(string.find(words, tostring(cost.ink), 1, true), `{spot.id}, son prix : {words}`)
					T.expectEqual(read(spot.x, spot.z + spot.radius + 12, 3), "", `{spot.id}, de loin`)
					table.insert(all, { index, 1 })
				end
			end
			T.expectEqual(#all, 5)
			SceneryView.apply(all, true)
			for _, entry in all do
				local spot = Layout.SCENERY[entry[1]]
				local words = read(spot.x, spot.z + spot.radius + 1, 3)
				T.expect(string.find(words, Balance.scenery[spot.id].does[1], 1, true), `{spot.id} fini : {words}`)
				T.expect(not string.find(words, "%d"), `{spot.id}, plus de prix : {words}`)
				T.expectEqual(read(spot.x, spot.z + spot.radius + 9, 3), "", `{spot.id} fini, de loin`)
			end
		end)
	end)
end
