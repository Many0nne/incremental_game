-- La tournée du joueur simulé dans la cité du ciel (docs/design/ciel.md, partie 4) : pots pleins, il vend son encre à la cuve ou il l'apporte à l'étage
-- suivant, en peignant la vraie route au-dessus du vide ; pots vides sur un rocher, il saute et le nuage le ramène. Il remplit ses pots aux cerfs-volants, et
-- à la cour tant qu'il peint le château. Bot le fait peindre ; ce module décide où il va. Sert à tools/ciel.luau, à Pay et à City.spec.
local Bot = require("./Bot")
local Deep = require("./Deep")
local Gear = require("./Gear")

local Tour = {}
Tour.__index = Tour

-- L'ordre d'un joueur raisonnable
Tour.ORDER = {
	"mill",
	"light",
	"castle",
	"mill",
	"castle",
	"bell",
	"light",
	"castle",
	"bell",
	"castle",
	"castle",
	"castle",
}

local TOWN, CASTLE = "skyTown", "skyCastle"
-- D'une île à l'autre : le bord que l'on quitte, puis celui où l'on arrive
local ROADS = {
	[`{TOWN}>{CASTLE}`] = { { 0, -615 }, { 0, -722 } },
	[`{TOWN}>skyLight`] = { { 70, -606 }, { 134, -676 } },
	[`{TOWN}>skyBell`] = { { -78, -606 }, { -134, -684 } },
	[`{CASTLE}>skyLight`] = { { 66, -738 }, { 132, -704 } },
	[`{CASTLE}>skyBell`] = { { -66, -738 }, { -132, -708 } },
}
-- Là où il se tient pour peindre, et vers où ; le château : au pied de la marche
local STANDS = {
	mill = { x = -60, z = -574, dirX = -1, dirZ = 0 },
	light = { x = 143, z = -686, dirX = 0.8, dirZ = -0.6 },
	bell = { x = -143, z = -696, dirX = -0.8, dirZ = -0.6 },
}
-- Pots au-dessus de cette part : il rentre par la route plutôt que d'en perdre la moitié en sautant
local WORTH_ROAD = 0.25
-- Secondes du haricot, pour remonter après un KO
local CLIMB = 3

-- Cette méthode permet de préparer la tournée d'un joueur ; `kit` : { loader, sim, player, step (la marche de Bot), order, sells, hesitation }. `sells` : la
-- part de ses voyages où il vend ; `home` : la seule page où il peint, il y revient toujours (tests/lib/Combo) ; `errands` : partie entière, il fait les quêtes
-- de Loopy, achète à la Cloud Shop et redescend faire ses achats (Bot, `climbs`) ; `reads` : secondes pour lire une réplique.
function Tour.new(kit)
	local loader = kit.loader
	return setmetatable({
		Balance = loader:require("src/shared/Balance"),
		City = loader:require("src/shared/City"),
		Fields = loader:require("src/shared/Fields"),
		Layout = loader:require("src/shared/Layout"),
		Lift = loader:require("src/shared/Lift"),
		Sky = loader:require("src/shared/Sky"),
		Quests = loader:require("src/server/Quests"),
		Story = loader:require("src/shared/Story"),
		Upgrades = loader:require("src/shared/Upgrades"),
		Wallet = loader:require("src/server/Wallet"),
		sim = kit.sim,
		player = kit.player,
		walkTo = kit.step,
		order = kit.order,
		sells = kit.sells or 0,
		hesitation = kit.hesitation or 0,
		home = kit.home,
		errands = kit.errands,
		reads = kit.reads,
		-- Page où il va remplir ses pots, et ce qu'il fait de ceux qu'il porte : "sell", ou { id, floor }
		field = kit.home or "kites",
		job = nil,
		rank = 1,
		-- Voyages à vendre qu'il se doit encore
		owed = 0,
		route = nil,
		here = TOWN,
		isJumping = false,
		waitUntil = 0,
		nextStroke = 0,
		seq = 0,
		spare = 10,
		pavedAt = 0,
		-- Étages finis : { id, floor, at (secondes), trips } ; voyages jusqu'ici, pour peindre et pour vendre
		floors = {},
		trips = 0,
		sales = 0,
	}, Tour)
end

