-- Monter au château et en redescendre, à l'écran (client/LiftView) : on change de lieu sous le nuage seulement, la caméra ne voit jamais un autre château que le
-- bon, et les autres joueurs ne voient pas le voyageur traverser le ciel.
local roblox = require("@lune/roblox")

local Client = require("../lib/Client")

local STEP = 1 / 60

return function(T, _Loader)
	local V = roblox.Vector3.new

	-- Cette méthode permet de lancer deux joueurs dans la cité, le nôtre d'abord ; `fly` fait partir l'un d'eux, `run` fait vivre le jeu, image par image.
	local function setup()
		local attributes = { City = "bean=3:0,castle=2:0", Zones = "downtown,sky" }
		local ours, other = Client.newPlayer(1, "Moi", attributes), Client.newPlayer(2, "Autre", attributes)
		-- Le corps de l'autre : une pièce, et le compte de ses pots
		local function newItem(class: string, own)
			function own.IsA(_, name: string): boolean
				return name == class
			end
			return own
		end
		local skin = newItem("BasePart", { LocalTransparencyModifier = 0 })
		local gui = newItem("LayerCollector", { Enabled = true })
		function other.Character.GetDescendants()
			return { skin, gui }
		end
		local loader, workspace, _, _, before = Client.world({ ours, other })
		loader:require("src/shared/Sky").install()
		local veil = { part = 0, isReady = false }
		loader.cache["src/client/VeilView.luau"] = {
			show = function(part: number)
				veil.part = part
			end,
			clear = function()
				veil.part = 0
			end,
			ready = function(isSoon: boolean)
				veil.isReady = isSoon
			end,
		}
		loader.cache["src/client/PaperPlane.luau"] = {
			new = function()
				return {}
			end,
			settle = function() end,
			step = function() end,
			isGuiding = function()
				return false
			end,
		}
		loader.cache["src/client/ZoneView.luau"] = {
			open = function()
				return { sky = true }
			end,
		}
		loader.cache["src/client/WakeView.luau"] = {
			isDue = false,
			isOn = function()
				return false
			end,
		}
		loader.cache["src/client/RoofView.luau"] = { watch = function() end }
		local kit = {
			loader = loader,
			workspace = workspace,
			ours = ours,
			other = other,
			skin = skin,
			gui = gui,
			veil = veil,
			view = loader:require("src/client/LiftView"),
			crowd = loader:require("src/client/CrowdView"),
			Lift = loader:require("src/shared/Lift"),
			Loft = loader:require("src/shared/Loft"),
			Layout = loader:require("src/shared/Layout"),
		}
		kit.view.start(function() end)

		-- Cette méthode permet de faire partir un joueur, comme le serveur l'annonce.
		function kit.fly(who, way: string)
			local spot, to = kit.Lift.spot(way), kit.Lift.landing(way, 2)
			local floor = kit.Layout.floorAt(spot.x, spot.z)
			who.root.Position = V(spot.x, floor + 3, spot.z)
			kit.view.onLift({
				playerId = who.UserId,
				way = way,
				x = spot.x,
				y = floor,
				z = spot.z,
				toX = to.X,
				toY = to.Y,
				toZ = to.Z,
				seconds = kit.Lift.SECONDS,
			})
			return V(spot.x, floor + 3, spot.z), to + V(0, 3, 0)
		end

		-- Cette méthode permet de vivre une image : la physique, puis la caméra de Roblox, à 30 studs de notre joueur, puis l'écran.
		function kit.run()
			before.fire(STEP)
			local root, camera = ours.root, workspace.CurrentCamera
			if root.CFrame then
				root.Position = root.CFrame.Position
			end
			camera.Focus = roblox.CFrame.new(root.Position)
			camera.CFrame = camera.CFrame.Rotation + (root.Position - camera.CFrame.LookVector * 30)
			kit.view.step(STEP, root.Position)
			kit.crowd.step(STEP)
		end
		return kit
	end

	T.describe("Notre vol", function()
		T.it("on change de lieu sous le blanc, la caméra avec lui, sans autre saut", function()
			local kit = setup()
			for _, way in { "up", "down" } do
				local _, to = kit.fly(kit.ours, way)
				kit.workspace.CurrentCamera.CFrame = roblox.CFrame.new(0, 90, -480)
				kit.run()
				local lastAt, lastLook = kit.ours.root.Position, kit.workspace.CurrentCamera.CFrame.LookVector
				local crossed = 0
				for _ = 1, math.ceil(kit.Lift.SECONDS / STEP) + 2 do
					kit.run()
					local camera = kit.workspace.CurrentCamera.CFrame
					local isJump = (kit.ours.root.Position - lastAt).Magnitude > 5
						or camera.LookVector:Dot(lastLook) < 0.98
					if isJump then
						crossed += 1
						T.expectNear(kit.veil.part, 1, 1e-6)
					end
					if kit.veil.part < 1 then
						-- La cité quand il y est, la ville sinon
						local isUpThere = kit.ours.root.Position.Z < -400
						T.expectEqual(kit.Loft.isAloft(camera.Position), isUpThere, `{way} : {camera.Position}`)
					end
					lastAt, lastLook = kit.ours.root.Position, camera.LookVector
				end
				T.expectEqual(crossed, 1, way)
				T.expectNear((kit.ours.root.Position - to).Magnitude, 0, 1e-2)
				T.expect(not kit.view.isFlying())
				T.expectEqual(kit.veil.part, 0)
				T.expect(
					kit.workspace.CurrentCamera.CFrame.LookVector.Z < -0.9,
					`{way} : il arrive tourné vers {kit.workspace.CurrentCamera.CFrame.LookVector}`
				)
			end
		end)

		T.it("la feuille est sous lui, celle du bas est partie, et une autre la remplace", function()
			local kit = setup()
			kit.workspace.CurrentCamera.CFrame = roblox.CFrame.new(82, 20, 70)
			kit.run()
			local pad = kit.workspace.Lifts.Lift_up
			T.expect(pad:FindFirstChild("Leaf") ~= nil)
			-- Sur le disque, les images du nuage sont déjà là ; ailleurs, elles ne coûtent rien
			T.expect(not kit.veil.isReady)
			local spot = kit.Lift.spot("up")
			kit.ours.root.CFrame = nil
			kit.ours.root.Position = V(spot.x, 3, spot.z)
			kit.run()
			T.expect(kit.veil.isReady)
			kit.fly(kit.ours, "up")
			for _ = 1, 40 do
				kit.run()
				local leaf = kit.workspace.Lifts:FindFirstChild("Leaf")
				T.expect((leaf.CFrame.Position - kit.ours.root.Position).Magnitude < 3.5)
				T.expectEqual(pad:FindFirstChild("Leaf"), nil)
			end
			for _ = 1, 160 do
				kit.run()
			end
			T.expectEqual(kit.workspace.Lifts:FindFirstChild("Leaf"), nil)
			T.expect(pad:FindFirstChild("Leaf") ~= nil)
			-- KO en plein vol : elle ne reste pas sous le corps
			kit.fly(kit.ours, "up")
			kit.run()
			kit.view.cancel()
			kit.run()
			T.expectEqual(kit.workspace.Lifts:FindFirstChild("Leaf"), nil)
			T.expect(not kit.view.isFlying())
		end)
	end)

	T.describe("Le vol d'un autre", function()
		T.it("KO en montant, il n'a plus de feuille sous lui, et celle du bas est revenue", function()
			local kit = setup()
			kit.workspace.CurrentCamera.CFrame = roblox.CFrame.new(82, 20, 70)
			kit.other.set("Health", 100)
			local from, to = kit.fly(kit.other, "up")
			for index = 1, 40 do
				kit.other.root.Position = kit.Lift.at("up", from, to, index * STEP / kit.Lift.SECONDS)
				kit.run()
			end
			local pad = kit.workspace.Lifts.Lift_up
			T.expect(kit.workspace.Lifts:FindFirstChild("Leaf") ~= nil)
			T.expectEqual(pad:FindFirstChild("Leaf"), nil)
			-- Ce que le serveur publie à tous, la même image que son KO
			kit.other.set("Health", 0)
			kit.run()
			T.expectEqual(kit.workspace.Lifts:FindFirstChild("Leaf"), nil, "elle le suit encore")
			T.expect(pad:FindFirstChild("Leaf") ~= nil, "celle du bas manque")
		end)

		T.it("il disparaît dans le nuage et surgit de l'autre, même vu avec du retard", function()
			local kit = setup()
			-- De là-haut, on voit tout : la ville en dessous, et l'île
			kit.ours.root.Position = V(12, 83, -518)
			kit.workspace.CurrentCamera.CFrame = roblox.CFrame.new(12, 90, -488)
			for _, way in { "up", "down" } do
				-- `slow` : sur son appareil, les secondes durent plus longtemps
				for late, slow in { [0] = 1, [0.15] = 1, [0.4] = 1, [0.3] = 2.2 } do
					local from, to = kit.fly(kit.other, way)
					local seen, hidden = 0, 0
					for index = 1, math.ceil((kit.Lift.SECONDS * slow + late) / STEP) do
						local t = math.clamp((index * STEP - late) / kit.Lift.SECONDS / slow, 0, 1)
						local at = kit.Lift.at(way, from, to, t)
						local before = kit.Lift.at(way, from, to, math.max(t - 0.05, 0))
						-- Chez nous, son corps glisse d'une place à l'autre
						kit.other.root.Position = if t >= kit.Lift.CUT and t < kit.Lift.CUT + 0.05
							then before:Lerp(at, (t - kit.Lift.CUT) / 0.05)
							else at
						kit.run()
						local where = kit.other.root.Position
						local isBetween = where.Z < 15 and where.Z > -450
						if kit.skin.LocalTransparencyModifier == 1 then
							hidden += 1
							T.expect(not kit.gui.Enabled)
						else
							seen += 1
							T.expect(not isBetween, `{way}, {late} s de retard : vu en {where}`)
						end
					end
					T.expect(seen > 120 and hidden > 0, `{way} : vu {seen} images, caché {hidden}`)
					T.expectEqual(kit.skin.LocalTransparencyModifier, 0)
					T.expect(kit.gui.Enabled)
					for _ = 1, 90 do
						kit.run()
					end
				end
			end
		end)
	end)
end
