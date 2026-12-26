-- Prévisualisation de la vidéo hors Studio, première moitié : joue chaque plan (plans.luau) avec la vraie caméra, les vraies places et, pour ce qui se lève,
-- les vraies règles de taille du jeu (shared/Framing, client/BigMoves, client/Tics). Depuis la racine :
--   lune run tools/video/previs.luau <sortie.json> [images par seconde, 15]
-- puis tools/video/previs.py le dessine dans Blender. Le jeu lui-même n'y tourne pas : les gestes des acteurs sont posés ici, plan par plan, d'après les
-- durées relevées dans le code (crayon 0,95 s, lever 0,38 s, éclatement à 0,7 s, page 1,2 s). C'est un storyboard animé, pas une preuve de rendu.
local fs = require("@lune/fs")
local process = require("@lune/process")
local roblox = require("@lune/roblox")
local serde = require("@lune/serde")

local Loader = require("../../tests/lib/Loader")

local Vector3 = roblox.Vector3
local out = process.args[1]
assert(out, "usage : lune run tools/video/previs.luau <sortie.json> [images par seconde]")
local RATE = tonumber(process.args[2]) or 15

local loader = Loader.new({}, { Vector3 = Vector3, CFrame = roblox.CFrame, Vector2 = (roblox :: any).Vector2 })
local Camera = loader:require("tools/video/camera")
local Plans = loader:require("tools/video/plans")
local Framing = loader:require("src/shared/Framing")
local BigMoves = loader:require("src/client/BigMoves")
local Tics = loader:require("src/client/Tics")
local Drawings = loader:require("src/shared/Drawings")
local Layout = loader:require("src/shared/Layout")

local PAGE = 0.46
local RED, YELLOW, BLUE, GOLD = { 255, 51, 85 }, { 255, 214, 10 }, { 31, 143, 255 }, { 255, 214, 51 }

-- Ce qui se voit à l'image en cours de calcul : previs.py n'en sait pas plus
local list, view: any, clock

-- Cette méthode permet de poser une image couchée sur la page ; `drawn` : part déjà tracée, de gauche à droite, `fill` : part déjà peinte, de bas en haut.
local function flat(
	line: string,
	fill: string,
	x: number,
	z: number,
	wide: number,
	tall: number,
	painted: number,
	drawn: number?
)
	table.insert(list, {
		kind = "flat",
		line = line,
		fill = fill,
		at = { x, PAGE, z },
		size = { wide, tall },
		painted = painted,
		drawn = drawn or 1,
	})
end

-- Cette méthode permet de poser un autocollant debout, face à la caméra, pied en (x, z), avec la déformation d'un tic du jeu (Tics).
local function sticker(image: string, x: number, z: number, tall: number, pose: any?, flipped: boolean?)
	local own = pose or {}
	table.insert(list, {
		kind = "sticker",
		image = image,
		at = { x, PAGE + (own.hop or 0), z },
		tall = tall,
		slide = own.slide or 0,
		roll = own.roll or 0,
		squash = own.squash or 0,
		flipped = flipped == true,
	})
end

-- Cette méthode permet de poser un gribouillis qui trotte vers un point, ou qui peint sur place.
local function crew(id: string, x: number, z: number, isPainting: boolean?, isLeft: boolean?)
	local phase = clock * 13 + #id * 1.7
	local hop = math.abs(math.sin(phase)) * (if isPainting then 0.25 else 0.75)
	sticker(
		`gribouillis/{id}_{if isPainting then "peinture" else "repos"}`,
		x,
		z,
		3.4,
		{ hop = hop, roll = math.sin(phase) * 0.1 },
		isLeft
	)
end

