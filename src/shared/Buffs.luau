-- Ce qui agit en ce moment sur le joueur ou sur sa troupe, montré en petits carrés en haut à droite (client/BuffView). Rien que des données : en
-- ajouter un, c'est ajouter une entrée à LIST et publier son attribut dans server/init. Pas les effets des dessins : seulement ce qui aide ou gêne le joueur.
--
-- `id` : son nom ; `icon` : une image d'Art, montrée sans ses marges, ou seulement sa part `rect` { x, y, largeur, hauteur } en pixels ;
-- `name`, `words` : ce que dit la bulle, pour un enfant de 9 ans : ce que ça fait, en une phrase.
-- Attributs du joueur lus, un des deux premiers au moins :
--   `left`   secondes qui restent, 0 quand c'est fini ; `lasts` : sa durée entière, pour le voile qui descend ;
--   `on`     sans durée : vrai, un nombre au-dessus de 0, ou un mot, tant que ça agit ;
--   `isLong` il dure des minutes : son temps s'écrit dans le carré, « 14:32 » ;
--   `stacks` combien de crans : « x2 », « x3 » dans le coin (rien pour un seul).
-- `from` : attribut qui dit d'où il vient ; `looks` : pour chaque origine, les champs `icon`, `rect`, `name`, `words` qui changent.
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Balance = require(Shared:WaitForChild("Balance"))
local Drawings = require(Shared:WaitForChild("Drawings"))
local Pocket = require(Shared:WaitForChild("Pocket"))
local Premium = require(Shared:WaitForChild("Premium"))

export type Buff = {
	id: string,
	icon: string,
	rect: { number }?,
	name: string,
	words: string,
	left: string?,
	lasts: number?,
	isLong: boolean?,
	on: string?,
	stacks: string?,
	from: string?,
	looks: { [string]: { icon: string?, rect: { number }?, name: string?, words: string? } }?,
}

local Buffs = {}

-- Le carré du pochoir montre le dessin que le crayon refait
local stencils: { [string]: { icon: string?, rect: { number }?, name: string?, words: string? } } = {}
for kind, drawing in Drawings.KINDS do
	stencils[kind] = { icon = drawing.fill }
end

-- Du plus à droite au plus à gauche. Les achats en Robux d'abord : ils durent, et ce qui va et vient à côté d'eux ne les déplace pas
Buffs.LIST = {
	{
		id = "pay",
		icon = "interface/piece",
		name = "Double Pay",
		words = "You earn 2x coins!",
		left = "PayLeft",
		lasts = Premium.BY_ID.pay.seconds,
		isLong = true,
	},
	{
		id = "crewParty",
		icon = Premium.BY_ID.party.images[1],
		name = "Crew Party",
		words = "Your crew runs and paints much faster!",
		left = "PartyLeft",
		lasts = Premium.BY_ID.party.seconds,
		isLong = true,
	},
	{
		id = "vat",
		icon = "atelier/cuve",
		name = "Flying Vat",
		words = "Press POUR to sell your ink from anywhere.",
		left = "VatLeft",
		lasts = Premium.BY_ID.vat.seconds,
		isLong = true,
	},
	{
		id = "shower",
		icon = "page/bombe_rempli",
		name = "Paint Shower",
		words = "It rains paint while you are on a page!",
		left = "ShowerLeft",
		lasts = Premium.BY_ID.shower.seconds,
		isLong = true,
	},
	{
		id = "party",
		icon = "page/boombox_rempli",
		name = "Boombox party",
		words = "Your crew works faster!",
		left = "BeatLeft",
		lasts = Balance.beat.seconds,
		stacks = "BeatStacks",
		from = "BeatSource",
		looks = {
			-- La part de pizza qui dépasse du toit du camion
			truck = { icon = "decor/camion_rempli", rect = { 242, 40, 346, 200 }, name = "Pizza party" },
		},
	},
	{
		id = "shout",
		icon = "gribouillis/zippy_peinture",
		name = "Zippy's shout",
		words = "Zippy yells: your crew hurries up!",
		left = "HasteLeft",
		lasts = Balance.moves.zippy.seconds,
	},
	{
		id = "loud",
		icon = "decor/enceintes_rempli",
		name = "Wall of sound",
		words = "Your crew paints much faster near the speakers.",
		on = "Loud",
	},
	{
		id = "giant",
		icon = "gribouillis/meduz_peinture",
		name = "Giant brush",
		words = "Méduz zapped your brush: it paints a lot more!",
		left = "WideLeft",
		lasts = Balance.moves.meduz.seconds,
	},
	{
		id = "damp",
		icon = "gribouillis/ouate_peinture",
		name = "Slow-drying paint",
		words = "Ouate rains on your paint: it stays wet much longer!",
		left = "DampLeft",
		lasts = Balance.moves.ouate.seconds,
	},
	{
		id = "sign",
		icon = Pocket.BY_ID.sign.image,
		name = "Wet paint",
		words = "Around the sign, x2 drawings pay x4!",
		left = "SignLeft",
		lasts = Pocket.sign.seconds,
	},
	{
		id = "stencil",
		icon = Pocket.BY_ID.stencil.image,
		name = "Stencil",
		words = "The pencil keeps drawing the same thing.",
		on = "StencilLeft",
		stacks = "StencilLeft",
		from = "StencilKind",
		looks = stencils,
	},
	{
		id = "sheets",
		icon = "gribouillis/buvard_peinture",
		name = "Buvard's paper",
		words = "Your jars hold more ink until you pour it.",
		on = "BuvardSheets",
		stacks = "BuvardSheets",
	},
	-- Big Grumble annoncé ou posé (server/Grumble) : se voit de toute la cité
	{
		id = "grumble",
		icon = "monstres/grumble_repos",
		name = "Big Grumble",
		words = "",
		on = "GrumbleNews",
		from = "GrumbleNews",
		looks = {
			warn = { words = "The storm is angry! It will land on the castle soon." },
			court = { words = "He sulks in the castle yard. Paint there to beat him!" },
			roof = { words = "He sulks on the castle roof. Paint there to beat him!" },
		},
	},
	-- Après un KO (server/Health)
	{
		id = "rest",
		icon = "gribouillis/blot_repos",
		name = "Sleepy crew",
		words = "Your crew naps at home, then runs back to you.",
		left = "CrewRest",
		lasts = Balance.health.rest,
	},
} :: { Buff }

-- Cette méthode permet de lister ce qui agit sur le joueur, dans l'ordre de LIST ; `get` lit un de ses attributs. Champs de chacun : `id`, `icon`,
-- `rect`, `name`, `words`, `stacks` (nil sans cran), `left` et `lasts` (nil sans durée), `isLong`.
function Buffs.read(get: (name: string) -> any)
	local list = {}
	for _, buff in Buffs.LIST do
		local left = if buff.left then tonumber(get(buff.left)) or 0 else nil
		local on = if buff.on then get(buff.on) else nil
		if
			(left and left > 0)
			or on == true
			or (type(on) == "number" and on > 0)
			or (type(on) == "string" and on ~= "")
		then
			local look = (buff.looks and buff.from and buff.looks[tostring(get(buff.from))] or {}) :: any
			table.insert(list, {
				id = buff.id,
				icon = look.icon or buff.icon,
				rect = if look.icon then look.rect else buff.rect,
				name = look.name or buff.name,
				words = look.words or buff.words,
				stacks = if buff.stacks then tonumber(get(buff.stacks)) else nil,
				left = left,
				lasts = buff.lasts,
				isLong = buff.isLong == true,
			})
		end
	end
	return list
end

return table.freeze(Buffs)
