-- Les personnages de quête, installés pour de vrai sans Studio (Stage) : Captain Bob n'est là qu'une fois sa zone bâtie.
return function(T)
	local Stage = require("../lib/Stage")

	-- Cette méthode permet d'installer tout le monde ; `isBuilt` : The Deep End est ouverte, sinon en chantier, quel que soit son chiffre dans le jeu.
	local function setup(isBuilt: boolean)
		local stage: any = Stage.new({}, 1280, 720, { "Audio", "Effects", "TalkView" })
		local Zones = stage.loader:require("src/shared/Zones")
		Zones.BY_ID.deep.need = if isBuilt then 14 else Zones.NEVER
		local Cast = stage.loader:require("src/client/Cast")
		Cast.start(function() end)
		return stage, Cast
	end

	T.describe("Ceux de la cité du ciel, sans leurs images", function()
		T.it("une quête de Loopy déjà acceptée ne fait planter ni son portrait, ni sa récompense", function()
			local _, Cast = setup(true)
			Cast.setBook({}, true)
			T.expect(Cast.face("loopy").image ~= "")
			T.expect(Cast.position("loopy"))
		end)

		T.it("Kite Bully et Big Grumble surgissent, frappent, repartent blessés et meurent sans erreur", function()
			local stage: any = Stage.new({}, 1280, 720, { "Audio", "Effects" })
			stage.loader:require("src/shared/Sky").install()
			local Fields = stage.loader:require("src/shared/Fields")
			local Framing = stage.loader:require("src/shared/Framing")
			local V = require("@lune/roblox").Vector3.new
			local court = Fields.find("court")
			stage.loader.cache["src/client/DrawingView.luau"] = { here = { field = court } }
			local MonsterView = stage.loader:require("src/client/MonsterView")
			-- Le rang de Big Grumble suit ceux des repaires
			for id, species in { [1] = "kite", [3] = "grumble" } do
				local dead = 0
				-- Cette méthode permet de jouer un acte annoncé par le serveur, puis une demi-seconde d'écran.
				local function play(act: string, more: any?)
					local event = more or {}
					event.act, event.id, event.x, event.z = act, id, court.x, court.z
					MonsterView.onEvent(event, function()
						dead += 1
					end)
					for _ = 1, 30 do
						local camera = stage.camera
						local view = Framing.view(camera.CFrame, camera.FieldOfView, 1.7, V(court.x, 83, court.z + 12))
						MonsterView.step(1 / 60, view)
					end
				end
				local look = { species = species, level = 12, health = 90, most = 170, seconds = 0.1 }
				play("appear", look)
				T.expectEqual(MonsterView.speciesOf(id), species)
				play("state", { health = 80, hurt = 10 })
				play("windup", { seconds = 0.4 })
				play("strike", { isHit = true, damage = 20 })
				play("left")
				T.expectEqual(MonsterView.speciesOf(id), nil)
				play("appear", look)
				play("dead", { seconds = 240 })
				T.expectEqual(dead, 1)
			end
		end)
	end)

	T.describe("Captain Bob", function()
		T.it("zone en chantier : personne au fond de la mer ; les autres sont tous là", function()
			local stage = setup(false)
			T.expectEqual(stage.world:FindFirstChild("Captain Bob"), nil)
			for _, name in { "Sket", "Pigeon", "Mamie Bombe", "Zaza", "Rocky", "Smudge" } do
				T.expect(stage.world:FindFirstChild(name), name)
			end
		end)

		T.it("zone bâtie : au fond, au sec, et son portrait montre le canard", function()
			local stage, Cast = setup(true)
			local Layout = stage.loader:require("src/shared/Layout")
			local bob = stage.world:FindFirstChild("Captain Bob")
			T.expect(bob, "absent")
			local home = Layout.CHARACTERS.bob
			T.expectNear(Cast.crown("bob").Y, 0, 60)
			T.expectEqual(Layout.floorAt(home.x, home.z), -12)
			local face = Cast.face("bob")
			T.expectEqual(face.image, "personnages/bob")
			T.expectEqual(table.concat(face.rect, ","), "131,243,250,250")
			Cast.dress("bob", nil)
			Cast.setBook({}, true)
			T.expectEqual(Cast.face("bob").image, "personnages/bob")
		end)
	end)
end
