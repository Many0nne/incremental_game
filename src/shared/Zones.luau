-- Les zones du monde et leurs portes : combien de gribouillis différents il faut avoir trouvés pour y entrer, et la boutique qu'on y trouve.
-- Leur emprise et leur porte sont dans Layout.ZONES, leurs pages dans Fields (`zone`). Une zone ouverte le reste. Le serveur refuse tout ce qui se
-- fait dans une zone fermée (Sim) ; la vitre, elle, n'est qu'un affichage chez le joueur (client/ZoneView).
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Layout = require(Shared:WaitForChild("Layout"))

export type Zone = {
	-- Son nom dans la sauvegarde et dans Layout.ZONES : ne jamais le changer, ni en réutiliser un
	id: string,
	-- Son nom à l'écran
	name: string,
	-- Gribouillis différents à avoir trouvés : c'est aussi le chiffre écrit sur sa porte. 0 : libre ; NEVER : pas encore bâtie
	need: number,
	-- Sa boutique (Layout.SHOPS), s'il y en a une ; le kiosque aux boulettes, en ville, est à part
	shop: string?,
}

local Zones = {
	-- Chiffre d'une zone en chantier : personne ne l'atteint, et rien d'elle ne se bâtit ni ne s'affiche (Zones.isComing)
	NEVER = 99,
}

-- Dans l'ordre où elles s'ouvrent : les cases du kiosque suffisent aux quatre premières. Bon joueur simulé, au milieu : 8, 30 et
-- 67 min. The Deep End, à 14 : 103 min (docs/design/equilibrage.md, « Le rythme d'aujourd'hui »)
Zones.LIST = {
	{ id = "downtown", name = "Downtown", need = 0, shop = "art" },
	{ id = "docks", name = "The Docks", need = 4 },
	{ id = "fair", name = "Haunted Fair", need = 8, shop = "prize" },
	{ id = "hill", name = "Dino Hill", need = 11, shop = "fossil" },
	{ id = "deep", name = "The Deep End", need = 14, shop = "wreck" },
} :: { Zone }

-- Nom des boutiques à l'écran (Layout.SHOPS)
Zones.SHOPS = { art = "Art Shop", kiosk = "Kiosk", prize = "Prize Booth", fossil = "Fossil Shop", wreck = "Wreck Shop" }

Zones.BY_ID = {} :: { [string]: Zone }
for _, zone in Zones.LIST do
	Zones.BY_ID[zone.id] = zone
end

-- Cette méthode permet de savoir si une zone est encore en chantier : ses données existent, mais le jeu n'en montre rien. nil : pas de zone, donc non.
function Zones.isComing(id: string?): boolean
	local zone = Zones.BY_ID[id or ""]
	return zone ~= nil and zone.need >= Zones.NEVER
end

-- Cette méthode permet de savoir si une boutique (Layout.SHOPS) est dans une zone en chantier : ni étagères, ni invite, ni article annoncé.
function Zones.isShopComing(shop: string): boolean
	local place = (Layout.SHOPS :: any)[shop]
	local id = if place then Layout.zoneAt(place.x, place.z) else nil
	return place ~= nil and Zones.isComing(id) and not (id and (Zones.BY_ID[id] :: any).isStocked)
end

-- Cette méthode permet de lister les murs invisibles du moment (Layout.WALLS) : ceux qui bouchent l'entrée d'une zone en chantier tombent une fois bâtie.
function Zones.walls()
	local list = {}
	for _, wall in Layout.WALLS do
		local zone = (wall :: any).untilBuilt
		if not zone or Zones.isComing(zone) then
			table.insert(list, wall)
		end
	end
	return list
end

-- Cette méthode permet de préparer les zones d'un nouveau joueur : seules les libres sont ouvertes.
function Zones.new(): { [string]: boolean }
	local open = {}
	Zones.open(open, 0)
	return open
end

-- Cette méthode permet d'ouvrir les zones que `found` gribouillis différents méritent ; renvoie celles qui viennent de s'ouvrir.
function Zones.open(open: { [string]: boolean }, found: number): { Zone }
	local fresh = {}
	for _, zone in Zones.LIST do
		if not open[zone.id] and found >= zone.need then
			open[zone.id] = true
			table.insert(fresh, zone)
		end
	end
	return fresh
end

-- Cette méthode permet de savoir si un joueur a le droit d'agir en (x, z) : sa zone est ouverte, ou ce n'est la zone de personne.
function Zones.allows(open: { [string]: boolean }, x: number, z: number): boolean
	local id = Layout.zoneAt(x, z)
	return id == nil or open[id] == true
end

-- Cette méthode permet de savoir si une boutique (Layout.SHOPS) est dans une zone ouverte.
function Zones.canShop(open: { [string]: boolean }, shop: string): boolean
	local place = Layout.SHOPS[shop]
	return place ~= nil and Zones.allows(open, place.x, place.z)
end

-- Cette méthode permet de résumer les zones ouvertes en attribut du joueur : « downtown,docks ».
function Zones.describe(open: { [string]: boolean }): string
	local list = {}
	for _, zone in Zones.LIST do
		if open[zone.id] then
			table.insert(list, zone.id)
		end
	end
	return table.concat(list, ",")
end

-- Cette méthode permet de relire ce résumé chez le client ; nil (sauvegarde pas encore là) : seules les libres.
function Zones.read(text: string?): { [string]: boolean }
	local open = Zones.new()
	for id in string.gmatch(text or "", "[^,]+") do
		open[id] = true
	end
	return open
end

return table.freeze(Zones)
