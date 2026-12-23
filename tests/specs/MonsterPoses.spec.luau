-- L'affichage des monstres (#84, docs/design/monstres.md) : ce qui se calcule sans écran.
return function(T, Loader)
	local loader = Loader.new()
	local ArtIds = loader:require("src/shared/ArtIds")
	local Balance = loader:require("src/shared/Balance")
	local MonsterPoses = loader:require("src/client/MonsterPoses")
	local MonsterStyles = loader:require("src/client/MonsterStyles")
	local Species = loader:require("src/shared/Species")

	local FIELDS = { "slide", "hop", "roll", "squash", "sink", "spin", "lunge" }

	-- Cette méthode permet de lire un champ d'une pose, absent quand il ne sert pas.
	local function read(pose, field: string): number
		return pose[field] or (if field == "scale" then 1 else 0)
	end

	T.describe("Monstres : l'affichage", function()
		T.it("chaque espèce a son allure, sa marche, sa mort et ses trois images", function()
			for _, species in Species.LIST do
				local style = MonsterStyles[species.id]
				T.expect(style, species.id)
				T.expect(MonsterPoses.GAITS[style.gait], `{species.id} : {style.gait}`)
				T.expect(MonsterPoses.ACTS[style.death].isLast, `{species.id} : {style.death}`)
				for _, look in { "repos", "attaque", "touche" } do
					T.expect(ArtIds[`{style.art}_{look}`], `{style.art}_{look}`)
				end
			end
		end)

		T.it("aucune mort ni aucune marche ne sert à deux espèces", function()
			local seen = {}
			for _, species in Species.LIST do
				local style = MonsterStyles[species.id]
				T.expect(not seen[style.gait] and not seen[style.death], species.id)
				seen[style.gait], seen[style.death] = true, true
			end
		end)

		T.it("sorti du papier, il a tout son corps ; reparti ou mort, plus rien n'en dépasse", function()
			local start, done = MonsterPoses.ACTS.appear.move(0), MonsterPoses.ACTS.appear.move(1)
			T.expect(start.sink > 0.99 and done.sink < 0.01, "apparition")
			for name, act in MonsterPoses.ACTS do
				if act.isLast then
					local last = act.move(1)
					T.expect(read(last, "sink") > 0.95 or read(last, "scale") < 0.15, name)
				end
			end
		end)

		T.it("l'annonce commence sans à-coup, et le coup reprend la pose où elle s'arrête", function()
			local start = MonsterPoses.ACTS.windup.move(0)
			local armed = MonsterPoses.ACTS.windup.move(1)
			for _, field in FIELDS do
				T.expect(math.abs(read(start, field)) < 0.05, `début, {field}`)
			end
			for _, name in { "hit", "miss" } do
				local pose = MonsterPoses.ACTS[name].move(0)
				T.expect(math.abs(pose.scale - armed.scale) < 0.05, `{name}, taille`)
				T.expect(math.abs(read(pose, "roll") - armed.roll) < 0.15, `{name}, penché`)
				local last = MonsterPoses.ACTS[name].move(1)
				for _, field in FIELDS do
					T.expect(math.abs(read(last, field)) < 0.05, `{name}, fin, {field}`)
				end
			end
		end)

		T.it("les gribouillis se battent de trois façons, sans quitter le sol pour de bon", function()
			for index = 1, 9 do
				for step = 0, 200 do
					local pose = MonsterPoses.brawl(step / 40, index)
					T.expect(pose.hop >= 0 and pose.hop < 4, `case {index}, saut {pose.hop}`)
					T.expect(math.abs(pose.slide) < 2.5, `case {index}, écart {pose.slide}`)
					T.expect(pose.squash < 0.7 and pose.squash > -0.4, `case {index}, tassé {pose.squash}`)
				end
			end
		end)

		T.it("entre deux nouvelles du serveur, il glisse sans s'arrêter ni sauter", function()
			for _, species in Species.LIST do
				for _, fps in { 30, 60 } do
					local body = { x = 0, z = 0, vx = 0, vz = 0, glide = 0, pace = 0, stride = 0 }
					local every, nextAt, served = Balance.monsters.tellEvery, 0, 0
					local slowest, fastest, late = math.huge, 0, 0
					for frame = 1, 6 * fps do
						local t = frame / fps
						if t >= nextAt then
							-- Une nouvelle sur deux arrive un peu en retard
							nextAt += every + (if served % 2 == 0 then 0.04 else 0)
							served += 1
							MonsterPoses.aim(body, species.speed * t, 0, MonsterPoses.NEWS)
						end
						local before = body.x
						MonsterPoses.glide(body, 1 / fps, species.speed, 0.4)
						if t > 2 then
							local speed = (body.x - before) * fps
							slowest, fastest = math.min(slowest, speed), math.max(fastest, speed)
							late = math.max(late, species.speed * t - body.x)
						end
					end
					T.expect(slowest > species.speed * 0.8, `{species.id} à {fps} : ralentit à {slowest}`)
					T.expect(fastest < species.speed * 1.2, `{species.id} à {fps} : bondit à {fastest}`)
					T.expect(late < 5, `{species.id} à {fps} : {late} studs de retard`)
				end
			end
		end)
	end)
end
