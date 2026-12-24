-- Ce que disent les personnages, et comment une conversation s'enchaîne, se coupe ou attend le serveur.
return function(T, Loader)
	local loader = Loader.new()
	local Chatter = loader:require("src/shared/Chatter")
	local Dialogue = loader:require("src/shared/Dialogue")
	local Layout = loader:require("src/shared/Layout")
	local QuestList = loader:require("src/shared/QuestList")
	local Story = loader:require("src/shared/Story")

	-- Cette méthode permet d'écrire un carnet de quêtes (QuestBook) où la quête `id` est proposée, ou dans l'état `state` ; celles d'avant, du
	-- même personnage, sont rendues.
	local function at(id: string, state: string?)
		local book, asked = {}, Story.find(id)
		for _, quest in QuestList do
			if quest == asked then
				book[id] = { state = state or "offer", count = 0 }
				break
			elseif quest.npc == asked.npc then
				book[quest.id] = { state = "done", count = 0 }
			end
		end
		return book
	end

	-- Cette méthode permet de lire une réplique jusqu'au bout et de passer à la suivante : deux appuis.
	local function turn(talk, view)
		Dialogue.press(talk, view)
		T.expect(Dialogue.isWritten(talk), "le premier appui complète la réplique")
		Dialogue.press(talk, view)
	end

	-- Cette méthode permet de lire toutes les répliques sauf la dernière, qu'elle complète.
	local function readAll(talk, view)
		while talk.at < #talk.lines do
			turn(talk, view)
		end
		Dialogue.press(talk, view)
	end

	-- Cette méthode permet de laisser passer du temps ; renvoie les ordres envoyés au serveur.
	local function wait(talk, seconds: number, view)
		local orders = {}
		for _ = 1, math.round(seconds * 60) do
			local order, id = Dialogue.step(talk, 1 / 60, view)
			if order then
				table.insert(orders, `{order} {id}`)
			end
		end
		return table.concat(orders, ", ")
	end

	T.describe("Les mots des quêtes", function()
		T.it("complets et courts : 2 à 4 répliques, un bouton, une phrase d'action, un rappel, un merci", function()
			for _, quest in QuestList do
				T.expect(#quest.offer >= 2 and #quest.offer <= 4, `{quest.id} : {#quest.offer} répliques`)
				T.expect(#quest.thanks >= 1 and #quest.thanks <= 2, `{quest.id} : merci`)
				local lines = table.clone(quest.offer)
				table.move(quest.thanks, 1, #quest.thanks, #lines + 1, lines)
				table.insert(lines, quest.remind)
				for _, line in lines do
					local text = Dialogue.fill(quest, line)
					T.expect(#text <= 112, `{quest.id} : {#text} lettres, « {text} »`)
					T.expect(not string.find(string.lower(text), "page %d"), `numéro de page : {text}`)
					T.expect(not string.find(text, "[{}]") and not string.find(text, "nil"), text)
				end
				T.expect(#quest.deal <= 16, quest.deal)
				local task = Dialogue.fill(quest, quest.task)
				T.expect(#task <= 40 and not string.find(task, "nil"), task)
			end
		end)

		T.it("les nombres viennent de Balance", function()
			T.expectEqual(Dialogue.fill(Story.find("sketRamp"), "{ink} {coins}"), "50 100")
			T.expectEqual(Dialogue.fill(Story.find("pigeonThree"), "{count} {coins}"), "4 500")
			T.expectEqual(Dialogue.fill(Story.find("mamieReds"), "{count}"), "3")
			-- Les milliers se lisent : « 20,000 coins »
			T.expectEqual(Dialogue.fill(Story.find("zazaGhosts"), "{coins} coins"), "20,000 coins")
		end)

		T.it("chacun a au moins deux répliques quand il n'a rien à demander, quelle que soit son allure", function()
			for npc in Layout.CHARACTERS do
				for _, lines in Chatter[npc] do
					T.expect(#lines >= 2 and #lines <= 3, npc)
				end
				local seen = {}
				for visit = 1, 2 do
					seen[Dialogue.open(npc, {}, visit).lines[1]] = true
				end
				T.expect(next(seen, (next(seen))) ~= nil, `{npc} se répète`)
			end
		end)
	end)

	T.describe("Le signe au-dessus d'un personnage", function()
		T.it("« ! » à prendre, « ? » à rendre, et strictement rien pendant la quête", function()
			T.expectEqual(Dialogue.sign("sket", at("sketRamp")), "offer")
			T.expectEqual(Dialogue.sign("sket", at("sketRamp", "going")), nil)
			T.expectEqual(Dialogue.sign("sket", at("sketRamp", "ready")), "ready")
			T.expectEqual(Dialogue.sign("pigeon", at("sketRamp")), nil, "le carnet ne dit rien de lui")
			T.expectEqual(Dialogue.sign("sket", {}), nil, "sauvegarde pas encore là")
			T.expectEqual(Dialogue.sign("sket", at("sketBoombox", "done")), nil, "tout est rendu")
		end)
	end)

	T.describe("Conversation", function()
		T.it("proposer, accepter : un ordre et un seul, puis on se quitte", function()
			local view = at("sketRamp")
			local talk = Dialogue.open("sket", view, 1)
			T.expect(not Dialogue.canAccept(talk))
			readAll(talk, view)
			T.expect(Dialogue.canAccept(talk))
			T.expectEqual(wait(talk, 5, view), "", "sans réponse, il attend")
			T.expect(not talk.isOver)
			Dialogue.press(talk, view)
			Dialogue.press(talk, view)
			T.expectEqual(wait(talk, 0.3, view), "accept sketRamp")
			view.sketRamp.state = "going"
			T.expectEqual(wait(talk, 0.3, view), "")
			T.expect(talk.isOver)
		end)

		T.it(
			"déjà remplie : l'accord enchaîne sur le merci, puis sur la quête suivante du même personnage",
			function()
				local view = at("sketSkates")
				local talk = Dialogue.open("sket", view, 1)
				readAll(talk, view)
				Dialogue.press(talk, view)
				view.sketSkates.state = "ready"
				T.expectEqual(wait(talk, 0.3, view), "accept sketSkates, finish sketSkates")
				T.expectEqual(talk.subject, "thanks")
				view = at("sketPages")
				readAll(talk, view)
				Dialogue.press(talk, view)
				wait(talk, 0.3, view)
				T.expectEqual(talk.subject, "offer")
				T.expectEqual(talk.questId, "sketPages")
				T.expect(not talk.isOver)
			end
		)

		T.it("rendre : payé dès la première réplique ; s'il n'a plus rien à demander, on se quitte", function()
			local view = at("pigeonGum", "ready")
			local talk = Dialogue.open("pigeon", view, 1)
			T.expectEqual(wait(talk, 0.1, view), "finish pigeonGum")
			view = at("pigeonGum", "done")
			readAll(talk, view)
			Dialogue.press(talk, view)
			wait(talk, 0.3, view)
			T.expect(talk.isOver)
		end)

		T.it("quête remplie pendant qu'il la rappelle : il enchaîne sur le merci", function()
			local view = at("sketSkates", "going")
			local talk = Dialogue.open("sket", view, 1)
			T.expectEqual(talk.subject, "remind")
			view.sketSkates.state = "ready"
			readAll(talk, view)
			Dialogue.press(talk, view)
			T.expectEqual(talk.subject, "thanks")
			T.expectEqual(wait(talk, 0.1, view), "finish sketSkates")
		end)

		T.it("rappel, bavardage : une fois dit, on se quitte", function()
			for _, case in
				{
					{ "sket", at("sketRamp", "going") },
					{ "pigeon", at("sketRamp") },
				}
			do
				local talk = Dialogue.open(case[1], case[2], 1)
				readAll(talk, case[2])
				Dialogue.press(talk, case[2])
				T.expect(talk.isOver, talk.subject)
			end
		end)

		T.it("le serveur ne répond pas : la boîte se ferme seule au bout de 2 s", function()
			for _, view in { at("sketRamp"), at("sketRamp", "ready") } do
				local talk = Dialogue.open("sket", view, 1)
				readAll(talk, view)
				Dialogue.press(talk, view)
				wait(talk, 1.5, view)
				T.expect(not talk.isOver)
				wait(talk, 1, view)
				T.expect(talk.isOver)
			end
		end)

		T.it("le texte s'écrit vite : la plus longue réplique en moins de 1,6 s", function()
			for _, quest in QuestList do
				local view = at(quest.id)
				local talk = Dialogue.open(quest.npc, view, 1)
				for index = 1, #talk.lines do
					talk.at, talk.typed = index, 0
					wait(talk, 1.6, view)
					T.expect(Dialogue.isWritten(talk), talk.lines[index])
				end
			end
		end)
	end)
end
