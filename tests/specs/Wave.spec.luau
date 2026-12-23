return function(T, Loader)
	local loader = Loader.new()
	local Balance = loader:require("src/shared/Balance")
	local Wave = loader:require("src/client/Wave")

	-- Temps debout d'un dessin fini par un coup (PuffView.STRUCK_STAND)
	local STAND = 0.45

	T.describe("Vague des dessins finis par un même coup", function()
		T.it("un coup compte ses dessins, le suivant repart de 1", function()
			local wave = Wave.new()
			T.expectEqual(Wave.join(wave, 5), 1)
			T.expectEqual(Wave.join(wave, 5), 2)
			T.expectEqual(Wave.join(wave, 5.05), 3)
			T.expectEqual(Wave.join(wave, 5.2), 1)
		end)

		T.it("Volt : jamais plus de 9 dessins debout à la fois, tous passés en 1,2 s", function()
			local most, last = 0, 0
			for step = 0, 200 do
				local now, standing = step * 0.01, 0
				for rank = 1, Balance.moves.volt.count do
					local place = Wave.place(rank, STAND)
					standing += if now >= place.delay and now < place.delay + place.hold then 1 else 0
					last = math.max(last, place.delay + place.hold)
				end
				most = math.max(most, standing)
			end
			T.expect(most <= 9, `{most} debout`)
			T.expect(last <= 1.2, `{last} s`)
		end)

		T.it("un dessin seul se lève tout de suite, à sa taille", function()
			local place = Wave.place(1, STAND)
			T.expectEqual(place.delay, 0)
			T.expectEqual(place.size, 1)
			T.expectEqual(place.hold, STAND)
		end)
	end)
end
