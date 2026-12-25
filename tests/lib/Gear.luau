-- Équipements habituels d'un palier, et ce qu'on y gagne : temps pour remplir ses pots, pièces par minute d'une page. Le même calcul sert à
-- tools/rythme.luau et au test Pay : ce qu'on règle est ce qu'on vérifie.
local Bot = require("./Bot")

local Gear = {
	PROFILES = {
		moyen = { hesitation = 3, lost = 0.7 },
		bon = { hesitation = 1, lost = 0.3 },
		robot = { hesitation = 0, lost = 0 },
	},
	TEAM = {
		"blot",
		"zippy",
		"grumpf",
		"plume",
		"krok",
		"mine",
		"skwiz",
		"radin",
		"boucan",
		"tako",
		"piko",
		"kado",
		"plouf",
	},
	-- Pinceau, crans, pots, numéro de la page, taille de l'équipe, page
	STAGES = {
		{ id = "debut", brush = 1, notch = 0, pot = 2, page = 1, size = 2, field = "first" },
		{ id = "large", brush = 2, notch = 0, pot = 4, page = 4, size = 4, field = "first" },
		{ id = "rouleau", brush = 3, notch = 0, pot = 5, page = 8, size = 7, field = "bigtop" },
		{ id = "mega", brush = 3, notch = 2, pot = 6, page = 3, size = 8, field = "bigtop" },
		{ id = "colline", brush = 3, notch = 4, pot = 7, page = 5, size = 9, field = "hill" },
		{ id = "fond", brush = 4, notch = 0, pot = 7, page = 1, size = 10, field = "tongue" },
		{ id = "fond13", brush = 4, notch = 2, pot = 7, page = 1, size = 13, field = "tongue" },
		{ id = "monstre", brush = 4, notch = 2, pot = 8, page = 2, size = 10, field = "reef" },
		{ id = "baignoire", brush = 4, notch = 4, pot = 9, page = 6, size = 10, field = "reef" },
	},
}

-- Cette méthode permet de retrouver un palier par son nom.
function Gear.stage(id: string)
	for _, stage in Gear.STAGES do
		if stage.id == id then
			return stage
		end
	end
	error("palier inconnu : " .. id)
end

-- Cette méthode permet de suivre le revenu d'une partie de `minutes` minutes : `onStep` à donner à Bot, puis `read` pour les pièces par minute. C'est la
-- moyenne sur le dernier tiers, plus long qu'un aller-retour : relevé à un seul instant, il dépend de ce que fait alors le joueur. En plein trajet, une
-- troupe plus rapide ne se voyait pas ; en plein remplissage, elle comptait trop.
function Gear.meter(minutes: number)
	local sum, count = 0, 0
	local meter = {}
	function meter.onStep(sim, player)
		if sim.now >= minutes * 40 then
			sum += (player.wallet.Coins + player.wallet.Ink) / sim.now * 60
			count += 1
		end
	end
	function meter.read(): number
		return sum / count
	end
	return meter
end

-- Cette méthode permet de préparer les options de Bot communes aux deux mesures ; `page` : le numéro de la page.
local function options(profile, stage, seed: number, page: number): any
	return {
		seed = seed * 97,
		hesitation = profile.hesitation,
		lost = profile.lost,
		gear = {
			brush = stage.brush,
			notch = stage.notch,
			pot = stage.pot,
			page = page,
			team = table.move(Gear.TEAM, 1, stage.size, 1, {}),
		},
	}
end

-- Cette méthode permet de mesurer tout ce que rapporte une page à la minute (pièces et encre) à un joueur qui ne la quitte que pour verser : trajets par
-- les vrais passages, versement, monstres, prime du grand dessin et éternuement compris. Renvoie aussi l'encre seule, et la part du temps sur la page.
function Gear.income(
	loader,
	profile,
	stage,
	field: string,
	page: number,
	seed: number,
	minutes: number,
	city: { [string]: number }?
): (number, number, number)
	local own = options(profile, stage, seed, page)
	own.city = city
	local meter = Gear.meter(minutes)
	own.stand, own.given, own.onStep = field, { "bus" }, meter.onStep
	local log = Bot.play(loader, minutes, own)
	return meter.read(), log.total / minutes, (log.fields[field] or 0) / minutes / 60
end

-- Cette méthode permet de chronométrer les pots d'un palier, sans monstres ni trajets : durées pour les remplir, puis pour les verser ; et l'encre
-- gagnée, les secondes à peindre et la part de chaque source.
function Gear.pots(loader, profile, stage, seed: number, minutes: number)
	local Wallet = loader:require("src/server/Wallet")
	local own = options(profile, stage, seed, stage.page)
	local fills, pours, painted = {}, {}, 0
	local spent, wasFull, pouring = 0, true, nil
	own.monsters = "none"
	own.fields = { loader:require("src/shared/Fields").find(stage.field) }
	function own.onStep(_, player, mode, dt)
		local wallet = player.wallet
		if mode == "paint" then
			if wasFull and wallet.Ink < 1 then
				wasFull, spent = false, 0
			end
			spent += dt
			painted += dt
		elseif mode == "return" and not wasFull then
			if wallet.Ink >= Wallet.capacity(wallet) * 0.98 then
				table.insert(fills, spent)
			end
			wasFull = true
		end
		if wallet.pourRate and wallet.Ink > 0 then
			pouring = (pouring or 0) + dt
		elseif pouring then
			table.insert(pours, pouring)
			pouring = nil
		end
	end
	local log = Bot.play(loader, minutes, own)
	return { fills = fills, pours = pours, painted = painted, ink = log.total, sources = log.stats.ink }
end

return Gear
