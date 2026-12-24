-- La page de gauche de l'album : tous les autocollants tiennent, sans se toucher, et restent gros sur un téléphone.
return function(T, Loader)
	local loader = Loader.new()
	local AlbumLayout = loader:require("src/shared/AlbumLayout")
	local Characters = loader:require("src/shared/Characters")

	-- Pages de gauche relevées dans NotebookView (unités de l'interface) : largeur, hauteur sous le titre, et échelle de l'écran
	local PAGES = {
		{ name = "Galaxy A06", 728, 592, 338 / 710 },
		{ name = "PC 1280 x 720", 691, 592, 662 / 710 },
		{ name = "carnet le plus étroit", 610, 592, 0.6 },
	}

	T.describe("Album : page des autocollants", function()
		T.it("place les seize gribouillis, chacun une fois", function()
			local cells = AlbumLayout.cells(700, 592)
			local count = 0
			for _ in cells do
				count += 1
			end
			T.expectEqual(count, #Characters.LIST)
			for _, character in Characters.LIST do
				T.expect(cells[character.id] ~= nil, character.id)
			end
		end)

		T.it("aucun autocollant ne touche son voisin ni ne sort de la page, nom et étoiles compris", function()
			for _, page in PAGES do
				local cells = AlbumLayout.cells(page[1], page[2])
				local rows = {}
				for id, cell in cells do
					rows[cell.row] = rows[cell.row] or {}
					table.insert(rows[cell.row], cell)
					T.expect(cell.x - cell.side / 2 >= -0.01, `{page.name} : {id} sort à gauche`)
					T.expect(cell.x + cell.side / 2 <= page[1] + 0.01, `{page.name} : {id} sort à droite`)
					T.expect(
						cell.y - cell.side / 2 >= cell.top - 0.01,
						`{page.name} : {id} mord sur la rangée du dessus`
					)
					local bottom = cell.y + cell.side / 2 + AlbumLayout.NAME + AlbumLayout.STARS
					T.expect(bottom <= page[2] + 0.01, `{page.name} : {id} sort en bas`)
				end
				for _, row in rows do
					table.sort(row, function(a, b)
						return a.x < b.x
					end)
					for index = 2, #row do
						local gap = (row[index].x - row[index].side / 2) - (row[index - 1].x + row[index - 1].side / 2)
						T.expect(gap >= 0, `{page.name} : deux autocollants se chevauchent`)
					end
				end
			end
		end)

		T.it("les plus rares sont en haut, et les néons plus gros que les autres", function()
			local cells = AlbumLayout.cells(700, 592)
			T.expectEqual(cells.volt.row, 1)
			T.expectEqual(cells.tako.row, 1)
			T.expectEqual(cells.krok.row, 2)
			T.expectEqual(cells.blot.row, 3)
			T.expectNear(cells.volt.side / cells.blot.side, AlbumLayout.RARE, 0.001)
			T.expectNear(cells.tako.side, cells.blot.side, 0.001)
		end)

		T.it(
			-- 58 px à quatorze. À seize, trois rangées ne permettent pas plus de 54 ; la mise en page à dix-huit reste à faire (docs/design/abysses.md, lot 5)
			"sur un Galaxy A06, la rangée du bas fait au moins 50 px, et son nom 11 px",
			function()
				local page = PAGES[1]
				local cells, base = AlbumLayout.cells(page[1], page[2])
				T.expect(cells.blot.side * page[3] >= 50, `{cells.blot.side * page[3]} px`)
				T.expectNear(base, cells.blot.side, 0.001)
				-- Le nom est écrit 5 unités plus petit que sa ligne
				T.expect((AlbumLayout.NAME - 5) * page[3] >= 11, `{(AlbumLayout.NAME - 5) * page[3]} px`)
			end
		)

		T.it("un doigt y trouve chaque autocollant : 44 px au moins sur le plus petit écran", function()
			for _, page in PAGES do
				for id, cell in AlbumLayout.cells(page[1], page[2]) do
					T.expect(cell.side * page[3] >= 44, `{page.name} : {id} fait {cell.side * page[3]} px`)
				end
			end
		end)
	end)
end