-- Cette méthode permet de nommer l'île qui porte un point ; nil au-dessus du vide, et sur un îlot, où ses routes ne passent pas.
function Tour:islandAt(x: number, z: number): string?
	for _, island in self.Sky.ISLANDS do
		if not island.isStone and math.abs(x - island.x) <= island.halfX and math.abs(z - island.z) <= island.halfZ then
			return island.id
		end
	end
	return nil
end

-- Cette méthode permet de savoir si un point est sur la même île que son joueur.
function Tour:isNear(x: number, z: number): boolean
	return self:islandAt(x, z) == self:islandAt(self.player.x, self.player.z)
end

-- Cette méthode permet de lister les points d'une île à une autre ; sans route directe, on repasse par celle d'arrivée.
function Tour:roads(from: string, to: string)
	if from == to then
		return {}
	end
	local way = ROADS[`{from}>{to}`]
	if way then
		return { way[1], way[2] }
	end
	way = ROADS[`{to}>{from}`]
	if way then
		return { way[2], way[1] }
	end
	local points = self:roads(from, TOWN)
	for _, point in self:roads(TOWN, to) do
		table.insert(points, point)
	end
	return points
end

-- Cette méthode permet de poser la route devant soi, avec les vraies règles et à la cadence d'un client.
function Tour:pave(goalX: number, goalZ: number)
	local sim, player, set = self.sim, self.player, self.Balance.road
	self.spare = math.min(self.spare + set.rush / set.gap * (sim.now - self.pavedAt), 10)
	self.pavedAt = sim.now
	local dx, dz = goalX - player.x, goalZ - player.z
	local length = math.sqrt(dx * dx + dz * dz)
	if length < 0.01 or self.spare < 1 then
		return
	end
	local list = {}
	local hasFloor = self.Layout.hasFloor
	for _, spot in
		sim.road:plan(player.x, player.z, dx / length, dz / length, sim.now, true, math.floor(self.spare), hasFloor)
	do
		self.seq += 1
		self.spare -= 1
		table.move({ self.seq, spot.x, spot.z }, 1, 3, #list + 1, list)
	end
	if #list > 0 then
		sim:pave(player.id, list)
	end
end

-- Cette méthode permet d'avancer vers un point de la cité, par la route et les escaliers ; `floor` : l'étage du château qu'il va peindre, d'en dessous.
-- Mêmes réponses que la marche de Bot : arrivé, et la direction.
function Tour:walk(x: number, z: number, floor: number?): (boolean, number, number)
	local player = self.player
	local goal = self:islandAt(x, z) or TOWN
	local last = if floor then floor - 1 else self.Sky.storeyAt(x, z) or 0
	local key = `{goal}:{last}`
	self.here = self:islandAt(player.x, player.z) or self.here
	if not self.route or self.route.key ~= key then
		local points = self:roads(self.here, goal)
		for storey = (self.Sky.storeyAt(player.x, player.z) or 0) + 1, last do
			local stair = self.Sky.CASTLE[storey]
			local side = math.sign(stair.x)
			table.insert(points, { side * 8, stair.z })
			table.insert(points, { side * 41, stair.z })
			table.insert(points, { side * 41, stair.z - 8 })
		end
		self.route = { key = key, points = points }
	end
	local point = self.route.points[1]
	if not point then
		return self.walkTo(x, z)
	end
	self:pave(point[1], point[2])
	local arrived, dirX, dirZ = self.walkTo(point[1], point[2])
	if arrived then
		table.remove(self.route.points, 1)
	end
	return false, dirX, dirZ
end

-- Cette méthode permet de repartir de l'île d'arrivée : ramené par le nuage, ou remonté après un KO.
function Tour:land()
	local wallet = self.player.wallet
	self.route, self.here = nil, TOWN
	if self.isJumping then
		self.isJumping = false
	elseif self.home then
		-- L'avion ne porte pas l'encre : il vend d'abord ce qui lui reste
		self.job = if wallet.Ink > self.Wallet.capacity(wallet) * self.Balance.plane.most then "sell" else "leave"
	elseif not self.job or wallet.Ink < self.Wallet.capacity(wallet) * 0.6 then
		-- Tombé en chemin : il n'a plus de quoi y retourner
		self.job, self.field = nil, "kites"
		self.isBack = true
	end
end

-- Cette méthode permet de prendre un vol de shared/Lift : il marche jusqu'à son disque, puis demande au serveur. Bot le pose à l'arrivée (`arrive`).
function Tour:fly(way: string)
	local spot = self.Lift.spot(way)
	if self:walk(spot.x, spot.z) then
		self.sim:request(self.player.id, "lift", way)
	end
end

-- Cette méthode permet de repartir de là où un vol l'a posé.
function Tour:arrive()
	self.route, self.here = nil, self:islandAt(self.player.x, self.player.z) or TOWN
end

-- Cette méthode permet de revenir à sa seule page (`home`), pots vides ; le château, par l'avion : sans encre, pas de route. Renvoie vrai quand il est sur
-- son île.
function Tour:goHome(): boolean
	local page = self.Fields.find(self.home)
	if self:islandAt(page.x, page.z) == self.here then
		return true
	end
	self:fly("plane")
	return false
end

-- Cette méthode permet de replacer dans la cité un joueur réveillé chez lui ; renvoie la fin de sa montée.
function Tour:revive(): number
	self.player.x, self.player.z = self.Sky.START.x, self.Sky.START.z
	self.isJumping = false
	if self.home then
		-- Le chemin depuis son atelier compte, mais il ne change pas de page
		self.job = nil
	end
	self:land()
	return self.sim.now + CLIMB
end

-- Cette méthode permet de décider ce qu'il fait de ses pots pleins : le voyage à vendre qu'il se doit, sinon l'étage suivant de sa liste.
function Tour:pick()
	local id = self.order[self.rank]
	local isAtCourt = self.here == CASTLE and id == "castle"
	if not id or self.owed >= 1 and not isAtCourt then
		self.sales += 1
		self.owed = math.max(self.owed - 1, 0)
		return "sell"
	end
	self.trips += 1
	self.owed += self.sells / (1 - self.sells)
	return { id = id, floor = self.City.next(self.player.city, id) }
end

-- Cette méthode permet de savoir si, pots vides, il peut aller jusqu'à un point : sur la même île, ou au château par l'avion, qui ne part que de l'arrivée.
-- D'ailleurs, il marcherait dans le vide ; la course attend qu'il y repasse.
function Tour:canReach(x: number, z: number): boolean
	local goal = self:islandAt(x, z)
	return goal == self.here or self.here == TOWN and goal == CASTLE and self.player.city.castle.floors > 0
end

-- Cette méthode permet d'aller, pots vides, jusqu'à un point que `canReach` accepte. Renvoie vrai à l'arrivée.
function Tour:reach(x: number, z: number): boolean
	if self.here ~= self:islandAt(x, z) then
		self:fly("plane")
		return false
	end
	return (self:walk(x, z))
end

-- Cette méthode permet de faire ce qui l'attend entre deux remplissages, pots vides : Loopy, la Cloud Shop, puis la ville. Renvoie vrai s'il est occupé.
function Tour:run(): boolean
	local sim, player, wallet = self.sim, self.player, self.player.wallet
	if not self.errands or wallet.Ink > self.Wallet.capacity(wallet) * self.Balance.plane.most then
		return false
	end
	local quest, entry = self.Quests.current(player.quests, "loopy")
	local book = self.Quests.book(player.quests)
	book.city = player.city
	local spot = self.Story.place("loopy", book)
	if quest and (not entry or entry.isReady) and self:canReach(spot.x, spot.z) then
		if self.here == self:islandAt(spot.x, spot.z) and self.Story.canTalk("loopy", book, player.x, player.z, -4) then
			if sim:talk(player.id, if entry then "finish" else "accept", quest.id) then
				self.waitUntil = sim.now + self.reads * #(if entry then quest.thanks else quest.offer)
			end
		else
			self:reach(spot.x, spot.z)
		end
		return true
	end
	local kind, item = self.errands.nextCloud()
	local counter = kind and self.Layout.SHOPS[item.shop].counter
	if counter and self:canReach(counter.x, counter.z) then
		if self:reach(counter.x, counter.z) then
			self.errands.buy(kind, item)
			self.waitUntil = sim.now + self.hesitation
		end
		return true
	elseif self.here == TOWN and self.errands.wantsTown() then
		self:fly("down")
		return true
	end
	return false
end

-- Cette méthode permet de repartir remplir ses pots, une fois vidés : à la cour s'il y peint encore, sinon aux cerfs-volants. Renvoie vrai quand il y est
-- libre de peindre.
function Tour:leave(): boolean
	if self.home then
		return self:goHome()
	elseif not self.isJumping and self:run() then
		return false
	end
	local player = self.player
	local id = self.order[self.rank]
	-- Un étage commencé se finit d'abord ; ensuite, il se doit peut-être de vendre
	local isBusy = id == "castle" and player.city.castle.spent > 0
	if self.here == CASTLE and id and (isBusy or self.owed < 1) then
		self.field = "court"
		return true
	end
	self.field = "kites"
	if self.here == TOWN then
		return true
	elseif player.wallet.Ink > self.Wallet.capacity(player.wallet) * WORTH_ROAD then
		self:walk(0, -540)
		return false
	end
	-- Il court droit dans le vide, sans peindre
	self.isJumping = true
	self.walkTo(player.x + (if player.x < 0 then -60 else 60), player.z)
	return false
end

-- Cette méthode permet de mener la tournée, à chaque pas, tant qu'il porte ses pots ; renvoie vrai quand il retourne peindre sur `field`.
function Tour:step(): boolean
	local sim, player = self.sim, self.player
	local wallet = player.wallet
	if self.isBack then
		self.isBack = false
		return true
	elseif sim.now < self.waitUntil then
		return false
	elseif self.job == "leave" then
		if self:leave() then
			self.job = nil
			return true
		end
		return false
	end
	self.job = self.job or self:pick()
	local job = self.job
	if job == "sell" then
		local vat = self.Sky.VAT
		if (self.Sky.storeyAt(player.x, player.z) or 0) == #self.Balance.city.buildings.castle.floors then
			-- De la terrasse, le toboggan géant mène à la cuve
			self:fly("top")
		else
			self:walk(vat.x, vat.z)
		end
		if wallet.Ink == 0 then
			self.job, self.waitUntil = "leave", sim.now + self.hesitation
		end
		return false
	end
	if player.city[job.id].floors >= job.floor then
		table.insert(self.floors, { id = job.id, floor = job.floor, at = sim.now, trips = self.trips })
		self.rank += 1
		self.job, self.waitUntil = "leave", sim.now + self.hesitation
		return false
	elseif wallet.Ink == 0 then
		self.job, self.waitUntil = "leave", sim.now + self.hesitation
		return false
	end
	local stand = STANDS[job.id]
	if not stand then
		stand = { x = 0, z = self.Sky.site("castle", job.floor).z + 5, dirX = 0, dirZ = -1 }
	end
	if self:walk(stand.x, stand.z, if job.id == "castle" then job.floor else nil) and sim.now >= self.nextStroke then
		self.nextStroke = sim.now + self.Upgrades.strokeInterval(wallet.BrushNotch)
		sim:stroke(player.id, player.x, player.z, stand.dirX, stand.dirZ)
	end
	return false
end

-- Cette méthode permet de jouer une tournée entière, équipement « baignoire » d'un bon joueur ; `job` : { order (Tour.ORDER sinon), sells, minutes, seed, pot
-- (palier des pots), brush (pinceau de la Cloud Shop, sans cran), city ({ [bâtiment] = étages déjà finis }), tail (1 : il a la queue du Fossil Shop), prize (prime du grand dessin des cerfs-volants, à l'essai), home (la seule page où il peint), until (il s'arrête une
-- fois sa liste finie) }. Renvoie le relevé de Bot, celui de la tournée dans `tour`, et
-- les pièces par minute.
function Tour.play(job)
	local loader = Deep.sky()
	local profile, stage = Gear.PROFILES.bon, Gear.stage("baignoire")
	local meter = Gear.meter(job.minutes)
	local log = Bot.play(loader, job.minutes, {
		seed = (job.seed or 1) * 97,
		hesitation = profile.hesitation,
		lost = profile.lost,
		gear = {
			brush = job.brush or stage.brush,
			notch = if job.brush then 0 else stage.notch,
			pot = job.pot or stage.pot,
			page = stage.page,
			tail = job.tail,
			team = table.move(Gear.TEAM, 1, stage.size, 1, {}),
		},
		stand = "kites",
		city = job.city or {},
		tour = {
			make = Tour.new,
			order = job.order or Tour.ORDER,
			sells = job.sells,
			home = job.home,
			["until"] = job["until"],
		},
		tune = if job.prize
			then function(own)
				own:require("src/shared/Fields").find("kites").prize = job.prize
			end
			else nil,
		-- Il se bat contre Big Grumble quand il est sur sa page
		hunts = true,
		onStep = meter.onStep,
	})
	return log, if log.minutes >= job.minutes then meter.read() else nil
end

return Tour
