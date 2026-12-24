-- Le même monde, The Deep End ouverte : tout ce que World.spec exige des autres zones, exigé d'elle avant l'heure. À retirer le jour où son chiffre
-- passe à 14 (Zones) : World.spec la jugera alors lui-même.
return function(T, Loader)
	require("./World.spec")(T, Loader, 14)
end
