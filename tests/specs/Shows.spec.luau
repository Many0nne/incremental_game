-- Les spectacles du client, joués en entier sans Studio : personnages et leurs tics, moment de chaque grand dessin (tests/lib/FakeClient).
local FakeClient = require("../lib/FakeClient")

return function(T, Loader)
	local roblox = require("@lune/roblox")

	T.describe("Personnages, à l'écran", function()
		T.it("chacun joue son tic devant le joueur, range son objet, et se tait dès qu'on lui parle", function()
			local loader = FakeClient.new(Loader)
			local CharacterTics = loader:require("src/client/CharacterTics")
			local CharacterView = loader:require("src/client/CharacterView")
			local Layout = loader:require("src/shared/Layout")
			for npc, tic in { zaza = "wrongCard", rocky = "lostTeeth" } do
				local images = { start = `personnages/{npc}` }
				images.toothless = if npc == "rocky" then "personnages/rocky_bouche" else nil
				local view = CharacterView.new({
					npc = npc,
					width = 8,
					height = 10,
					pedestal = 0,
					images = images,
					first = "start",
					heads = { start = 0.9 },
					shadow = 4,
					beat = 1,
					sway = 0.02,
					tic = tic,
				})
				view:setQuest({}, true)
				local home = Layout.CHARACTERS[npc]
				local near = roblox.Vector3.new(home.x, 3, home.z + 6)
				local far = roblox.Vector3.new(home.x, 3, home.z + 60)
				-- Cette méthode permet de compter les images où son objet se voit pendant `seconds` secondes.
				local function shown(seconds: number, from): number
					local count = 0
					for _ = 1, seconds * 30 do
						view:step(1 / 30, nil, false, from)
						count += if view.prop.frame.Visible then 1 else 0
						local faces = 0
						for _, face in view.faces do
							faces += if face.Visible then 1 else 0
						end
						T.expectEqual(faces, 1, `{npc} : une seule allure à la fois`)
					end
					return count
				end
				T.expectEqual(shown(20, far), 0, `{npc} : rien de loin`)
				T.expect(shown(CharacterTics.LIST[tic].every, near) > 30, `{npc} : son tic, devant le joueur`)
				view.isSpeaking = true
				T.expectEqual(shown(20, near), 0, `{npc} : rien quand il parle`)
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
