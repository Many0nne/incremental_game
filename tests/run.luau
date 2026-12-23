-- Point d'entrée des tests : `lune run tests/run.luau [spec…]` depuis la racine du repo.
-- Exécute tests/specs/*.spec.luau (ou les seules specs nommées) et sort en code 1 si un test échoue.
-- Chaque spec tourne dans son processus, et chaque cas d'un `T.itSplit` aussi ; CHECK_JOBS borne leur nombre.
local fs = require("@lune/fs")
local luau = require("@lune/luau")
local process = require("@lune/process")
local roblox = require("@lune/roblox")
local serde = require("@lune/serde")
local stdio = require("@lune/stdio")
local task = require("@lune/task")

local Loader = require("./lib/Loader")
local Test = require("./lib/Test")

local SPECS_DIR = "tests/specs"
-- Dernière ligne de la sortie d'un processus fils : son absence signale un plantage
local RESULT = "@@RESULT "

-- Cette méthode permet à un processus fils d'exécuter sa spec, ou la seule part de son `itSplit` demandée.
local function work(name: string, mode: string, split: number?, case: number?, file: string?)
	Test.mode, Test.split, Test.case = mode, split, case
	if mode == "merge" then
		Test.results = serde.decode("json", fs.readFile(file :: string))
	end
	local path = SPECS_DIR .. "/" .. name
	local env = { Vector3 = roblox.Vector3, CFrame = roblox.CFrame, Instance = roblox.Instance }
	local ok, err = pcall(function()
		local spec = luau.load(fs.readFile(path), { debugName = path, environment = env })()
		spec(Test, Loader)
	end)
	if not ok then
		table.insert(Test.failures, { name = path .. " (chargement)", err = tostring(err) })
	end
	print("\n" .. RESULT .. serde.encode("json", {
		passed = Test.passed,
		failures = Test.failures,
		splits = Test.splits,
		result = Test.result,
	}))
end

if process.args[1] == "@work" then
	local _, name, mode, split, case, file = table.unpack(process.args)
	work(name, mode, tonumber(split), tonumber(case), file)
	process.exit(0)
end

local specs = {}
for _, name in fs.readDir(SPECS_DIR) do
	if string.match(name, "%.spec%.luau$") then
		table.insert(specs, name)
	end
end
table.sort(specs)

-- Des noms de specs en arguments (`Framing`, `Framing.spec.luau` ou son chemin) : elles seules
if #process.args > 0 then
	local wanted = {}
	for _, argument in process.args do
		local name = string.gsub(string.match(argument, "[^/\\]*$") :: string, "%.spec%.luau$", "") .. ".spec.luau"
		if not table.find(specs, name) then
			print("Spec inconnue : " .. argument)
			process.exit(1)
		end
		table.insert(wanted, name)
	end
	table.sort(wanted)
	specs = wanted
end

local cores = tonumber(process.env.NUMBER_OF_PROCESSORS)
if not cores then
	local found, nproc = pcall(process.exec, "nproc", {})
	cores = found and tonumber((string.gsub(nproc.stdout, "%s", ""))) or 2
end
local limit = math.max(1, math.floor(tonumber(process.env.CHECK_JOBS) or math.min(cores, 6)))

local queue: { () -> () } = {}

-- Cette méthode permet de lancer un processus fils et de relire son résultat ; un plantage devient un échec.
local function spawn(label: string, args: { string })
	local child = process.create("lune", { "run", "tests/run.luau", "@work", table.unpack(args) })
	-- Les deux tubes sont vidés pendant que le fils tourne : un tube plein le figerait (`process.exec` aussi)
	local stderr: string? = nil
	task.spawn(function()
		stderr = child.stderr:readToEnd() or ""
	end)
	local stdout = child.stdout:readToEnd() or ""
	while not stderr do
		task.wait(0.01)
	end
	local status = child:status()
	local output, encoded = string.match(stdout, "^(.-)\n?" .. RESULT .. "([^\n]*)\n?$")
	if status.ok and encoded then
		local reply = serde.decode("json", encoded)
		reply.output = output .. stderr
		return reply
	end
	return {
		passed = 0,
		output = "",
		splits = {},
		failures = {
			{ name = label .. " (processus arrêté, code " .. status.code .. ")", err = stdout .. stderr },
		},
	}
end

-- Cette méthode permet de mettre en file les parts d'un `itSplit`, puis leur jugement quand la dernière a fini.
local function enqueueSplit(name: string, split: number, count: number, store)
	local label = SPECS_DIR .. "/" .. name
	local results, failures, outputs, remaining = {}, {}, {}, count
	local function merge()
		table.insert(queue, function()
			-- Par un fichier : sous Linux, fermer l'entrée d'un fils ne lui en signale pas la fin, et il attendrait sans fin
			local temp = process.env.TMPDIR or process.env.TEMP or "/tmp"
			local file = `{temp}/check-{os.time()}-{math.random(1e9)}.json`
			fs.writeFile(file, serde.encode("json", results))
			local reply = spawn(label, { name, "merge", tostring(split), "0", file })
			fs.removeFile(file)
			-- ce que les parts ont écrit précède le jugement, dans l'ordre des cas
			reply.output = table.concat(outputs) .. reply.output
			store(reply)
		end)
	end
	if count == 0 then
		merge()
	end
	for case = 1, count do
		table.insert(queue, function()
			local part = `{label}, part {case}/{count}`
			local reply = spawn(part, { name, "case", tostring(split), tostring(case) })
			results[case] = reply.result
			failures[case] = reply.failures[1]
			outputs[case] = reply.output
			remaining -= 1
			if remaining > 0 then
				return
			end
			for index = 1, count do
				if failures[index] then
					store({ passed = 0, output = table.concat(outputs), failures = { failures[index] } })
					return
				end
			end
			merge()
		end)
	end
end

local replies = {}
for index, name in specs do
	table.insert(queue, function()
		local reply = spawn(SPECS_DIR .. "/" .. name, { name, "spec" })
		reply.merged = {}
		replies[index] = reply
		for split, count in reply.splits do
			enqueueSplit(name, split, count, function(merged)
				reply.merged[split] = merged
			end)
		end
	end)
end

-- La file s'allonge pendant qu'on la vide : on s'arrête quand plus rien n'attend ni ne tourne
local running, started = 0, 0
while started < #queue or running > 0 do
	while running < limit and started < #queue do
		started += 1
		running += 1
		local job = queue[started]
		task.spawn(function()
			local ok, err = pcall(job)
			running -= 1
			if not ok then
				print("ÉCHEC du lanceur de tests : " .. tostring(err))
				process.exit(1)
			end
		end)
	end
	task.wait(0.02)
end

-- Sorties et échecs dans l'ordre des specs, quel que soit l'ordre de fin
local passed, failures = 0, {}
local function count(reply)
	passed += reply.passed
	table.move(reply.failures, 1, #reply.failures, #failures + 1, failures)
end

for index in specs do
	local reply = replies[index]
	count(reply)
	local output = reply.output
	for split, merged in reply.merged do
		count(merged)
		-- la sortie du jugement reprend la place de l'`itSplit` dans celle de la spec
		output = string.gsub(output, "@@SPLIT " .. split .. "\r?\n", function()
			return merged.output
		end)
	end
	output = string.gsub(output, "@@SPLIT %d+\r?\n", "")
	if output ~= "" then
		stdio.write(output)
	end
end

for _, failure in failures do
	print("ÉCHEC  " .. failure.name .. "\n       " .. failure.err)
end
print(string.format("\n%d réussi(s), %d échec(s) sur %d spec(s)", passed, #failures, #specs))

process.exit(#failures == 0 and 0 or 1)
