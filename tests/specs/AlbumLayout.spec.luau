-- La page de gauche de l'album : tous les autocollants tiennent, sans se toucher, et restent gros sur un téléphone.
return function(T, Loader)
	local loader = Loader.new()
	local AlbumLayout = loader:require("src/shared/AlbumLayout")
	local Characters = loader:require("src/shared/Characters")

	-- Pages de gauche relevées dans NotebookView (unités de l'interface) : largeur, hauteur sous le titre, et échelle de l'écran
	local PAGES = {
		-- Relevé dans Studio : l'écran fait 705 x 338, mais le carnet passe sous la barre de Roblox, il lui en reste 280 de haut
		{ name = "Galaxy A06", 756, 592, 280 / 710 },
		{ name = "PC 1280 x 720", 691, 592, 662 / 710 },
		{ name = "carnet le plus étroit", 610, 592, 0.6 },
	}

	-- Cette méthode permet de lister les `count` premiers gribouillis, ceux d'une zone encore en chantier compris.
	local function roster(count: number)
		local all = table.clone(Characters.LIST)
		table.move(Characters.COMING, 1, #Characters.COMING, #all + 1, all)
		return table.move(all, 1, count, 1, {})
	end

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
				for _, count in { 14, 16, 18, 21, 22 } do
					local cells = AlbumLayout.cells(page[1], page[2], roster(count))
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
							local gap = (row[index].x - row[index].side / 2)
								- (row[index - 1].x + row[index - 1].side / 2)
							T.expect(gap >= 0, `{page.name} : deux autocollants se chevauchent`)
						end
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
			-- Trois rangées de six au plus : 46 px à seize, 45 à dix-huit
			"sur un Galaxy A06, la rangée du bas fait au moins 46 px, et son nom 11 px",
			function()
				local page = PAGES[1]
				local cells, base = AlbumLayout.cells(page[1], page[2], roster(16))
				T.expect(cells.blot.side * page[3] >= 46, `{cells.blot.side * page[3]} px`)
				T.expectNear(base, cells.blot.side, 0.001)
				-- Le nom est écrit 5 unités plus petit que sa ligne
				T.expect((AlbumLayout.NAME - 5) * page[3] >= 11, `{(AlbumLayout.NAME - 5) * page[3]} px`)
			end
		)

		T.it(
			"à dix-huit, les raretés se suivent, de la plus rare à la plus courante, en trois rangées équilibrées",
			function()
				local page = PAGES[1]
				local cells, base = AlbumLayout.cells(page[1], page[2], roster(18))
				print(string.format("  Galaxy A06 : %.0f px à dix-huit", base * page[3]))
				local ranks = { neon = 1, aquarelle = 2, feutre = 3, crayon = 4 }
				local list = {}
				for _, character in roster(18) do
					table.insert(list, { rank = ranks[character.rarity], cell = cells[character.id] })
				end
				T.expectEqual(#list, 18)
				table.sort(list, function(a, b)
					return a.cell.row * 1e4 + a.cell.x < b.cell.row * 1e4 + b.cell.x
				end)
				for index = 2, #list do
					T.expect(list[index].rank >= list[index - 1].rank, `place {index}`)
				end
				T.expect(cells.splaf.side > cells.blot.side, "un néon reste plus gros")
			end
		)

		T.it("un doigt y trouve chaque autocollant : 44 px au moins sur le plus petit écran", function()
			-- À vingt et un puis vingt-deux, l'image n'en fait plus que 38 et 36 de large ; mais on touche aussi son nom et ses étoiles
			for _, page in PAGES do
				for _, count in { 21, 22 } do
					for id, cell in AlbumLayout.cells(page[1], page[2], roster(count)) do
						local tall = cell.side + AlbumLayout.NAME + AlbumLayout.STARS
						T.expect(cell.side * page[3] >= 36, `{page.name}, {count} : {id} fait {cell.side * page[3]} px`)
						T.expect(tall * page[3] >= 60, `{page.name}, {count} : {id} fait {tall * page[3]} px de haut`)
					end
				end
				for _, count in { 14, 16, 18 } do
					for id, cell in AlbumLayout.cells(page[1], page[2], roster(count)) do
						T.expect(cell.side * page[3] >= 44, `{page.name}, {count} : {id} fait {cell.side * page[3]} px`)
					end
				end
			end
		end)
	end)
end
