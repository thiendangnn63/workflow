local fs = require("@lune/fs")
local process = require("@lune/process")
local roblox = require("@lune/roblox")
local serde = require("@lune/serde")

local path = assert(process.args[1], "Supply a Roblox model file.")
local models = roblox.deserializeModel(fs.readFile(path))
local parts = {}

local function collect(instance)
	if not instance:IsA("BasePart") or instance.Transparency == 1 then
		return
	end
	assert(instance.ClassName == "Part", "Use Studio to preview " .. instance.ClassName .. " " .. instance.Name)
	assert(instance.Transparency == 0, "Use Studio to preview transparent part " .. instance.Name)
	local shape = instance.Shape
	assert(
		shape == roblox.Enum.PartType.Block
			or shape == roblox.Enum.PartType.Ball
			or shape == roblox.Enum.PartType.Cylinder,
		"Use Studio to preview " .. tostring(shape) .. " " .. instance.Name
	)
	local mesh = instance:FindFirstChildWhichIsA("DataModelMesh")
	if mesh then
		assert(
			shape == roblox.Enum.PartType.Block
				and mesh:IsA("SpecialMesh")
				and mesh.MeshType == roblox.Enum.MeshType.Sphere
				and mesh.MeshId == ""
				and mesh.TextureId == ""
				and mesh.Scale == roblox.Vector3.one
				and mesh.Offset == roblox.Vector3.zero
				and mesh.VertexColor == roblox.Vector3.one,
			"Use Studio to preview mesh on " .. instance.Name
		)
	end
	local size = instance.Size
	local color = instance.Color
	table.insert(parts, {
		frame = { instance.CFrame:GetComponents() },
		size = { size.X, size.Y, size.Z },
		color = { color.R * 255, color.G * 255, color.B * 255 },
		sphere = mesh ~= nil or shape == roblox.Enum.PartType.Ball,
		cylinder = shape == roblox.Enum.PartType.Cylinder,
	})
end

for _, root in models do
	collect(root)
	for _, instance in root:GetDescendants() do
		collect(instance)
	end
end
assert(#parts > 0, "The model has no visible parts to preview.")
print(serde.encode("json", parts))
