-- Le château à l'écran (client/CastleView), dans un monde simulé : la couleur suit l'encre versée, un étage plein se fête une seule fois et ouvre son
-- escalier, une partie rendue se pose sans fête.
local roblox = require("@lune/roblox")

local Client = require("../lib/Client")

return function(T, Loader)
	local STEP = 1 / 60
	local Format = Loader.new():require("src/shared/Format")

	-- Cette méthode permet d'imiter la pancarte (son test : SiteView.spec) : elle retient ce qu'elle dit.
	local function signs()
		local shown = nil :: any
		return {
			new = function()
				return {}
			end,
			set = function(_, _, _, left: number?, name: string?)
				shown = if left then { name, Format.number(left) } else nil
			end,
			words = function()
				return shown or {}
			end,
		}
	end

	-- Cette méthode permet d'installer le château chez un joueur ; `city` : son attribut au départ, nil si la sauvegarde n'est pas là ; `hasRoofs` : ce qui
	-- gêne la vue s'efface pour de vrai.
	local function setup(city: string?, hasRoofs: boolean?)
		local player = Client.newPlayer(1, "Moi", { City = city })
		local loader, workspace, _, calls = Client.world({ player })
		loader:require("src/shared/Sky").install()
		loader.cache["src/client/RoofView.luau"] = if hasRoofs
			then nil
			else {
				CARD = "RoofCard",
				watch = function()
					return {}
				end,
			}
		local troop = { wall = nil :: any, cheers = 0 }
		troop.cheer = function()
			troop.cheers += 1
		end
		loader.cache["src/client/TroopView.luau"] = troop
		-- La caméra du réveil : elle est partie, tant qu'on ne la reprend pas
		local lens = { isOn = false, goes = 0 }
		loader.cache["src/client/ShopCamera.luau"] = {
			isOn = function()
				return lens.isOn
			end,
			go = function()
				lens.isOn = true
				lens.goes += 1
			end,
			leave = function()
				lens.isOn = false
			end,
		}
		local labels = {}
		loader.cache["src/client/Effects.luau"].label = function(_, words: string)
			table.insert(labels, words)
		end
		loader.cache["src/client/InkSign.luau"] = signs()
		local view = loader:require("src/client/CastleView")
		view.start()
		-- Au ciel : de la ville, le château est montré plus grand
		workspace.CurrentCamera.CFrame = require("@lune/roblox").CFrame.new(0, 96, -786)
		-- Dans le vestibule, au pied de la première marche
		player.root.Position = require("@lune/roblox").Vector3.new(0, 83, -810)
		local kit = {
			player = player,
			view = view,
			troop = troop,
			calls = calls,
			labels = labels,
			loader = loader,
			workspace = workspace,
			lens = lens,
		}
		-- Cette méthode permet de poser le joueur au milieu du gradin d'un étage.
		function kit.at(storey: number)
			local ground = loader:require("src/shared/Sky").gradin(storey)
			player.root.Position = require("@lune/roblox").Vector3.new(0, ground.y + 3, ground.z)
		end
		-- Cette méthode permet de vivre `seconds` secondes.
		function kit.run(seconds: number)
			for _ = 1, math.round(seconds / STEP) do
				view.step(STEP, player.root, 60)
			end
			return view.state()
		end
		-- Cette méthode permet de lire ce qui est écrit sur les marches, de bas en haut, puis la pancarte ; seulement ce qui se voit.
		function kit.words(): { string }
			local list = {}
			for _, model in workspace.Castle:GetChildren() do
				local part = model.Name == "CastlePlate" and model:FindFirstChild("CastleSign")
				local gui = part and part:FindFirstChildOfClass("SurfaceGui")
				if gui and gui.Enabled then
					for _, label in gui:FindFirstChildOfClass("Frame"):GetChildren() do
						if label:IsA("TextLabel") and label.Text ~= "" then
							table.insert(list, label.Text)
						end
					end
				end
			end
			for _, word in loader.cache["src/client/InkSign.luau"].words() do
				table.insert(list, word)
			end
			return list
		end
		return kit
	end

	T.describe("Le château à l'écran", function()
		T.it("trop loin pour être lue, une plaque s'efface en entier, carte et trait compris", function()
			local kit = setup("bean=3:0,castle=1:0", true)
			kit.run(0.5)
			local roofs, camera = kit.loader:require("src/client/RoofView"), kit.workspace.CurrentCamera
			local card
			for _, model in kit.workspace.Castle:GetChildren() do
				if model.Name == "CastlePlate" then
					card = model.CastleSign:FindFirstChildOfClass("SurfaceGui"):FindFirstChildOfClass("Frame")
				end
			end
			local V = roblox.Vector3.new
			for far, clear in { [40] = 0, [110] = 1 } do
				camera.CFrame = roblox.CFrame.lookAt(V(20, 100, -822 + far), V(20, 97, -822))
				for _ = 1, 60 do
					roofs.step(STEP, V(20, 83, -822 + far - 20))
				end
				T.expectEqual(card.BackgroundTransparency, clear, `la carte, à {far} studs`)
				T.expectEqual(card:FindFirstChildOfClass("UIStroke").Transparency, clear, `son trait, à {far} studs`)
			end
		end)

		T.it("tout blanc : tous les escaliers sont fermés, et le premier étage dit son prix", function()
			local kit = setup("bean=3:0,castle=0:0")
			local state = kit.run(0.5)
			T.expectEqual(state.floors, 0)
			for storey = 1, 6 do
				T.expect(state.closed[storey], `escalier {storey}`)
			end
			T.expectEqual(table.concat(kit.words(), "|"), "Hangar|60,000")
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
			T.expectEqual(kit.words()[2], "30,000")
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
				T.expectEqual(table.concat(kit.words(), "|"), "Hangar|Loopy's plane flies you up|Treasure Room|150,000")
				kit.run(2)
				T.expectEqual(kit.troop.cheers, 1, "une seule fois")
			end
		)

		T.it("l'image en couleur du mur est prête avant la fin de son étage, presque invisible", function()
			-- Cette méthode permet de lire les images collées sur le mur du premier étage : transparence de celle au trait, puis en couleur.
			local function read(city: string): (number?, number?)
				local kit = setup(city)
				kit.run(0.5)
				local line, color = nil, nil
				for _, model in kit.workspace.Castle:GetChildren() do
					local riser = model.Name == "step1" and model:FindFirstChild("Riser")
					for _, print in if riser then riser:GetChildren() else {} do
						if string.find(print.Name, "_trait") then
							line = print.Transparency
						elseif string.find(print.Name, "_rempli") then
							color = print.Transparency
						end
					end
				end
				return line, color
			end
			local line, color = read("bean=3:0,castle=0:0")
			T.expectEqual(line, 0)
			T.expectEqual(color, nil, "rien à préparer tant que l'étage est blanc")
			line, color = read("bean=3:0,castle=0:30000")
			T.expectEqual(line, 0)
			T.expect(color ~= nil and color > 0.95 and color < 1, "l'image en couleur ne se tient pas prête")
			line, color = read("bean=3:0,castle=1:0")
			T.expectEqual(line, nil)
			T.expectEqual(color, 0)
		end)

		T.it("une avance d'encre sur l'étage suivant : il apparaît déjà habillé, sans autre fête", function()
			local kit = setup("bean=3:0,castle=0:59000")
			kit.run(0.2)
			kit.view.onCity({ id = "castle", floor = 1, ink = 1000, result = "finish" })
			kit.player.set("City", "bean=3:0,castle=1:114000")
			local state = kit.run(3)
			T.expectEqual(
				table.concat(kit.words(), "|"),
				"Hangar|Loopy's plane flies you up",
				"du vestibule, pas encore de pancarte"
			)
			kit.at(1)
			kit.run(0.1)
			T.expectEqual(state.floors, 1)
			T.expectEqual(state.stage, 2)
			T.expectNear(state.shown, 0.76, 0.01)
			T.expectEqual(kit.troop.cheers, 1)
			T.expectEqual(table.concat(kit.words(), "|"), "Hangar|Loopy's plane flies you up|Treasure Room|36,000")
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

		T.it("départ d'essai annoncé avant sa cité : l'encre d'avance se pose, elle ne se fête pas", function()
			for _, isEarly in { true, false } do
				local kit = setup("bean=0:0,castle=0:0")
				kit.run(1)
				if isEarly then
					kit.view.forget()
					kit.run(0.2)
					kit.player.set("City", "bean=2:34000,castle=0:48000")
				else
					kit.player.set("City", "bean=2:34000,castle=0:48000")
					kit.view.forget()
				end
				local state = kit.run(0.05)
				T.expectNear(state.shown, 0.8, 1e-6)
				T.expectEqual(state.stage, 2)
				kit.run(3)
				T.expectEqual(kit.troop.cheers, 0, `annonce d'abord : {isEarly}`)
			end
		end)

		T.it(
			"de la ville et de la longue-vue, il n'y est plus ; revenu au ciel, chaque pièce est à sa place",
			function()
				local kit = setup("bean=3:0,castle=1:75000")
				local CFrame = require("@lune/roblox").CFrame
				local V = require("@lune/roblox").Vector3.new
				kit.run(0.1)
				for _, eye in { V(0, 16, 116), V(0, 150, -300) } do
					local near = kit.workspace.CurrentCamera.CFrame
					-- Tout près de lui à l'écran d'un joueur KO, réveillé chez lui
					kit.workspace.CurrentCamera.CFrame = CFrame.new(eye)
					T.expect(not kit.run(1 / 60).isAloft, "dès la première image")
					T.expectEqual(kit.workspace:FindFirstChild("Castle"), nil)
					-- Un étage de plus en ville (sauvegarde) : il est là au retour
					kit.player.set("City", "bean=3:0,castle=3:0")
					kit.run(0.1)
					kit.workspace.CurrentCamera.CFrame = near
					T.expect(kit.run(1 / 60).isAloft)
					local step = kit.workspace.Castle:FindFirstChild("step3"):FindFirstChild("Floor")
					T.expectNear(step.Size.X, 84, 1e-3)
					T.expectNear((step.CFrame.Position - V(0, 98, -887)).Magnitude, 0, 1e-2)
				end
			end
		)

		T.it("KO en pleine fête : réveillé en ville, le château est fini et entier", function()
			local kit = setup("bean=3:0,castle=0:59000")
			kit.run(0.2)
			kit.player.set("City", "bean=3:0,castle=1:0")
			T.expect(kit.run(0.4).isParty)
			kit.workspace.CurrentCamera.CFrame = require("@lune/roblox").CFrame.new(0, 16, 116)
			local state = kit.run(0.1)
			T.expect(not state.isParty and not state.closed[1])
			T.expectEqual(state.floors, 1)
			-- Remonté : son escalier est déplié
			kit.workspace.CurrentCamera.CFrame = require("@lune/roblox").CFrame.new(0, 96, -700)
			kit.run(0.1)
			T.expectNear(kit.workspace.Castle:FindFirstChild("stair1"):FindFirstChild("Step").Size.Z, 9, 1e-2)
		end)

		T.it("le trésor peint dit ce qu'il donne ; pots vides, un mot, pas une rafale", function()
			local kit = setup("bean=3:0,castle=2:0")
			kit.at(2)
			kit.run(0.2)
			T.expectEqual(
				table.concat(kit.words(), "|"),
				"Hangar|Loopy's plane flies you up|Treasure Room|+10% coins for your ink|Cloud Room|300,000"
			)
			for _ = 1, 5 do
				kit.view.onCity({ id = "castle", floor = 3, ink = 0, result = "dry" })
				kit.run(0.4)
			end
			T.expectEqual(#kit.labels, 1)
		end)

		T.it(
			"tout peint : la caméra va voir le château, il cligne puis garde les yeux ouverts, et elle revient",
			function()
				local kit = setup("bean=3:0,castle=5:1400000")
				kit.at(5)
				kit.run(0.2)
				local Castle = kit.loader:require("src/shared/Castle")
				local Wake = kit.loader:require("src/client/WakeView")
				local cheered = 0
				Wake.onWake = function()
					cheered += 1
				end
				-- Cette méthode permet de savoir si l'image d'un œil est celle des yeux ouverts.
				local function eyes(): boolean
					for _, part in kit.workspace.Castle:FindFirstChild("front", true):GetChildren() do
						local print = part.Name == "Print" and part:FindFirstChildOfClass("Decal")
						-- Retournée, une image se lit de droite à gauche
						local left = print and math.min(print.UVOffset.X, print.UVOffset.X + print.UVScale.X) * 1024
						if left and math.abs(left - Castle.FACE.awake.rect[1]) < 1 then
							return true
						end
					end
					return false
				end
				T.expect(not eyes(), "il dort")
				kit.player.set("City", "bean=3:0,castle=6:0")
				kit.run(1)
				T.expect(kit.lens.goes == 0 and not eyes(), "l'étage se fête d'abord")
				kit.run(1.4)
				T.expectEqual(kit.lens.goes, 1)
				T.expect(Wake.isOn() and not eyes(), "les yeux encore fermés quand la caméra part")
				kit.run(4)
				T.expect(eyes(), "les yeux ouverts")
				T.expectEqual(cheered, 1)
				kit.run(4)
				T.expect(not Wake.isOn() and not kit.lens.isOn and eyes())
				-- Une partie rendue déjà finie : il est éveillé, sans réveil
				local late = setup("bean=3:0,castle=6:0")
				late.run(3)
				T.expectEqual(late.lens.goes, 0)
				T.expectEqual(late.view.state().floors, 6)
			end
		)

		T.it("le toboggan géant n'apparaît qu'une fois, le château réveillé", function()
			local kit = setup("bean=3:0,castle=5:1400000")
			kit.at(5)
			kit.loader.cache["src/client/ZoneView.luau"] = {
				open = function()
					return { sky = true }
				end,
			}
			local Wake = kit.loader:require("src/client/WakeView")
			local Lift = kit.loader:require("src/client/LiftView")
			Lift.start(function() end)
			local seen, wasSeen, hasWoken = 0, false, false
			-- Cette méthode permet de vivre `seconds` secondes, dans l'ordre du jeu, en notant chaque apparition du toboggan.
			local function run(seconds: number)
				for _ = 1, math.round(seconds / STEP) do
					kit.view.step(STEP, kit.player.root, 60)
					Lift.step(STEP, kit.player.root.Position)
					hasWoken = hasWoken or Wake.isOn()
					local isSeen = kit.workspace.Lifts:FindFirstChild("Lift_top") ~= nil
					if isSeen and not wasSeen then
						seen += 1
						T.expect(hasWoken and not Wake.isOn(), "avant la fin du réveil")
					end
					T.expect(isSeen or not wasSeen, "il est reparti")
					wasSeen = isSeen
				end
			end
			run(0.5)
			T.expectEqual(seen, 0)
			kit.player.set("City", "bean=3:0,castle=6:0")
			run(12)
			T.expectEqual(seen, 1)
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
