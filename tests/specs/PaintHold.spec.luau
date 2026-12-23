return function(T, Loader)
	local loader = Loader.new()
	local PaintHold = loader:require("src/shared/PaintHold")
	local BrushTool = loader:require("src/shared/BrushTool")
	local Upgrades = loader:require("src/shared/Upgrades")
	local Balance = loader:require("src/shared/Balance")

	local FRAME = 1 / 60
	-- Cadences du pinceau, sans cran puis avec tous
	local INTERVALS = { Upgrades.strokeInterval(0), Upgrades.strokeInterval(Balance.notches.count) }

	-- Cette méthode permet de jouer `seconds` secondes de jeu : `script` = { { instant, geste } }, gestes "press", "release", "cancel", "stow" (pinceau
	-- rangé) et "grab". Renvoie les instants des coups.
	local function play(seconds: number, interval: number, script): { number }
		local hold, canPaint, ready, strokes = PaintHold.new(), true, 0, {}
		local next = 1
		for frame = 0, math.round(seconds / FRAME) do
			local now = frame * FRAME
			while script[next] and script[next][1] <= now do
				local at, what = script[next][1], script[next][2]
				next += 1
				if what == "press" then
					PaintHold.press(hold, at, canPaint)
				elseif what == "release" then
					PaintHold.release(hold)
				elseif what == "cancel" then
					PaintHold.cancel(hold)
				else
					canPaint = what == "grab"
				end
			end
			if PaintHold.step(hold, now, canPaint, now >= ready) then
				ready = now + interval
				table.insert(strokes, now)
			end
		end
		return strokes
	end

	T.describe("Pinceau : on peint bouton maintenu", function()
		T.it("rien sans appui", function()
			T.expectEqual(#play(5, INTERVALS[1], {}), 0)
		end)

		T.it("un clic bref donne un coup, un seul, même entre deux images", function()
			for _, interval in INTERVALS do
				for _, length in { 0.001, 0.05, 0.12, 0.25 } do
					T.expectEqual(
						#play(4, interval, { { 1.003, "press" }, { 1.003 + length, "release" } }),
						1,
						`{length} s`
					)
				end
			end
		end)

		T.it("maintenu, il peint à sa cadence ; relâché, plus aucun coup après 0,2 s", function()
			for _, interval in INTERVALS do
				local strokes = play(8, interval, { { 1, "press" }, { 5, "release" } })
				T.expectNear(#strokes, 4 / interval, 2)
				T.expect(strokes[#strokes] <= 5, `dernier coup à {strokes[#strokes]} s`)
				-- Le pire : un nouveau clic, relâché aussitôt, pendant que le pinceau revient
				for late = 0.02, interval, 0.02 do
					local again = play(
						8,
						interval,
						{ { 1, "press" }, { 1.01, "release" }, { 1 + late, "press" }, { 1.01 + late, "release" } }
					)
					T.expect(again[#again] - (1.01 + late) < 0.2, `{again[#again]} s`)
					T.expect(#again <= 2)
				end
			end
		end)

		T.it("cliquer vite ne peint pas plus vite que maintenir", function()
			local script = {}
			for click = 0, 40 do
				table.insert(script, { 1 + click * 0.1, "press" })
				table.insert(script, { 1.05 + click * 0.1, "release" })
			end
			local fast = play(6, INTERVALS[1], script)
			T.expect(#fast <= math.ceil(4.2 / INTERVALS[1]) + 1, `{#fast} coups`)
			T.expect(#fast >= 7, "et presque aucun clic n'est perdu")
		end)

		T.it("ranger le pinceau arrête net ; le ressortir ne reprend pas tout seul", function()
			local strokes = play(8, INTERVALS[1], { { 1, "press" }, { 2, "stow" }, { 4, "grab" }, { 6, "release" } })
			T.expect(strokes[#strokes] < 2, `coup fantôme à {strokes[#strokes]} s`)
			local again = play(
				8,
				INTERVALS[1],
				{ { 1, "press" }, { 2, "stow" }, { 4, "grab" }, { 5, "release" }, { 5.1, "press" } }
			)
			T.expect(again[#again] > 5, "un nouvel appui repart")
		end)

		T.it("appuyer pinceau rangé, puis le sortir : rien ne part", function()
			T.expectEqual(#play(4, INTERVALS[1], { { 0, "stow" }, { 1, "press" }, { 1.05, "grab" } }), 0)
		end)

		T.it(
			"fenêtre quittée ou menu ouvert : l'appui est oublié, même si le relâchement n'arrive jamais",
			function()
				local strokes = play(6, INTERVALS[1], { { 1, "press" }, { 2, "cancel" } })
				T.expect(strokes[#strokes] <= 2)
			end
		)
	end)

	T.describe("Pinceau en main (BrushTool)", function()
		-- Cette méthode permet d'imiter un personnage : sa vie, et ce qu'il tient.
		local function character(health: number, held: string?): any
			return {
				FindFirstChildOfClass = function(_, class: string)
					if class == "Humanoid" then
						return { Health = health }
					end
					return if class == "Tool" and held then { Name = held } else nil
				end,
			}
		end

		T.it("il faut être vivant et tenir le pinceau : le serveur refuse tout autre coup", function()
			T.expect(BrushTool.isHeld(character(100, BrushTool.NAME)))
			T.expect(not BrushTool.isHeld(character(0, BrushTool.NAME)), "à terre")
			T.expect(not BrushTool.isHeld(character(100, nil)), "rangé")
			T.expect(not BrushTool.isHeld(character(100, "Sword")), "un autre outil")
			T.expect(not BrushTool.isHeld(nil), "pas encore apparu")
		end)
	end)
end
