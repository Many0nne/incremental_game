-- Le départ d'essai du bêta-testeur (server/TrialStart) : jamais sur un vrai serveur, et un état que le jeu sait produire.
local Cloud = require("../lib/Cloud")
local Deep = require("../lib/Deep")

return function(T, Loader)
	-- Cette méthode permet de faire entrer le joueur 7 sur un serveur ; `isStudio` : c'est Studio ; `need` : le chiffre de la vanne, ouverte à 14 par défaut.
	local function enter(isStudio: boolean, need: number?)
		local cloud = Cloud.new()
		local server = cloud:server(Loader, { studio = isStudio, deep = need or Deep.NEED })
		local player = server:connect(7)
		cloud:waitFor(120, "entrée en jeu", function()
			return player.isAnswered
		end)
		return server, server.loader:require("src/server/TrialStart"), cloud, player
	end

	-- Cette méthode permet de faire avancer la partie ; renvoie ce qu'elle annonce.
	local function run(sim, seconds: number)
		local list = {}
		for _ = 1, math.round(seconds * 30) do
			sim:step(1 / 30)
			for _, event in sim:drainEvents() do
				table.insert(list, event)
			end
		end
		return list
	end

	T.describe("Départ d'essai", function()
		T.it("sur un vrai serveur, ou zone en chantier, il n'existe pas", function()
			local NEVER = Loader.new():require("src/shared/Zones").NEVER
			for _, case in { { false, Deep.NEED }, { true, NEVER }, { false, NEVER } } do
				local server, TrialStart = enter(case[1] :: boolean, case[2] :: number)
				local before = server.sim.players[7]
				T.expect(not TrialStart.isOn())
				-- Ni joueur suivi, ni panneau : le moindre service demandé ferait échouer ce test
				TrialStart.start(server.sim, server.saves, nil)
				T.expectEqual(TrialStart.use(server.sim, server.saves, 7), nil)
				T.expect(server.sim.players[7] == before, "sa partie n'a pas bougé")
				T.expectEqual(before.wallet.Coins, 0)
			end
		end)

		T.it("dans Studio : 13 trouvés, chez lui, sur le quai, à deux pas de la vanne", function()
			local server, TrialStart = enter(true)
			local sim = server.sim
			local before = sim.players[7]
			before.isMusicOff = true
			run(sim, 1)
			T.expect(TrialStart.isOn())
			local state = TrialStart.use(sim, server.saves, 7)
			T.expect(state ~= before and sim.players[7] == state and server.saves.sessions[7].state == state)
			T.expectEqual(state.workshop, before.workshop, "le même atelier")
			T.expectEqual(state.isMusicOff, true)
			for index in state.page.items do
				T.expect(state.page.changed[index], `dessin {index} à renvoyer à l'écran`)
			end
			run(sim, 1)
			T.expectEqual(state.found, 13)
			T.expectEqual(state.zones.hill, true)
			T.expectEqual(state.zones.deep, nil, "la vanne est encore fermée")
			T.expectEqual(#state.collection.gifts, 1)
			local save = server.loader:require("src/server/TrialSave")
			T.expectEqual(state.wallet.Ink, 0, "pots vides : en bas, peindre rapporte tout de suite")
			T.expectEqual(
				state.wallet.Coins,
				save.coins + save.ink,
				"son encre est devenue des pièces, comme à la cuve"
			)
			local load = function(name: string)
				return server.loader:require(name)
			end
			local Layout, Sluice, Fields =
				load("src/shared/Layout"), load("src/shared/Sluice"), load("src/shared/Fields")
			T.expect(Layout.onQuay(state.x, state.z))
			T.expect(not Fields.onAny(state.x, state.z, 6), "aucun monstre ne l'y attend")
			local gap = math.sqrt((state.x - Layout.SLUICE.x) ^ 2 + (state.z - Layout.SLUICE.z) ^ 2)
			T.expect(gap < Sluice.OPENING.near - 5, `à {gap} studs : la scène se joue de là`)
			T.expect(not state.seen.deep)
		end)

		T.it("sa boulette donne toujours le 14e, et la vanne s'ouvre", function()
			for seed = 1, 60 do
				local server, TrialStart = enter(true)
				local sim = server.sim
				local value = seed * 97
				sim.random = function(): number
					value = (value * 1103515245 + 12345) % 2147483648
					return value / 2147483648
				end
				local state = TrialStart.use(sim, server.saves, 7)
				sim:openGift(7)
				local opened = false
				for _, event in run(sim, 0.1) do
					opened = opened or event.type == "zone" and event.id == "deep"
				end
				T.expectEqual(state.found, 14, `graine {seed}`)
				T.expect(opened, `graine {seed}`)
			end
		end)

		T.it("c'est une sauvegarde du jeu : relue sans rien corriger, réécrite telle quelle", function()
			local loader = Deep.new()
			local SaveFormat = loader:require("src/server/SaveFormat")
			local Zones, Upgrades = loader:require("src/shared/Zones"), loader:require("src/shared/Upgrades")
			local save = loader:require("src/server/TrialSave")
			local progress, data, repairs = SaveFormat.read(save)
			T.expectEqual(table.concat(repairs, ", "), "")
			local count = 0
			for _ in progress.collection.copies do
				count += 1
			end
			T.expectEqual(count, 13)
			local open = Zones.new()
			Zones.open(open, count)
			T.expectEqual(Zones.describe(open), Zones.describe(progress.zones), "les zones que donnent 13 gribouillis")
			-- Rien qui vienne de derrière la vanne
			for kind, list in Upgrades.LISTS do
				local fields = {
					pot = "potTier",
					brush = "brushTier",
					scribble = "scribbles",
					shoes = "shoeTier",
					glider = "gliderTier",
					tail = "tailTier",
				}
				-- Absent d'une partie jouée avant que l'article n'existe
				local owned = save[fields[kind]] or 0
				for tier = 1, math.min(owned, #list) do
					T.expect(list[tier].shop ~= "wreck", `{kind} {tier}`)
				end
			end
			local sim = loader:require("src/server/Sim").new(function()
				return 0.5
			end)
			local state = sim:addPlayer(1)
			SaveFormat.restore(sim, state, progress)
			local again = SaveFormat.write(data, state)
			for _, name in
				{ "coins", "ink", "pagesTurned", "potTier", "brushTier", "brushNotch", "scribbles", "shoeTier" }
			do
				T.expectEqual(again[name], save[name], name)
			end
			for id, entry in save.quests do
				T.expectEqual(again.quests[id].done, entry.done, id)
			end
		end)

		T.it("il quitte ensuite sans erreur, et peint aussitôt", function()
			local server, TrialStart, cloud, player = enter(true)
			local sim = server.sim
			local state = TrialStart.use(sim, server.saves, 7)
			state.x, state.z = -20, -132
			run(sim, 1)
			T.expectEqual(state.page.field.id, "quay")
			T.expect(sim:stroke(7, state.x, state.z, 0, -1))
			server:disconnect(player)
			cloud:advance(5)
			T.expectEqual(sim.players[7], nil)
			T.expectEqual(#server.errors, 0, server.errors[1])
			T.expectEqual(cloud:peek("PlayerData", "User_7").Data.pagesTurned, state.pagesTurned)
		end)
	end)
end
