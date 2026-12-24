-- Le barrage du quai s'efface quand il cacherait le joueur au fond de The Deep End, et reste plein vu d'en haut (#115).
return function(T, _Loader)
	local roblox = require("@lune/roblox") :: any
	local Client = require("../lib/Client")
	local Sight = require("../lib/Sight")
	local V = roblox.Vector3.new

	local BARRIER = {
		"Quay/Dam",
		"Quay/DamSill",
		"Quay/Buttress",
		"Quay/Basin",
		"deepGround/DamFoot",
		"deepGround/DamRib",
		"downtownGround/DamBank",
	}
	-- Ce qui ne s'efface pas, au bord du barrage : rien de cela ne doit cacher non plus
	local KEPT = { "downtownGround/Ground", "Quay/Plank", "deepGround/Deck" }
	-- La caméra d'origine, puis celle relevée en jeu au comptoir du Wreck Shop : { recul, hauteur au-dessus du sol }
	local CAMERAS = { { Sight.BACK, Sight.UP }, { 31, 22 } }

	T.describe("Barrage vu du fond", function()
		T.it("tout le long du bord sud, plus aucun joueur n'est caché par lui", function()
			local sight, folder, loader = Sight.survey(14)
			local Layout = loader:require("src/shared/Layout")
			local Roofs = loader:require("src/shared/Roofs")
			local solids = {}
			for _, part in folder:GetDescendants() do
				if
					part:IsA("BasePart")
					and part.CanCollide
					and part.Transparency < 0.25
					and part.Parent.Name ~= "Walls"
				then
					table.insert(solids, part)
				end
			end

			-- Cette méthode permet de ramener la caméra devant le premier solide, comme Roblox ; `isFaded` : le barrage effacé ne l'arrête plus.
			local function pop(focus: any, eye: any, isFaded: boolean): any
				local best = 1
				for _, part in solids do
					if isFaded and (part.Name == "DamFoot" or part.Name == "DamBank") then
						continue
					end
					local a, b = part.CFrame:PointToObjectSpace(focus), part.CFrame:PointToObjectSpace(eye)
					local first, last = 0, 1
					for _, axis in { "X", "Y", "Z" } do
						local start, way, half = a[axis], b[axis] - a[axis], part.Size[axis] / 2
						if math.abs(way) < 1e-9 then
							last = if math.abs(start) > half then -1 else last
						else
							local one, two = (-half - start) / way, (half - start) / way
							first, last = math.max(first, math.min(one, two)), math.min(last, math.max(one, two))
						end
					end
					if first <= last and first > 0 and first < best then
						best = first
					end
				end
				return if best < 1 then focus + (eye - focus).Unit * ((eye - focus).Magnitude * best - 0.5) else eye
			end

			-- Cette méthode permet de savoir si le barrage cache le joueur (deux sur trois de ses jambes, son corps, sa tête) ou sa troupe, qui le suit
			-- à quelques studs côté caméra ; `isFaded` : effacé, seul compte ce qui reste.
			local function isHidden(eye: any, x: number, ground: number, z: number, isFaded: boolean?): boolean
				-- Cette méthode permet de savoir si un point est caché, vu de là.
				local function isCovered(at: any): boolean
					for _, name in Sight.between(sight, eye, V(x, ground + 4.5, z), at) do
						if table.find(KEPT, name) or (not isFaded and table.find(BARRIER, name)) then
							return true
						end
					end
					return false
				end
				local count = 0
				for _, up in { 1.2, 3, 4.8 } do
					count += if isCovered(V(x, ground + up, z)) then 1 else 0
				end
				local troop = V(x, Layout.groundAt(x, z + 6) + 1.5, z + 6)
				return count >= 2 or (z + 6 < -198 and isCovered(troop))
			end

			local before, after, total = 0, 0, 0
			for _, camera in CAMERAS do
				for z = -200, -226, -2 do
					for x = -117, 147, 3 do
						local ground = Layout.groundAt(x, z)
						local focus, body = V(x, ground + 4.5, z), V(x, ground + 3, z)
						local far = V(x, ground + camera[2], z + camera[1])
						local eye = pop(focus, far, false)
						total += 1
						before += if isHidden(eye, x, ground, z) then 1 else 0
						if Roofs.isDamAway(eye, body, false) then
							-- Effacé, la caméra reprend sa place : la décision doit tenir
							local free = pop(focus, far, true)
							T.expect(Roofs.isDamAway(free, body, true), `clignote en {x}, {z}`)
							after += if isHidden(free, x, ground, z, true) then 1 else 0
						elseif isHidden(eye, x, ground, z) then
							after += 1
						end
					end
				end
			end
			print(`Barrage, joueurs cachés au bord sud : {before}/{total} avant, {after}/{total} après`)
			T.expect(before > total / 4, `le test ne regarde rien : {before}/{total}`)
			T.expectEqual(after, 0)
		end)

		T.it("du quai, de la jetée ou face à lui depuis la fosse, il reste plein", function()
			local loader = require("../lib/Loader").new()
			local Layout = loader:require("src/shared/Layout")
			local Roofs = loader:require("src/shared/Roofs")
			local spots = {}
			for x = -160, 140, 10 do
				for z = -170, -106, 8 do
					table.insert(spots, { x, z })
				end
			end
			-- La jetée et le seuil sous la vanne
			for z = -196, -172, 4 do
				table.insert(spots, { 8, z })
			end
			for _, spot in spots do
				local x, z = spot[1], spot[2]
				for _, back in { 8, 24.5, 60 } do
					local body = V(x, Layout.floorAt(x, z) + 3, z)
					T.expect(not Roofs.isDamAway(body + V(0, back * 0.6, back), body, true), `effacé en {x}, {z}`)
				end
			end
			for x = -160, 140, 10 do
				-- Au fond, tourné vers le sud : la caméra est au nord du joueur
				T.expect(not Roofs.isDamAway(V(x, 4, -235), V(x, -9, -210), true), `effacé de face en {x}`)
			end
		end)

		T.it("ses pièces sont relevées chez le joueur, avec celles du serveur et leurs traits", function()
			local client, workspace = Client.world({ Client.newPlayer(1, "Lina", {}) })
			client:require("src/shared/Zones").BY_ID.deep.need = 14
			local QuayView = client:require("src/client/QuayView")
			QuayView.start()
			local function fake(parent: any, class: string, name: string)
				local item = roblox.Instance.new(class)
				item.Name = name
				item.Parent = parent
				return item
			end
			local world = fake(workspace, "Folder", "World")
			local ground = fake(world, "Model", "deepGround")
			for _, name in { "DamFoot", "DamFootLine", "DamRib", "DamBank", "Sand" } do
				fake(ground, "Part", name)
			end
			fake(fake(world, "Model", "SluiceNumber"), "Part", "SignBoard")
			local found = {}
			for _, item in QuayView.dam() do
				found[item.Name] = true
			end
			for _, name in
				{
					"Dam",
					"DamLine",
					"DamSill",
					"Buttress",
					"Basin",
					"DamFoot",
					"DamFootLine",
					"DamRib",
					"DamBank",
					"SignBoard",
				}
			do
				T.expect(found[name], `{name} manque`)
			end
			T.expect(not found.Sand and not found.Plank and not found.Rope, "pris en trop")
		end)
	end)
end
