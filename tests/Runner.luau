--!strict
-- Minimal spec runner shared by Lune (tools/run-tests.luau) and Studio (Server/Dev/TestRunner).
-- A spec module returns function(t, M) where M holds the modules under test.

local Runner = {}

local function describe(value: any): string
	if type(value) == "string" then
		return string.format("%q", value)
	end
	return tostring(value)
end

local function deepEqual(a: any, b: any): boolean
	if a == b then
		return true
	end
	if type(a) ~= "table" or type(b) ~= "table" then
		return false
	end
	for k, v in a do
		if not deepEqual(v, b[k]) then
			return false
		end
	end
	for k in b do
		if a[k] == nil then
			return false
		end
	end
	return true
end

export type T = {
	test: (name: string, fn: () -> ()) -> (),
	eq: (actual: any, expected: any, message: string?) -> (),
	deepEq: (actual: any, expected: any, message: string?) -> (),
	ok: (condition: any, message: string?) -> (),
}

-- Runs every spec; returns allPassed, passedCount, failedCount.
function Runner.run(specs: { { name: string, fn: (T, any) -> () } }, modules: any, log: (...any) -> ()): (boolean, number, number)
	local passed, failed = 0, 0
	for _, spec in specs do
		local tests: { { name: string, fn: () -> () } } = {}
		local t: T = {
			test = function(name, fn)
				table.insert(tests, { name = name, fn = fn })
			end,
			eq = function(actual, expected, message)
				if actual ~= expected then
					error(("%sexpected %s, got %s"):format(if message then message .. ": " else "", describe(expected), describe(actual)), 2)
				end
			end,
			deepEq = function(actual, expected, message)
				if not deepEqual(actual, expected) then
					error(("%stables differ"):format(if message then message .. ": " else ""), 2)
				end
			end,
			ok = function(condition, message)
				if not condition then
					error(message or "expected a truthy value", 2)
				end
			end,
		}
		local loaded, loadErr = pcall(spec.fn, t, modules)
		if not loaded then
			failed += 1
			log(("FAIL  %s (spec failed to load): %s"):format(spec.name, tostring(loadErr)))
			continue
		end
		for _, case in tests do
			local ok, err = pcall(case.fn)
			if ok then
				passed += 1
			else
				failed += 1
				log(("FAIL  %s > %s: %s"):format(spec.name, case.name, tostring(err)))
			end
		end
	end
	log(("Tests: %d passed, %d failed"):format(passed, failed))
	return failed == 0, passed, failed
end

return Runner