-- Cette méthode permet de poser le joueur : un avatar en blocs, tourné de `turn` degrés (0 : vers le nord), son pinceau à la main.
local function hero(x: number, z: number, turn: number, isWalking: boolean, isPainting: boolean, y: number?)
	local swing = if isWalking then math.sin(clock * 11) * 0.7 else 0
	local stroke = if isPainting then math.sin(clock * math.pi * 2 / 0.45) * 0.45 else 0
	table.insert(
		list,
		{ kind = "player", at = { x, PAGE + (y or 0), z }, turn = math.rad(turn), swing = swing, stroke = stroke }
	)
end

-- Cette méthode permet de lever un dessin fini d'âge `age`, avec la taille et la place que lui donne le jeu devant cette caméra (client/PuffView).
local function puff(
	image: string,
	x: number,
	z: number,
	side: number,
	wide: number,
	solid: number,
	age: number,
	big: any?
)
	if age < 0 then
		return
	end
	local rise = math.clamp(age / 0.38, 0, 1)
	local eased = 1 - (1 - rise) ^ 3
	local bounce = 1 + 0.28 * math.sin(math.min(age / 0.38, 1.6) * math.pi) * math.max(1 - age * 0.9, 0)
	local foot, roll, lift =
		Vector3.new(x, PAGE, z),
		math.sin(age * 13) * math.min(age, 0.4) * 0.35,
		math.abs(math.sin(age * 6.5)) * 1.1 * eased
	if big then
		local act = big.pose(math.max(age - BigMoves.START, 0))
		roll, lift = act.roll, act.lift
		local leap = math.clamp((age - 0.06) / (BigMoves.START - 0.06), 0, 1)
		foot = foot:Lerp(Framing.stage(view, foot, 15, 5), leap * leap * (3 - 2 * leap))
		lift += math.sin(leap * math.pi) * 5
	end
	local settled = math.min(age / 0.15, 1)
	local fit = 1 + (Framing.fit(view, foot, wide * side * solid, side, if big then 1 else 0.7) - 1) * settled
	fit *= if big then 1 - 0.15 * settled else 1
	table.insert(list, {
		kind = "puff",
		image = image,
		at = { foot.X, PAGE + lift + (if big then 1.5 else side * fit * 0.2) * eased, foot.Z },
		size = { wide * fit / math.sqrt(bounce), side * fit * bounce },
		lying = 1 - eased,
		roll = roll,
		legs = not big,
	})
end

