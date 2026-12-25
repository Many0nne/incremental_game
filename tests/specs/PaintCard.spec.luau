-- Une image qui prend sa couleur de bas en haut (client/PaintCard), et le recadrage d'une image (Paper.crop).
local roblox = require("@lune/roblox")

local Client = require("../lib/Client")

return function(T, _Loader)
	-- Cette méthode permet de préparer un monde où dresser une carte.
	local function setup()
		local loader, workspace = Client.world({ Client.newPlayer(1, "Moi", {}) })
		return loader:require("src/client/PaintCard"), loader:require("src/shared/Paper"), workspace, loader
	end

	-- Cette méthode permet de relire ce que montre une moitié : son bas et son haut en studs, et la part de l'image, du haut (0) au bas (1).
	local function read(half)
		local part = half.part
		return {
			low = part.CFrame.Position.Y - part.Size.Y / 2,
			high = part.CFrame.Position.Y + part.Size.Y / 2,
			from = half.print.UVOffset.Y,
			to = half.print.UVOffset.Y + half.print.UVScale.Y,
		}
	end

	T.describe("Une image qui se colore", function()
		T.it("la couleur en bas, le trait au-dessus, bord à bord, chacun à sa place dans l'image", function()
			local PaintCard, _, workspace = setup()
			local card = PaintCard.new(workspace, "cite/moulin", 16, 12)
			local middle = roblox.CFrame.new(0, 100, 0)
			for _, shown in { 0.1, 0.35, 0.8 } do
				PaintCard.set(card, middle, shown)
				local fill, line = read(card.halves[1]), read(card.halves[2])
				T.expectNear(fill.high, line.low, 1e-3, "un vide, ou deux images l'une sur l'autre")
				T.expectNear(fill.low, 100 - card.height / 2, 1e-3)
				T.expectNear(line.high, 100 + card.height / 2, 1e-3)
				for _, own in { fill, line } do
					T.expectNear(own.from, (line.high - own.high) / card.height, 1e-4)
					T.expectNear(own.to, (line.high - own.low) / card.height, 1e-4)
				end
			end
		end)

		T.it("vide ou plein, une seule image, entière ; la couleur ne monte que sur le dessin", function()
			local PaintCard, _, workspace = setup()
			local card = PaintCard.new(workspace, "cite/moulin", 16)
			PaintCard.set(card, roblox.CFrame.new(), 0)
			T.expect(card.halves[1].part.Parent == nil and card.halves[2].part.Parent ~= nil, "au trait")
			PaintCard.set(card, roblox.CFrame.new(), 1)
			T.expect(card.halves[1].part.Parent ~= nil and card.halves[2].part.Parent == nil, "en couleur")
			T.expectNear(card.halves[1].part.Size.Y, card.height, 1e-3)
			PaintCard.set(card, roblox.CFrame.new(), 0.01)
			T.expect(card.halves[1].part.Size.Y > card.low * card.height, "le premier coup de pinceau se voit")
		end)
	end)

	T.describe("Un morceau d'image", function()
		T.it("retourné, il lit les mêmes pixels de droite à gauche ; répété, autant de fois", function()
			local _, Paper = setup()
			local print = roblox.Instance.new("Decal") :: any
			-- Cette méthode permet de lire le pixel montré à la part (u, v) de la face.
			local function pixel(u: number, v: number): (number, number)
				return (print.UVOffset.X + u * print.UVScale.X) * 1024, (print.UVOffset.Y + v * print.UVScale.Y) * 568
			end
			Paper.crop(print, "chateau/visage", { 400, 0, 400, 397 })
			T.expectNear(pixel(0, 0), 400, 0.01)
			T.expectNear(pixel(1, 0), 800, 0.01)
			T.expectNear(select(2, pixel(0, 1)), 397, 0.01)
			Paper.crop(print, "chateau/visage", { 400, 0, 400, 397 }, true)
			T.expectNear(pixel(0, 0), 800, 0.01)
			T.expectNear(pixel(1, 0), 400, 0.01)
			Paper.crop(print, "chateau/visage", { 0, 404, 1024, 76 }, false, 3)
			T.expectNear(pixel(1, 0), 3072, 0.01)
		end)
	end)
end
