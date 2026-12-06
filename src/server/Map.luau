local Lighting = game:GetService("Lighting")
local Workspace = game:GetService("Workspace")

local Map = {}
local teal = Color3.fromRGB(60, 231, 210)
local orange = Color3.fromRGB(255, 154, 82)
local concrete = Color3.fromRGB(40, 48, 66)

local function block(parent, name, size, position, color, material)
	local part = Instance.new("Part")
	part.Name = name
	part.Anchored = true
	part.Size = size
	part.Position = position
	part.Color = color
	part.Material = material or Enum.Material.SmoothPlastic
	part.Parent = parent
	return part
end

function Map.build()
	local arena = Instance.new("Folder")
	arena.Name = "NeonArena"
	arena.Parent = Workspace

	Lighting.ClockTime = 19
	Lighting.Brightness = 2.5
	Lighting.Ambient = Color3.fromRGB(115, 120, 150)
	Lighting.OutdoorAmbient = Color3.fromRGB(110, 120, 145)

	block(arena, "Piso", Vector3.new(144, 2, 144), Vector3.new(0, 4, 0), Color3.fromRGB(26, 32, 45))
	for side = -1, 1, 2 do
		block(arena, "Muralha", Vector3.new(144, 18, 2), Vector3.new(0, 14, side * 71), concrete)
		block(arena, "Muralha", Vector3.new(2, 18, 140), Vector3.new(side * 71, 14, 0), concrete)
		block(
			arena,
			"Faixa",
			Vector3.new(138, 0.15, 0.35),
			Vector3.new(0, 5.05, side * 67),
			teal,
			Enum.Material.Neon
		)
		block(
			arena,
			"Faixa",
			Vector3.new(0.35, 0.15, 134),
			Vector3.new(side * 67, 5.05, 0),
			teal,
			Enum.Material.Neon
		)
	end

	for x = -1, 1, 2 do
		for z = -1, 1, 2 do
			block(arena, "Cobertura", Vector3.new(18, 8, 4), Vector3.new(x * 33, 9, z * 35), concrete)
			block(arena, "Cobertura", Vector3.new(4, 8, 14), Vector3.new(x * 40, 9, z * 27), concrete)
			block(arena, "Pilar", Vector3.new(8, 12, 8), Vector3.new(x * 19, 11, z * 19), concrete)
			block(
				arena,
				"Luz",
				Vector3.new(8, 0.25, 8),
				Vector3.new(x * 19, 17.1, z * 19),
				orange,
				Enum.Material.Neon
			)
		end
	end
	block(arena, "Núcleo", Vector3.new(18, 10, 12), Vector3.new(0, 10, 0), concrete)
	block(
		arena,
		"Luz do núcleo",
		Vector3.new(16, 0.3, 10),
		Vector3.new(0, 15.1, 0),
		teal,
		Enum.Material.Neon
	)

	local spawns = {}
	for _, position in ipairs({
		Vector3.new(-56, 5.5, -56),
		Vector3.new(56, 5.5, -56),
		Vector3.new(-56, 5.5, 56),
		Vector3.new(56, 5.5, 56),
		Vector3.new(0, 5.5, -56),
		Vector3.new(0, 5.5, 56),
		Vector3.new(-56, 5.5, 0),
		Vector3.new(56, 5.5, 0),
	}) do
		local spawn = Instance.new("SpawnLocation")
		spawn.Name = "Spawn"
		spawn.Size = Vector3.new(7, 1, 7)
		spawn.CFrame = CFrame.lookAt(position, Vector3.new(0, position.Y, 0))
		spawn.Anchored = true
		spawn.Neutral = true
		spawn.Duration = 0
		spawn.Color = teal
		spawn.Material = Enum.Material.Neon
		spawn.Parent = arena
		table.insert(spawns, spawn)
	end
	return spawns
end

return Map
