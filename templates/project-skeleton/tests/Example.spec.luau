local Example = require("../src/shared/Example")

return {
	["add sums two numbers"] = function()
		assert(Example.add(2, 3) == 5, "expected 2 + 3 to be 5")
	end,
}
