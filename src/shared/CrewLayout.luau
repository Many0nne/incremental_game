-- L'écran de l'équipe, ouvert comme un album : où se posent les cases (page de gauche) et les gribouillis trouvés (bas de la page de droite). Calcul
-- pur, testé hors Roblox, en unités de l'interface.
local CrewLayout = {
	-- Sous une case, puis sous un autocollant de la page de droite : son nom
	SLOT_NAME = 28,
	NAME = 26,
	-- Haut de la page de droite, pris par la fiche de celui qu'on regarde
	FICHE = 262,
}

-- Cette méthode permet de ranger `count` carrés dans un cadre, les plus grands possible, `most` au plus de côté, `under` unités restant libres sous
-- chacun. Renvoie leur côté et leurs centres { x, y } ; la dernière rangée, incomplète, est centrée.
function CrewLayout.grid(count: number, width: number, height: number, under: number, most: number)
	local best, columns = 0, 1
	for wide = 1, count do
		local rows = math.ceil(count / wide)
		-- À peine 7 % d'air entre deux : à dix-huit, sur un petit téléphone, un pouce en a besoin
		local side = math.min(width / wide * 0.93, height / rows * 0.96 - under, most)
		if side > best + 0.01 then
			best, columns = side, wide
		end
	end
	local rows = math.ceil(count / columns)
	local tall = height / rows
	local cells = {}
	for index = 1, count do
		local column, row = (index - 1) % columns, (index - 1) // columns
		local inRow = if row == rows - 1 then count - row * columns else columns
		cells[index] = {
			x = width / 2 + (column - (inRow - 1) / 2) * width / columns,
			y = row * tall + (tall - under) / 2,
		}
	end
	return best, cells
end

return table.freeze(CrewLayout)
