-- Mini framework de tests : describe / it / assertions, avec récapitulatif des échecs.
local Test = {
	passed = 0,
	failures = {},
	-- Posés par tests/run.luau dans chaque processus : "spec", "case" (une part) ou "merge" (leur jugement)
	mode = "spec",
	split = nil :: number?,
	case = nil :: number?,
	results = nil :: { any }?,
	result = nil :: any,
	splits = {} :: { number },
}

local scope: { string } = {}
local seen = 0

-- Cette méthode permet de regrouper des tests sous un nom commun lorsqu'un spec est structuré par module.
function Test.describe(name: string, fn: () -> ())
	table.insert(scope, name)
	fn()
	table.remove(scope)
end

-- Cette méthode permet d'exécuter un cas de test isolé lorsque fn ne lève pas d'erreur il est compté réussi.
function Test.it(name: string, fn: () -> ())
	if Test.mode ~= "spec" then
		return
	end
	local fullName = table.concat(scope, " > ") .. " > " .. name
	local ok, err = pcall(fn)
	if ok then
		Test.passed += 1
	else
		table.insert(Test.failures, { name = fullName, err = tostring(err) })
	end
end

-- Cette méthode permet de répartir un test long en cas indépendants, un processus chacun : `work(cas)` mesure
-- et rend une valeur JSON, `check(résultats)` juge le tout, dans l'ordre des cas. Il compte pour un seul test.
function Test.itSplit(name: string, cases: { any }, work: (any) -> any, check: ({ any }) -> ())
	seen += 1
	local fullName = table.concat(scope, " > ") .. " > " .. name
	if Test.mode == "spec" then
		table.insert(Test.splits, #cases)
		print("@@SPLIT " .. seen)
	elseif seen ~= Test.split then
		return
	elseif Test.mode == "case" then
		local ok, result = pcall(work, cases[Test.case])
		if ok then
			Test.result = result
		else
			table.insert(Test.failures, { name = fullName, err = tostring(result) })
		end
	else
		local ok, err = pcall(check, Test.results)
		if ok then
			Test.passed += 1
		else
			table.insert(Test.failures, { name = fullName, err = tostring(err) })
		end
	end
end

-- Cette méthode permet de vérifier une condition lorsque le message décrit l'attendu.
function Test.expect(cond: any, message: string?)
	if not cond then
		error(message or "assertion échouée", 2)
	end
end

-- Cette méthode permet de comparer deux valeurs à une tolérance près lorsque l'on manipule des flottants.
function Test.expectNear(actual: number, expected: number, eps: number?, message: string?)
	local tolerance = eps or 1e-6
	if math.abs(actual - expected) > tolerance then
		error(
			string.format(
				"%sattendu %.6f ± %g, obtenu %.6f",
				message and (message .. " : ") or "",
				expected,
				tolerance,
				actual
			),
			2
		)
	end
end

-- Cette méthode permet de comparer deux valeurs par égalité stricte.
function Test.expectEqual(actual: any, expected: any, message: string?)
	if actual ~= expected then
		error(
			string.format(
				"%sattendu %s, obtenu %s",
				message and (message .. " : ") or "",
				tostring(expected),
				tostring(actual)
			),
			2
		)
	end
end

return Test
