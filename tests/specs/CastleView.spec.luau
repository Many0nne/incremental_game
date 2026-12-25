-- Le château à l'écran (client/CastleView), dans un monde simulé : la couleur suit l'encre versée, un étage plein se fête une seule fois et ouvre son
-- escalier, une partie rendue se pose sans fête.
local Client = require("../lib/Client")

return function(T, _Loader)
	local STEP = 1 / 60

	-- Cette méthode permet d'installer le château chez un joueur ; `city` : son attribut au départ, nil si la sauvegarde n'est pas là.
	local function setup(city: string?)
		local player = Client.newPlayer(1, "Moi", { City = city })
		local loader, workspace, _, calls = Client.world({ player })
		loader:require("src/shared/Sky").install()
		loader.cache["src/client/RoofView.luau"] = {
			watch = function()
				return {}
			end,
		}
		local troop = { wall = nil :: any, cheers = 0 }
		troop.cheer = function()
			troop.cheers += 1
		end
		loader.cache["src/client/TroopView.luau"] = troop
		local labels = {}
		loader.cache["src/client/Effects.luau"].label = function(_, words: string)
			table.insert(labels, words)
		end
		local view = loader:require("src/client/CastleView")
		view.start()
		-- Dans le vestibule, au pied de la première marche
		player.root.Position = require("@lune/roblox").Vector3.new(0, 83, -810)
		local kit = { player = player, view = view, troop = troop, calls = calls, labels = labels, loader = loader }
		-- Cette méthode permet de poser le joueur au milieu du gradin d'un étage.
		function kit.at(storey: number)
			local ground = loader:require("src/shared/Sky").gradin(storey)
			player.root.Position = require("@lune/roblox").Vector3.new(0, ground.y + 3, ground.z)
		end
		-- Cette méthode permet de vivre `seconds` secondes.
		function kit.run(seconds: number)
			for _ = 1, math.round(seconds / STEP) do
				view.step(STEP, player.root)
			end
			return view.state()
		end
		-- Cette méthode permet de lire ce qui est écrit sur les marches, de bas en haut, puis la pancarte ; seulement ce qui se voit.
		function kit.words(): { string }
			local list = {}
			for _, part in workspace.Castle:GetChildren() do
				local gui = part.Name == "CastleSign" and part:FindFirstChildOfClass("SurfaceGui")
				if gui and gui.Enabled then
					for _, label in gui:GetChildren() do
						if label.Text ~= "" then
							table.insert(list, label.Text)
						end
					end
				end
			end
			local gui = workspace.Castle:FindFirstChild("InkSign"):FindFirstChildOfClass("BillboardGui")
			if gui.Enabled then
				for _, label in gui:FindFirstChildOfClass("Frame"):GetChildren() do
					if label:IsA("TextLabel") then
						table.insert(list, label.Text)
					end
				end
			end
			return list
		end
		return kit
	end

	T.describe("Le château à l'écran", function()
		T.it("tout blanc : tous les escaliers sont fermés, et le premier étage dit son prix", function()
			local kit = setup("bean=3:0,castle=0:0")
			local state = kit.run(0.5)
			T.expectEqual(state.floors, 0)
			for storey = 1, 6 do
				T.expect(state.closed[storey], `escalier {storey}`)
			end
			T.expectEqual(table.concat(kit.words(), "|"), "HANGAR|60,000 INK")
		end)

		T.it("la couleur monte avec l'encre versée, et la troupe grimpe tant qu'on peint", function()
			local kit = setup("bean=3:0,castle=0:0")
			kit.run(0.2)
			kit.player.set("City", "bean=3:0,castle=0:30000")
			kit.view.onCity({ id = "castle", floor = 1, ink = 500, result = "paint" })
			T.expect(kit.troop.wall ~= nil, "personne au mur")
			local low = kit.troop.wall.spot(1, 5).Y
			local state = kit.run(0.8)
			T.expectNear(state.shown, 0.5, 0.01)
			T.expectEqual(kit.words()[2], "30,000 INK")
			T.expectEqual(state.stage, 1)
			T.expectEqual(kit.troop.cheers, 1, "une petite joie au palier")
			T.expect(kit.calls.drops > 3, "aucune goutte")
			T.expect(kit.troop.wall.spot(1, 5).Y > low, "la troupe ne monte pas avec la couleur")
			kit.run(1)
			T.expectEqual(kit.troop.wall, nil, "elle redescend quand on s'arrête")
		end)

		T.it(
			"plein : une fête, l'escalier ne s'ouvre qu'une fois déplié, puis l'étage suivant dit son prix",
			function()
				local kit = setup("bean=3:0,castle=0:59000")
				kit.run(0.2)
				kit.view.onCity({ id = "castle", floor = 1, ink = 1000, result = "finish" })
				kit.player.set("City", "bean=3:0,castle=1:0")
				local state = kit.run(0.5)
				T.expect(state.isParty and state.closed[1], "encore fermé")
				T.expect(kit.troop.wall and kit.troop.wall.isDone, "la troupe saute sur l'étage")
				state = kit.run(0.8)
				T.expect(state.isParty and not state.closed[1] and state.closed[2], "ouvert avant la fin de la fête")
				state = kit.run(1)
				T.expect(not state.isParty)
				T.expectEqual(kit.troop.wall, nil)
				T.expectEqual(kit.troop.cheers, 1)
				kit.at(1)
				kit.run(0.1)
				T.expectEqual(table.concat(kit.words(), "|"), "HANGAR|TREASURE ROOM|150,000 INK")
				kit.run(2)
				T.expectEqual(kit.troop.cheers, 1, "une seule fois")
			end
		)

		T.it("une avance d'encre sur l'étage suivant : il apparaît déjà habillé, sans autre fête", function()
			local kit = setup("bean=3:0,castle=0:59000")
			kit.run(0.2)
			kit.view.onCity({ id = "castle", floor = 1, ink = 1000, result = "finish" })
			kit.player.set("City", "bean=3:0,castle=1:114000")
			local state = kit.run(3)
			T.expectEqual(table.concat(kit.words(), "|"), "HANGAR", "du vestibule, pas encore de pancarte")
			kit.at(1)
			kit.run(0.1)
			T.expectEqual(state.floors, 1)
			T.expectEqual(state.stage, 2)
			T.expectNear(state.shown, 0.76, 0.01)
			T.expectEqual(kit.troop.cheers, 1)
			T.expectEqual(table.concat(kit.words(), "|"), "HANGAR|TREASURE ROOM|36,000 INK")
		end)

		T.it("une sauvegarde qui arrive, ou un départ d'essai, se pose sans fête", function()
			local kit = setup(nil)
			kit.run(0.2)
			kit.view.forget()
			kit.player.set("City", "bean=3:0,castle=1:75000")
			local state = kit.run(0.1)
			T.expectEqual(state.floors, 1)
			T.expect(not state.isParty and not state.closed[1])
			T.expectNear(state.shown, 0.5, 0.01)
			T.expectEqual(kit.troop.cheers, 0)
			kit.view.forget()
			kit.player.set("City", "bean=3:0,castle=0:0")
			state = kit.run(0.1)
			T.expectEqual(state.floors, 0)
			T.expect(state.closed[1])
		end)

		T.it("le trésor peint dit ce qu'il donne ; pots vides, un mot, pas une rafale", function()
			local kit = setup("bean=3:0,castle=2:0")
			kit.at(2)
			kit.run(0.2)
			T.expectEqual(table.concat(kit.words(), "|"), "HANGAR|TREASURE ROOM|+10% INK PRICE|CLOUD ROOM|300,000 INK")
			for _ = 1, 5 do
				kit.view.onCity({ id = "castle", floor = 3, ink = 0, result = "dry" })
				kit.run(0.4)
			end
			T.expectEqual(#kit.labels, 1)
		end)

		T.it("devant la marche, le coup part ; dans la cour ou dos au mur, non", function()
			local kit = setup("bean=3:0,castle=1:0")
			kit.run(0.1)
			local V = require("@lune/roblox").Vector3.new
			local z = kit.loader:require("src/shared/Sky").site("castle", 2).z
			T.expect(kit.view.canPaint(V(0, 95, z + 5), V(0, 0, -1)))
			T.expect(not kit.view.canPaint(V(0, 95, z + 20), V(0, 0, 1)))
			T.expect(not kit.view.canPaint(V(0, 83, -760), V(0, 0, -1)))
		end)
	end)
end
