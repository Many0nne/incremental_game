-- La vidéo de présentation (tools/video) : la caméra ne saute pas, chaque plan est jouable dans le vrai jeu, et l'opérateur rend l'écran comme il l'a trouvé.
return function(T, Loader)
	local roblox = require("@lune/roblox")
	local Vector3 = roblox.Vector3

	local loader = Loader.new({})
	local Camera = loader:require("tools/video/camera")
	local Plans = loader:require("tools/video/plans")
	local Layout = loader:require("src/shared/Layout")
	local Balance = loader:require("src/shared/Balance")

	T.describe("Vidéo > caméra", function()
		T.it("part et arrive à l'arrêt, sans angle aux clés du milieu", function()
			local keys = { { 0, 0 }, { 1, 10 }, { 3, 4 } }
			T.expectNear(Camera.curve(keys, -1), 0)
			T.expectNear(Camera.curve(keys, 1), 10)
			T.expectNear(Camera.curve(keys, 9), 4)
			T.expect(math.abs(Camera.curve(keys, 0.01)) < 0.02, "elle démarre d'un coup")
			local before = Camera.curve(keys, 1) - Camera.curve(keys, 0.999)
			local after = Camera.curve(keys, 1.001) - Camera.curve(keys, 1)
			T.expectNear(before, after, 1e-4, "élan perdu à la clé")
		end)

		T.it("suit un acteur sans le dépasser, pareil à 30 et à 120 images par seconde", function()
			local ends = {}
			for _, rate in { 30, 120 } do
				local state, goal = {}, Vector3.new(10, 0, 0)
				Camera.follow(state, Vector3.new(0, 0, 0), 1 / rate, 0.4)
				for _ = 1, rate do
					local at = Camera.follow(state, goal, 1 / rate, 0.4)
					T.expect(at.X <= 10.001, `dépassé : {at.X}`)
				end
				table.insert(ends, state.at.X)
			end
			T.expectNear(ends[1], ends[2], 0.02)
			T.expect(ends[1] > 9.5, `trop en retard : {ends[1]}`)
		end)

		T.it("attend le signal du jeu, puis finit à l'heure", function()
			local plan = { seconds = 2, speed = 0.5, before = 0.2 }
			T.expectNear(Camera.clock(plan, -1), 0)
			T.expectNear(Camera.clock(plan, 0.8), 1)
		end)
	end)

	T.describe("Vidéo > plans", function()
		T.it("tient dans la minute de Roblox, coupée sur les temps de la musique", function()
			local total = 0
			for _, plan in Plans do
				-- Une seule coupe entre deux temps, l'entrée du 04 : le crâne du 03 a besoin de 0,3 s de plus
				local gap = math.abs(total - math.round(total * 2) / 2)
				T.expect(gap < 1e-6 or plan.id == "04", `{plan.id} commence entre deux temps, à {total} s`)
				total += plan.seconds
			end
			T.expect(total <= 60, `{total} s, seconde fin comprise`)
			local main = 0
			for _, plan in Plans do
				main += if plan.later then 0 else plan.seconds
			end
			T.expect(main <= 38, `{main} s : 38 au plus`)
		end)

		T.it("garde la caméra au-dessus du sol, et ne saute pas d'une image à l'autre", function()
			for _, plan in Plans do
				local last
				for step = 0, 60 do
					local time = Camera.length(plan) * step / 60
					local eye, look, fov = Camera.frame(plan, time, Vector3.new(0, 0, 0))
					local ground = if plan.on or plan.free then 0 else Layout.groundAt(eye.X, eye.Z)
					T.expect(eye.Y > ground + 0.5, `{plan.id} : sous le sol à {time} s`)
					T.expect((look - eye).Magnitude > 3, `{plan.id} : trop près`)
					T.expect(fov >= 10 and fov <= 70, `{plan.id} : focale {fov}`)
					T.expect(not last or (eye - last).Magnitude < 3, `{plan.id} : la caméra saute`)
					last = eye
				end
			end
		end)

		T.it("ne fait courir le joueur qu'à une allure du jeu", function()
			local most = Balance.walk * (1 + Balance.shoes[#Balance.shoes].gain) + 0.01
			for _, plan in Plans do
				-- Lancé par la rampe, il va plus vite qu'à pied (shared/Boost)
				for index = 2, if plan.id == "19" then 0 else #plan.walk do
					local a, b = plan.walk[index - 1], plan.walk[index]
					local speed = math.sqrt((b[2] - a[2]) ^ 2 + (b[3] - a[3]) ^ 2) / (b[1] - a[1])
					T.expect(speed <= most, `{plan.id} : {speed} studs par seconde`)
				end
			end
		end)

		T.it("laisse à la gomme la place de surgir : jamais à moins de 16 studs du joueur", function()
			for _, plan in Plans do
				if plan.lair then
					local x, z = Camera.walk(plan.walk, 0)
					local far = math.sqrt((x - plan.lair[1]) ^ 2 + (z - plan.lair[2]) ^ 2)
					T.expect(far >= Balance.monsters.away, `{plan.id} : {far} studs`)
					T.expect(far <= Balance.monsters.sight, `{plan.id} : trop loin pour qu'elle le voie, {far} studs`)
				end
			end
		end)

		T.it(
			"garde dans l'image resserrée du plan 14 le dragon, là où le jeu le posera, et la troupe qui suit le joueur",
			function()
				local Framing = loader:require("src/shared/Framing")
				for _, plan in Plans do
					if plan.id == "14" then
						local eye, look, fov = Camera.frame(plan, 0.36)
						local back = (eye - look).Unit
						local right = Vector3.new(0, 1, 0):Cross(back).Unit
						local x, z = Camera.walk(plan.walk, 0)
						local lens = roblox.CFrame.fromMatrix(eye, right, back:Cross(right), back)
						local view = Framing.view(lens, fov, 16 / 9, Vector3.new(x, 3, z))
						local at = Framing.stage(view, Vector3.new(Layout.BIG.x, 0.4, Layout.BIG.z), 15, 5) - eye
						local across = at:Dot(right) / (at:Dot(-back) * view.tangent * 16 / 9)
						-- Une moitié du dragon fait 0,27 de l'image, resserrée 1,5 fois : 0,67 en est le bord
						T.expect(math.abs(across) < 0.35, `à {across} du milieu (1 : le bord)`)
						for _, index in { 1, 3 } do
							local spotX, spotZ = Layout.followSpot(index, x, z)
							local spot = Vector3.new(spotX, 2, spotZ) - eye
							local side = spot:Dot(right) / (spot:Dot(-back) * view.tangent * 16 / 9)
							T.expect(math.abs(side) < 1 / plan.punch, `gribouillis {index} hors champ : {side}`)
						end
					end
				end
			end
		)

		T.it("montre le versement entier : hors du rond au départ, la cuve crache avant la coupe", function()
			local Wallet = loader:require("src/server/Wallet")
			for _, plan in Plans do
				if plan.id == "15b" then
					local shop, order, crew = Layout.WORKSHOPS[3], plan.bench[2], plan.bench[1]
					T.expect(not Layout.inside(shop, Camera.walk(plan.walk, 0)), "il verse déjà")
					T.expect(Layout.inside(shop, Camera.walk(plan.walk, 0.35)), "il n'arrive pas au rond")
					local wallet = Wallet.new()
					wallet.PotTier = order.pot
					local seconds = order.ink / Wallet.flow(wallet, crew.slots)
					T.expect(seconds > 0.8 and seconds < 1.25, `{seconds} s`)
				end
			end
		end)

		T.it("reprend au plan 13 le cadre exact où finit le 07", function()
			local by = {}
			for _, plan in Plans do
				by[plan.id] = plan
			end
			local eye7, look7 = Camera.frame(by["07"], 1.5)
			local eye13, look13 = Camera.frame(by["13"], 0)
			local eyeA, eyeB = Camera.frame(by["13"], 1), Camera.frame(by["13c"], 0)
			T.expect((eyeA - eyeB).Magnitude < 1e-3, "le gros plan a fait bouger le cadre")
			T.expect((eye7 - eye13).Magnitude < 1e-3 and (look7 - look13).Magnitude < 1e-3, "le cadre a bougé")
		end)

		T.it("ne montre la cité du ciel, fermée aux joueurs, que dans la seconde fin", function()
			for _, plan in Plans do
				for _, order in plan.bench do
					T.expect(
						plan.later or not (order.city or order.grumble),
						`{plan.id} : la cité dans la vidéo principale`
					)
				end
			end
		end)
	end)

	T.describe("Vidéo > opérateur", function()
		-- Cette méthode permet de monter une fausse partie Studio, juste assez pour l'opérateur ; renvoie de quoi la faire avancer.
		local function studio()
			local attributes, watchers, bound, born = {}, {}, nil, {}
			local function node(name: string, class: string, extra: any?)
				local own: any = extra or {}
				own.Name, own.kids = name, own.kids or {}
				own.IsA = function(_, wanted)
					return wanted == class
				end
				own.GetChildren = function()
					return own.kids
				end
				own.WaitForChild = function(_, child)
					return own[child]
				end
				return own
			end
			local folder = node("Puffs", "Folder", {
				ChildAdded = {
					Connect = function(_, heard)
						born.puff = heard
						return {
							Disconnect = function()
								born.puff = nil
							end,
						}
					end,
				},
			})
			local hud = node("Hud", "ScreenGui", { Enabled = true })
			local hidden = node("Shop", "ScreenGui", { Enabled = false })
			local gui = node("PlayerGui", "Folder", { kids = { hud, hidden } })
			local camera = { ViewportSize = { X = 1920, Y = 1080 }, FieldOfView = 70, CameraType = "?" }
			local walked = {}
			local counter = node("InkCount", "SurfaceGui", { Enabled = true })
			local character = {
				PrimaryPart = { Position = Vector3.new(0, 3, 0) },
				FindFirstChild = function(_, name)
					return if name == "InkCount" then node(name, "Part", { kids = { counter } }) else nil
				end,
				PivotTo = function(self, to)
					self.PrimaryPart.Position = to.Position
				end,
				FindFirstChildOfClass = function()
					return {
						MoveTo = function(_, to)
							table.insert(walked, to)
						end,
					}
				end,
			}
			local workspace_ = {
				CurrentCamera = camera,
				SetAttribute = function(_, name, value)
					attributes[name] = value
					if watchers[name] then
						watchers[name]()
					end
				end,
				GetAttribute = function(_, name)
					return attributes[name]
				end,
				GetAttributeChangedSignal = function(_, name)
					return {
						Connect = function(_, heard)
							watchers[name] = heard
						end,
					}
				end,
				ChildAdded = {
					Connect = function(_, heard)
						born.any = heard
						return { Disconnect = function() end }
					end,
				},
				FindFirstChild = function(_, name)
					return if name == "Puffs" then folder else nil
				end,
			}
			local own = Loader.new({
				Players = {
					LocalPlayer = {
						PlayerGui = gui,
						Character = character,
						GetAttribute = function()
							return 1
						end,
						WaitForChild = function()
							return gui
						end,
					},
				},
				RunService = {
					BindToRenderStep = function(_, _, _, step)
						bound = step
					end,
				},
				StarterGui = { SetCore = function() end },
				UserInputService = {},
				HttpService = {},
				ReplicatedStorage = {},
			}, {
				workspace = workspace_,
				UDim2 = (roblox :: any).UDim2,
				Instance = {
					new = function(class)
						return node(class, class)
					end,
				},
			})
			own:require("tools/video/tournage")
			return {
				camera = camera,
				hud = hud,
				hidden = hidden,
				counter = counter,
				walked = walked,
				born = born,
				order = function(plan: string)
					workspace_:SetAttribute("Film", plan)
				end,
				says = function(): string
					return attributes.FilmSays
				end,
				run = function(seconds: number, rate: number?)
					for _ = 1, math.round(seconds * (rate or 60)) do
						(bound :: any)(1 / (rate or 60))
					end
				end,
				custom = own.Enum.CameraType.Custom,
				scriptable = own.Enum.CameraType.Scriptable,
			}
		end

		T.it("filme un plan, puis rend la caméra et l'interface comme il les a trouvées", function()
			local set = studio()
			set.order("05")
			T.expect(not set.hud.Enabled, "interface encore là")
			set.run(1.5)
			T.expectEqual(set.camera.CameraType, set.scriptable)
			T.expect(set.camera.FieldOfView < 50, "la focale du plan n'est pas posée")
			T.expect(not set.counter.Enabled, "le compte d'encre des pots se voit")
			set.run(4)
			T.expect(string.find(set.says(), "bonne", 1, true), set.says())
			T.expectEqual(set.camera.CameraType, set.custom)
			T.expectEqual(set.camera.FieldOfView, 70)
			T.expect(set.hud.Enabled and not set.hidden.Enabled, "interface mal rendue")
			T.expect(set.counter.Enabled, "compte d'encre pas rendu")
		end)

		T.it("dit « à refaire » d'une prise lente, ou qui s'arrête un instant", function()
			local slow = studio()
			slow.order("05")
			slow.run(6, 24)
			T.expect(string.find(slow.says(), "à refaire", 1, true), slow.says())
			local stuck = studio()
			stuck.order("05")
			stuck.run(1.5)
			stuck.run(0.3, 1 / 0.3)
			stuck.run(4)
			T.expect(string.find(stuck.says(), "à refaire", 1, true), stuck.says())
			T.expect(string.find(stuck.says(), "pire image 300 ms", 1, true), stuck.says())
		end)

		T.it("attend que le jeu lève le dessin, et note à quel instant", function()
			local set = studio()
			set.order("14")
			set.run(3)
			T.expect(not string.find(set.says(), "bonne", 1, true), "fini avant le signal")
			local function puff(name: string)
				set.born.puff({
					GetDescendants = function()
						return { { Name = name } }
					end,
				})
			end
			puff("page/chat_rempli")
			T.expect(not string.find(set.says(), "signal", 1, true), "un petit dessin a donné le signal")
			puff("dragon/dragon_zone_01")
			set.run(4)
			T.expect(string.find(set.says(), "signal 2.8", 1, true), set.says())
			T.expect(set.born.puff == nil, "il écoute encore")
		end)

		T.it("glisse un plan d'atelier jusqu'à celui du joueur, et n'écoute que le grand crayon", function()
			local set = studio()
			set.order("01")
			set.run(1)
			-- Atelier 1 : à 60 studs à l'ouest de celui pour lequel le plan est écrit
			T.expect(math.abs(set.camera.CFrame.X - (16 - 60)) < 1, `caméra en {set.camera.CFrame.X}`)
			set.born.any({ Name = "Part" })
			T.expect(not string.find(set.says(), "signal", 1, true), "il a pris n'importe quoi pour le crayon")
			set.born.any({ Name = "GiantPencil" })
			T.expect(string.find(set.says(), "signal", 1, true), set.says())
		end)

		T.it("abandonne une prise dont le signal ne vient pas, et un plan inconnu", function()
			local set = studio()
			set.order("14")
			set.run(27)
			T.expect(string.find(set.says(), "abandonnée", 1, true), set.says())
			T.expectEqual(set.camera.CameraType, set.custom)
			set.order("99")
			T.expect(string.find(set.says(), "inconnu", 1, true), set.says())
		end)
	end)
end
