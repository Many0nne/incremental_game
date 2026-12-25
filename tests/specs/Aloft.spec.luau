-- D'un lieu à l'autre, la ville et la cité (client/SiteView, CastleView, RoofView, CrowdView, RoadView) : l'île est là dès la première image, la page de la
-- terrasse n'a qu'un maître, et de la ville on ne voit personne dans la cité éteinte.
local roblox = require("@lune/roblox")

local Client = require("../lib/Client")

local STEP = 1 / 60

return function(T, _Loader)
	local V, C = roblox.Vector3.new, roblox.CFrame.new
	-- Une caméra en ville, une sur l'île d'arrivée, une au bord nord de la colline
	local TOWN, CITY, HILL = C(7, 18, 122), C(12, 96, -486), C(300, 70, -380)

	-- Cette méthode permet de faire taire un module : tout ce qu'on lui demande ne fait rien.
	local function silent(own: any?): any
		return setmetatable(own or {}, {
			__index = function()
				return function() end
			end,
		})
	end

	-- Cette méthode permet de monter le monde du serveur en petit : une île, la page de la terrasse, une autre page de la cité, une colline de l'horizon.
	local function setup()
		local player = Client.newPlayer(1, "Moi", { City = "bean=3:0,castle=5:0", Zones = "downtown,sky" })
		local loader, workspace = Client.world({ player })
		loader:require("src/shared/Sky").install()
		loader.cache["src/client/TroopView.luau"] = silent()
		loader.cache["src/client/InkSign.luau"] = silent({
			new = function()
				return {}
			end,
		})
		loader.cache["src/client/ShopCamera.luau"] = {
			isOn = function()
				return false
			end,
		}
		loader.cache["src/client/ZoneView.luau"] = {
			open = function()
				return { sky = true, downtown = true }
			end,
		}
		loader.cache["src/client/Effects.luau"] = silent()
		local Sky, Castle = loader:require("src/shared/Sky"), loader:require("src/shared/Castle")
		local world, model = roblox.Instance.new("Folder"), roblox.Instance.new("Model")
		world.Name = "World"
		local parts = {}
		local roof = Sky.gradin(Castle.COUNT)
		for name, own in
			{
				island = { "Ground", V(0, 80, -560) },
				terrace = { "Page", V(0, roof.y, roof.z) },
				kites = { "Page", V(10, 80, -568) },
				horizon = { "Horizon1", V(0, 0, -500) },
				plain = { "Plain", V(480, 0, -512) },
				sea = { "Sea", V(-318, 1, -443) },
			} :: { [string]: any }
		do
			local part = roblox.Instance.new("Part")
			part.Name, part.CFrame = own[1], roblox.CFrame.new(own[2])
			part.Position = own[2]
			part.Parent = model
			parts[name] = part
		end
		model.Parent = world
		world.Parent = workspace
		local kit = {
			player = player,
			loader = loader,
			workspace = workspace,
			parts = parts,
			roof = roof,
			site = loader:require("src/client/SiteView"),
			castle = loader:require("src/client/CastleView"),
			roofs = loader:require("src/client/RoofView"),
		}
		kit.site.start()
		kit.castle.start()

		-- Cette méthode permet de vivre `count` images, caméra en `eye`, joueur en `body`, dans l'ordre du jeu.
		function kit.run(count: number, eye: any, body: any)
			workspace.CurrentCamera.CFrame = eye
			player.root.Position = body
			for _ = 1, count do
				kit.castle.step(STEP, player.root, 60)
				kit.site.step(STEP, player.root, 60)
				kit.roofs.step(STEP, body)
			end
		end
		return kit
	end

	T.describe("De la ville à la cité", function()
		T.it("l'île est pleine à la même image que le château, l'horizon s'en va avec la ville", function()
			local kit = setup()
			local parts, workspace = kit.parts, kit.workspace
			for _ = 1, 2 do
				kit.run(90, TOWN, V(15, 3, 92))
				T.expectEqual(parts.island.LocalTransparencyModifier, 1)
				T.expectEqual(parts.kites.LocalTransparencyModifier, 1)
				T.expectEqual(parts.horizon.LocalTransparencyModifier, 0)
				T.expectEqual(parts.plain.LocalTransparencyModifier, 0, "plus de plaine derrière la colline")
				-- Personne n'y touche jamais
				T.expectEqual(parts.sea:GetAttribute("LocalTransparencyModifier"), nil, "The Deep End a perdu sa mer")
				T.expectEqual(workspace:FindFirstChild("Castle"), nil)
				kit.run(1, CITY, V(12, 83, -518))
				T.expect(workspace:FindFirstChild("Castle") ~= nil)
				T.expectEqual(parts.island.LocalTransparencyModifier, 0, "l'île arrive en retard")
				T.expectEqual(parts.kites.LocalTransparencyModifier, 0)
				T.expectEqual(parts.horizon.LocalTransparencyModifier, 1)
				T.expectEqual(parts.plain.LocalTransparencyModifier, 1, "la plaine se voit du château")
				kit.run(1, TOWN, V(15, 3, 92))
				T.expectEqual(parts.horizon.LocalTransparencyModifier, 0, "l'horizon arrive en retard")
				T.expectEqual(parts.island.LocalTransparencyModifier, 1)
			end
		end)

		T.it("la longue-vue refermée, la page de la terrasse est restée effacée devant la caméra", function()
			local kit = setup()
			local page, roof = kit.parts.terrace, kit.roof
			-- À l'étage 5, caméra au nord de lui : elle le gênerait
			local body = V(0, roof.y - 9, roof.z + roof.halfZ + 6)
			local near = C(0, roof.y + 8, body.Z - 25)
			kit.run(60, near, body)
			T.expectEqual(page.LocalTransparencyModifier, 1, "elle devait s'effacer")
			for _ = 1, 3 do
				kit.run(40, C(0, 150, -300), body)
				T.expectEqual(page.LocalTransparencyModifier, 1, "de la ville")
				for _ = 1, 60 do
					kit.run(1, near, body)
					T.expectEqual(page.LocalTransparencyModifier, 1, "au retour")
				end
			end
			-- Et de l'île, on la voit tout de suite
			kit.run(1, TOWN, V(15, 3, 92))
			kit.run(1, CITY, V(12, 83, -518))
			T.expectEqual(page.LocalTransparencyModifier, 0)
		end)
	end)

	T.describe("De la ville, personne dans la cité éteinte", function()
		T.it("ni les autres joueurs, ni ce qu'ils portent ; de la cité, on se voit", function()
			local ours, other = Client.newPlayer(1, "Moi", {}), Client.newPlayer(2, "Autre", {})
			local loader, workspace = Client.world({ ours, other })
			loader:require("src/shared/Sky").install()
			loader.cache["src/client/LiftView.luau"] = {
				isCrossing = function()
					return false
				end,
			}
			-- Cette méthode permet de fabriquer un morceau de joueur, dont on relit ce qu'on en a fait.
			local function newItem(class: string, own)
				function own.IsA(_, name: string): boolean
					return name == class
				end
				return own
			end
			local skin = newItem("BasePart", { LocalTransparencyModifier = 0 })
			local gui, off =
				newItem("LayerCollector", { Enabled = true }), newItem("LayerCollector", { Enabled = false })
			local items = { skin, gui, off }
			for _, player in { ours, other } do
				function player.Character.GetDescendants()
					return items
				end
			end
			local crowd = loader:require("src/client/CrowdView")
			-- Cette méthode permet de vivre un instant, l'autre joueur en `at`, notre caméra en `eye`.
			local function run(eye: any, at: any): boolean
				workspace.CurrentCamera.CFrame, other.root.Position = eye, at
				for _ = 1, 40 do
					crowd.step(STEP)
				end
				T.expectEqual(gui.Enabled, skin.LocalTransparencyModifier == 0)
				T.expect(not off.Enabled, "ce qui était éteint le reste")
				return skin.LocalTransparencyModifier == 0
			end
			local up, down = V(20, 83, -540), V(60, 3, 60)
			T.expect(not run(HILL, up), "vu de la colline")
			T.expect(run(HILL, down))
			T.expect(run(CITY, up))
			T.expect(run(CITY, down), "de là-haut, on voit la vraie ville")
			-- De nouveaux pots, pendant qu'il est caché
			run(TOWN, up)
			local pots = newItem("BasePart", { LocalTransparencyModifier = 0 })
			table.insert(items, pots)
			run(TOWN, up)
			T.expectEqual(pots.LocalTransparencyModifier, 1)
			run(CITY, up)
			T.expectEqual(pots.LocalTransparencyModifier, 0)
			-- Le nôtre, jamais : à la longue-vue, sa caméra est en ville
			other.root.Position, ours.root.Position = down, up
			run(TOWN, down)
			T.expectEqual(skin.LocalTransparencyModifier, 0)
		end)

		T.it("ni leur route ; la nôtre nous porte encore quand notre caméra est à la longue-vue", function()
			local ours, other = Client.newPlayer(1, "Moi", {}), Client.newPlayer(2, "Autre", {})
			local loader, workspace = Client.world({ ours, other })
			loader:require("src/shared/Sky").install()
			loader.cache["src/client/StormView.luau"] = silent()
			loader.cache["src/client/GearView.luau"] = { gears = {} }
			local view = loader:require("src/client/RoadView")
			view.start(function() end)
			view.onRoad({ playerId = 2, seq = 1, x = 0, z = -480, wide = 10 })
			-- Cette méthode permet de savoir si la pastille est dans le monde, notre caméra en `eye`, notre joueur en `at`.
			local function isLaid(eye: any, at: any): boolean
				workspace.CurrentCamera.CFrame, ours.root.Position = eye, at
				view.step(STEP, ours.root, false)
				return workspace.Road:FindFirstChild("RoadBlob", true) ~= nil
			end
			T.expect(isLaid(CITY, V(12, 83, -518)))
			T.expect(not isLaid(HILL, V(300, 43, -330)), "vue de la colline")
			T.expect(isLaid(C(0, 150, -300), V(0, 143, -930)), "à la longue-vue")
			T.expect(not isLaid(TOWN, V(15, 3, 92)))
			T.expect(isLaid(CITY, V(12, 83, -518)))
		end)
	end)
end
