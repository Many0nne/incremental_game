-- Un combat contre Big Grumble (server/Grumble), avec les vraies règles : le joueur simulé peint la cour, l'orage s'annonce et se pose, puis il le frappe au
-- pinceau et s'écarte de ses coups, sa troupe avec lui. Sert à tools/ciel.luau et à Grumble.spec.
local Bot = require("./Bot")
local Deep = require("./Deep")
local Gear = require("./Gear")

local Brawl = {}

-- Équipe la plus forte trouvée contre un monstre : ceux dont le coup blesse, au plus haut
Brawl.STRONG = {
	"volt",
	"megalo",
	"piko",
	"tako",
	"plouf",
	"boucan",
	"skwiz",
	"krok",
	"zippy",
	"grumpf",
	"plume",
	"splaf",
	"meduz",
	"kado",
}

-- Les quatre gribouillis de la cité d'abord, puis les plus forts des autres
Brawl.FRESH = {
	"flash",
	"bizou",
	"vrill",
	"ouate",
	"volt",
	"megalo",
	"piko",
	"splaf",
	"plouf",
	"boucan",
	"tako",
	"skwiz",
	"meduz",
	"kado",
}

-- Cette méthode permet de jouer un combat ; `job` : { profile (Gear.PROFILES), size (gribouillis), seed, field ("court" ou "roof"), isStrong (la meilleure
-- équipe, toutes ses étoiles, sous boombox), isFresh (l'équipe des quatre de la cité, FRESH, au lieu de l'ordinaire ou de la meilleure), weak (pinceau et crans d'un joueur peu équipé), passive (il ne peint jamais) }. Renvoie { seconds : du premier
-- instant où on peut le blesser à sa mort, nil s'il est reparti ; clips, balls : ce qui est tombé ; hits, kos ; left : sa vie restante }.
function Brawl.play(job)
	-- Flash n'existe que la cité ouverte
	local loader = if job.isFresh then Deep.city() else Deep.sky()
	local team = if job.isFresh then Brawl.FRESH elseif job.isStrong then Brawl.STRONG else Gear.TEAM
	local profile, stage = Gear.PROFILES[job.profile], Gear.stage("baignoire")
	local field = loader:require("src/shared/Fields").find(job.field or "court")
	local set = loader:require("src/shared/Balance").grumble
	local Monsters = loader:require("src/server/Monsters")
	local result: any = { clips = 0, balls = 0, hits = 0, kos = 0 }
	local landedAt, isHooked = nil, false
	-- Coups et KO d'avant lui ; fin de sa remontée après un KO : le haricot, la route, la marche
	local hits, kos, backAt = 0, 0, nil :: number?
	local CLIMB = 25
	local WAIT = 20
	Bot.play(loader, (WAIT + set.warn + set.stays + 90) / 60, {
		seed = job.seed * 97,
		hesitation = profile.hesitation,
		lost = profile.lost,
		drain = true,
		hunts = not job.passive,
		idle = job.passive,
		gear = {
			brush = if job.weak then 3 else stage.brush,
			notch = if job.weak then 0 else stage.notch,
			pot = stage.pot,
			page = 1,
			team = table.move(team, 1, job.size, 1, {}),
		},
		fields = { field },
		city = { bean = 3, castle = if field.id == "roof" then 6 else 0, mill = if job.isStrong then 2 else 0 },
		onStep = function(sim, player)
			if not isHooked then
				isHooked = true
				player.grumble.wait = WAIT + set.warn
				if job.isStrong then
					for _, id in player.collection.team do
						player.collection.copies[id] = 15
					end
					sim:syncTroop(player)
				end
				local emit = sim.emit
				sim.emit = function(self, event)
					if event.type == "grumble" then
						result[event.act] = sim.now
					elseif event.type == "clipDrop" and result.dead == sim.now then
						result.clips += 1
					elseif event.type == "monster" and event.act == "dead" and landedAt then
						-- Tant qu'il est posé, il n'y a que lui
						result.dead = result.dead or sim.now
					elseif event.type == "drop" and result.dead == sim.now then
						for _, drop in event.list do
							result.balls += if drop.kind == "boulette" then 1 else 0
						end
					end
					emit(self, event)
				end
			end
			if job.passive then
				player.x, player.z = field.x + math.sin(sim.now) * 8, field.z
			end
			if job.isStrong and player.grumble.landed then
				player.beatStacks, player.beatUntil = 3, sim.now + 1
			end
			local boss = Monsters.boss(player, field.id)
			if boss and Monsters.isAwake(boss) then
				if not landedAt then
					landedAt = sim.now
					hits, kos = player.stats.monsters.hits, player.stats.monsters.kos
				end
				result.left = boss.health
			end
			if not result.beaten then
				result.hits, result.kos = player.stats.monsters.hits - hits, player.stats.monsters.kos - kos
			end
			if player.downUntil then
				backAt = sim.now + CLIMB
			elseif backAt and sim.now < backAt then
				player.x, player.z = 0, 0
			elseif backAt then
				backAt, player.arriving = nil, nil
				player.x, player.z = field.x, field.z + field.halfZ - 2
			end
		end,
	})
	result.seconds = if result.beaten then result.beaten - landedAt else nil
	return result
end

return Brawl
