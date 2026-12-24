-- La baleine enrhumée de The Deep End : chaque dessin que le joueur finit sur sa langue la chatouille ; elle louche, gonfle les joues, inspire, puis
-- éternue. Qui est resté sur la langue s'envole avec sa troupe jusqu'au bout du récif ; ses jetons tombent autour de lui. Chaque joueur a la sienne
-- (`player.sneeze`). Règles pures, sans service Roblox ; réglages dans Balance.sneeze.
--
-- Seuls comptent les dessins qu'il a touchés, tant qu'il peint (Page.isInHand) : la troupe seule ne la fait jamais éternuer. Le compte l'attend s'il s'en va.
-- Le premier éternuement d'une partie demande moins de dessins, et paie à proportion : revenir au jeu pour le refaire ne rapporte rien.
--
-- Événements : "sneezeWarn", `seconds` avant l'éternuement ; "sneeze", vu de tous : `flies` (il s'envole), `seconds` du vol, `x`, `y`, `z` d'où il part,
-- `toX`, `toY`, `toZ` où il retombe, pieds au sol (absents s'il ne vole pas), `coins` et `ink` de tous ses jetons, qui suivent par "drop" (`by` = "sneeze").
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local ServerScriptService = game:GetService("ServerScriptService")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Balance = require(Shared:WaitForChild("Balance"))
local Fields = require(Shared:WaitForChild("Fields"))
local Layout = require(Shared:WaitForChild("Layout"))
local Server = ServerScriptService:WaitForChild("Server")
local Drops = require(Server:WaitForChild("Drops"))
local Health = require(Server:WaitForChild("Health"))
local Page = require(Server:WaitForChild("Page"))

local settings = Balance.sneeze

local Sneeze = {}

-- Cette méthode permet de donner sa baleine à un joueur qui arrive : `count` dessins comptés, fin de l'annonce en cours (nil : aucune), fin du calme, et
-- `hasSneezed` : elle a déjà éternué dans cette partie.
function Sneeze.new()
	return { count = 0, warnUntil = nil :: number?, calmUntil = 0, hasSneezed = false }
end

-- Cette méthode permet de connaître le nombre de dessins que demande le prochain éternuement.
function Sneeze.goal(state): number
	return if state.hasSneezed then settings.drawings else settings.first
end

-- Cette méthode permet de mettre à la mesure du prochain éternuement un nombre réglé pour un éternuement ordinaire : une étape du visage, un butin.
local function scaled(state, amount: number): number
	return math.round(amount * Sneeze.goal(state) / settings.drawings)
end

-- Cette méthode permet de connaître la tête de la baleine, que montre le client : "rest", "squint", "puff", "warn" (l'annonce) ou "calm" (elle se mouche).
function Sneeze.mood(state, now: number): string
	if state.warnUntil then
		return "warn"
	elseif now < state.calmUntil then
		return "calm"
	elseif state.count >= scaled(state, settings.faces[2]) then
		return "puff"
	end
	return if state.count >= scaled(state, settings.faces[1]) then "squint" else "rest"
end

-- Cette méthode permet de chatouiller la baleine lorsqu'un dessin vient d'être fini sur sa langue, de la main du joueur ; au dernier, elle s'annonce. Rien
-- ne la chatouille pendant l'annonce, ni pendant le calme.
function Sneeze.tickle(sim, player, item)
	local state = player.sneeze
	local isTickled = player.page.field.id == settings.field and Page.isInHand(item, player, sim.now)
	if not isTickled or state.warnUntil or sim.now < state.calmUntil then
		return
	end
	state.count += 1
	if state.count >= Sneeze.goal(state) then
		state.warnUntil = sim.now + settings.warn
		sim:emit({ type = "sneezeWarn", playerId = player.id, seconds = settings.warn })
	end
end

-- Cette méthode permet de savoir si un joueur est sur la langue.
local function isOnTongue(sim, player): boolean
	local field = player.page.field
	return field.id == settings.field
		and player.page:covers(player.x, player.z)
		and Fields.isInReach(field, sim.feet(player))
end

-- Cette méthode permet de trouver la page où l'on retombe ; nil si elle n'est pas dans cette partie.
local function landingField(sim): any
	for _, field in sim.fields do
		if Fields.covers(field, Layout.SNEEZE.x, Layout.SNEEZE.z) then
			return field
		end
	end
	return nil
end

-- Cette méthode permet de faire éternuer la baleine : le joueur s'envole s'il est encore sur sa langue, et les jetons tombent là où il sera.
local function blow(sim, player, isOn: boolean)
	local state = player.sneeze
	local coins, ink = scaled(state, settings.coins), scaled(state, settings.ink)
	state.count, state.warnUntil, state.calmUntil, state.hasSneezed = 0, nil, sim.now + settings.calm, true
	local field = if isOn then landingField(sim) else nil
	local event: any = {
		type = "sneeze",
		playerId = player.id,
		flies = field ~= nil,
		seconds = settings.flight,
		x = player.x,
		y = sim.feet(player),
		z = player.z,
		coins = coins,
		ink = ink,
	}
	local x, z, seconds = player.x, player.z, Balance.monsters.lootSeconds
	if field then
		x, z = Layout.SNEEZE.x, Layout.SNEEZE.z
		-- Ils l'attendent : le temps du vol ne compte pas
		seconds += settings.flight
		event.toX, event.toY, event.toZ = x, Layout.groundAt(x, z), z
		player.flyingUntil = sim.now + settings.flight + Balance.boost.graceSeconds
		-- Comme au lance-pierres : ses coups de pinceau restent acceptés malgré la vitesse
		player.boostUntil = player.flyingUntil
		player.boostSpeed = math.sqrt((x - player.x) ^ 2 + (z - player.z) ^ 2) / settings.flight
	end
	local stats = player.stats.sneeze
	stats.count += 1
	stats.flown += if field then 1 else 0
	sim:emit(event)
	if field then
		-- Sa page est déjà celle où il retombe : les jetons y restent
		sim:enterField(player, field)
	end
	Drops.scatter(sim, player, {
		coins = coins,
		ink = ink,
		tokens = settings.tokens,
		x = x,
		z = z,
		seconds = seconds,
		by = "sneeze",
	})
end

-- Cette méthode permet de faire partir l'éternuement à la fin de son annonce. Encore sur la langue, on laisse à la sortie du joueur le temps d'arriver
-- jusqu'au serveur ; à terre, elle se retient : ses jetons seraient perdus, et un seul dessin de plus la relancera.
function Sneeze.step(sim, player)
	local state = player.sneeze
	if not state.warnUntil then
		return
	elseif Health.isDown(player) then
		state.count, state.warnUntil = Sneeze.goal(state) - 1, nil
		return
	end
	local isOn = isOnTongue(sim, player)
	if sim.now >= state.warnUntil + (if isOn then Balance.monsters.grace else 0) then
		blow(sim, player, isOn)
	end
end

return table.freeze(Sneeze)
