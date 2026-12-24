-- L'ouverture de The Deep End chez son joueur (SeaView, SluiceView) : quand la scène se joue, quand elle ne se joue pas, et ce qu'elle laisse derrière elle.
return function(T, Loader)
	local roblox = require("@lune/roblox")
	local serde = require("@lune/serde")
	local Stage = require("../lib/Stage")
	local V = roblox.Vector3.new
	local STEP = 1 / 30
	local FAR, NEAR = V(15, 3, 92), V(8, 3, -160)

	-- Cette méthode permet de monter le quai d'un joueur ; `need` : le chiffre de la zone, 14 si elle est bâtie.
	local function open(attributes: { [string]: any }, need: number?)
		local stage = Stage.new(attributes, 1280, 720, { "Audio", "Effects" }) :: any
		stage.loader.globals.Random = {
			new = function()
				return {
					NextNumber = function(_, from: number, to: number)
						return (from + to) / 2
					end,
				}
			end,
		}
		local Zones = stage.loader:require("src/shared/Zones")
		Zones.BY_ID.deep.need = need or 14
		-- Le panneau du chiffre, que bâtit le serveur
		local world, number, board = Stage.instance("Folder"), Stage.instance("Model"), Stage.instance("Part")
		world.Name, number.Name = "World", "SluiceNumber"
		board.CFrame = roblox.CFrame.new(-28, 17, -194)
		board.Parent, number.Parent, world.Parent = number, world, stage.world
		local Sea = stage.loader:require("src/client/SeaView")
		local Gate = stage.loader:require("src/client/SluiceView")
		local told = {}
		Sea.onSeen = function(zone: string)
			table.insert(told, zone)
		end
		Gate.start()
		Sea.start()
		stage.told, stage.board = told, board
		stage.camera.CFrame = roblox.CFrame.new(0, 16, 120)
		-- Cette méthode permet de laisser passer du temps, le joueur en `at` ; renvoie où en est l'ouverture.
		function stage.run(seconds: number, at: any, isBusy: boolean?)
			local show
			for _ = 1, math.round(seconds / STEP) do
				local zones = Zones.read(stage.player:GetAttribute("Zones"))
				show = Sea.step(STEP, at, zones.deep == true, stage.player:GetAttribute("Seen"), Gate.isSettled())
				Gate.step(STEP, at, show, isBusy == true)
			end
			return show
		end
		-- Cette méthode permet de savoir ce qu'il y a dans le monde.
		function stage.has(name: string): boolean
			return stage.world:FindFirstChild(name) ~= nil
		end
		return stage
	end

	T.describe("L'ouverture de la vanne", function()
		T.it("première venue : rien de loin, puis toute la scène, notée dès son début, une seule fois", function()
			local stage = open({ Found = 14, Zones = "downtown,docks,deep", Seen = "" })
			local show = stage.run(3, FAR)
			T.expect(show.lift == 0 and show.sea == 1 and #stage.told == 0, "de loin, rien")
			T.expect(stage.has("DeepSea") and not stage.has("DeepFoam"), "la nappe, sans trahir la fosse")
			show = stage.run(0.2, NEAR)
			T.expectEqual(table.concat(stage.told, ","), "deep")
			T.expect(show.lift == 0 and show.turn > 0, "le volant d'abord")
			show = stage.run(7, NEAR)
			T.expect(show.isOver and show.lift == 1 and show.sea == 0)
			T.expect(not stage.has("DeepSea") and stage.has("DeepFoam"))
			T.expect(stage.board.CFrame.Y < 0, `le panneau est rangé : {stage.board.CFrame.Y}`)
			show = stage.run(3, FAR)
			T.expect(show.isOver and #stage.told == 1, "elle ne se referme ni ne se rejoue")
		end)

		T.it("déjà vue : la mer est partie dès le chargement, sans scène, même de loin", function()
			local stage = open({ Found = 14, Zones = "downtown,docks,deep", Seen = "deep" })
			local show = stage.run(STEP * 2, FAR)
			T.expect(show.isOver and show.lift == 1 and show.sea == 0)
			T.expect(not stage.has("DeepSea") and stage.has("DeepFoam") and #stage.told == 0)
			T.expect(stage.board.CFrame.Y < 0, "le panneau aussi")
		end)

		T.it("sauvegarde pas encore lue : elle attend, puis suit ce qu'elle dit", function()
			for _, seen in { "", "deep" } do
				local stage = open({ Found = 14, Zones = "downtown,docks,deep" })
				T.expect(stage.run(4, NEAR).sea == 1 and #stage.told == 0)
				stage.player:SetAttribute("Seen", seen)
				stage.run(STEP * 3, NEAR)
				T.expectEqual(#stage.told, if seen == "" then 1 else 0)
			end
		end)

		T.it("zone fermée : elle peut coller à la vanne, la mer reste", function()
			local stage = open({ Found = 13, Zones = "downtown,docks", Seen = "" })
			local show = stage.run(5, NEAR)
			T.expect(show.lift == 0 and show.sea == 1 and #stage.told == 0 and stage.has("DeepSea"))
			T.expectEqual(stage.board.CFrame.Y, 17)
		end)

		T.it("le quatorzième trouvé au pied de la vanne : elle attend sa goutte avant de se lever", function()
			local stage = open({ Found = 13, Zones = "downtown,docks", Seen = "" })
			stage.run(1, NEAR)
			stage.player:SetAttribute("Found", 14)
			stage.player:SetAttribute("Zones", "downtown,docks,deep")
			-- La boulette s'ouvre encore : ni goutte, ni scène
			T.expect(stage.run(3, NEAR, true).lift == 0 and #stage.told == 0, "pendant l'ouverture de la boulette")
			T.expect(stage.run(1.5, NEAR).lift == 0 and #stage.told == 0, "la goutte vole")
			T.expect(stage.run(9, NEAR).isOver and #stage.told == 1, "puis elle s'ouvre")
		end)

		T.it("une goutte qui arrive sur une vanne déjà levée ne la referme pas", function()
			local stage = open({ Found = 12, Zones = "downtown,docks,deep", Seen = "deep" })
			stage.run(1, NEAR)
			stage.player:SetAttribute("Found", 14)
			local show = stage.run(4, NEAR)
			T.expect(show.isOver and show.lift == 1 and not stage.has("DeepSea"))
		end)

		T.it("elle s'efface pour qui est passé dessous, et revient quand il s'éloigne", function()
			local stage = open({ Found = 14, Zones = "downtown,docks,deep", Seen = "deep" })
			local function wheel()
				return stage.world:FindFirstChild("Sluice"):FindFirstChild("Wheel")
			end
			stage.run(0.5, NEAR)
			T.expectEqual(wheel().LocalTransparencyModifier, 0)
			stage.camera.CFrame = roblox.CFrame.new(8, 16, -176)
			stage.run(0.5, V(8, 3, -201))
			T.expectEqual(wheel().LocalTransparencyModifier, 1)
			stage.camera.CFrame = roblox.CFrame.new(8, 5, -230)
			stage.run(0.5, V(8, -9, -255))
			T.expectEqual(wheel().LocalTransparencyModifier, 0)
		end)

		T.it(
			"levée, elle montre à qui est au fond ses planches et ses quatorze cases pleines, comme de face",
			function()
				local stage = open({ Found = 14, Zones = "downtown,docks,deep", Seen = "deep" })
				stage.run(1, NEAR)
				local faces = {}
				for _, item in stage.world:FindFirstChild("Sluice"):GetDescendants() do
					if item.Name == "Cell" and item.Visible then
						local side = if item.Parent.Face == stage.loader.globals.Enum.NormalId.Back
							then "Back"
							else "Front"
						faces[side] = (faces[side] or 0) + 1
					end
				end
				T.expectEqual(faces.Back, 14)
				T.expectEqual(faces.Front, 14)
			end
		)

		T.it("zone en chantier : ni nappe, ni écume, et le panneau « 14 » ne bouge pas", function()
			local stage = open({ Found = 14, Zones = "downtown,docks", Seen = "" }, 99)
			local show = stage.run(8, NEAR)
			T.expect(show.lift == 0 and #stage.told == 0)
			T.expect(not stage.has("DeepSea") and not stage.has("DeepFoam"))
			T.expectEqual(stage.board.CFrame.Y, 17)
			T.expect(stage.has("SluiceSign"), "« COMING SOON »")
		end)
	end)

	T.describe("La scène vue, d'une partie à l'autre", function()
		T.it("dite par le client, écrite, relue : elle ne se rejoue pas au retour", function()
			local loader = Loader.new()
			loader:require("src/shared/Zones").BY_ID.deep.need = 14
			local Zones = loader:require("src/shared/Zones")
			local SaveFormat, Sim = loader:require("src/server/SaveFormat"), loader:require("src/server/Sim")
			local function dice()
				return 0.5
			end
			local sim = Sim.new(dice)
			local player = sim:addPlayer(1)
			T.expectEqual(select(2, sim:request(1, "seen", "deep")), "closed")
			player.zones.deep = true
			T.expect(sim:request(1, "seen", "deep"))
			-- Comme dans un DataStore : du JSON
			local text = serde.encode("json", SaveFormat.write({ scenery = {} }, player))
			local progress, _, repairs = SaveFormat.read(serde.decode("json", text))
			T.expectEqual(#repairs, 0, repairs[1])
			local other = Sim.new(dice)
			local back = other:addPlayer(1)
			SaveFormat.restore(other, back, progress)
			T.expectEqual(Zones.describe(back.seen), "deep")
			T.expect(back.zones.deep, "et la zone reste ouverte")
		end)
	end)
end
