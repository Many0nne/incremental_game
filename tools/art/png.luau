-- Lecture des PNG de assets/art/ sous Lune, sans dépendance : 8 bits, RGBA, non entrelacés, comme les écrit build.mjs.
local fs = require("@lune/fs")
local serde = require("@lune/serde")

local Png = {}

-- Cette méthode permet de lire un entier de 4 octets, gros-boutiste, lorsqu'on parcourt les blocs du fichier.
local function word(data: string, at: number): number
	local a, b, c, d = string.byte(data, at, at + 3)
	return a * 16777216 + b * 65536 + c * 256 + d
end

-- Cette méthode permet d'obtenir l'opacité (0 à 255) de chaque pixel d'une image lorsqu'on mesure ce qui y est dessiné ;
-- renvoie un tampon d'un octet par pixel, la largeur et la hauteur.
function Png.alpha(path: string): (buffer, number, number)
	local data = fs.readFile(path)
	assert(string.sub(data, 1, 8) == "\137PNG\r\n\26\n", `{path} : pas un PNG (pointeur LFS ? lancer git lfs pull)`)
	local width, height = word(data, 17), word(data, 21)
	local depth, kind, _, _, interlace = string.byte(data, 25, 29)
	assert(depth == 8 and kind == 6 and interlace == 0, `{path} : format non géré (attendu : RGBA 8 bits)`)
	local packed, at = {}, 9
	while at < #data do
		local length = word(data, at)
		if string.sub(data, at + 4, at + 7) == "IDAT" then
			table.insert(packed, string.sub(data, at + 8, at + 7 + length))
		end
		at += length + 12
	end
	local raw = buffer.fromstring(serde.decompress("zlib", table.concat(packed)))
	local alpha = buffer.create(width * height)
	local stride = width * 4 + 1
	-- Chaque ligne est codée par rapport à ses voisines ; chaque canal est indépendant, seule l'opacité est décodée
	for y = 0, height - 1 do
		local filter = buffer.readu8(raw, y * stride)
		for x = 0, width - 1 do
			local value = buffer.readu8(raw, y * stride + 1 + x * 4 + 3)
			local left = if x > 0 then buffer.readu8(alpha, y * width + x - 1) else 0
			local up = if y > 0 then buffer.readu8(alpha, (y - 1) * width + x) else 0
			if filter == 1 then
				value += left
			elseif filter == 2 then
				value += up
			elseif filter == 3 then
				value += (left + up) // 2
			elseif filter == 4 then
				local corner = if x > 0 and y > 0 then buffer.readu8(alpha, (y - 1) * width + x - 1) else 0
				local guess = left + up - corner
				local dl, du, dc = math.abs(guess - left), math.abs(guess - up), math.abs(guess - corner)
				value += if dl <= du and dl <= dc then left elseif du <= dc then up else corner
			end
			buffer.writeu8(alpha, y * width + x, value % 256)
		end
	end
	return alpha, width, height
end

return Png
