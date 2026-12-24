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