-- Cette méthode permet de faire jaillir des gouttes d'un point, `age` secondes après ; toujours les mêmes d'un rendu à l'autre.
local function drops(
	x: number,
	y: number,
	z: number,
	age: number,
	colors: { any },
	count: number,
	reach: number,
	big: number?
)
	if age < 0 or age > 0.95 then
		return
	end
	for index = 1, count do
		local angle, own = index * 2.39996, 0.45 + 0.55 * ((index * 0.618) % 1)
		local out_ = reach * own * (1 - (1 - math.min(age / 0.7, 1)) ^ 2)
		local high = y + own * 9 * age - 17 * age * age
		if high > PAGE then
			local at = { x + math.cos(angle) * out_, high, z + math.sin(angle) * out_ * 0.7 }
			table.insert(
				list,
				{ kind = "drop", at = at, size = (big or 0.5) * (0.6 + own * 0.7), color = colors[index % #colors + 1] }
			)
		end
	end
end

-- Cette méthode permet de montrer le grand crayon au travail sur un dessin, réduit comme dans le jeu quand il est près de l'œil.
local function pencil(x: number, z: number, wide: number, progress: number, presence: number)
	local tip = Vector3.new(x + (progress * 2 - 1) * wide * 0.42, PAGE, z + math.sin(progress * 34) * wide * 0.315)
		+ Vector3.new(5, 15, -9) * (1 - presence)
	local body = Framing.lean(view, tip, nil)
	local top = tip + body.Unit * 17
	table.insert(list, {
		kind = "pencil",
		at = { tip.X, tip.Y, tip.Z },
		to = { top.X, top.Y, top.Z },
		scale = Framing.shrink(view, tip, top),
	})
end

-- Cette méthode permet de donner la couleur d'un décor pendant ses derniers coups de pinceau : elle monte par à-coups, un huitième à chaque coup.
local function lastStrokes(t: number): number
	return math.min(
		0.625 + 0.125 * math.floor((t + 0.3) / 0.45 + 1e-6) + 0.125 * math.clamp(((t + 0.3) % 0.45) / 0.2, 0, 1),
		1
	)
end

-- Cette méthode permet de montrer un gribouillis qui saute de joie : la troupe fête un décor fini, elle ne le peint pas.
local function joy(id: string, x: number, z: number)
	sticker(`gribouillis/{id}_repos`, x, z, 3.4, { hop = math.abs(math.sin(clock * 9 + #id)) * 1.5 })
end

-- Le haut de la cuve de l'atelier 3 (WorkshopView.vatTop), et les trois encres du jeu
local VAT, INKS = Vector3.new(25.2, 4.7, 115.2), { RED, YELLOW, BLUE }

-- Cette méthode permet de lancer une goutte en cloche d'un point à un autre ; `way` : la part du chemin déjà faite.
local function arc(from: any, to: any, way: number, high: number, color: any, size: number)
	local at = from:Lerp(to, way) + Vector3.new(0, math.sin(way * math.pi) * high, 0)
	table.insert(list, { kind = "drop", at = { at.X, at.Y, at.Z }, size = size, color = color })
end

-- Cette méthode permet de poser toute la troupe au travail sur le dragon ; `step` : où elle en est, de la tête à la queue.
local function paintingCrew(step: number)
	local shift = step * 7
	crew("blot", -8 + shift, -21 + step, true)
	crew("grumpf", 2 + shift * 0.9, -24 + step * 2, true)
	crew("zippy", -12 + shift * 1.3, -26 + step, false)
	crew("plume", 8 + shift * 0.4, -17, true)
	crew("krok", -3 + shift, -16.5 - step, true)
	crew("mine", 12 - shift * 0.3, -25 + step, true)
	crew("tako", -15 + shift * 1.5, -19, true)
end

-- Cette méthode permet de dresser un décor à colorier à sa vraie place ; `painted` : la couleur montée, de 0 à 1.
local function scenery(id: string, image: string, wide: number, tall: number, painted: number)
	local spot = Layout.SCENERY[Layout.SCENERY_INDEX[id]]
	table.insert(list, {
		kind = "scenery",
		line = `decor/{image}_trait`,
		fill = `decor/{image}_rempli`,
		at = { spot.x, 0.05, spot.z },
		size = { wide * spot.scale, tall * spot.scale },
		turn = math.rad(spot.turn),
		painted = math.clamp(painted, 0, 1),
	})
end

-- Cette méthode permet de montrer tous les décors à colorier de la ville au fond d'un plan ; `painted` : 0, encore au trait, 1, tous peints ; `but` : celui que
-- le plan montre lui-même.
local function town(painted: number, but: string?)
	local all = {
		{ "ramp1", "rampe", 24, 15 },
		{ "ramp2", "rampe", 24, 15 },
		{ "ramp3", "rampe", 24, 15 },
		{ "bus", "bus", 28, 17 },
		{ "truck", "camion", 28, 17.5 },
		{ "hoop", "panier", 20, 16 },
		{ "tower", "chateau", 21, 32 },
	}
	for _, spot in all do
		if spot[1] ~= but then
			scenery(spot[1], spot[2], spot[3], spot[4], painted)
		end
	end
end

-- Cette méthode permet de garnir la page de dessins au crayon, comme dans une partie, hors du chemin des acteurs.
local function fillPage(isWithoutSkull: boolean?)
	local kinds = {
		{ "chat", 8, -46, 26 },
		{ "truck", 8, -52, -4 },
		{ "requin", 8, -38, 42 },
		{ "oeil", 6, -30, 16 },
		{ "banane", 6, -46, -34 },
		{ "rat", 8, -22, 36 },
		{ "boombox", 8, 36, 22 },
		{ "bombe", 6, 52, 32 },
		{ "skate", 8, 30, 40 },
		{ "crane", 6, -14, 18 },
		{ "requin", 8, 50, -14 },
		{ "chat", 8, 36, -38 },
		{ "banane", 6, 28, 6 },
		{ "oeil", 6, 56, 8 },
		{ "truck", 8, -60, 40 },
		{ "rat", 8, -34, -40 },
		{ "skate", 8, 56, -40 },
		{ "bombe", 6, -4, 44 },
	}
	for index, spot in kinds do
		flat(
			`page/{spot[1]}_trait`,
			`page/{spot[1]}_rempli`,
			spot[3] :: number,
			spot[4] :: number,
			spot[2] :: number,
			spot[2] :: number,
			if index % 7 == 3 then 0.45 else 0
		)
	end
	if not isWithoutSkull then
		flat("page/crane_trait", "page/crane_rempli", 10, 28, 6, 6, 0)
	end
end

local DRAGON = { "dragon/dragon_trait", "dragon/dragon_zone_%02d", 10 }
local RAT = { "roirat/roirat_trait", "roirat/roirat_zone_%02d", 10 }

-- Cette méthode permet de coucher un grand dessin au milieu de la page ; `painted` : nombre de zones peintes, la dernière en partie.
local function big(art: { any }, painted: number, drawn: number?)
	flat(art[1], art[1], 0, -20, Drawings.BIG_SIZE.x, Drawings.BIG_SIZE.z, 0, drawn)
	for zone = 1, math.ceil(painted) do
		local share = math.min(painted - zone + 1, 1)
		local image = string.format(art[2], zone)
		flat(image, image, 0, -20.01 + zone * 0.001, Drawings.BIG_SIZE.x, Drawings.BIG_SIZE.z, share, 0)
	end
end

-- Cette méthode permet de courber la feuille qui se tourne, bande par bande, comme client/PageView.
local function turningPage(t: number)
	local length, at = 108 / 14, Vector3.new(0, PAGE + 0.1, -54)
	for index = 1, 14 do
		local own = math.clamp(t * 1.75 - (1 - index / 14) * 0.75, 0, 1)
		local angle = math.rad(172) * (own * own * (3 - 2 * own))
		local to = at + Vector3.new(0, math.sin(angle), math.cos(angle)) * length
		table.insert(list, { kind = "strip", at = { at.X, at.Y, at.Z }, to = { to.X, to.Y, to.Z }, half = 70 })
		at = to
	end
end

-- Cette méthode permet d'aller d'une valeur à l'autre entre deux instants.
local function between(t: number, from: number, to: number): number
	return math.clamp((t - from) / (to - from), 0, 1)
end

-- Ce que font les acteurs, plan par plan : `t` en secondes de jeu, `x`, `z` : le joueur, `isWalking` : il marche
local ACTS: { [string]: (t: number, x: number, z: number, isWalking: boolean) -> () } = {
	["01"] = function(t, x, z)
		fillPage(true)
		local own = between(t, 0.1, 1.3)
		flat("page/crane_trait", "page/crane_rempli", 15, 41, 6, 6, 0, own)
		pencil(15, 41, 6, own, if t < 1.35 then between(t, 0, 0.16) else 1 - between(t, 1.4, 1.6))
		sticker("gribouillis/blot_repos", 10, 39.5, 3.4, Tics.MOVES.lick(between(t, 0.7, 1.5)))
		hero(x, z, -50, false, false)
	end,
	["02"] = function(t, x, z, isWalking)
		fillPage(true)
		flat("page/crane_trait", "page/crane_rempli", 15, 41, 6, 6, between(t, 0.25, 1))
		sticker("gribouillis/blot_repos", 10.6, 39.5, 3.4)
		hero(x, z, -72, isWalking, true)
	end,
	["03"] = function(t, x, z)
		fillPage(true)
		if t < 0.1 then
			flat("page/crane_trait", "page/crane_rempli", 15, 41, 6, 6, 1)
		end
		puff("page/crane_rempli", 15, 41, 3.6, 3.6, 0.62, if t < 0.8 then t - 0.1 else -1)
		drops(15, 2.6, 41, t - 0.8, { RED, RED, { 255, 255, 255 } }, 22, 6)
		sticker("gribouillis/blot_repos", 10.6, 38, 3.4, { hop = math.abs(math.sin(t * 9)) * 0.9 })
		hero(x, z, -60, false, false)
	end,
	["04"] = function(t, x, z)
		fillPage()
		big(DRAGON, 0)
		sticker("gribouillis/blot_repos", 3, 1, 3.4, Tics.MOVES.lick(between(t, 0.25, 1.65)))
		hero(x, z, 60, false, false)
	end,
	["05"] = function(t, x, z)
		fillPage()
		big(DRAGON, 0)
		sticker("gribouillis/blot_repos", 3, -1.5, 3.4, { hop = math.abs(math.sin(math.max(t - 1.8, 0) * 8)) * 0.8 })
		hero(x, z, 0, false, false)
	end,
	["06"] = function(t, x, z, isWalking)
		fillPage()
		big(DRAGON, 0.15 + t * 0.55)
		crew("blot", x + 4.2 - t * 0.3, z - 1.6, true)
		hero(x, z, 25, isWalking, true)
	end,
	["07"] = function(t, x, z, isWalking)
		fillPage()
		big(DRAGON, 1.35 + t * 0.2)
		crew("blot", -1.5, -14.5, true)
		hero(x, z, 20, isWalking, true)
	end,
	["08"] = function(t, x, z)
		fillPage()
		big(DRAGON, 1.65)
		-- Il sort du papier en 0,8 s, tassé puis étiré
		local up = between(t, 0.25, 0.95)
		if t > 0.25 then
			local jolt = math.sin(up * math.pi) * -0.35
			sticker(
				if t > 1.1 then "monstres/gomme_attaque" else "monstres/gomme_repos",
				9.5,
				-8,
				8 * math.max(up, 0.05),
				{ squash = jolt, roll = math.sin(t * 40) * 0.03 }
			)
		end
		drops(9.5, 1, -8, t - 0.3, { { 255, 95, 174 }, { 255, 238, 196 } }, 9, 7)
		crew("blot", 3.2, -10.4, true)
		hero(x, z, 70, false, false)
	end,
	["09"] = function(t, x, z, isWalking)
		fillPage()
		big(DRAGON, 1.65)
		if t < 0.95 then
			table.insert(list, { kind = "disc", at = { 5.5, PAGE + 0.05, -8 }, size = 5.4, share = between(t, 0, 0.9) })
		end
		local strike = between(t, 0.9, 1.05)
		sticker(
			"monstres/gomme_attaque",
			5.5 - strike * 1.5,
			-8,
			8,
			{ squash = if t < 0.9 then -0.1 * t else 0.3 * math.sin(strike * math.pi), roll = strike * 0.25 }
		)
		sticker(
			"gribouillis/blot_repos",
			x - 3,
			z + 1.2,
			3.4,
			{ hop = if isWalking then math.abs(math.sin(t * 16)) else 0 }
		)
		hero(x, z, if isWalking then 120 else 80, isWalking, false)
	end,
	["10"] = function(t)
		fillPage()
		-- 20 studs par seconde : ils passent de part et d'autre de l'œil
		local z = 25 - t * 14
		crew("grumpf", 0.4, z, false)
		crew("zippy", -5 + t * 0.4, z + 3.5, false)
		crew("plume", 5.4, z + 6, false)
		crew("krok", -1.6, z + 10, false)
	end,
	["11"] = function(t, x, z)
		fillPage()
		big(DRAGON, 1.65)
		local jab = Tics.MOVES.box((t * 0.9) % 1)
		sticker("gribouillis/zippy_peinture", 9.4, -9.5, 3.4, { hop = math.abs(math.sin(t * 12)) })
		sticker(
			if t % 0.5 < 0.28 then "monstres/gomme_touche" else "monstres/gomme_repos",
			5,
			-8,
			8,
			{ roll = math.sin(t * 13) * 0.12, squash = 0.1 * math.abs(math.sin(t * 13)) }
		)
		sticker("gribouillis/grumpf_repos", 1.2, -6.5, 3.4, jab)
		sticker("gribouillis/krok_repos", 8.4, -5.6, 3.4, Tics.MOVES.snap(t % 1), true)
		drops(4, 4, -6, t % 0.5, { RED, YELLOW, BLUE }, 9, 4, 0.4)
		hero(x, z, 60, false, true)
	end,
	["12"] = function(t, x, z)
		fillPage()
		big(DRAGON, 1.65)
		if t < 0.25 then
			sticker("monstres/gomme_touche", 5, -8, 8 * (1 + t), { squash = -t * 0.8, roll = math.sin(t * 60) * 0.1 })
		else
			for index = 1, 6 do
				local angle, own = index * math.pi / 3, between(t, 0.25, 0.7)
				local at = Vector3.new(5 + math.cos(angle) * 6 * own, 0, -8 + math.sin(angle) * 5 * own)
				sticker(
					if index % 3 == 0 then "butin/goutte_encre" else "butin/jeton_piece",
					at.X,
					at.Z,
					1.7,
					{ hop = math.sin(own * math.pi) * 5 }
				)
			end
			drops(5, 4, -8, t - 0.25, { { 255, 95, 174 }, GOLD, { 255, 255, 255 } }, 26, 9)
		end
		sticker(
			"gribouillis/grumpf_repos",
			1,
			-5.5,
			3.4,
			{ hop = math.abs(math.sin(t * 9)) * between(t, 0.3, 0.5) * 1.5 }
		)
		sticker("gribouillis/zippy_peinture", 10.6, -7.5, 3.4, { hop = math.abs(math.sin(t * 11)) * 1.5 })
		sticker("gribouillis/krok_repos", 8, -4.6, 3.4, { hop = math.abs(math.sin(t * 10 + 1)) }, true)
		hero(x, z, 60, false, false)
	end,
	["13"] = function(t, x, z, isWalking)
		fillPage()
		big(DRAGON, 2.2 + t * 1.6)
		paintingCrew(0)
		hero(x, z, 20, isWalking, true)
	end,
	["13b"] = function(t)
		fillPage()
		big(DRAGON, 4.9 + t * 0.9)
		-- Il lève le gant, puis l'écrase
		local blow = math.sin(math.clamp(t / 0.32, 0, 1) * math.pi)
		sticker(
			"gribouillis/grumpf_peinture",
			4.5,
			-23.5,
			3.4,
			{ hop = blow * 0.9, squash = if t > 0.32 then 0.22 else -0.1 * blow, roll = 0.12 - 0.3 * blow }
		)
		drops(5.6, 1, -23, t - 0.32, { YELLOW, YELLOW, RED }, 14, 4, 0.5)
		sticker("gribouillis/mine_peinture", 9.4, -26, 3.4, { hop = math.abs(math.sin(t * 13)) * 0.3 }, true)
	end,
	["13c"] = function(t, x, z, isWalking)
		fillPage()
		-- Deux morceaux de la même prise : le temps saute, pas le cadre
		local jump = if t < 0.75 then 0 else 1
		big(DRAGON, 6.1 + jump * 2.4 + (t - jump * 0.75) * 1.9)
		paintingCrew(1 + jump)
		hero(x, z, 20, isWalking, true)
	end,
	["15b"] = function(t, x, z, isWalking)
		fillPage()
		-- Les pots se vident en 1,1 s ; la troupe lance ses gouttes, l'or revient, puis la cuve crache
		local flow = between(t, 0.1, 1.2)
		if flow > 0 and flow < 1 then
			for index = 0, 9 do
				arc(Vector3.new(x, 4.2, z - 1), VAT, (t * 2 + index / 10) % 1, 5, INKS[index % 3 + 1], 0.8)
				arc(VAT, Vector3.new(x, 3, z), (t * 1.8 + index / 10) % 1, 4, GOLD, 0.6)
			end
			for index, from in
				{ Vector3.new(9, 3, 104), Vector3.new(20.4, 3, 106), Vector3.new(8.6, 3, 98), Vector3.new(30, 3, 107) }
			do
				arc(from, VAT, (t * 1.7 + index * 0.23) % 1, 6, INKS[index % 3 + 1], 0.8)
			end
		end
		drops(VAT.X, VAT.Y, VAT.Z - 1, t - 1.2, { GOLD, GOLD, { 255, 255, 255 } }, 26, 8, 0.9)
		joy("grumpf", 9, 104)
		joy("blot", 20.4, 106)
		joy("zippy", 8.6, 98)
		joy("krok", 30, 107)
		hero(x, z, 180, isWalking, false)
	end,
	["14"] = function(t, x, z)
		fillPage()
		-- Le dragon du jeu s'ébroue 1,05 s, puis éclate 1,55 s après s'être levé
		if t < 1.6 then
			puff("dragon/dragon_rempli", 0, -20, 14.4, 28.8, 0.36, t, BigMoves.MOVES.dragon)
		end
		drops(9, 5, -14, t - 0.52, { RED, YELLOW, BLUE }, 16, 8)
		drops(9, 5, -14, t - 1.6, { GOLD, RED, BLUE, { 255, 255, 255 } }, 60, 14, 0.8)
		sticker("gribouillis/blot_repos", 3.4, -9.5, 3.4, { hop = math.abs(math.sin(t * 9)) * 1.4 })
		sticker("gribouillis/grumpf_repos", 14.6, -9.5, 3.4, { hop = math.abs(math.sin(t * 9 + 1)) * 1.2 })
		sticker("gribouillis/zippy_peinture", 0.4, -13, 3.4, { hop = math.abs(math.sin(t * 10 + 2)) * 1.6 })
		hero(x, z, 40, false, false)
	end,
	["15"] = function(t, x, z)
		-- La feuille part 1,3 s après le lever : le dragon est encore debout, et éclate 0,25 s plus tard
		if t < 0.4 then
			puff("dragon/dragon_rempli", 0, -20, 14.4, 28.8, 0.36, 1.15 + t, BigMoves.MOVES.dragon)
		end
		drops(9, 5, -14, t - 0.4, { GOLD, RED, BLUE, { 255, 255, 255 } }, 60, 14, 0.8)
		turningPage(between(t, 0.15, 1.35))
		crew("blot", x + 4, z + 1, false)
		crew("grumpf", x - 4, z, false)
		crew("zippy", x + 8, z + 3, false)
		hero(x, z, 0, false, false)
	end,
	["16"] = function(t, x, z)
		scenery("ramp1", "rampe", 24, 15, lastStrokes(t))
		drops(100, 14, -67, t - 0.75, { RED, YELLOW, BLUE }, 30, 13, 0.8)
		joy("blot", 95, -56)
		joy("grumpf", 106, -57)
		hero(x, z, 0, false, true)
	end,
	["17"] = function(t, x, z)
		scenery("truck", "camion", 28, 17.5, lastStrokes(t))
		drops(-60, 14, 76, t - 0.75, { RED, YELLOW, BLUE }, 30, 13, 0.8)
		joy("plume", -64, 87)
		joy("krok", -49.5, 85)
		hero(x, z, 15, false, true)
	end,
	["18"] = function(t, x, z)
		scenery("tower", "chateau", 21, 32, lastStrokes(t))
		drops(152, 27, -62, t - 0.75, { RED, YELLOW, BLUE }, 30, 14, 0.9)
		joy("zippy", 152.5, -53)
		joy("blot", 142, -56)
		hero(x, z, 20, false, true)
	end,
	["19"] = function(t, x, z)
		fillPage()
		scenery("ramp2", "rampe", 24, 15, 1)
		joy("blot", 60, -6)
		joy("grumpf", 63, 9)
		-- L'élan : une cloche de 15 studs de haut
		hero(x, z, -90, false, false, math.sin(between(t, 0.12, 1.15) * math.pi) * 15)
		drops(
			x + 2,
			1 + math.sin(between(t, 0.12, 1.15) * math.pi) * 15,
			z,
			(t * 1.4) % 0.6,
			{ RED, YELLOW, BLUE },
			10,
			3,
			0.5
		)
	end,
	["20"] = function(t, x, z)
		-- Page neuve : seul le géant est là, le crayon finit de le tracer
		big(RAT, 0, 1)
		sticker("gribouillis/blot_repos", 3, -1.5, 3.4, Tics.MOVES.lick(between(t, 0.1, 1.3)))
		crew("grumpf", -4, 0, false)
		crew("zippy", 11, -1, false)
		hero(x, z, 0, false, false)
	end,
}

-- Cette méthode permet de fabriquer la vue du jeu (Framing.view) depuis l'œil et le point visé.
local function look(eye: any, goal: any, fov: number, hero_: any)
	local back = (eye - goal).Unit
	local right = Vector3.yAxis:Cross(back).Unit
	return Framing.view(roblox.CFrame.fromMatrix(eye, right, back:Cross(right), back), fov, 16 / 9, hero_)
end

-- L'acteur que suit la caméra, là où les gestes ci-dessus le mettent
local ANCHORS = { grumpf = Vector3.new(4.5, 0, -23.5), blot = Vector3.new(3, 0, 1), monster = Vector3.new(5, 0, -8) }

-- Le décor que ces plans montrent en train de se colorier
local SHOWN = { ["16"] = "ramp1", ["17"] = "truck", ["18"] = "tower", ["19"] = "ramp2" }

local film = {}
for _, plan in Plans do
	local act = ACTS[plan.id]
	if plan.later or not act then
		continue
	end
	local state, frames = {}, {}
	for index = 0, math.round(plan.seconds * RATE) - 1 do
		-- Un ralenti avance moins vite dans le jeu que dans la vidéo
		local time = index / RATE * plan.speed
		clock, list = time, {}
		local x, z = Camera.walk(plan.walk, time)
		local nextX, nextZ = Camera.walk(plan.walk, time + 0.05)
		local body = Vector3.new(x, 3, z)
		local anchor = if plan.on
			then Camera.follow(
				state,
				if plan.on == "player" then body else ANCHORS[plan.on],
				plan.speed / RATE,
				plan.lag
			)
			else nil
		local eye, goal, fov = Camera.frame(plan, time, anchor)
		view = look(eye, goal, fov, body)
		town(if (tonumber(string.sub(plan.id, 1, 2)) :: number) >= 19 then 1 else 0, SHOWN[plan.id])
		act(time, x, z, math.abs(nextX - x) + math.abs(nextZ - z) > 0.01)
		table.insert(
			frames,
			{ eye = { eye.X, eye.Y, eye.Z }, look = { goal.X, goal.Y, goal.Z }, fov = fov, items = list }
		)
	end
	table.insert(film, { id = plan.id, name = plan.name, punch = plan.punch or 1, frames = frames })
end
fs.writeFile(out, serde.encode("json", { rate = RATE, plans = film }))
print(`{#film} plans, {RATE} images par seconde`)
