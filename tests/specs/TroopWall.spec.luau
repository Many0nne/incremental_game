-- La troupe au mur de la cité (client/TroopView) : elle grimpe tant qu'on peint, puis retombe et marche ; elle vole par la même courbe que son joueur, et rien
-- de son mur ne la suit ailleurs.
local roblox = require("@lune/roblox")

local Stage = require("../lib/Stage")

return function(T, _Loader)
	local V = roblox.Vector3.new
	local STEP = 1 / 30

	-- Cette méthode permet de monter une troupe de deux derrière un joueur posé en `at`, dans un jeu où la cité est là.
	local function setup(at: any)
		local stage = Stage.new({ Team = "blot,zippy" }, 1280, 720, {}) :: any
		local loader = stage.loader
		loader:require("src/shared/Sky").install()
		loader.globals.Random = {
			new = function()
				return {
					NextNumber = function(_, from: number, to: number)
						return (from + to) / 2
					end,
				}
			end,
		}
		for _, name in { "Effects", "MonsterView", "PerkView", "Moves/MoveModels" } do
			loader.cache[`src/client/{name}.luau`] = Stage.silent()
		end
		local root = { Position = at, CFrame = roblox.CFrame.new(at) }
		local player = loader.services.Players.LocalPlayer
		player.UserId = 1
		player.Character = {
			FindFirstChild = function()
				return root
			end,
		}
		loader.services.Players.GetPlayers = function()
			return { player }
		end
		stage.world.BulkMoveTo = function() end
		loader.globals.workspace.BulkMoveTo = function() end
		local home = loader.globals.script
		loader.globals.script = {
			Parent = {
				WaitForChild = function(_, name: string)
					return if name == "Moves"
						then {
							WaitForChild = function(_, own: string)
								return "src/client/Moves/" .. own
							end,
						}
						else "src/client/" .. name
				end,
			},
		}
		local view = loader:require("src/client/TroopView")
		loader.globals.script = home
		local kit = {
			workspace = loader.globals.workspace,
			view = view,
			root = root,
			loader = loader,
			Sky = loader:require("src/shared/Sky"),
		}
		-- Cette méthode permet de vivre `seconds` secondes ; `each` : à chaque image, chaque gribouillis.
		function kit.run(seconds: number, each: ((any) -> ())?)
			for _ = 1, math.round(seconds / STEP) do
				view.step(STEP)
				for _, scribble in view.troops[1] do
					if each then
						each(scribble)
					end
				end
			end
		end
		-- Cette méthode permet de déplacer le joueur.
		function kit.go(to: any)
			root.Position, root.CFrame = to, roblox.CFrame.new(to)
		end
		-- Cette méthode permet de peindre un mur haut de `high` studs, à dix studs au nord du joueur.
		function kit.wall(high: number)
			local from = root.Position
			view.wall = {
				isDone = false,
				spot = function(index: number)
					return V(from.X - 6 + index * 4, from.Y - 3 + high, from.Z - 10)
				end,
			}
		end
		kit.run(0.5)
		return kit
	end

	T.describe("La troupe au mur", function()
		T.it("elle grimpe tant qu'on peint ; dès qu'on s'arrête, elle retombe et revient en marchant", function()
			local kit = setup(V(0, 83, -806))
			kit.wall(9)
			kit.run(2)
			for id, scribble in kit.view.troops[1] do
				T.expect(scribble.clamber ~= nil and scribble.y > 86, `{id} n'est pas au mur : {scribble.y}`)
			end
			kit.view.wall = nil
			kit.run(1)
			local ground = kit.Sky.Y
			kit.run(1, function(scribble)
				T.expect(scribble.clamber == nil)
				T.expect(scribble.y - ground < 0.5, `encore à {scribble.y - ground} studs du sol`)
			end)
		end)

		T.it("le joueur s'en va aussitôt : personne ne glisse en l'air derrière lui", function()
			local kit = setup(V(0, 83, -806))
			kit.wall(9)
			kit.run(2)
			kit.view.wall = nil
			local x, late = 0, 0
			for index = 1, 60 do
				x += 28 * STEP
				kit.go(V(x, 83, -806))
				kit.run(STEP, function(scribble)
					T.expect(scribble.clamber == nil, "encore accroché")
					if index > 20 and scribble.y - kit.Sky.Y > 1.2 then
						late += 1
					end
				end)
			end
			T.expectEqual(late, 0, "images où un gribouillis flotte")
		end)

		T.it("un dessin à peindre l'appelle : il y va sans attendre la fin du mur", function()
			local kit = setup(V(0, 83, -806))
			kit.wall(9)
			kit.run(1)
			kit.view.onEvent({ playerId = 1, id = "blot", mode = "paint", pace = 1, x = 10, z = -800, faceX = 12 })
			kit.run(1.5)
			local blot, zippy = kit.view.troops[1].blot, kit.view.troops[1].zippy
			T.expect(math.abs(blot.x - 10) < 1.5 and math.abs(blot.z + 800) < 1.5, `en {blot.x}, {blot.z}`)
			T.expect(zippy.clamber ~= nil, "l'autre peint toujours le mur")
		end)
	end)

	T.describe("La troupe vue de la ville", function()
		T.it("restée dans la cité éteinte, elle n'est pas dans le ciel ; de la cité, elle y est", function()
			local kit = setup(V(12, 83, -518))
			local shown = {}
			kit.workspace.BulkMoveTo = function(_, _, frames)
				shown = table.clone(frames)
			end
			for eye, isSeen in { [V(300, 70, -380)] = false, [V(12, 96, -486)] = true, [V(7, 18, 122)] = false } do
				kit.workspace.CurrentCamera.CFrame = roblox.CFrame.new(eye)
				kit.run(0.2)
				T.expect(#shown > 0)
				for _, frame in shown do
					T.expectEqual(frame.Position.Y > 70, isSeen, `caméra en {eye}`)
				end
			end
			-- En ville, rien ne change
			kit.go(V(15, 3, 92))
			kit.run(4)
			for _, frame in shown do
				T.expect(frame.Position.Y > -1, `sous terre, en ville : {frame.Position}`)
			end
		end)
	end)

	T.describe("La troupe en vol", function()
		T.it("partie du haricot à peine fini, elle arrive avec son joueur, pas depuis la ville", function()
			local kit = setup(V(82, 3, 42))
			kit.wall(9)
			kit.run(1)
			local Lift = kit.loader:require("src/shared/Lift")
			local from, to = V(82, 0, 42), Lift.landing("up")
			kit.view.wall = nil
			-- La physique a une image de retard, et un départ lent : la troupe se cale sur elle
			local age = 0
			kit.view.ride(1, from, to, false, {
				seconds = Lift.SECONDS,
				age = function()
					return age
				end,
				at = function(a, b, t: number)
					return Lift.at("up", a, b, t)
				end,
			})
			-- Chacun suit la courbe de son joueur, avec son retard : jamais devant lui
			for index = 1, math.round(Lift.SECONDS / STEP) + 8 do
				age = math.max(index - 8, 0) * STEP
				local at = Lift.at("up", from, to, age / Lift.SECONDS)
				kit.go(at + V(0, 3, 0))
				kit.run(STEP, function(scribble)
					T.expect(scribble.clamber == nil, "encore accroché à son mur")
					-- Encore au mur, il attend son tour, devant son joueur
					if scribble.y > 20 then
						T.expect(scribble.z >= at.Z - 6, `devant son joueur de {at.Z - scribble.z} studs`)
					end
				end)
			end
			age += 1
			kit.run(0.5, function(scribble)
				local away = math.sqrt((scribble.x - to.X) ^ 2 + (scribble.z - to.Z) ^ 2)
				T.expect(away < 12, `à {away} studs de son joueur`)
			end)
		end)
	end)
end
