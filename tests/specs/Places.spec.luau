-- Les lieux vus par le client, posés dans un monde simulé : les ateliers en direct, la vitre des portes, les lance-pierres, le ciel de chaque zone et les
-- raccourcis à colorier.
return function(T, Loader)
	local roblox = require("@lune/roblox")
	local V, WHITE = roblox.Vector3.new, roblox.Color3.new(1, 1, 1)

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

	-- Les événements n'existent pas sous Lune : ceux dont ces modules ont besoin
	roblox.implementProperty("ProximityPrompt", "Triggered", signal)

	-- Cette méthode permet de simuler un joueur : ses attributs, et son corps posé en (x, z).
	local function newPlayer(id: number, name: string, attributes)
		local changed = {}
		local root =
			{ Position = V(0, 3, 0), Parent = nil :: any, Size = V(2, 2, 1), AssemblyLinearVelocity = V(0, 0, -20) }
		local humanoid = { Health = 100, HipHeight = 2, PlatformStand = false, Parent = true }
		local character = {
			FindFirstChild = function(_, child: string)
				return if child == "HumanoidRootPart" then root else nil
			end,
			FindFirstChildOfClass = function()
				return humanoid
			end,
		}
		root.Parent = character
		local gui = roblox.Instance.new("Folder")
		local player = { UserId = id, DisplayName = name, Character = character, root = root, humanoid = humanoid }
		function player.GetAttribute(_, key: string)
			return attributes[key]
		end
		function player.set(key: string, value: any)
			attributes[key] = value
			if changed[key] then
				changed[key].fire()
			end
		end
		function player.GetAttributeChangedSignal(_, key: string)
			changed[key] = changed[key] or signal()
			return changed[key]
		end
		function player.WaitForChild()
			return gui
		end
		return player
	end

	-- Cette méthode permet de charger les modules du client avec des services simulés ; `players` : le premier est le nôtre.
	local function world(players)
		local workspace = roblox.Instance.new("Workspace") :: any
		local camera = roblox.Instance.new("Camera")
		camera.CFrame = roblox.CFrame.new(0, 16, 112)
		workspace.CurrentCamera = camera
		local terrain = roblox.Instance.new("Folder")
		terrain.Name = "Terrain"
		terrain.Parent = workspace
		local before = signal()
		local globals: { [string]: any } = {
			workspace = workspace,
			script = {
				Parent = {
					WaitForChild = function(_, name: string)
						return "src/client/" .. name
					end,
				},
			},
			Random = {
				new = function()
					return {
						NextNumber = function(_, from: number?, to: number?)
							return ((from or 0) + (to or 1)) / 2
						end,
					}
				end,
			},
		}
		for _, name in { "UDim2", "UDim", "Vector2", "NumberSequence", "NumberSequenceKeypoint" } do
			globals[name] = (roblox :: any)[name]
		end
		local lighting: any = {
			FindFirstChildOfClass = function()
				return {}
			end,
		}
		local loader = Loader.new({
			Players = {
				LocalPlayer = players[1],
				GetPlayers = function()
					return players
				end,
			},
			Lighting = lighting,
			RunService = { PreSimulation = before },
			CollectionService = { AddTag = function() end },
		}, globals)
		local calls = { drops = 0, rides = 0, sounds = {} }
		loader.cache["src/client/Effects.luau"] = {
			drop = function()
				calls.drops += 1
			end,
			ring = function() end,
			burst = function() end,
		}
		loader.cache["src/client/GearView.luau"] = {
			potTop = function()
				return V(0, 4, 0)
			end,
		}
		loader.cache["src/client/Audio.luau"] = {
			play = function(name: string)
				table.insert(calls.sounds, name)
			end,
		}
		loader.cache["src/client/TroopView.luau"] = {
			ride = function()
				calls.rides += 1
			end,
		}
		return loader, workspace, lighting, calls, before
	end

	T.describe("Ateliers vus par tous", function()
		T.it("nom, couleur et cases suivent l'équipe de chacun ; un atelier libre est pâle et vide", function()
			local me = newPlayer(1, "Lina", { Workshop = 3, Team = "blot,zippy,,", Slots = 3, Ink = 0 })
			local other = newPlayer(2, "Tom", { Workshop = 4, Team = "krok", Slots = 1, Ink = 50 })
			local loader, _, _, calls = world({ me, other })
			local WorkshopView = loader:require("src/client/WorkshopView")
			local Layout = loader:require("src/shared/Layout")
			WorkshopView.start()
			WorkshopView.step(1 / 60)
			local mine, theirs, free = WorkshopView.shops[3], WorkshopView.shops[4], WorkshopView.shops[1]
			T.expectEqual(mine.name.Text, "Lina")
			T.expectEqual(theirs.name.Text, "Tom")
			T.expectEqual(free.name.Text, "")
			T.expect(mine.tints[1].Color3 == Layout.WORKSHOP_TINTS[3])
			T.expect(free.tints[1].Color3 ~= Layout.WORKSHOP_TINTS[1] and free.tints[1].Color3 ~= WHITE)
			-- Cette méthode permet de lire une case : le nom de son fond, et celui de son gribouillis.
			local function read(shop, index: number): (string, string?)
				local cell = shop.cells[index]
				return cell.back.Name, if cell.sticker.Visible then cell.sticker.Name else nil
			end
			T.expectEqual((read(mine, 1)), "atelier/case_prise")
			T.expectEqual(select(2, read(mine, 1)), "gribouillis/blot_repos")
			T.expectEqual((read(mine, 3)), "atelier/case_vide")
			T.expectEqual((read(mine, 4)), "atelier/case_verrou")
			T.expect(not free.cells[1].frame.Visible, "libre : rien dans le panneau")
			-- L'équipe change : la case se remplit, et s'anime
			me.set("Team", "blot,zippy,volt,")
			WorkshopView.step(1 / 60)
			T.expectEqual(select(2, read(mine, 3)), "gribouillis/volt_repos")
			T.expect(mine.cells[3].popAt)
			-- L'autre verse : ses gouttes se voient, sa cuve bouge
			local spot = Layout.WORKSHOPS[4]
			other.root.Position = V(spot.x, 3, spot.z)
			for _ = 1, 30 do
				WorkshopView.step(1 / 60)
			end
			T.expect(calls.drops >= 3, `{calls.drops} gouttes`)
			T.expect(theirs.vat.swell and theirs.vat.swell ~= 0)
		end)

		T.it(
			"la cuve de chacun est devant sa façade, celle de la place commune ne se montre qu'au septième",
			function()
				local me = newPlayer(1, "Lina", { Workshop = 0 })
				local loader = world({ me })
				local WorkshopView = loader:require("src/client/WorkshopView")
				local Layout = loader:require("src/shared/Layout")
				WorkshopView.start()
				for index, spot in Layout.WORKSHOPS do
					local top = WorkshopView.vatTop(index)
					T.expect(math.abs(top.X - spot.x) < 12 and top.Z < spot.door and top.Z > spot.z, `{index}`)
				end
				T.expect(math.abs(WorkshopView.vatTop(0).X - Layout.SPARE.x) < 1)
				T.expect(not WorkshopView.spare().isShown)
				WorkshopView.step(1 / 60)
				T.expect(WorkshopView.spare().isShown)
				me.set("Workshop", 2)
				WorkshopView.step(1 / 60)
				T.expect(not WorkshopView.spare().isShown)
			end
		)
	end)

	T.describe("Portes vues par leur joueur", function()
		T.it(
			"déjà ouverte au chargement : rien ; ouverte en jeu : la vitre attend, et se brise une fois en la traversant",
			function()
				local me = newPlayer(1, "Lina", {})
				local loader, _, _, calls = world({ me })
				local ZoneView = loader:require("src/client/ZoneView")
				local Gate = loader:require("src/shared/Gate")
				ZoneView.start()
				local closed = ZoneView.state()
				T.expect(closed.docks.isSolid and closed.fair.isSolid and closed.hill.isSolid)
				me.set("Zones", "downtown,docks")
				local open = ZoneView.state()
				T.expect(not open.docks.isSolid and not open.docks.hasPane, "la sauvegarde l'avait déjà")
				T.expect(open.fair.isSolid and open.fair.hasPane)
				me.set("Zones", "downtown,docks,fair")
				T.expect(not ZoneView.state().fair.isSolid, "on passe tout de suite")
				T.expect(ZoneView.state().fair.hasPane, "la vitre attend son joueur")
				me.root.Position = V(0, 3, 0)
				ZoneView.step(1 / 60, me.root)
				T.expectEqual(#calls.sounds, 0)
				me.root.Position = Gate.describe("fair").at.Position + V(0, 3, 0)
				for _ = 1, 200 do
					ZoneView.step(1 / 60, me.root)
				end
				T.expect(not ZoneView.state().fair.hasPane)
				T.expectEqual(#calls.sounds, 2, "une seule fois")
				T.expectEqual(ZoneView.state().shards, 0, "les éclats s'en vont")
			end
		)
	end)

	T.describe("Lance-pierres vu par son joueur", function()
		T.it("il arrive debout, au stud près, et la main lui est rendue ; un mort en vol aussi", function()
			local me = newPlayer(1, "Lina", { Workshop = 3, Zones = "downtown,fair" })
			local loader, _, _, calls, before = world({ me })
			local SlingView = loader:require("src/client/SlingView")
			local asked = {}
			SlingView.start(function(id: string)
				table.insert(asked, id)
			end)
			SlingView.step(1 / 60, V(100, 3, 62))
			T.expect(SlingView.prompt("toFair").Enabled, "la fête est ouverte")
			SlingView.step(1 / 60, V(116, 3, 62))
			T.expect(not SlingView.prompt("toHill").Enabled, "la colline non")
			local event = { playerId = 1, x = 100, y = 0.1, z = 62, toX = 262, toY = 16, toZ = 60 }
			me.root.Position = V(100, 3, 62)
			SlingView.onEvent(event, me.root)
			T.expect(SlingView.isFlying() and me.humanoid.PlatformStand)
			local steps = 0
			while SlingView.isFlying() and steps < 400 do
				before.fire(1 / 60)
				steps += 1
			end
			T.expect(steps / 60 > 2 and steps / 60 < 3, `{steps / 60} s`)
			local at = me.root.CFrame.Position
			T.expect((at - V(262, 19, 60)).Magnitude < 0.01, tostring(at))
			T.expect(me.root.CFrame.UpVector.Y > 0.999, "debout")
			T.expect(not me.humanoid.PlatformStand)
			T.expectEqual(calls.rides, 1)
			SlingView.onEvent(event, me.root)
			me.humanoid.Health = 0
			before.fire(1 / 60)
			T.expect(not SlingView.isFlying())
		end)
	end)

	T.describe("Ciel des zones", function()
		T.it(
			"la nuit tombe à la fête et le jour revient en ville ; derrière une porte fermée, rien ne change",
			function()
				local loader, _, lighting = world({ newPlayer(1, "Lina", {}) })
				local SkyView = loader:require("src/client/SkyView")
				SkyView.start()
				-- Cette méthode permet de laisser passer six secondes quelque part.
				local function stay(at: any, open)
					local most = 0
					for _ = 1, 360 do
						local was = lighting.ClockTime
						SkyView.step(1 / 60, at, open)
						most = math.max(most, if was then math.abs(lighting.ClockTime - was) else 0)
					end
					return most
				end
				stay(V(0, 3, 0), { downtown = true })
				T.expectNear(lighting.ClockTime, 13.2, 0.01)
				stay(V(320, 19, 0), { downtown = true })
				T.expectNear(lighting.ClockTime, 13.2, 0.01, "fermée")
				local jump = stay(V(320, 19, 0), { downtown = true, fair = true })
				T.expectNear(lighting.ClockTime, 23.9, 0.05)
				T.expect(jump < 0.5, `saut de {jump} h en une image`)
				stay(V(220, 8, 60), { downtown = true, fair = true })
				T.expectNear(lighting.ClockTime, 13.2, 0.05, "la rampe est déjà en ville")
			end
		)
	end)
end
