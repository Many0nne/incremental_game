-- Ceux de la cité du ciel, à l'écran, joués en entier sans Studio (Stage) : la visite de Big Grumble, Loopy et son avion, les gestes de Kite Bully.
local roblox = require("@lune/roblox")

return function(T, Loader)
	local Stage = require("../lib/Stage")
	local V = roblox.Vector3.new
	local STEP = 1 / 60

	-- Cette méthode permet de tourner une caméra vers sa cible : `CFrame.lookAt` de Lune ne suit pas celui de Roblox (voir Stage).
	local function lookAt(at: any, target: any)
		local back = (at - target).Unit
		local right = V(0, 1, 0):Cross(back).Unit
		return roblox.CFrame.fromMatrix(at, right, back:Cross(right), back)
	end

	-- Cette méthode permet de monter la scène avec la cité ; `mutes` : modules du client à faire taire en plus des sons et des éclats.
	local function setup(attributes: any?, mutes: { string }?)
		local quiet = { "Audio", "Effects", "TroopView" }
		for _, name in mutes or {} do
			table.insert(quiet, name)
		end
		local stage: any = Stage.new(attributes or {}, 1280, 720, quiet)
		stage.loader:require("src/shared/Sky").install()
		stage.camera.CFrame = lookAt(V(0, 100, -700), V(0, 83, -740))
		return stage
	end

	-- Cette méthode permet de chercher une pièce par son nom, où qu'elle soit dans le monde.
	local function find(stage, name: string)
		for _, item in stage.world:GetDescendants() do
			if item.Name == name then
				return item
			end
		end
		return nil
	end

	T.describe("La vie d'un monstre", function()
		T.it("se voit jusqu'à la fin : la pastille de son niveau n'en cache rien", function()
			local stage = setup()
			local MonsterTag = stage.loader:require("src/client/MonsterTag")
			for _, isBoss in { false, true } do
				local tag = MonsterTag.new("Grumble", 15, stage.world, isBoss)
				local bar = tag.clip.Parent
				local edge = tag.badge.Position.X.Offset + tag.badge.Size.X.Offset
				-- Cette fonction dit de combien de pixels la peinture dépasse de la pastille, à la part `part` de sa vie.
				local function seen(part: number): number
					for _ = 1, 120 do
						MonsterTag.step(tag, 1 / 30, V(0, 3, 0), V(0, 8, -6), part, true)
					end
					return bar.Position.X.Offset + bar.Size.X.Offset * tag.clip.Size.X.Scale - edge
				end
				T.expect(seen(0.05) >= 8, "presque battu, sa barre paraît vide")
				T.expect(seen(0.5) > seen(0.05))
				T.expect(seen(0) <= 6, "battu, il ne lui reste rien")
			end
		end)
	end)

	T.describe("Big Grumble, vu de la cité", function()
		-- Cette méthode permet de préparer sa visite : renvoie de quoi la jouer.
		local function visit()
			local stage = setup()
			local Fields = stage.loader:require("src/shared/Fields")
			local Framing = stage.loader:require("src/shared/Framing")
			local court = Fields.find("court")
			stage.loader.cache["src/client/DrawingView.luau"] = { here = { field = court } }
			local storm = { isAway = false, isDry = false }
			function storm.at()
				return V(24, 128, -669)
			end
			stage.loader.cache["src/client/StormView.luau"] = storm
			local kit = {
				stage = stage,
				storm = storm,
				court = court,
				MonsterView = stage.loader:require("src/client/MonsterView"),
				GrumbleView = stage.loader:require("src/client/GrumbleView"),
			}
			local at = V(0, 83, -600)
			-- Cette méthode permet de faire passer des secondes ; `each` est appelée après chaque image.
			function kit.play(seconds: number, each: (() -> ())?)
				for _ = 1, math.round(seconds / STEP) do
					local camera = stage.camera
					kit.MonsterView.step(STEP, Framing.view(camera.CFrame, 70, 1.7, at), 60, kit.isIdle)
					kit.GrumbleView.step(STEP, at)
					if each then
						each()
					end
				end
			end
			-- Cette méthode permet d'annoncer un acte de server/Grumble.
			function kit.say(act: string, seconds: number?)
				kit.GrumbleView.onEvent({ act = act, page = "court", x = court.x, z = court.z, seconds = seconds })
			end
			-- Cette méthode permet d'annoncer un acte du monstre lui-même (server/Monsters).
			function kit.fight(act: string, more: any?)
				local event = more or {}
				event.act, event.id, event.x, event.z = act, 3, event.x or court.x, event.z or court.z
				kit.MonsterView.onEvent(event, function() end)
			end
			-- Cette méthode permet de compter les Big Grumble à l'écran.
			function kit.stickers(): number
				local count = 0
				for _, item in stage.world:GetDescendants() do
					count += if item.Name == "Sticker" then 1 else 0
				end
				return count
			end
			return kit
		end

		T.it(
			"annoncé : il quitte sa place de nuage et gonfle, son ombre grandit ; à l'heure dite, il est sur la page",
			function()
				local kit = visit()
				kit.say("warn", 20)
				T.expect(kit.storm.isAway, "deux nuages à la fois")
				T.expect(
					not kit.storm.isDry,
					"la route craint l'orage jusqu'à ce qu'il se pose : la pluie doit rester"
				)
				kit.play(2)
				local sticker = find(kit.stage, "Sticker")
				local shade = find(kit.stage, "Blob")
				T.expect(sticker and shade)
				local wide = sticker.Size.X
				T.expect(sticker.Position.Y > 110, `à {sticker.Position.Y}`)
				kit.play(15)
				T.expect(sticker.Size.X > wide * 1.1, "il ne gonfle pas")
				-- Aucun bond : ni dans l'attente, ni dans la chute
				local before = sticker.Position
				kit.play(3 - STEP, function()
					local gap = (sticker.Position - before).Magnitude
					T.expect(gap < 6, `{gap} studs en une image`)
					before = sticker.Position
				end)
				T.expect(
					math.abs(sticker.Position.X - kit.court.x) < 3 and math.abs(sticker.Position.Z - kit.court.z) < 6
				)
				kit.say("land", 180)
				T.expect(kit.storm.isDry)
				kit.play(1)
				T.expect(
					sticker.Position.Y > kit.court.y and sticker.Position.Y < kit.court.y + 24,
					`{sticker.Position.Y}`
				)
			end
		)

		T.it(
			"seul sur sa page, il se voit de loin ; le combat commence et finit là où il est, sans double",
			function()
				local kit = visit()
				kit.say("land", 180)
				kit.play(1)
				local near = find(kit.stage, "Sticker").Size.X
				kit.stage.camera.CFrame = lookAt(V(0, 100, -540), V(0, 83, -740))
				kit.play(0.5)
				T.expect(find(kit.stage, "Sticker").Size.X > near * 1.8, "il rapetisse avec la distance")
				local from = kit.GrumbleView.place()
				kit.fight(
					"appear",
					{ species = "grumble", level = 15, health = 800, most = 800, seconds = 0.8, from = from, x = 14 }
				)
				kit.play(STEP * 2)
				T.expectEqual(kit.stickers(), 1)
				T.expect(math.abs(kit.MonsterView.bossAt().X - from.X) < 2, "il saute d'un coup à sa place")
				kit.play(1)
				T.expectNear(kit.MonsterView.bossAt().X, 14, 0.1)
				-- Son joueur quitte la page : il reste, au même endroit
				kit.fight("left", { x = 14 })
				kit.play(STEP * 2)
				T.expectEqual(kit.stickers(), 1)
				T.expectNear(kit.GrumbleView.place().X, 14, 1)
				kit.play(4)
				T.expectNear(kit.GrumbleView.place().X, kit.court.x, 0.2)
			end
		)

		T.it("sa vie se voit de toute sa page, et dit de peindre tant que son joueur ne peint pas", function()
			local kit = visit()
			kit.say("land", 180)
			kit.fight("appear", { species = "grumble", level = 15, health = 800, most = 800, seconds = 0.1 })
			-- Cette méthode permet de trouver l'étiquette et ce qui y est écrit dessous.
			local function hint()
				for _, item in kit.stage.gui:GetDescendants() do
					if item.Name == "Hint" then
						return item
					end
				end
				return nil
			end
			kit.isIdle = true
			kit.play(1)
			T.expect(hint() and hint().Visible)
			T.expect(string.find(hint().Text, "Paint", 1, true))
			kit.isIdle = false
			kit.play(0.1)
			T.expect(not hint().Visible)
		end)

		T.it(
			"parti ou battu, l'orage retrouve sa place au-dessus de la route, et la route craint la pluie aussitôt",
			function()
				for _, act in { "gone", "beaten" } do
					local kit = visit()
					kit.say("land", 180)
					kit.play(1)
					kit.say(act)
					T.expect(not kit.storm.isDry, act)
					kit.play(5)
					T.expect(not kit.storm.isAway, act)
					T.expectEqual(kit.stickers(), 0, act)
					T.expectEqual(find(kit.stage, "Blob"), nil, act)
				end
			end
		)

		T.it("une autre partie commence en pleine visite : rien n'en reste", function()
			local kit = visit()
			kit.say("warn", 20)
			kit.play(1)
			kit.GrumbleView.forget()
			T.expectEqual(kit.stickers(), 0)
			T.expect(not kit.storm.isAway and not kit.storm.isDry)
		end)
	end)

	T.describe("Les gestes de ceux du ciel", function()
		T.it("chaque coup reprend la pose où l'annonce s'arrête, puis rend la marche sans à-coup", function()
			local stage = setup()
			local Poses = stage.loader:require("src/client/MonsterPoses")
			local Styles = stage.loader:require("src/client/MonsterStyles")
			-- Cette méthode permet de lire un champ d'une pose, absent quand il ne sert pas.
			local function read(pose, field: string): number
				return pose[field] or (if field == "scale" then 1 else 0)
			end
			for _, id in { "kite", "grumble" } do
				local style = Styles[id]
				local rest = Poses.GAITS[style.gait](0, 0, 0)
				local start, armed = Poses.ACTS[style.acts.windup].move(0), Poses.ACTS[style.acts.windup].move(1)
				T.expect(math.abs(read(start, "hop") - read(rest, "hop")) < 0.8, `{id} : début`)
				for _, role in { "hit", "miss" } do
					local first, last = Poses.ACTS[style.acts[role]].move(0), Poses.ACTS[style.acts[role]].move(1)
					T.expect(math.abs(read(first, "hop") - read(armed, "hop")) < 0.1, `{id}, {role} : hauteur`)
					T.expect(math.abs(read(first, "scale") - read(armed, "scale")) < 0.05, `{id}, {role} : taille`)
					T.expect(math.abs(read(first, "roll") - read(armed, "roll")) < 0.1, `{id}, {role} : penché`)
					T.expect(math.abs(read(last, "hop") - read(rest, "hop")) < 0.8, `{id}, {role} : fin`)
					T.expect(
						math.abs(read(last, "roll")) < 0.05 and math.abs(read(last, "squash")) < 0.05,
						`{id}, {role}`
					)
				end
			end
		end)

		T.it("Kite Bully est en l'air bien avant de piquer, et touche le sol quand son coup part", function()
			local Poses = setup().loader:require("src/client/MonsterPoses")
			-- À mi-annonce, 0,4 s avant le coup, il est déjà presque tout en haut
			T.expect(Poses.ACTS.climb.move(0.5).hop > 7)
			T.expect(Poses.ACTS.dive.move(0.2).hop < 0.1)
		end)
	end)

	T.describe("Loopy, à l'écran", function()
		T.it("sans la cité, elle n'existe pas", function()
			local stage: any = Stage.new({}, 1280, 720, { "Audio", "Effects", "TalkView" })
			stage.loader:require("src/client/Cast").start(function() end)
			T.expectEqual(find(stage, "Loopy"), nil)
			T.expect(find(stage, "Sket"))
		end)

		T.it("à l'arrivée ; l'étage 1 peint, elle rejoint son hangar en avion, jamais sous les îles", function()
			local stage = setup({}, { "TalkView" })
			local City = stage.loader:require("src/shared/City")
			local Sky = stage.loader:require("src/shared/Sky")
			local Layout = stage.loader:require("src/shared/Layout")
			-- L'invite de Loopy, reconnue à sa largeur
			local canTalk = false
			local talk = Stage.silent()
			talk.step = function(_, _, isOn, _, _, width)
				canTalk = if width == 7.6 then isOn else canTalk
			end
			stage.loader.cache["src/client/TalkView.luau"] = talk
			local Cast = stage.loader:require("src/client/Cast")
			Cast.start(function() end)
			local book: any = { loopyMill = { state = "offer", count = 0 } }
			book.city = City.new()
			Cast.setBook(book, true)
			T.expectEqual(Cast.face("loopy").image, "personnages/loopy")
			local home = Layout.CHARACTERS.loopy
			local body = find(stage, "Loopy")
			local at, biggest = V(home.x, 83, home.z + 8), 0
			-- Cette méthode permet de faire passer des secondes ; renvoie le plus bas où on l'a vue.
			local function play(seconds: number): number
				local low = math.huge
				for _ = 1, math.round(seconds / STEP) do
					local before = body.Position
					Cast.step(STEP, at, nil, true, 60)
					low = math.min(low, body.Position.Y)
					biggest = math.max(biggest, (body.Position - before).Magnitude)
				end
				return low
			end
			play(1)
			T.expect((body.Position - V(home.x, Sky.Y, home.z)).Magnitude < 9)
			T.expect(canTalk, "au sol, elle répond")
			biggest = 0
			local up = table.clone(book)
			up.city = City.new()
			up.city.castle.floors = 1
			Cast.setBook(up, false)
			-- Son joueur l'attend déjà là-haut
			at = V(home.upstairs.x, 95, home.upstairs.z + 6)
			T.expect(play(2) > Sky.Y, "elle passe sous les îles")
			T.expect(body.Position.Y > Sky.Y + 20, "elle devait être en l'air")
			T.expect(not canTalk, "on lui parle en plein vol")
			play(4)
			T.expect(canTalk, "posée, elle répond")
			T.expect(biggest < 4, `{biggest} studs en une image : elle se pose d'un coup`)
			T.expect((body.Position - V(home.upstairs.x, Sky.Y + 12, home.upstairs.z)).Magnitude < 9, `{body.Position}`)
		end)

		T.it("déjà au château quand on arrive, elle y est tout de suite", function()
			local stage = setup({}, { "TalkView" })
			local City = stage.loader:require("src/shared/City")
			local Cast = stage.loader:require("src/client/Cast")
			local up = stage.loader:require("src/shared/Layout").CHARACTERS.loopy.upstairs
			Cast.start(function() end)
			local book: any = { loopyMill = { state = "offer", count = 0 } }
			book.city = City.new()
			book.city.castle.floors = 3
			Cast.setBook(book, true)
			for _ = 1, 5 do
				Cast.step(STEP, V(0, 100, -800), nil, true, 60)
			end
			T.expect(math.abs(find(stage, "Loopy").Position.Z - up.z) < 3)
		end)
	end)

	T.describe("Son avion, à l'écran", function()
		-- Cette méthode permet de poser les disques, avec `floors` étages peints et des pots pleins à `ink` pour cent.
		local function park(floors: number, ink: number)
			local stage = setup({ City = `bean=3:0,castle={floors}:0`, Ink = ink, Capacity = 100 })
			stage.loader.cache["src/client/ZoneView.luau"] = {
				open = function()
					return { sky = true }
				end,
			}
			local Sky = stage.loader:require("src/shared/Sky")
			local LiftView = stage.loader:require("src/client/LiftView")
			LiftView.start(function() end)
			-- Cette méthode permet de faire passer des secondes, son joueur sur le disque, ou en `at`.
			local function play(seconds: number, at: any?)
				for _ = 1, math.round(seconds / STEP) do
					LiftView.step(STEP, at or V(Sky.PLANE.x, Sky.Y + 3, Sky.PLANE.z))
				end
			end
			play(1)
			local pad = find(stage, "Lift_plane")
			local seat = pad and pad:FindFirstChild("Seat")
			return stage, LiftView, seat and seat:FindFirstChildOfClass("ProximityPrompt"), play
		end

		T.it("rien tant qu'aucun étage du château n'est peint ; ensuite il attend, et propose de partir", function()
			local stage, _, prompt = park(0, 0)
			T.expectEqual(prompt, nil)
			T.expectEqual(find(stage, "LoopyPlane"), nil)
			stage, _, prompt = park(1, 0)
			T.expect(prompt.Enabled)
			T.expect(find(stage, "LoopyPlane"))
			T.expect(not find(stage, "PlaneSign"):FindFirstChildOfClass("BillboardGui").Enabled)
		end)

		T.it(
			"pots trop pleins : il s'affaisse, dit pourquoi et quoi faire ; refusé, il montre la cuve jusqu'à ce qu'ils soient vides",
			function()
				local stage, LiftView, prompt, play = park(1, 50)
				T.expectEqual(prompt.ObjectText, "Too heavy!")
				T.expectEqual(prompt.ActionText, "Empty your jars first")
				T.expect(find(stage, "PlaneSign"):FindFirstChildOfClass("BillboardGui").Enabled)
				T.expect(not LiftView.isGuiding(), "sans rien demander, aucune flèche")
				LiftView.refuse()
				play(1)
				T.expect(LiftView.isGuiding())
				-- KO : il se réveille en ville, pots encore chargés
				play(0.1, V(15, 3, 92))
				T.expect(not LiftView.isGuiding(), "des points en ville vers la cuve du ciel")
				LiftView.refuse()
				play(0.1)
				T.expect(LiftView.isGuiding())
				stage.player:SetAttribute("Ink", 0)
				play(0.1)
				T.expect(not LiftView.isGuiding())
				T.expectEqual(prompt.ActionText, "Fly to the castle!")
			end
		)
	end)

	T.describe("Ce qui reste dans la cité", function()
		T.it("hors d'elle, ses images ne se chargent pas d'avance", function()
			local loader = Loader.new()
			local Art, ArtIds = loader:require("src/shared/Art"), loader:require("src/shared/ArtIds")
			local list = Art.all(false)
			for name, image in ArtIds do
				if Art.isSky(name) and image.id ~= "" then
					T.expect(not table.find(list, Art.id(name)), name)
				end
			end
			for _, name in { "page/oeil_rempli", "page/chat_trait", "personnages/bob", "monstres/clown_repos" } do
				T.expect(table.find(list, Art.id(name)), name)
			end
		end)

		T.it("une étiquette trop haute descend sous les jauges, jamais plus bas que permis", function()
			local Framing = Loader.new():require("src/shared/Framing")
			local eye = lookAt(V(0, 20, 30), V(0, 5, 0))
			local at = V(0, 22, 0)
			T.expect(Framing.lower(eye, 70, 720, V(0, 6, 0), 30, 90, 8) == V(0, 6, 0), "déjà visible")
			local down = at.Y - Framing.lower(eye, 70, 720, at, 30, 90, 8).Y
			T.expect(down > 0 and down <= 8, `{down}`)
			-- Montrée plus près de la caméra, elle est plus haut à l'écran : elle descend davantage
			T.expect(at.Y - Framing.lower(eye, 70, 720, at, 30, 90, 8, 6).Y > down)
			T.expectNear(at.Y - Framing.lower(eye, 70, 720, V(0, 60, 0), 30, 90, 8).Y, at.Y - 52, 0.01)
		end)
	end)
end
