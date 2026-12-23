-- Les spectacles du client, joués en entier sans Studio : personnages et leurs tics, moment de chaque grand dessin (tests/lib/FakeClient).
local FakeClient = require("../lib/FakeClient")

return function(T, Loader)
	local roblox = require("@lune/roblox")

	T.describe("Personnages, à l'écran", function()
		local TICS = {
			zaza = { tic = "wrongCard", images = { start = "personnages/zaza" } },
			rocky = {
				tic = "lostTeeth",
				images = { start = "personnages/rocky", toothless = "personnages/rocky_bouche" },
			},
		}

		-- Cette méthode permet de dresser un personnage dont toutes les images sont sur Roblox, sauf `missing` ; renvoie de quoi le regarder
		-- vivre : `shown(secondes, d'où)` compte les images où son objet se voit.
		local function stand(npc: string, missing: string?)
			local loader = FakeClient.new(Loader)
			local ArtIds = loader:require("src/shared/ArtIds")
			local own = TICS[npc]
			local names = table.clone(loader:require("src/client/CharacterTics").LIST[own.tic].images)
			for _, name in own.images do
				table.insert(names, name)
			end
			for _, name in names do
				ArtIds[name].id = if name == missing then "" else "1"
			end
			local view = loader:require("src/client/CharacterView").new({
				npc = npc,
				width = 8,
				height = 10,
				pedestal = 0,
				images = own.images,
				first = "start",
				heads = { start = 0.9 },
				shadow = 4,
				beat = 1,
				sway = 0.02,
				tic = own.tic,
			})
			view:setQuest({}, true)
			local home = loader:require("src/shared/Layout").CHARACTERS[npc]
			local function shown(seconds: number, distance: number): number
				local count = 0
				for _ = 1, seconds * 30 do
					view:step(1 / 30, nil, false, roblox.Vector3.new(home.x, 3, home.z + distance))
					count += if view.prop and view.prop.frame.Visible then 1 else 0
					local faces = 0
					for pose, face in view.faces do
						faces += if face.Visible then 1 else 0
						T.expect(not face.Visible or own.images[pose] ~= missing, `{npc} : il a disparu`)
					end
					T.expectEqual(faces, 1, `{npc} : une seule allure à la fois`)
				end
				return count
			end
			return view, shown, names
		end

		T.it("chacun joue son tic devant le joueur, range son objet, et se tait dès qu'on lui parle", function()
			for npc in TICS do
				local view, shown = stand(npc)
				T.expectEqual(shown(20, 60), 0, `{npc} : rien de loin`)
				T.expect(shown(15, 6) > 30, `{npc} : son tic, devant le joueur`)
				view.isSpeaking = true
				T.expectEqual(shown(20, 6), 0, `{npc} : rien quand il parle`)
			end
		end)

		T.it(
			"une allure dont l'image tarde à arriver : il garde l'ancienne jusque-là, et ne disparaît jamais",
			function()
				local view = stand("rocky")
				local home = view.place
				local late = view.faces.toothless
				late.IsLoaded = false
				local waited, alone = 0, 0
				for frame = 1, 15 * 30 do
					if frame == 5 * 30 then
						late.IsLoaded = true
					end
					view:step(1 / 30, nil, false, roblox.Vector3.new(home.x, 3, home.z + 6))
					if late.Visible and not late.IsLoaded then
						waited += 1
						T.expect(view.faces.start.Visible, "il a disparu")
					elseif late.Visible then
						alone += 1
						T.expect(not view.faces.start.Visible, "deux allures à la fois")
					else
						T.expect(view.faces.start.Visible, "il a disparu")
					end
				end
				T.expect(waited > 10 and alone > 10, `{waited} images d'attente, {alone} seule`)
			end
		)

		T.it("une image du tic pas encore sur Roblox : pas de tic, et il ne disparaît jamais", function()
			for npc, own in TICS do
				local _, _, names = stand(npc)
				for _, missing in names do
					if missing ~= own.images.start then
						local _, shown = stand(npc, missing)
						T.expectEqual(shown(15, 6), 0, `{npc} sans {missing}`)
					end
				end
			end
		end)
	end)

	T.describe("L'onglet des quêtes, à l'écran", function()
		T.it("à 1, 3 et 8 quêtes : une image par ligne, celle que demande la quête", function()
			local loader, _, gui = FakeClient.new(Loader)
			local QuestList = loader:require("src/shared/QuestList")
			local QuestLog = loader:require("src/shared/QuestLog")
			local QuestPanel = loader:require("src/client/QuestPanel")
			QuestPanel.start(function()
				return { image = "personnages/zaza", rect = { 0, 0, 10, 10 } }
			end)
			QuestPanel.open()
			for _, count in { 1, 3, 8 } do
				local quests = {}
				for index = 1, count do
					quests[index] = { quest = QuestList[index], count = 0, isReady = false }
				end
				QuestPanel.step(quests)
				local seen = {}
				for _, element in gui.GetDescendants() do
					seen[element.Name or ""] = true
				end
				for _, item in quests do
					T.expect(seen[QuestLog.icon(item.quest, false)], `{count} quêtes : {item.quest.id} sans image`)
				end
			end
		end)
	end)

	T.describe("Grands dessins, à l'écran", function()
		T.it("chacun se lève, joue son moment en entier et éclate", function()
			local loader = FakeClient.new(Loader)
			local Balance = loader:require("src/shared/Balance")
			local Drawings = loader:require("src/shared/Drawings")
			local BigMoves = loader:require("src/client/BigMoves")
			local PuffView = loader:require("src/client/PuffView")
			local Framing = loader:require("src/shared/Framing")
			local root = roblox.Vector3.new(0, 3, 10)
			local eye = roblox.CFrame.lookAt(roblox.Vector3.new(0, 14, 26), root)
			local view = Framing.view(eye, 70, 16 / 9, root)
			for _, id in Drawings.BIGS do
				local cues, bursts = 0, 0
				-- « T. REX DONE! » : plus long, le grand mot se coupe mal
				local title = Drawings.BIG_ART[id].title
				T.expect(title ~= "PAGE" and #title <= 10, `{id} : {title}`)
				-- Deux fois : la seconde reprend les couches de la première
				for _ = 1, 2 do
					PuffView.rise(Drawings.BIG_ART[id].fill, {
						big = id,
						at = roblox.Vector3.new(0, 0.5, -20),
						width = 50,
						height = 25,
						hold = Balance.page.riseSeconds + 0.25,
						noLegs = true,
						onCue = function()
							cues += 1
						end,
						onBurst = function()
							bursts += 1
						end,
					})
					for _ = 1, 60 do
						PuffView.step(1 / 30, view)
					end
				end
				T.expectEqual(cues, #BigMoves.MOVES[id].cues * 2, id)
				T.expectEqual(bursts, 2, id)
			end
		end)
	end)
end
