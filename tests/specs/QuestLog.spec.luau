-- Le panneau des quêtes : ce qu'il écrit, dans quel ordre, et la place qu'il prend avec 1, 3 et 8 quêtes.
return function(T, Loader)
	local loader = Loader.new()
	local Balance = loader:require("src/shared/Balance")
	local QuestList = loader:require("src/shared/QuestList")
	local QuestLog = loader:require("src/shared/QuestLog")

	-- Cette méthode permet de trouver une quête du jeu par son nom.
	local function quest(id: string)
		for _, entry in QuestList do
			if entry.id == id then
				return entry
			end
		end
		error(`quête inconnue : {id}`)
	end

	-- Cette méthode permet de fabriquer `count` quêtes acceptées, une sur trois à rendre.
	local function many(count: number)
		local list = {}
		for index = 1, count do
			local entry = QuestList[(index - 1) % #QuestList + 1]
			table.insert(list, { quest = entry, count = 0, isReady = index % 3 == 0 })
		end
		return list
	end

	T.describe("Panneau des quêtes", function()
		T.it(
			"une quête en cours : qui, la phrase d'action sur une ligne, l'avancée chiffrée, la récompense",
			function()
				local rows = QuestLog.entries({ { quest = quest("sketSkates"), count = 1, isReady = false } })
				T.expectEqual(#rows, 1)
				local row = rows[1]
				T.expectEqual(row.npc, "Sket")
				T.expectEqual(row.words, "Paint 3 skateboards on the page")
				T.expectEqual(row.tally, "1 / 3")
				T.expectNear(row.part, 1 / 3, 0.001)
				T.expectEqual(row.reward, `{250 * Balance.testCoinMultiplier} coins`)
				T.expectEqual(row.icon, "page/skate_rempli", "ce qu'il faut peindre")
				T.expect(not row.isReady)
			end
		)

		T.it("une phrase écrite sur deux lignes pour l'ancienne carte tient ici sur une seule", function()
			local row = QuestLog.entries({ { quest = quest("sketRamp"), count = 0, isReady = false } })[1]
			T.expect(not string.find(row.words, "\n"), row.words)
			T.expect(not string.find(row.words, "{", 1, true), `accolade restée : {row.words}`)
			T.expectEqual(row.tally, "0 / 1")
		end)

		T.it("une quête à rendre dit chez qui retourner, barre pleine, et passe en haut de la liste", function()
			local rows = QuestLog.entries({
				{ quest = quest("sketRamp"), count = 0, isReady = false },
				{ quest = quest("sketSkates"), count = 2, isReady = false },
				{ quest = quest("pigeonThree"), count = 1, isReady = true },
			})
			T.expectEqual(rows[1].id, "pigeonThree")
			T.expectEqual(rows[1].words, "Done! Go back to Pigeon")
			T.expectNear(rows[1].part, 1, 0.001)
			-- Les autres gardent l'ordre où elles ont été prises
			T.expectEqual(rows[2].id, "sketRamp")
			T.expectEqual(rows[3].id, "sketSkates")
		end)

		T.it("son image dit ce qu'elle demande ; un monstre battu s'y voit assommé", function()
			T.expectEqual(QuestLog.icon(quest("mamieReds"), false), "page/ancre_rempli")
			T.expectEqual(QuestLog.icon(quest("zazaClowns"), false), "monstres/clown_repos")
			T.expectEqual(QuestLog.icon(quest("zazaClowns"), true), "monstres/clown_touche")
			-- 40 px sur un Galaxy A06, sans mordre sur la ligne voisine
			T.expect(QuestLog.ICON * 0.58 >= 40, `{QuestLog.ICON * 0.58} px`)
			T.expect(QuestLog.ICON <= QuestLog.ROW - 36 + QuestLog.GAP)
		end)

		T.it("une quête qui rapporte une boulette le dit, sans pièces", function()
			local row = QuestLog.entries({ { quest = quest("sketPages"), count = 1, isReady = false } })[1]
			T.expectEqual(row.reward, "1 paper ball")
			T.expectEqual(row.tally, "1 / 2")
		end)

		T.it("une récompense en milliers s'écrit avec ses virgules", function()
			local row = QuestLog.entries({ { quest = quest("zazaGhosts"), count = 0, isReady = false } })[1]
			T.expectEqual(row.reward, `20,000 coins`)
		end)

		T.it("toutes les quêtes du jeu s'écrivent : nom, phrase et récompense jamais vides", function()
			for _, entry in QuestList do
				local row = QuestLog.entries({ { quest = entry, count = 0, isReady = false } })[1]
				T.expect(row.npc ~= "" and row.words ~= "" and row.reward ~= "", entry.id)
				-- Une ligne de la barre, deux au plus : 2 x 30 lettres
				T.expect(#row.words <= 60, `{entry.id} : {#row.words} lettres`)
			end
		end)

		T.it("la pastille du bouton ne s'allume que s'il y a une quête à rendre", function()
			T.expect(not QuestLog.hasReady({}))
			T.expect(not QuestLog.hasReady({ { quest = quest("sketRamp"), count = 0, isReady = false } }))
			T.expect(QuestLog.hasReady(many(3)))
		end)

		T.it("avec 1, 3 et 8 quêtes, le panneau tient dans l'écran d'un Galaxy A06 comme d'un PC", function()
			-- Hauteur de l'écran en unités de l'interface, marges comprises : 338 px à l'échelle 0,58, puis 720 px à l'échelle 1
			for _, room in { 338 / 0.58 - 20, 700 } do
				for _, count in { 0, 1, 3, 8 } do
					local fit = QuestLog.fit(count, room)
					T.expect(fit.height <= room + 0.01, `{count} quêtes : {fit.height} unités pour {room}`)
					T.expect(fit.shown >= QuestLog.ROW, `{count} quêtes : moins d'une ligne visible`)
					T.expectEqual(#QuestLog.entries(many(count)), count)
				end
			end
		end)

		T.it("la liste ne défile que si elle dépasse : pas à 1 ni à 3, oui à 8 sur un téléphone", function()
			local room = 338 / 0.58 - 20
			T.expect(not QuestLog.fit(1, room).isScrolling)
			T.expect(not QuestLog.fit(3, room).isScrolling)
			local eight = QuestLog.fit(8, room)
			T.expect(eight.isScrolling)
			T.expectEqual(eight.list, 8 * QuestLog.ROW + 7 * QuestLog.GAP)
			-- Sans quête, il garde la place de le dire
			T.expectEqual(QuestLog.fit(0, room).shown, QuestLog.ROW)
		end)
	end)
end
