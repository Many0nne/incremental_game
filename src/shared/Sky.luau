-- Le monde du ciel, à l'essai (issue #141) : des îles, et le vide entre elles, qu'on traverse sur la route que l'on peint (shared/Road). Il est au sud du
-- monde et bien plus haut, jamais au-dessus de lui : chaque point de la carte garde ainsi un seul sol.
--
-- Il n'existe que dans Studio : `install` l'ajoute aux listes du jeu (Zones, Layout, Fields) avant qu'on ne les lise. Ailleurs, rien de lui n'est nulle
-- part. Son chiffre est Zones.NEVER : seul le panneau d'essai (server/TrialStart) y mène.
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Fields = require(Shared:WaitForChild("Fields"))
local Layout = require(Shared:WaitForChild("Layout"))
local Zones = require(Shared:WaitForChild("Zones"))

-- Hauteur des îles et de la route ; milieu de l'île de départ
local Y, X, Z = 200, 135, 640
-- Dessins des pages : ceux du fond de la mer, sans grand dessin
local KINDS = { "oyster", "jelly", "puffer", "diver", "sub", "shark", "spray" }

local Sky = {
	ID = "sky",
	Y = Y,
	-- Là où l'on arrive, et où le nuage ramène ; on y regarde le nord, la première route droit devant
	START = { x = X, z = Z + 22 },
	AREA = { minX = X - 260, maxX = X + 240, minZ = Z - 400, maxZ = Z + 90 },
}

-- Les îles et le début de route déjà peint (`isPaint`). Une page est à 16 studs au moins du bord de son île, plus loin que ne porte le pinceau : peindre
-- un dessin ne pose jamais de route. Le premier trou fait 7 studs, du bout de `skyStub` à `skyStep`
Sky.ISLANDS = {
	{ id = "skyStart", zone = "sky", x = X, z = Z, halfX = 40, halfZ = 34, y = Y },
	{ id = "skyStub", zone = "sky", x = X, z = Z - 39, halfX = 5, halfZ = 5, y = Y, isPaint = true },
	{ id = "skyStep", zone = "sky", x = X, z = Z - 60, halfX = 10, halfZ = 9, y = Y },
	{ id = "skyNear", zone = "sky", x = X - 115, z = Z - 90, halfX = 44, halfZ = 38, y = Y },
	{ id = "skyFar", zone = "sky", x = X + 40, z = Z - 309, halfX = 52, halfZ = 44, y = Y },
}

-- Cette méthode permet de décrire la page d'une île : à son milieu, `small` et `medium` dessins.
local function page(
	id: string,
	island: number,
	halfX: number,
	halfZ: number,
	small: number,
	medium: number,
	gain: number
)
	local spot = Sky.ISLANDS[island]
	return {
		id = id,
		zone = "sky",
		x = spot.x,
		z = spot.z,
		halfX = halfX,
		halfZ = halfZ,
		y = Y + Layout.PAGE_Y,
		small = small,
		medium = medium,
		kinds = KINDS,
		work = 3.4,
		gain = gain,
	}
end

-- Plus l'île est loin, plus elle rapporte
Sky.PAGES = {
	page("skyStart", 1, 24, 18, 6, 0, 2),
	page("skyNear", 4, 28, 22, 8, 2, 3.2),
	page("skyFar", 5, 36, 28, 12, 5, 6),
}

local isInstalled = false

-- Cette méthode permet d'ajouter le ciel au jeu, dans Studio, avant tout autre module qui lit ces listes ; sans effet la deuxième fois.
function Sky.install()
	if isInstalled then
		return
	end
	isInstalled = true
	local zone = { id = Sky.ID, name = "The Sky", need = Zones.NEVER }
	table.insert(Zones.LIST, zone)
	Zones.BY_ID[Sky.ID] = zone;
	(Layout.ZONES :: any)[Sky.ID] = Sky.AREA
	for _, island in Sky.ISLANDS do
		table.insert(Layout.TERRACES, island)
	end
	for _, field in Sky.PAGES do
		table.insert(Fields.LIST, field :: any)
	end
	Layout.setAir({ area = Sky.AREA, y = Y })
end

-- Cette méthode permet de savoir si le ciel est dans cette partie.
function Sky.isOn(): boolean
	return isInstalled
end

-- Cette méthode permet de savoir si un point est dans le ciel, îles comprises.
function Sky.covers(x: number, z: number): boolean
	return isInstalled and Layout.zoneAt(x, z) == Sky.ID
end

return Sky
