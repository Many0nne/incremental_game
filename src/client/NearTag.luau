-- Étiquettes du monde (prix, noms) : on ne les voit que tout près, et elles arrivent en fondu. De loin, rien ne réclame le joueur : refusé par le
-- bêta-testeur (#69). Toute nouvelle étiquette du monde passe par ici.
local NearTag = {}

-- Un fondu complet dure ce temps (s), même quand l'étiquette est demandée d'un coup
local FADE_SECONDS = 0.25
-- Ce qui pâlit dans une étiquette, par genre d'élément
local FADES = {
	Frame = { "BackgroundTransparency" },
	TextLabel = { "BackgroundTransparency", "TextTransparency" },
	ImageLabel = { "ImageTransparency" },
	UIStroke = { "Transparency" },
}

-- Cette méthode permet de savoir combien une étiquette se voit, de 0 à 1, à `gap` studs : entière jusqu'à `near`, plus rien dès `far`.
function NearTag.opacity(gap: number, near: number, far: number): number
	return math.clamp((far - gap) / (far - near), 0, 1)
end

-- Cette méthode permet de confier une étiquette une fois construite : elle commence cachée.
function NearTag.new(gui: BillboardGui, near: number, far: number)
	local items = {}
	for _, item in gui:GetDescendants() do
		for _, property in FADES[item.ClassName] or {} do
			local base = (item :: any)[property]
			if base < 1 then
				table.insert(items, { item = item :: any, property = property, base = base })
			end
		end
	end
	gui.Enabled = false
	return { gui = gui, near = near, far = far, items = items, opacity = 0, shown = 0 }
end

-- Cette méthode permet de montrer une étiquette à chaque image selon la distance au sol entre le joueur (`from`) et ce qu'elle nomme (`at`).
-- `isAsked` : vrai pour la montrer d'où qu'il soit, faux pour la cacher. Renvoie vrai si elle se voit.
function NearTag.step(tag, dt: number, from: Vector3?, at: Vector3, isAsked: boolean?): boolean
	local goal = 0
	if isAsked ~= nil then
		goal = if isAsked then 1 else 0
	elseif from then
		goal = NearTag.opacity(math.sqrt((from.X - at.X) ^ 2 + (from.Z - at.Z) ^ 2), tag.near, tag.far)
	end
	local most = dt / FADE_SECONDS
	tag.opacity += math.clamp(goal - tag.opacity, -most, most)
	-- Par vingtièmes : un pas de plus ne repeint pas tout
	local shown = math.round(tag.opacity * 20) / 20
	if tag.shown ~= shown then
		tag.shown = shown
		tag.gui.Enabled = shown > 0
		for _, fade in tag.items do
			fade.item[fade.property] = 1 - (1 - fade.base) * shown
		end
	end
	return shown > 0
end

return table.freeze(NearTag)
