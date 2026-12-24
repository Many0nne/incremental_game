-- Le même monde, The Deep End ouverte : tout ce que World.spec exige des autres zones, exigé d'elle avant l'heure. Le jour où son chiffre passe à 14
-- (Zones), World.spec la juge lui-même : ne garder alors que ce qui n'est vrai que de la fosse.
return function(T, Loader)
	require("./World.spec")(T, Loader, 14)

	T.describe("La fosse", function()
		local Built = require("../lib/Built")
		local Walk = require("../lib/Walk")
		local loader, folder = Built.world(14)
		local Layout = loader:require("src/shared/Layout")
		local Art = loader:require("src/shared/Art")
		local Sluice = loader:require("src/shared/Sluice")
		local Zones = loader:require("src/shared/Zones")
		loader:require("src/shared/Fields")

		T.it("on va dans ses quatre coins, et jamais derrière une paroi, le barrage ou la baleine", function()
			local pit = Layout.ZONES.deep
			-- Un peu plus large que la fosse et sa jetée, pour voir ce qui en déborde
			local area = { minX = -170, maxX = 174, minZ = -350, maxZ = -172 }
			local map = Walk.survey(Built.solids(folder), area, Zones.walls(), Layout.groundAt)
			local start = Walk.cellAt(map, 8, -175)
			local there, back = Walk.flood(map, { start }, false, {}), Walk.flood(map, { start }, true, {})
			for _, corner in { { -117, -201 }, { -117, -332 }, { 34, -332 }, { 147, -201 }, { 147, -298 } } do
				local cell = Walk.cellAt(map, corner[1], corner[2])
				T.expect(there[cell] and back[cell], `coin en {corner[1]}, {corner[2]}`)
			end
			for cell in there do
				local x, z = Walk.place(map, cell)
				T.expect(back[cell], `coincé en {x}, {z}`)
				if z < -190 then
					T.expect(x > pit.minX and x < pit.maxX and z > pit.minZ, `hors de la fosse en {x}, {z}`)
					T.expect(x < 37 or z > -301, `derrière la baleine en {x}, {z}`)
					T.expect(z < -198 or math.abs(x - Layout.SLUICE.x) < 8, `dans le barrage en {x}, {z}`)
				end
			end
		end)

		T.it(
			"du haut de la rampe, le conteneur couché ne montre pas un coin seul : le barrage le cache en entier",
			function()
				local roblox, Sight = require("@lune/roblox") :: any, require("../lib/Sight")
				-- Le haut du barrage et son bord côté mer (client/QuayView), trait compris
				local top, edge = Layout.SLUICE.y - 0.8 + 0.3, Layout.SLUICE.z - 2.3
				local seen = 0
				for _, part in folder:GetDescendants() do
					if not part:IsA("BasePart") or part.Name ~= "Container" or part.Parent.Name ~= "Relic" then
						continue
					end
					seen += 1
					for _, x in { -1, 1 } do
						for _, y in { -1, 1 } do
							for _, z in { -1, 1 } do
								local half = part.Size / 2
								local corner = part.CFrame * roblox.Vector3.new(x * half.X, y * half.Y, z * half.Z)
								for from = -200, -188 do
									local eyeY, eyeZ = Layout.groundAt(8, from) + Sight.UP, from + Sight.BACK
									local line = eyeY - (eyeY - top) * (eyeZ - corner.Z) / (eyeZ - edge)
									T.expect(corner.Y < line, `joueur à z {from} : il dépasse de {corner.Y - line}`)
								end
							end
						end
					end
				end
				T.expectEqual(seen, 1)
			end
		)

		T.it(
			"sur les chemins du fond, aucune algue ni corail ne cache le joueur à sa caméra, où qu'elle regarde",
			function()
				local V, Sight = (require("@lune/roblox") :: any).Vector3.new, require("../lib/Sight")
				local sight = Sight.survey(14)
				local plants = {}
				for _, piece in sight.pieces do
					if piece.name == "abysses/algue" or piece.name == "abysses/corail" then
						piece.name = `{piece.name} en {math.round(piece.x)}, {math.round(piece.z)}`
						table.insert(plants, piece)
					end
				end
				T.expect(#plants > 10, "le test ne regarde rien")
				sight.pieces = plants
				-- La rampe et les chemins (server/World/Deep, buildFloor) : { x de ... à, z de ... à }
				local paths = {
					{ 0, 16, -240, -205 },
					{ -75, 14, -236.5, -229 },
					{ -75, -65, -229, -221 },
					{ 2, 14, -262, -236.5 },
					{ 14, 44, -262, -252 },
				}
				for _, path in paths do
					for x = path[1] + 1, path[2] - 1, 3 do
						for z = path[3] + 1, path[4] - 1, 3 do
							local ground = Layout.groundAt(x, z)
							for turn = 0, 15 do
								local angle = turn / 16 * math.pi * 2
								local eye = V(
									x + math.sin(angle) * Sight.BACK,
									ground + Sight.UP,
									z + math.cos(angle) * Sight.BACK
								)
								local hidden = {}
								-- Ses jambes, son corps, sa tête : en cacher un seul se tolère
								for _, up in { 1.2, 3, 4.8 } do
									for _, name in
										Sight.between(sight, eye, V(x, ground + 4.5, z), V(x, ground + up, z))
									do
										hidden[name] = (hidden[name] or 0) + 1
										T.expect(
											hidden[name] < 2,
											`{name} cache un joueur en {x}, {z}, tourné de {turn * 22.5}°`
										)
									end
								end
							end
						end
					end
				end
			end
		)

		T.it("tant qu'elle est fermée, la mer recouvre tout, sauf la baleine et l'enseigne de l'épave", function()
			for _, part in folder:FindFirstChild("deepDecor"):GetDescendants() do
				if not part:IsA("BasePart") or part.Transparency >= 1 and part.Name ~= "Card" then
					continue
				end
				local isShop = part:FindFirstAncestor("Shop_wreck") ~= nil
					and (part.Name == "Card" or part.Name == "Sign")
				-- Une image : son dessin, sans la marge vide du haut
				local image = part.Name == "Card" and part:FindFirstChildOfClass("Decal")
				local empty = if image then Art.box(image.Name).y * part.Size.Y else 0
				local up = part.CFrame:VectorToObjectSpace(require("@lune/roblox").Vector3.yAxis)
				local half = math.abs(up.X) * part.Size.X + math.abs(up.Y) * part.Size.Y + math.abs(up.Z) * part.Size.Z
				local top = part.CFrame.Y + half / 2 - empty
				T.expect(isShop or top < Sluice.SEA.y, `{part.Parent.Name}/{part.Name} dépasse de l'eau : {top}`)
			end
		end)
	end)
end
