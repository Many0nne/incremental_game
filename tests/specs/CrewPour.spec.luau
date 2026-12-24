return function(T, Loader)
	local CrewPour = Loader.new():require("src/shared/CrewPour")

	-- Cette méthode permet de compter les gouttes de chacun pendant `beats` battements ; renvoie le total et la part de chacun.
	local function throw(count: number, beats: number): (number, { number })
		local total, shares = 0, table.create(count, 0)
		for beat = 1, beats do
			local rank = CrewPour.thrower(beat, count)
			if rank then
				total += 1
				shares[rank] += 1
			end
		end
		return total, shares
	end

	T.describe("Versement : les gouttes de la troupe", function()
		T.it("une plus grande troupe en lance plus, et chacun lance", function()
			local before = 0
			for count = 1, CrewPour.CYCLE do
				local total, shares = throw(count, CrewPour.CYCLE * 10)
				T.expect(total > before, `{count} gribouillis : {total}`)
				before = total
				for rank, share in shares do
					T.expectEqual(share, 10, `le {rank}e sur {count}`)
				end
			end
		end)

		T.it("jamais plus d'une par battement : la moitié de celles du joueur, même à dix-huit", function()
			T.expectEqual((throw(18, 180)), 180)
			T.expectEqual((throw(0, 50)), 0, "sans troupe éveillée, aucune")
		end)
	end)
end
