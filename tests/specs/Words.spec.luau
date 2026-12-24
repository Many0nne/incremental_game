local Deep = require("../lib/Deep")

return function(T, Loader)
	local loader = Loader.new()
	local Gestures = loader:require("src/client/Moves/Gestures")
	local Words = loader:require("src/client/Words")

	T.describe("Textes flottants", function()
		T.it("deux grands mots à la fois au plus ; la place se libère quand l'un s'efface", function()
			local memory = Words.new()
			T.expect(Words.allow(memory, "BOOMBOX!", 0, 1))
			T.expect(Words.allow(memory, "FULL!", 0.2, 1))
			T.expect(not Words.allow(memory, "PAINT RAIN!", 0.5, 1))
			T.expect(Words.allow(memory, "PAINT RAIN!", 1.1, 1))
		end)

		T.it("jamais deux fois le même en 3 s ; un mot refusé ne compte pas comme dit", function()
			local memory = Words.new()
			T.expect(Words.allow(memory, "FULL!", 0, 1))
			T.expect(not Words.allow(memory, "FULL!", 2.9, 1))
			T.expect(Words.allow(memory, "FULL!", 3.1, 1))
		end)

		T.it("une page finie passe toujours, mais prend une place", function()
			local memory = Words.new()
			Words.allow(memory, "a", 0, 1)
			Words.allow(memory, "b", 0, 1)
			T.expect(Words.allow(memory, "DRAGON DONE!", 0, 1, true))
			T.expect(not Words.allow(memory, "c", 0.5, 1))
		end)

		T.it("les gains d'un même instant font un seul chiffre, sans rien perdre", function()
			local group, isNew = Words.gain(nil, 20, 2, 0)
			T.expect(isNew)
			group, isNew = Words.gain(group, 36, 2, 0.3)
			T.expect(not isNew)
			T.expectEqual(Words.write(group), "x2  +56")
			group = Words.gain(group, 10, 1, 0.35)
			T.expectEqual(Words.write(group), "+66", "mêlés : « x2 » serait faux")
			group, isNew = Words.gain(group, 10, 1, 0.41)
			T.expect(isNew, "un groupe ne dure pas : le chiffre suivant est un autre instant")
			T.expectEqual(Words.write(group), "+10")
		end)

		T.it("trop de nombres à l'écran : le gain s'ajoute à celui qui est déjà là, même passé", function()
			local group = Words.gain(nil, 40, 2, 0)
			local same, isNew = Words.gain(group, 60, 2, 5, true)
			T.expect(same == group and not isNew)
			T.expectEqual(Words.write(group), "x2  +100")
			local _, isFirst = Words.gain(nil, 40, 2, 0, true)
			T.expect(isFirst, "rien à compléter : il s'affiche")
		end)
	end)

	T.describe("Gestes des coups", function()
		T.it("un par gribouillis ; il part de sa pose normale, y revient, et reste mesuré", function()
			for _, character in Deep.new():require("src/shared/Characters").LIST do
				local gesture = Gestures.MOVES[character.id]
				T.expect(gesture, "geste absent : " .. character.id)
				for step = 0, 60 do
					local move = gesture(step / 60)
					for name, value in move do
						T.expect(value == value and math.abs(value) <= 7, `{character.id}, {name} : {value}`)
					end
					T.expect(math.abs(move.squash or 0) < 0.6, character.id .. " trop écrasé")
				end
			end
		end)
	end)
end
