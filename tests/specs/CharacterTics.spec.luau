-- Les tics de Zaza et de Rocky : ils commencent et finissent au repos, tiennent dans leur image, et se taisent entre deux.
return function(T, Loader)
	local loader = Loader.new()
	local ArtIds = loader:require("src/shared/ArtIds")
	local CharacterTics = loader:require("src/client/CharacterTics")

	T.describe("Tics des personnages", function()
		T.it("chacun repart du repos et y revient, sans saut visible", function()
			for name, tic in CharacterTics.LIST do
				for _, t in { 0, 1 } do
					local act = tic.move(t)
					T.expectNear(act.lean, 0, 0.001, `{name} à {t}`)
					T.expectNear(act.squash, 0, 0.001, `{name} à {t}`)
					T.expectNear(act.hop, 0, 0.001, `{name} à {t}`)
					T.expectEqual(act.pose, nil, `{name} à {t}`)
					T.expect(act.prop == nil or act.prop.wide < 0.01, `{name} à {t} : objet encore là`)
				end
			end
		end)

		T.it("l'objet reste dans l'image du personnage, et chaque image existe", function()
			for name, tic in CharacterTics.LIST do
				local shown = {}
				for step = 0, 400 do
					local prop = tic.move(step / 400).prop
					if prop then
						shown[prop.face] = true
						T.expect(prop.x >= 0 and prop.x <= 512 and prop.y >= 0 and prop.y <= 640, `{name} à {step}`)
						-- Droit, il ne dépasse pas : la toile couperait ses bords. En l'air et penché, un coin peut passer
						if math.abs(prop.turn) < 15 then
							T.expect(prop.x + tic.width * prop.wide / 2 <= 512, `{name} à {step} : coupé à droite`)
						end
					end
				end
				for face, image in tic.images do
					T.expect(shown[face], `{name} : {image} jamais montrée`)
					T.expect(ArtIds[image] ~= nil, image)
				end
			end
		end)

		T.it("rien avant que le joueur se soit posé, puis de longs repos", function()
			for name, tic in CharacterTics.LIST do
				T.expectEqual(CharacterTics.at(name, 0.5), nil)
				local busy = 0
				for step = 1, 600 do
					busy += if CharacterTics.at(name, step / 10) then 1 else 0
				end
				T.expect(busy > 0 and busy / 600 < 0.4, `{name} : {busy / 6} % du temps`)
				T.expect(tic.lasts < tic.every, name)
			end
		end)
	end)
end
