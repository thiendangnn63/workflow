-- Unit tests for pure-logic modules. Runs every tests/*.spec.luau in plain Luau (no Roblox engine).
-- A spec returns { ["name"] = function() ... end }; a test fails by erroring.
-- Usage: lune run test
local fs = require("@lune/fs")
local process = require("@lune/process")

local specs = {}
for _, name in fs.readDir("tests") do
	if name:match("%.spec%.luau$") then
		table.insert(specs, name)
	end
end
table.sort(specs)

local cases = {}
for _, file in specs do
	local ok, suite = pcall(require, "../tests/" .. file:gsub("%.luau$", ""))
	if not ok then
		table.insert(cases, {
			file = file,
			name = "(load)",
			fn = function()
				error(suite, 0)
			end,
		})
	else
		local names = {}
		for name in suite do
			table.insert(names, name)
		end
		table.sort(names)
		for _, name in names do
			table.insert(cases, { file = file, name = name, fn = suite[name] })
		end
	end
end

local started = os.clock()
local failed = 0
for i, case in cases do
	local ok, err = pcall(case.fn)
	local status = if ok then "ok" else "FAIL"
	print(string.format("[%d/%d] %s  %s > %s  (%.2fs)", i, #cases, status, case.file, case.name, os.clock() - started))
	if not ok then
		failed += 1
		print("    " .. tostring(err))
	end
end
print(string.format("%d passed, %d failed, %d total", #cases - failed, failed, #cases))
process.exit(if failed > 0 then 1 else 0)
