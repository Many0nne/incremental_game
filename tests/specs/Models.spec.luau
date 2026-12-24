-- Les articles portés et exposés : la baignoire (PotModel) et l'aérographe (BrushModel) du Wreck Shop, face à ceux d'avant.
return function(T)
	local Stage = require("../lib/Stage")
	local stage: any = Stage.new({}, 1280, 720, {})
	local BrushModel = stage.loader:require("src/shared/Models/BrushModel")
	local PotModel = stage.loader:require("src/shared/Models/PotModel")
	local Balance = stage.loader:require("src/shared/Balance")

	-- Cette méthode permet de retrouver les pièces d'un modèle par leur nom.
	local function named(kit, name: string)
		local list = {}
		for _, piece in kit.pieces do
			if piece.part.Name == name then
				table.insert(list, piece)
			end
		end
		return list
	end

	T.describe("Articles portés", function()
		T.it(
			"la queue balance d'un seul tenant : jamais un anneau ne se décolle du précédent, ni ne touche le sol",
			function()
				local TailModel = stage.loader:require("src/shared/Models/TailModel")
				local kit, owners = TailModel.build(false, Vector3.new(2, 0.4, 1))
				kit:weld()
				for step = 0, 40 do
					TailModel.sway(kit, owners, step * 0.31, 0.075, 0.07 * math.sin(step))
					local before = nil
					for _, piece in kit.pieces do
						if piece.part.Name == "Ring" then
							local at, radius = piece.offset.Position, piece.size.X / 2
							if before then
								T.expect((at - before.at).Magnitude < before.radius + radius, `décollé au pas {step}`)
							end
							before = { at = at, radius = radius }
							-- La ceinture est à un peu plus de deux studs du sol
							T.expect(at.Y - radius > -2.1, `au sol : {at.Y - radius}`)
							T.expect((piece.weld.C0.Position - at).Magnitude < 1e-4)
						end
					end
					T.expect(before.at.Z > 4, "elle sort de sous les pots")
				end
			end
		)

		T.it("le planeur est du papier : aucune feuille épaisse, le même dessin des deux côtés", function()
			local GliderModel = stage.loader:require("src/shared/Models/GliderModel")
			for name, kit in { ouvert = GliderModel.open(), plie = GliderModel.folded() } do
				local sheets, middle, wide = 0, 0, 0
				for _, piece in kit.pieces do
					if piece.part.Name == "Sheet" then
						sheets += 1
						T.expect(piece.size.X <= 0.1, name)
					end
					middle += piece.offset.X
					wide = math.max(wide, math.abs(piece.offset.X))
				end
				T.expect(sheets >= 8, `{name} : {sheets} feuilles`)
				T.expect(math.abs(middle) < 0.5, `{name} penche de {middle}`)
				T.expect(wide < GliderModel.WIDE / 2, name)
			end
		end)

		T.it("chaque contenance grossit la silhouette, la baignoire comprise", function()
			local before = 0
			for tier in Balance.pots do
				local reach, wide, tall = PotModel.back(tier)
				T.expect(reach * wide * tall > before, `palier {tier}`)
				before = reach * wide * tall
			end
			local _, tub = PotModel.back(#Balance.pots)
			local _, tanks = PotModel.back(#Balance.pots - 1)
			T.expect(tub <= tanks, `baignoire : {tub} de large, contre {tanks}`)
		end)

		T.it("l'encre monte dans la baignoire sans déborder, et le canard flotte dessus", function()
			local kit, liquids = PotModel.build(#Balance.pots)
			local ink, duck = named(kit, "Paint")[1], named(kit, "Duck")[1]
			local rim = named(kit, "Rim")[1].offset.Y
			local last = -math.huge
			for _, level in { 0, 0.25, 0.5, 1 } do
				PotModel.setLevel(liquids, level)
				local top = ink.offset.Y + ink.part.Size.Y / 2
				T.expect(top > last and top < rim, `{level} : encre à {top}, bord à {rim}`)
				T.expectNear(duck.offset.Y - top, 0.2, 0.01, `canard à {level}`)
				-- Pas seulement au fond : la caméra, au-dessus, doit la voir
				T.expect(level == 0 or rim - top < 1.2, `{level} : encre {rim - top} sous le bord`)
				last = top
			end
			PotModel.setLevel(liquids, 0)
			T.expectEqual(ink.part.Transparency, 1, "vide")
		end)

		T.it(
			"l'aérographe est plus long et plus étroit que le rouleau, et sa pointe prend la couleur peinte",
			function()
				-- Cette méthode permet de mesurer ce qui dépasse devant la main, et sur les côtés.
				local function reach(tier: number): (number, number)
					local far, wide = 0, 0
					for _, piece in BrushModel.build(tier).pieces do
						far, wide = math.max(far, -piece.offset.Z), math.max(wide, math.abs(piece.offset.X))
					end
					return far, wide
				end
				local farRoller, wideRoller = reach(3)
				local far, wide = reach(4)
				T.expect(far > farRoller and wide < wideRoller, `{far}, {wide}`)
				T.expect(#named(BrushModel.build(4), "Paint") > 1)
			end
		)
	end)
end
