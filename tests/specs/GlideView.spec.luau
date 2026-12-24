-- Le planeur vu par son joueur (client/GlideView) : le geste, les murs, et la main toujours rendue.
return function(T, Loader)
	local roblox = require("@lune/roblox")
	local V = roblox.Vector3.new
	local FRAME = 1 / 60

	-- Cette méthode permet de fabriquer un signal qu'on déclenche à la main.
	local function signal()
		local list = {}
		return {
			Connect = function(_, run)
				table.insert(list, run)
			end,
			fire = function(...)
				for _, run in list do
					run(...)
				end
			end,
		}
	end

	-- Cette méthode permet de monter une scène : un joueur en l'air au bord du nid, le planeur acheté, et un mur qui s'ouvre pendant le vol.
	local function setup(tier: number?)
		local jump, physics, keys, touch = signal(), signal(), signal(), signal()
		local button = {
			Name = "JumpButton",
			InputBegan = touch,
			IsA = function()
				return true
			end,
		}
		local wall = { CanCollide = true, CFrame = roblox.CFrame.new(172.5, 45, -230), Size = V(5, 130, 210) }
		local scene: any = { asked = {}, wall = wall, ground = math.huge, glides = {}, sounds = 0 }
		local humanoid = {
			Health = 100,
			HipHeight = 2,
			PlatformStand = false,
			Parent = true,
			MoveDirection = V(0, 0, 0),
			FloorMaterial = "Material.Air",
			ChangeState = function() end,
		}
		local character = {
			FindFirstChildOfClass = function()
				return humanoid
			end,
		}
		local root = {
			Position = V(177, 53, -178),
			CFrame = roblox.CFrame.new(177, 53, -178) * roblox.CFrame.Angles(0, math.pi / 2, 0),
			Size = V(2, 2, 1),
			AssemblyLinearVelocity = V(-20, 0, 0),
			Parent = character,
		}
		local player = {
			UserId = 1,
			WaitForChild = function()
				return {
					DescendantAdded = signal(),
					GetDescendants = function()
						return { button }
					end,
				}
			end,
			GetAttribute = function(_, name: string)
				return if name == "GliderTier" then tier or 1 else nil
			end,
		}
		local loader = Loader.new({
			Players = {
				LocalPlayer = player,
				GetPlayers = function()
					return { player }
				end,
			},
			RunService = { PreSimulation = physics },
			UserInputService = {
				JumpRequest = jump,
				InputBegan = keys,
				GetFocusedTextBox = function()
					return scene.textBox
				end,
			},
			CollectionService = {
				GetTagged = function()
					return { wall }
				end,
			},
		}, {
			workspace = {
				Raycast = function()
					return if scene.ground < 25 then { Distance = scene.ground + 3 } else nil
				end,
			},
			RaycastParams = {
				new = function()
					return {}
				end,
			},
			Instance = {
				new = function()
					return { Destroy = function() end }
				end,
			},
			Enum = setmetatable({}, {
				__index = function(_, enum)
					return setmetatable({}, {
						__index = function(_, item)
							return `{enum}.{item}`
						end,
					})
				end,
			}),
			script = {
				Parent = {
					WaitForChild = function(_, name: string)
						return "src/client/" .. name
					end,
				},
			},
		})
		loader.cache["src/shared/Models/GliderModel.luau"] = { LEAN = 22 }
		loader.cache["src/client/BoostView.luau"] = { wide = 0 }
		loader.cache["src/client/Audio.luau"] = {
			play = function()
				scene.sounds += 1
			end,
		}
		for _, name in { "GearView", "TroopView" } do
			loader.cache[`src/client/{name}.luau`] = {
				glide = function(_, isOpen: boolean)
					table.insert(scene.glides, isOpen)
				end,
			}
		end
		local view = loader:require("src/client/GlideView")
		view.start(function(isOpen: boolean, yaw: number?)
			table.insert(scene.asked, { isOpen = isOpen, yaw = yaw })
		end)
		scene.view, scene.root, scene.humanoid = view, root, humanoid
		scene.keys, scene.touch = keys, touch
		-- Cette méthode permet de laisser passer des images ; `isHeld` : le saut est tenu ; `canOpen` : vrai par défaut.
		function scene.run(frames: number, isHeld: boolean?, canOpen: boolean?)
			for _ = 1, frames do
				if isHeld then
					jump.fire()
				end
				-- La physique : ce qu'il avance vraiment, bloqué ou non
				if scene.moves then
					root.Position += scene.moves * FRAME
				end
				view.step(FRAME, root, canOpen ~= false)
				physics.fire(FRAME)
			end
		end
		scene.run(30)
		return scene
	end

	T.describe("Planeur vu par son joueur", function()
		T.it("un second appui l'ouvre, le même geste le replie ; un appui tenu n'en vaut qu'un", function()
			local scene = setup()
			scene.moves = V(-45, -5, 0)
			scene.run(40, true)
			T.expect(scene.view.isFlying() and scene.humanoid.PlatformStand)
			T.expectEqual(#scene.asked, 1, "un seul ordre, bouton tenu")
			T.expect(scene.asked[1].isOpen)
			T.expectNear(scene.asked[1].yaw, math.atan2(-1, 0), 1e-3)
			T.expect(not scene.wall.CanCollide, "le mur du bord s'ouvre")
			-- Loin de tout, à sa vitesse
			scene.root.Position = V(120, 40, -100)
			scene.run(20)
			scene.run(1, true)
			T.expect(not scene.view.isFlying() and not scene.humanoid.PlatformStand, "la main lui est rendue")
			T.expect(scene.asked[2] and not scene.asked[2].isOpen)
			scene.run(1)
			T.expect(scene.wall.CanCollide, "le mur se referme derrière lui")
		end)

		T.it(
			"au doigt, à la manette, au clavier : l'appui lui-même suffit, sans demande de saut de Roblox",
			function()
				local PRESSES = {
					doigt = function(scene)
						scene.touch.fire({ UserInputType = "UserInputType.Touch" })
					end,
					manette = function(scene)
						scene.keys.fire({ KeyCode = "KeyCode.ButtonA" })
					end,
					clavier = function(scene)
						scene.keys.fire({ KeyCode = "KeyCode.Space" })
					end,
				}
				for name, press in PRESSES do
					local scene = setup()
					scene.moves = V(-45, -5, 0)
					press(scene)
					scene.run(1)
					T.expect(scene.view.isFlying(), `{name} : ouvert`)
					scene.run(30)
					T.expect(scene.view.isFlying(), `{name} : il le reste`)
					press(scene)
					scene.run(1)
					T.expect(not scene.view.isFlying(), `{name} : replié`)
				end
				-- Espace en écrivant dans le tchat, ou une autre touche : rien
				local scene = setup()
				scene.textBox = {}
				PRESSES.clavier(scene)
				scene.run(1)
				scene.textBox = nil
				scene.keys.fire({ KeyCode = "KeyCode.F" })
				scene.run(1)
				T.expect(not scene.view.isFlying())
			end
		)

		T.it("rien ne s'ouvre : au sol, près du sol, sans planeur, sur une rampe ou un écran ouvert", function()
			local scene = setup()
			scene.humanoid.FloorMaterial = "Material.Plastic"
			scene.run(1, true)
			T.expect(not scene.view.isFlying(), "au sol")
			scene = setup()
			scene.root.Position = V(0, 10, 80)
			scene.run(1, true)
			T.expect(not scene.view.isFlying(), "un double saut en ville")
			scene = setup(0)
			scene.run(1, true)
			T.expect(not scene.view.isFlying(), "pas acheté")
			scene = setup()
			scene.run(1, true, false)
			T.expect(not scene.view.isFlying(), "rampe, lance-pierres, écran")
			-- L'appui d'avant ne compte plus une fois la rampe finie
			scene.run(30)
			T.expect(not scene.view.isFlying())
			T.expectEqual(#scene.asked, 0)
		end)

		T.it("bloqué contre un mur, ou au ras du sol, il se replie seul", function()
			local scene = setup()
			-- Contre un mur ; en glissant le long d'une façade ; le ventre sur un auvent. Le moteur, lui, annonce toujours la vitesse demandée
			for name, blocked in { mur = V(0, -5, 0), facade = V(0, -5, 20), auvent = V(-45, 0, 0) } do
				scene = setup()
				scene.moves, scene.root.AssemblyLinearVelocity = V(-45, -5, 0), V(-45, -5, 0)
				scene.run(1, true)
				scene.run(60)
				T.expect(scene.view.isFlying(), "rien ne le gêne")
				scene.moves = blocked
				scene.run(20)
				T.expect(not scene.view.isFlying(), name)
			end
			scene = setup()
			scene.moves = V(-45, -5, 0)
			scene.run(1, true)
			scene.ground = 0.4
			scene.run(40)
			T.expect(not scene.view.isFlying(), "au sol")
			T.expect(not scene.asked[#scene.asked].isOpen, "le serveur le sait")
		end)

		T.it("replié en plein dans un mur, celui-ci ne se referme pas sur lui", function()
			local scene = setup()
			scene.run(1, true)
			scene.root.Position = V(172, 30, -178)
			scene.view.cancel()
			scene.run(120)
			T.expect(not scene.wall.CanCollide, "encore dedans")
			scene.root.Position = V(160, 3, -178)
			scene.run(1)
			T.expect(scene.wall.CanCollide, "dehors")
		end)

		T.it("refusé par le serveur, KO ou mort : il se replie, et rien ne reste accroché", function()
			for _, stop in
				{
					function(scene)
						scene.view.onRefused()
					end,
					function(scene)
						scene.view.cancel()
					end,
					function(scene)
						scene.humanoid.Health = 0
						scene.run(1)
					end,
				}
			do
				local scene = setup()
				scene.run(1, true)
				T.expect(scene.view.isFlying())
				stop(scene)
				T.expect(not scene.view.isFlying() and not scene.humanoid.PlatformStand)
				T.expectEqual(scene.glides[#scene.glides], false, "l'aile est pliée")
			end
		end)
	end)
end
