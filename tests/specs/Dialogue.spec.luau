-- Ce que disent les personnages, et comment une conversation s'enchaîne, se coupe ou attend le serveur.
return function(T, Loader)
	local loader = Loader.new()
	local Chatter = loader:require("src/shared/Chatter")
	local Dialogue = loader:require("src/shared/Dialogue")
	local Layout = loader:require("src/shared/Layout")
	local QuestList = loader:require("src/shared/QuestList")
	local Story = loader:require("src/shared/Story")

	-- Cette méthode permet de décrire l'avancée d'un joueur : quête proposée, sauf ce que change le test.
	local function at(id: string, changes)
		local view = { id = id, isOpen = true, isAccepted = false, isReady = false }
		for name, value in changes or {} do
			view[name] = value
		end
		return view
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

	T.describe("Les mots des neuf quêtes", function()
		T.it("complets et courts : 2 à 4 répliques, un bouton, une phrase d'action, un rappel, un merci", function()
			for _, quest in QuestList do
				T.expect(#quest.offer >= 2 and #quest.offer <= 4, `{quest.id} : {#quest.offer} répliques`)
				T.expect(#quest.thanks >= 1 and #quest.thanks <= 2, `{quest.id} : merci`)
				T.expect((quest.opensAt == nil) == (quest.wait == nil), `{quest.id} : attente`)
				local lines = table.clone(quest.offer)
				table.move(quest.thanks, 1, #quest.thanks, #lines + 1, lines)
				table.insert(lines, quest.remind)
				table.insert(lines, quest.wait)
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
			T.expectEqual(Dialogue.fill(Story.find("pigeonThree"), "{count} {coins}"), "3 500")
			T.expectEqual(Dialogue.fill(Story.find("mamieReds"), "{left}, {count}", 5), "2 more giant drawings, 3")
			T.expectEqual(Dialogue.fill(Story.find("mamieReds"), "{left}", 6), "1 more giant drawing")
			-- La page se tourne : sa quête va s'ouvrir, on ne dit jamais « 0 »
			T.expectEqual(Dialogue.fill(Story.find("mamieReds"), "{left}", 7), "1 more giant drawing")
		end)

		T.it("chacun a au moins deux répliques quand il n'a rien à demander, quelle que soit son allure", function()
			for npc in Layout.CHARACTERS do
				for _, lines in Chatter[npc] do
					T.expect(#lines >= 2 and #lines <= 3, npc)
				end
				local seen = {}
				for visit = 1, 2 do
					seen[Dialogue.open(npc, at(""), visit).lines[1]] = true
				end
				T.expect(next(seen, (next(seen))) ~= nil, `{npc} se répète`)
			end
		end)
	end)

	T.describe("Le signe au-dessus d'un personnage", function()
		T.it("« ! » à prendre, « ? » à rendre, et strictement rien pendant la quête", function()
			T.expectEqual(Dialogue.sign("sket", at("sketRamp")), "offer")
			T.expectEqual(Dialogue.sign("sket", at("sketRamp", { isAccepted = true })), nil)
			T.expectEqual(Dialogue.sign("sket", at("sketRamp", { isAccepted = true, isReady = true })), "ready")
			T.expectEqual(Dialogue.sign("pigeon", at("sketRamp")), nil, "ce n'est pas son tour")
			T.expectEqual(Dialogue.sign("mamie", at("mamieBus", { isOpen = false })), nil, "pas encore ouverte")
			T.expectEqual(Dialogue.sign("sket", at("")), nil, "tout est rendu")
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
			view.isAccepted = true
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
				view.isAccepted, view.isReady = true, true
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

		T.it("rendre : payé dès la première réplique ; si la suite est chez un autre, on se quitte", function()
			local view = at("sketPages", { isAccepted = true, isReady = true })
			local talk = Dialogue.open("sket", view, 1)
			T.expectEqual(wait(talk, 0.1, view), "finish sketPages")
			view = at("pigeonBridge")
			readAll(talk, view)
			Dialogue.press(talk, view)
			wait(talk, 0.3, view)
			T.expect(talk.isOver)
		end)

		T.it("quête remplie pendant qu'il la rappelle : il enchaîne sur le merci", function()
			local view = at("sketSkates", { isAccepted = true })
			local talk = Dialogue.open("sket", view, 1)
			T.expectEqual(talk.subject, "remind")
			view.isReady = true
			readAll(talk, view)
			Dialogue.press(talk, view)
			T.expectEqual(talk.subject, "thanks")
			T.expectEqual(wait(talk, 0.1, view), "finish sketSkates")
		end)

		T.it("quête ouverte pendant qu'il fait attendre : il la propose", function()
			local view = at("mamieBus", { isOpen = false, pages = 4 })
			local talk = Dialogue.open("mamie", view, 1)
			T.expect(string.find(talk.lines[1], "Finish 2 more giant drawings", 1, true), talk.lines[1])
			view.isOpen = true
			readAll(talk, view)
			Dialogue.press(talk, view)
			T.expectEqual(talk.subject, "offer")
		end)

		T.it("rappel, attente, bavardage : une fois dit, on se quitte", function()
			for _, case in
				{
					{ "sket", at("sketRamp", { isAccepted = true }) },
					{ "mamie", at("mamieBus", { isOpen = false }) },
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
			for _, view in { at("sketRamp"), at("sketRamp", { isAccepted = true, isReady = true }) } do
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
