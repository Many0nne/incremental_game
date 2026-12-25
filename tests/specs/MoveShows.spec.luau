-- Les coups des gribouillis de The Deep End et de la cité du ciel, joués en entier hors Studio : dans le monde (client/Moves) et dans le carnet (MoveDemo). Chacun a son
-- spectacle, et rien n'en reste une fois fini.
return function(T, _Loader)
	local roblox = require("@lune/roblox")
	local Stage = require("../lib/Stage")
	local V = roblox.Vector3.new
	local STEP = 1 / 30
	local HITS = { [1] = V(-20, 1, 4), [2] = V(6, 1, 2), [3] = V(24, 1, 5) }

	-- Cette méthode permet de monter une famille de coups ; renvoie la scène, et ce qui a été touché.
	local function open(family: string)
		local stage = Stage.new({ WideLeft = 0 }, 1280, 720, {}) :: any
		local loader = stage.loader
		local splashed, noises = {}, {}
		loader.globals.Random = {
			new = function()
				return {
					NextNumber = function(_, from: number, to: number)
						return (from + to) / 2
					end,
				}
			end,
		}
		stage.camera.CFrame = roblox.CFrame.new(0, 16, 28)
		loader.cache["src/client/Audio.luau"] = {
			play = function(name: string)
				noises[name] = (noises[name] or 0) + 1
			end,
		}
		for _, name in { "Effects", "Hud", "MarkView", "MonsterView" } do
			loader.cache[`src/client/{name}.luau`] = Stage.silent()
		end
		loader.cache["src/client/GearView.luau"] = {
			brushTip = function()
				return V(2, 1, 0)
			end,
		}
		loader.cache["src/client/TroopView.luau"] = {
			place = function()
				return V(-8, 0, 3)
			end,
			setSize = function(_, _, size: number)
				stage.size = size
			end,
		}
		loader.cache["src/client/DrawingView.luau"] = {
			here = { field = { x = 0, z = 0, halfX = 40, halfZ = 26 } },
			drawings = {},
		}
		loader.cache["src/client/Moves/Target.luau"] = {
			at = function(index: number)
				return HITS[index]
			end,
			list = function()
				return { 1, 2, 3 }
			end,
			splash = function(index: number)
				splashed[index] = (splashed[index] or 0) + 1
			end,
			jolt = function() end,
		}
		local home = loader.globals.script
		loader.globals.script = {
			Parent = {
				Parent = home.Parent,
				WaitForChild = function(_, name: string)
					return "src/client/Moves/" .. name
				end,
			},
		}
		local kit = loader:require("src/client/Moves/MoveKit")
		local shows = loader:require(`src/client/Moves/{family}`)
		loader.globals.script = home
		-- Cette méthode permet de lancer un coup, puis de compter ce qui en reste, `seconds` plus tard ; `most` : le plus de pièces vues à la fois.
		function stage.play(id: string)
			shows[id].play({
				event = {
					id = id,
					x = 0,
					z = 3,
					index = 1,
					targets = { 1, 2, 3 },
					from = { x = -4, z = 5 },
					to = { x = 28, z = 5 },
				},
				id = id,
				owner = 1,
				at = V(0, 4, 3),
				color = roblox.Color3.new(1, 0, 0),
				hits = { 1, 2, 3 },
			})
		end
		function stage.run(seconds: number): (number, number)
			local most, count = 0, 0
			for _ = 1, math.round(seconds / STEP) do
				kit.step(STEP)
				count = 0
				for _, item in stage.world:FindFirstChild("Moves"):GetChildren() do
					count += if item.ClassName == "Model" then #item:GetChildren() else 1
				end
				most = math.max(most, count)
			end
			return count, most
		end
		stage.splashed, stage.noises, stage.shows = splashed, noises, shows
		return stage
	end

	T.describe("Coups de The Deep End", function()
		T.it("chacun se voit, touche ses dessins une seule fois, puis disparaît", function()
			for id, family in
				{
					kado = "Carriers",
					plouf = "Fighters",
					splaf = "Painters",
					vrill = "Painters",
					flash = "Painters",
					bizou = "Fighters",
					ouate = "Supporters",
				}
			do
				local stage = open(family)
				stage.play(id)
				local left, most = stage.run(4)
				-- Le trait de Vrill, seul, en fait deux
				T.expect(most >= 2, `{id} : {most} pièces`)
				-- Le plus chargé des coups d'avant, l'éclair de Volt, en montre 72
				T.expect(most <= 80, `{id} : {most} pièces à la fois`)
				T.expectEqual(left, 0, `{id} : il en reste`)
				-- Kado laisse des taches, Ouate mouille : ni l'un ni l'autre n'éclabousse
				if id ~= "kado" and id ~= "ouate" then
					for index in HITS do
						T.expectEqual(stage.splashed[index], 1, `{id}, dessin {index}`)
					end
				end
			end
		end)

		T.it("Splaf attend sa vague, surfe jusqu'au bout de la page, puis se retrouve chez lui à sa taille", function()
			local stage = open("Painters")
			local at = V(-8, 0, 3)
			local ride = stage.shows.splaf.ride({ x = -8, z = 3, index = 1 }, at)
			T.expect(ride.toward.X > at.X, "vers l'autre bord")
			local before = ride.at(0.06)
			T.expectEqual(before.Magnitude, 0, "la vague n'est pas encore là")
			local last, high = 0, 0
			for step = 0, 60 do
				local away, size = ride.at(step / 100)
				T.expect(away.X >= last - 1e-6 and away.Y >= 0 and size > 0 and size <= 1, `à {step / 100} s`)
				last, high = away.X, math.max(high, away.Y)
			end
			T.expect(math.abs(at.X + last - 40) < 0.1, `arrêté à {at.X + last}`)
			T.expect(high > 5, "sur la crête")
			stage.play("splaf")
			stage.run(3)
			T.expectEqual(stage.size, 1)
		end)

		T.it(
			"Vrill, Bizou et Flash partent de chez eux, passent par leurs dessins, et y reviennent à leur taille",
			function()
				local at = V(-8, 0, 3)
				for id, family in { vrill = "Painters", flash = "Painters", bizou = "Fighters" } do
					local stage = open(family)
					local lane = { x = -8, z = 3, from = { x = -4, z = 5 }, to = { x = 28, z = 5 } }
					local ride = stage.shows[id].ride(lane, at)
					T.expectEqual((ride.at(0.05)).Magnitude, 0, `{id} prend d'abord son élan`)
					local near, bent = {}, 0
					for step = 0, 120 do
						local away, size = ride.at(step / 200)
						T.expect(away.Y >= -1e-4 and size > 0 and size <= 1, `{id}, à {step / 200} s`)
						-- Une fois dans le couloir, que donne le serveur : z = 5
						if at.X + away.X >= -4 then
							bent = math.max(bent, math.abs(at.Z + away.Z - 5))
						end
						for index, heart in HITS do
							local gap = V(at.X + away.X - heart.X, 0, at.Z + away.Z - heart.Z).Magnitude
							near[index] = math.min(near[index] or math.huge, gap)
						end
					end
					if id == "vrill" then
						T.expect(bent < 1e-3, `Vrill va tout droit : {bent}`)
					else
						for index, gap in near do
							T.expect(gap < 2.5, `{id} passe à {gap} studs du dessin {index}`)
						end
					end
					stage.play(id)
					stage.run(3)
					T.expectEqual(stage.size, 1, id)
				end
			end
		)

		T.it("Flash ne revient jamais sur ses pas, même quand un monstre est annoncé avant les dessins", function()
			local stage = open("Painters")
			-- Un monstre au milieu du couloir, en tête de liste, et les dessins dans le désordre
			HITS[-1] = V(14, 1, 6)
			stage.loader.cache["src/client/Moves/Target.luau"].list = function()
				return { -1, 3, 1, 2 }
			end
			local at, last = V(-28, 0, 3), -math.huge
			local event = { x = -28, z = 3, from = { x = -28, z = 3 }, to = { x = 28, z = 3 } }
			local ride = stage.shows.flash.ride(event, at)
			for step = 0, 120 do
				local away = ride.at(step / 200)
				T.expect(away.X >= last - 1e-3, `il recule de {last - away.X} studs à {step / 200} s`)
				last = math.max(last, away.X)
			end
			T.expect(math.abs(at.X + last - HITS[3].X) < 2.5, `arrêté à {at.X + last}`)
			HITS[-1] = nil
		end)

		T.it("rien à toucher : ils jouent quand même leur coup, sans erreur", function()
			for id, family in { vrill = "Painters", flash = "Painters", bizou = "Fighters", ouate = "Supporters" } do
				local stage = open(family)
				stage.shows[id].play({
					event = { id = id, x = -8, z = 3, targets = {} },
					id = id,
					owner = 1,
					at = V(-8, 4, 3),
					color = roblox.Color3.new(1, 0, 0),
					hits = {},
				})
				T.expectEqual((stage.run(3)), 0, id)
			end
		end)

		T.it("Méduz : la décharge s'éteint ; le pinceau se dégonfle une fois, quand l'effet finit", function()
			local stage = open("Supporters")
			stage.play("meduz")
			local _, most = stage.run(0.4)
			T.expect(most > 3, `{most} pièces`)
			stage.player:SetAttribute("WideLeft", 10)
			local left = stage.run(9)
			T.expectEqual(left, 0, "la décharge reste")
			T.expectEqual(stage.noises.deny, nil)
			stage.player:SetAttribute("WideLeft", 0)
			stage.run(3)
			T.expectEqual(stage.noises.deny, 1)
		end)
	end)

	T.describe("Coups dans le carnet", function()
		T.it("chaque gribouillis a sa propre animation, qui tourne en boucle sans erreur", function()
			local stage = Stage.new({}, 1280, 720, {}) :: any
			-- Toutes les zones ouvertes, cité du ciel comprise
			stage.loader:require("src/shared/Sky").install()
			for _, zone in stage.loader:require("src/shared/Zones").LIST do
				zone.need = math.min(zone.need, 17)
			end
			T.expect(stage.loader:require("src/shared/Characters").BY_ID.flash ~= nil)
			local Demo = stage.loader:require("src/client/MoveDemo")
			Demo.start(stage.gui)
			for _, character in stage.loader:require("src/shared/Characters").LIST do
				T.expect(Demo.knows(character.id), `{character.id} emprunte celle de Blot`)
				Demo.show(character.id)
				for _ = 1, 100 do
					Demo.step(STEP)
				end
			end
		end)
	end)
end
