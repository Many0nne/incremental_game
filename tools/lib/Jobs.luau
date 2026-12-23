-- Répartit des parties simulées entre plusieurs processus. Un outil qui s'en sert répond à `@work <parties en JSON>` par `Jobs.reply`.
local process = require("@lune/process")
local serde = require("@lune/serde")
local task = require("@lune/task")

local Jobs = {}

-- Cette méthode permet de jouer les parties confiées à ce processus, et de finir là, lorsque l'outil a été lancé par `playAll`.
function Jobs.reply(play: (any) -> any)
	if process.args[1] ~= "@work" then
		return
	end
	local rows = {}
	for _, job in serde.decode("json", process.args[2]) do
		table.insert(rows, play(job))
	end
	print("@@" .. serde.encode("json", rows))
	process.exit(0)
end

-- Cette méthode permet de jouer une liste de parties avec l'outil `tool`, JOBS processus à la fois (6 par défaut) ; renvoie les relevés
-- dans le même ordre.
function Jobs.playAll(tool: string, jobs: { any }): { any }
	local limit = tonumber(process.env.JOBS) or 6
	-- Paquets assez gros pour amortir le démarrage d'un processus, assez petits pour finir ensemble
	local size = math.clamp(math.ceil(#jobs / limit / 6), 1, 8)
	local rows, cursor, running = {}, 1, 0
	while cursor <= #jobs or running > 0 do
		while cursor <= #jobs and running < limit do
			local first, pack = cursor, table.move(jobs, cursor, math.min(cursor + size - 1, #jobs), 1, {})
			cursor += size
			running += 1
			task.spawn(function()
				local result = process.exec("lune", { "run", tool, "@work", serde.encode("json", pack) })
				local line = string.match(result.stdout, "@@([^\r\n]+)")
				if not line then
					print("partie échouée : " .. result.stdout .. result.stderr)
					process.exit(1)
				end
				for index, row in serde.decode("json", line) do
					rows[first + index - 1] = row
				end
				running -= 1
			end)
		end
		task.wait(0.02)
	end
	return rows
end

-- Cette méthode permet de prendre la valeur du milieu d'une liste.
function Jobs.median(list: { number }): number
	local sorted = table.clone(list)
	table.sort(sorted)
	return sorted[math.ceil(#sorted / 2)]
end

-- Cette méthode permet de calculer une moyenne et son erreur type.
function Jobs.mean(list: { number }): (number, number)
	local sum, squares = 0, 0
	for _, value in list do
		sum += value
	end
	for _, value in list do
		squares += (value - sum / #list) ^ 2
	end
	return sum / #list, math.sqrt(squares / math.max(#list - 1, 1) / #list)
end

return Jobs
