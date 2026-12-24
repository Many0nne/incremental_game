-- La baleine chez son joueur (WhaleView, WhalePoses) : un visage par étape, une annonce qui s'arrête net, et deux mots qui ne passent jamais au milieu de l'écran.
return function(T, _Loader)
	local roblox = require("@lune/roblox")
	local Stage = require("../lib/Stage")
	local V = roblox.Vector3.new
	local STEP = 1 / 30
	local TONGUE, REEF, TOWN = V(92, -9, -272), V(-84, -9, -270), V(0, 3, 0)
	-- Bas des jauges, en pixels
	local TOP = 70

	-- Cette méthode permet de monter la baleine d'un joueur sur un écran de `width` × `height` ; `need` : le chiffre de la zone. `yaw` : là où regarde sa caméra.
	local function open(width: number?, height: number?, need: number?)
		local stage = Stage.new({}, width or 1280, height or 720, { "Effects" }) :: any
		local sounds = {}
		stage.loader.cache["src/client/Audio.luau"] = {
			play = function(name: string)
				table.insert(sounds, name)
			end,
		}
		stage.loader.services.ContentProvider = { PreloadAsync = function() end }
		stage.loader.globals.task = {
			spawn = function(run)
				run()
			end,
		}
		stage.loader:require("src/shared/Zones").BY_ID.deep.need = need or 14
		stage.world.BulkMoveTo = function(_, parts, frames)
			for index, part in parts do
				part.CFrame = frames[index]
			end
		end
		local yaw = 0
		-- Une vraie projection : le test juge où tombent les mots
		stage.camera.WorldToViewportPoint = function(camera, at)
			local from = camera.CFrame:PointToObjectSpace(at)
			local focal = camera.ViewportSize.Y / 2 / math.tan(math.rad(35))
			local depth = -from.Z
			local safe = if math.abs(depth) < 0.01 then 0.01 else depth
			return V(
				camera.ViewportSize.X / 2 + from.X / safe * focal,
				camera.ViewportSize.Y / 2 - from.Y / safe * focal,
				depth
			)
		end
		-- La carte que pose le serveur
		local world, whale, card = Stage.instance("Folder"), Stage.instance("Model"), Stage.instance("Part")
		world.Name, whale.Name, card.Name = "World", "Whale", "Card"
		card.Size, card.CFrame = V(110, 61.9, 0.05), roblox.CFrame.new(92, 18, -309)
		local decal = Stage.instance("Decal")
		decal.Name, decal.Face = "abysses/baleine_repos", stage.enum.NormalId.Back
		decal.Parent, card.Parent, whale.Parent = card, whale, world
		world.Parent = stage.world
		-- La boîte à outils des coups vit dans son propre dossier ; ses modèles et ses cibles ne servent pas ici
		local loader = stage.loader
		local home = loader.globals.script
		loader.cache["src/client/Moves/MoveModels.luau"], loader.cache["src/client/Moves/Target.luau"] = {}, {}
		loader.globals.script = { Parent = home.Parent.Moves }
		loader:require("src/client/Moves/MoveKit")
		loader.globals.script = home
		local Whale = loader:require("src/client/WhaleView")
		Whale.start()
		stage.whale, stage.card, stage.sounds = Whale, card, sounds
		-- Cette méthode permet de laisser passer du temps, le joueur en `at` ; `isBusy` : un écran est ouvert.
		function stage.run(seconds: number, mood: string, at: any, isBusy: boolean?)
			stage.camera.CFrame = roblox.CFrame.new(at + V(0, 14, 0))
				* roblox.CFrame.Angles(0, math.rad(yaw), 0)
				* roblox.CFrame.Angles(math.rad(-18), 0, 0)
				* roblox.CFrame.new(0, 0, 26)
			for _ = 1, math.max(math.round(seconds / STEP), 1) do
				Whale.step(STEP, mood, 40, 84, at, TOP, isBusy == true)
			end
		end
		function stage.turn(degrees: number)
			yaw = degrees
		end
		-- Cette méthode permet de lire le visage montré.
		function stage.face(): string
			local seen = {}
			for _, item in card:FindFirstChild("Faces"):GetChildren() do
				if item.Visible and item.ImageTransparency == 0 then
					table.insert(seen, (string.gsub(item.Name, "abysses/baleine_", "")))
				end
			end
			T.expect(decal.Transparency == 1, "celle du serveur dépasse")
			T.expectEqual(#seen, 1, "un seul visage à la fois")
			return seen[1]
		end
		-- Cette méthode permet de lire le mot affiché : son texte, sa place et sa demi-taille en pixels ; nil s'il n'y en a pas.
		function stage.word(): (string?, any, any)
			local screen = stage.gui:FindFirstChild("WhaleWords")
			for _, frame in if screen then screen:GetChildren() else {} do
				if frame.Visible then
					local text, wide, scale = "", 0, frame:FindFirstChildOfClass("UIScale").Scale
					for _, label in frame:GetChildren() do
						if label.ClassName == "TextLabel" and label.Visible then
							text ..= label.Text
							wide = math.max(wide, math.abs(label.Position.X.Offset) + 30)
						end
					end
					return text, frame.Position, roblox.Vector2.new(wide * scale, 48 * scale)
				end
			end
			return nil, nil, nil
		end
		-- Cette méthode permet de lister ce que l'annonce ou l'éternuement laisse dans le monde.
		function stage.left(): { string }
			local names = {}
			for _, item in stage.world:GetChildren() do
				if item.Name == "Tongue" then
					table.insert(names, "Tongue")
				elseif item.Name == "Whale" then
					for _, extra in item:GetChildren() do
						table.insert(names, extra.Name)
					end
				elseif item.Name == "Moves" then
					for _, line in item:GetChildren() do
						table.insert(names, line.Name)
					end
				end
			end
			return names
		end
		return stage
	end

	T.describe("La baleine à l'écran", function()
		T.it("un visage par étape ; le suivant se tient prêt", function()
			local stage = open()
			for mood, face in { rest = "repos", squint = "louche", puff = "gonfle", calm = "repos" } do
				stage.run(0.5, mood, TONGUE)
				T.expectEqual(stage.face(), face, mood)
			end
			stage.whale.onWarn({ seconds = 3 })
			stage.run(0.5, "warn", TONGUE)
			T.expectEqual(stage.face(), "gonfle", "elle inspire")
			stage.whale.onSneeze(true)
			stage.run(0.5, "calm", TONGUE)
			T.expectEqual(stage.face(), "tchoum")
			stage.run(1.5, "calm", TONGUE)
			T.expectEqual(stage.face(), "repos", "puis elle se calme")
		end)

		T.it("une image qui tarde : elle garde son visage d'avant, avec les yeux et les joues de celui-là", function()
			local stage = open()
			stage.run(0.5, "squint", TONGUE)
			local late = stage.card:FindFirstChild("Faces"):FindFirstChild("abysses/baleine_gonfle")
			late.IsLoaded = false
			stage.run(1, "puff", TONGUE)
			T.expectEqual(stage.face(), "louche")
			T.expectEqual(table.find(stage.left(), "Cheek"), nil, "des joues sans visage")
			T.expect(late.Visible, "demandée, elle se charge")
			late.IsLoaded = true
			stage.run(0, "puff", TONGUE)
			T.expectEqual(stage.face(), "gonfle")
			T.expect(table.find(stage.left(), "Cheek"))
		end)

		T.it("elle regarde qui la chatouille, sans que ses pupilles sortent de ses yeux", function()
			local stage = open()
			-- Cette méthode permet de lire où sont blanc et pupille du premier œil.
			local function eye(at)
				stage.run(0.1, "squint", at)
				local extras = stage.world:FindFirstChild("Whale")
				return extras:FindFirstChild("EyeWhite"), extras:FindFirstChild("Pupil")
			end
			local white, pupil = eye(V(56, -9, -250))
			local west = pupil.Position.X - white.Position.X
			white, pupil = eye(V(128, -9, -250))
			local east = pupil.Position.X - white.Position.X
			T.expect(east > west + 1, `{west} puis {east}`)
			for x = 52, 132, 8 do
				for z = -298, -246, 13 do
					white, pupil = eye(V(x, -9, z))
					local gap = (pupil.Position - white.Position) * V(1, 1, 0)
					T.expect(gap.Magnitude + pupil.Size.Y / 2 < white.Size.Y / 2, `de {x} ; {z}`)
				end
			end
		end)

		T.it("trois inspirations, puis plus rien ne reste, quoi qui l'interrompe", function()
			local stage = open()
			stage.run(1, "puff", TONGUE)
			stage.whale.onWarn({ seconds = 3 })
			stage.run(2.5, "warn", TONGUE)
			T.expectEqual(#stage.sounds, 3, "trois souffles")
			T.expectEqual((stage.word()), "AAAH...")
			T.expect(stage.whale.isWarning(), "le crayon lui laisse la place")
			T.expect(table.find(stage.left(), "Tongue") and table.find(stage.left(), "Wind"), "langue et vent")
			-- KO : elle se retient, la règle remet `puff`
			stage.run(0, "puff", TOWN)
			T.expect(stage.word() == nil, "le mot reste après un KO")
			T.expect(not stage.whale.isWarning(), "le crayon ne reviendrait pas")
			T.expectEqual(#stage.left(), 0, table.concat(stage.left(), ", "))
			stage.run(4, "puff", TOWN)
			T.expectEqual(#stage.sounds, 3, "aucun son de plus")
		end)

		T.it("un écran ouvert pendant l'annonce : pas de mot par-dessus ; il revient si on le ferme", function()
			local stage = open()
			stage.whale.onWarn({ seconds = 3 })
			stage.run(1, "warn", TONGUE, true)
			T.expect(stage.word() == nil)
			stage.run(0, "warn", TONGUE)
			T.expect(stage.word() ~= nil)
		end)

		T.it("sorti de la zone : ni mot, ni vent, ni langue, ni son", function()
			local stage = open()
			stage.whale.onWarn({ seconds = 3 })
			stage.run(2, "warn", TOWN)
			stage.whale.onSneeze(false)
			stage.run(0.3, "calm", TOWN)
			T.expectEqual(#stage.sounds, 0)
			T.expect(stage.word() == nil)
			T.expectEqual(table.find(stage.left(), "Tongue"), nil)
		end)

		T.it("après l'éternuement : le mot s'en va, les nuages aussi, le mouchoir se range", function()
			local stage = open()
			stage.whale.onSneeze(true)
			stage.run(0.4, "calm", TONGUE)
			T.expectEqual((stage.word()), "ACHOO!")
			T.expect(table.find(stage.left(), "SneezePuff"), "nuages")
			stage.run(1.5, "calm", TONGUE)
			T.expect(stage.word() == nil)
			T.expectEqual(table.find(stage.left(), "SneezePuff"), nil)
			stage.run(1.5, "calm", REEF)
			T.expect(table.find(stage.left(), "WhaleTissue"), "elle se mouche")
			stage.run(8, "calm", REEF)
			T.expectEqual(#stage.left(), 0, table.concat(stage.left(), ", "))
		end)

		T.it(
			"les mots se lisent en entier, sous les jauges, jamais au milieu de l'écran, où que l'on regarde",
			function()
				for _, size in { { 1913, 1000 }, { 1280, 720 }, { 839, 378 }, { 1024, 768 } } do
					local stage = open(size[1], size[2])
					for turn = 0, 330, 30 do
						stage.turn(turn)
						stage.whale.onWarn({ seconds = 3 })
						stage.run(2.6, "warn", TONGUE)
						local text, at, half = stage.word()
						T.expectEqual(text, "AAAH...")
						local x, y = at.X.Offset, at.Y.Offset
						local where = `{size[1]} × {size[2]}, tourné de {turn} : {x} ; {y}`
						T.expect(x - half.X > 0 and x + half.X < size[1], where)
						T.expect(y - half.Y > TOP - 8, where)
						T.expect(math.abs(x - size[1] / 2) - half.X > size[1] * 0.04, `au milieu : {where}`)
						stage.run(0, "puff", TONGUE)
					end
				end
			end
		)

		T.it("zone en chantier : rien n'est bâti, rien ne s'affiche", function()
			local stage = open(nil, nil, 99)
			stage.whale.onWarn({ seconds = 3 })
			stage.whale.onSneeze(true)
			stage.run(1, "warn", TONGUE)
			T.expect(stage.gui:FindFirstChild("WhaleWords") == nil)
			T.expectEqual(#stage.left(), 0)
			T.expectEqual(#stage.sounds, 0)
			T.expectEqual(#stage.card:GetChildren(), 1, "sa carte est intacte")
		end)
	end)

	T.describe("Ses poses", function()
		local stage = Stage.new({}, 1280, 720, {}) :: any
		local Poses = stage.loader:require("src/client/WhalePoses")

		T.it("elle se gonfle par trois à-coups, sans jamais se dégonfler avant l'éternuement", function()
			local last = 0
			for step = 0, 40 do
				local air = Poses.air(step / 10, 3)
				T.expect(air >= last - 1e-6 and air <= 1, `{step / 10} s : {air}`)
				last = air
			end
			T.expectEqual(last, 1)
			T.expectEqual(Poses.breath(0.5, 3), 1)
			T.expectEqual(Poses.breath(1.5, 3), 2)
			T.expectEqual(Poses.breath(3.3, 3), 3)
		end)

		T.it("rien ne la déforme au point de découvrir ce qu'elle cache", function()
			for _, mood in { "rest", "squint", "puff", "warn", "calm" } do
				for step = 0, 400 do
					local age = step / 20
					local pose = Poses.pose(mood, age, age, 3, if mood == "calm" then age else nil, age, 0.9)
					T.expect(pose.tall > 0.84 and pose.tall < 1.1, `{mood}, {age} s : {pose.tall}`)
					T.expect(pose.wide > 0.94 and pose.wide < 1.06, `{mood}, {age} s : {pose.wide}`)
					T.expect(math.abs(pose.side) < 0.6 and pose.push >= 0 and pose.push < 5.1, `{mood}, {age} s`)
				end
			end
		end)
	end)
end
