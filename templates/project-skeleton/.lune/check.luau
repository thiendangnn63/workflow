-- Every check an agent must pass before handing off. Usage: lune run check
-- Exits non-zero if any step fails; prints one progress line per step.
local fs = require("@lune/fs")
local process = require("@lune/process")

local steps = {
	{ "format (stylua --check)", "stylua", { "--check", "src", "tests", ".lune" } },
	{ "lint (selene)", "selene", { "src", "tests" } },
	{ "build (rojo)", "rojo", { "build", "-o", "build/place.rbxl" } },
	{ "unit tests (lune)", "lune", { "run", "test" } },
}

-- selene's roblox std is generated, not committed
if not fs.isFile("roblox.yml") then
	table.insert(steps, 2, { "generate roblox.yml (selene)", "selene", { "generate-roblox-std" } })
end
if not fs.isDir("build") then
	fs.writeDir("build")
end

local started = os.clock()
local failed = {}
for i, step in steps do
	local label, program, args = step[1], step[2], step[3]
	local result = process.exec(program, args)
	print(
		string.format(
			"[%d/%d] %s  %s  (%.1fs)",
			i,
			#steps,
			if result.ok then "ok  " else "FAIL",
			label,
			os.clock() - started
		)
	)
	if not result.ok then
		table.insert(failed, label)
		print(result.stdout .. result.stderr)
	end
end

-- shortcut: engine tests (Jest-Lua in Studio) are not wired yet; add a step once a headless runner is chosen.
print("engine tests (Jest-Lua): not configured, skipped")

if #failed > 0 then
	print("FAILED: " .. table.concat(failed, ", "))
	process.exit(1)
end
print("all checks passed")
