-- Les quatre gribouillis : leurs images (assets/art/gribouillis), leur taille et leur tic. Même ordre que
-- Balance.scribbles. Les tics sont joués par TroopView quand la troupe n'a rien à faire.
local Characters = {
	-- `height` : hauteur de l'autocollant en studs ; `tic` : ce qu'il fait à l'arrêt, `every` / `lasts` : en secondes
	{
		rest = "gribouillis/blot_repos",
		paint = "gribouillis/blot_peinture",
		height = 5,
		tic = "lick",
		every = 2.6,
		lasts = 1.5,
	},
	{
		rest = "gribouillis/zippy_repos",
		paint = "gribouillis/zippy_peinture",
		height = 5,
		tic = "circle",
		every = 0.6,
		lasts = 3.2,
	},
	{
		rest = "gribouillis/grumpf_repos",
		paint = "gribouillis/grumpf_peinture",
		height = 5.2,
		tic = "box",
		every = 1.8,
		lasts = 1.7,
	},
	{
		rest = "gribouillis/plume_repos",
		paint = "gribouillis/plume_peinture",
		height = 5,
		tic = "trip",
		every = 4,
		lasts = 1.9,
	},
}

return table.freeze(Characters)
