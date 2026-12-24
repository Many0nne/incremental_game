-- La caméra reste hors du trait des murs : dans son épaisseur, tout l'écran devenait noir, dos à l'immeuble derrière son atelier (#73).
return function(T, Loader)
	local roblox = require("@lune/roblox")
	local Vector3 = roblox.Vector3

	-- Un mur plein dont la face est à z = `face`, touché par une boule de 0,6 de rayon qui avance vers +Z.
	local function wallAt(face: number)
		return function(from, way)
			local distance = (face - 0.6 - from.Z) / way.Unit.Z
			return if distance >= 0 and distance <= way.Magnitude then distance else nil
		end
	end

	local function part(collides: boolean, transparency: number, isBody: boolean?, faded: number?)
		return {
			CanCollide = collides,
			Transparency = transparency,
			LocalTransparencyModifier = faded or 0,
			FindFirstAncestorWhichIsA = function()
				return {
					FindFirstChildOfClass = function()
						return if isBody then {} else nil
					end,
				}
			end,
		}
	end

	T.describe("Caméra et murs", function()
		local CameraGuard = Loader.new({ RunService = {} }):require("src/client/CameraGuard")

		T.it("ne bouge pas la caméra loin des murs", function()
			local at = Vector3.new(0, 10, 134)
			T.expect(CameraGuard.hold(Vector3.new(0, 4, 105), at, {}, wallAt(135)) == at, "elle a bougé")
		end)

		T.it("la ramène hors du trait quand Roblox l'arrête au ras du mur, de face comme de biais", function()
			for _, focus in { Vector3.new(0, 4.5, 105), Vector3.new(20, 4.5, 125) } do
				local held = CameraGuard.hold(focus, Vector3.new(0, 10.6, 135.03), { {} }, wallAt(135))
				T.expect(held.Z <= 134.41, "encore dans le trait : " .. held.Z)
				T.expect(held.Z > 134.3, "ramenée trop loin : " .. held.Z)
			end
		end)

		T.it("ne compte que les murs pleins et visibles, pas les murs invisibles ni les joueurs", function()
			T.expect(CameraGuard.isWall(part(true, 0)), "un immeuble doit compter")
			T.expect(not CameraGuard.isWall(part(true, 1)), "un mur invisible ne doit pas compter")
			T.expect(not CameraGuard.isWall(part(false, 0)), "ce qu'on traverse ne doit pas compter")
			T.expect(not CameraGuard.isWall(part(true, 0, true)), "un joueur ne doit pas compter")
			T.expect(not CameraGuard.isWall(part(true, 0, false, 1)), "une façade effacée ne doit pas compter")
		end)
	end)
end
