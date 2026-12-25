-- Un jeu où The Deep End s'ouvre à 14 gribouillis, comme le jour où elle sera complète : ses pages, sa boutique, ses quatre gribouillis. Le chiffre se
-- change avant de charger quoi que ce soit d'autre : la liste des gribouillis se fait d'après lui (Characters).
local Loader = require("./Loader")

local Deep = { NEED = 14 }

-- Cette méthode permet de créer un chargeur dont la zone est ouverte ; mêmes paramètres que `Loader.new`.
function Deep.new(services: { [string]: any }?, globals: { [string]: any }?)
	local loader = Loader.new(services, globals)
	loader:require("src/shared/Zones").BY_ID.deep.need = Deep.NEED
	return loader
end

-- Cette méthode permet de créer un chargeur dont la zone est encore en chantier, quel que soit son chiffre dans le jeu ; mêmes paramètres.
function Deep.closed(services: { [string]: any }?, globals: { [string]: any }?)
	local loader = Loader.new(services, globals)
	local Zones = loader:require("src/shared/Zones")
	Zones.BY_ID.deep.need = Zones.NEVER
	return loader
end

-- Cette méthode permet de créer un chargeur où The Deep End est ouverte et la cité du ciel installée, comme dans Studio ; mêmes paramètres.
function Deep.sky(services: { [string]: any }?, globals: { [string]: any }?)
	local loader = Deep.new(services, globals)
	loader:require("src/shared/Sky").install()
	return loader
end

-- Cette méthode permet de créer un chargeur où la cité du ciel s'ouvre à son vrai chiffre, comme le jour où elle sera complète : son gribouillis, Flash,
-- existe alors ; mêmes paramètres.
function Deep.city(services: { [string]: any }?, globals: { [string]: any }?)
	local loader = Deep.sky(services, globals)
	local Sky = loader:require("src/shared/Sky")
	loader:require("src/shared/Zones").BY_ID[Sky.ID].need = Sky.NEED
	return loader
end

return Deep
