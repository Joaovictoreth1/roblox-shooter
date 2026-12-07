local Lighting = game:GetService("Lighting")
local Workspace = game:GetService("Workspace")

local Map = {}
local teal = Color3.fromRGB(52, 155, 154)
local orange = Color3.fromRGB(184, 113, 62)
local concrete = Color3.fromRGB(82, 93, 114)
local floor = Color3.fromRGB(63, 72, 91)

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

local function accent(parent, name, size, position, color, material)
	local part = block(parent, name, size, position, color, material)
	part.CanCollide = false
	part.CanTouch = false
	part.CanQuery = false
	part.CastShadow = false
	return part
end

function Map.build()
	local arena = Instance.new("Folder")
	arena.Name = "NeonArena"
	arena.Parent = Workspace

	Lighting.ClockTime = 15.5
	Lighting.Brightness = 2
	Lighting.ExposureCompensation = 0.12
	Lighting.Ambient = Color3.fromRGB(153, 155, 175)
	Lighting.OutdoorAmbient = Color3.fromRGB(153, 163, 183)
	Lighting.EnvironmentDiffuseScale = 0.35
	Lighting.EnvironmentSpecularScale = 0.25

	block(arena, "Piso", Vector3.new(144, 2, 144), Vector3.new(0, 4, 0), floor, Enum.Material.Concrete)
	for side = -1, 1, 2 do
		local sectorColor = if side < 0 then teal else orange
		block(arena, "Muralha", Vector3.new(144, 18, 2), Vector3.new(0, 14, side * 71), concrete)
		block(arena, "Muralha", Vector3.new(2, 18, 140), Vector3.new(side * 71, 14, 0), concrete)
		accent(
			arena,
			"Faixa",
			Vector3.new(138, 0.05, 0.35),
			Vector3.new(0, 5.025, side * 67),
			teal,
			Enum.Material.SmoothPlastic
		)
		accent(
			arena,
			"Faixa",
			Vector3.new(0.35, 0.05, 134),
			Vector3.new(side * 67, 5.025, 0),
			sectorColor,
			Enum.Material.SmoothPlastic
		)
		for lane = -1, 1, 2 do
			block(
				arena,
				"Cobertura lateral",
				Vector3.new(7, 5, 3),
				Vector3.new(side * 61, 7.5, lane * 43),
				concrete
			)
			accent(
				arena,
				"Marca lateral",
				Vector3.new(7, 0.25, 3),
				Vector3.new(side * 61, 10.125, lane * 43),
				sectorColor
			)
		end
		for stripe = 1, if side < 0 then 3 else 1 do
			accent(
				arena,
				"Marco de setor",
				Vector3.new(0.4, 7, if side < 0 then 2 else 12),
				Vector3.new(side * 69.85, 17, (stripe - 2) * 4),
				sectorColor
			)
		end
	end

	for x = -1, 1, 2 do
		for z = -1, 1, 2 do
			block(arena, "Cobertura", Vector3.new(18, 8, 4), Vector3.new(x * 33, 9, z * 35), concrete)
			block(arena, "Cobertura", Vector3.new(4, 8, 14), Vector3.new(x * 40, 9, z * 27), concrete)
			block(arena, "Pilar", Vector3.new(8, 12, 8), Vector3.new(x * 19, 11, z * 19), concrete)
			accent(
				arena,
				"Luz",
				Vector3.new(8, 0.25, 8),
				Vector3.new(x * 19, 17.1, z * 19),
				if x < 0 then teal else orange
			)
		end
	end
	block(arena, "Núcleo", Vector3.new(18, 10, 12), Vector3.new(0, 10, 0), Color3.fromRGB(105, 116, 133))
	accent(arena, "Luz do núcleo", Vector3.new(16, 0.3, 10), Vector3.new(0, 15.1, 0), teal)

	for x = -1, 1, 2 do
		for z = -1, 1, 2 do
			block(arena, "Plataforma", Vector3.new(16, 1, 14), Vector3.new(52 * x, 14, 24 * z), concrete)
			local ramp =
				block(arena, "Rampa", Vector3.new(10, 1, 22), Vector3.new(52 * x, 9.55, 8 * z), concrete)
			ramp.CFrame *= CFrame.Angles(math.rad(-24 * z), 0, 0)
			block(arena, "Guarda", Vector3.new(16, 3, 1), Vector3.new(52 * x, 16, 30 * z), concrete)
			accent(
				arena,
				"Luz da plataforma",
				Vector3.new(16, 0.2, 1),
				Vector3.new(52 * x, 17.6, 30 * z),
				if x < 0 then teal else orange
			)
			block(arena, "Barricada", Vector3.new(6, 3, 12), Vector3.new(11 * x, 6.5, 51 * z), concrete)
		end
	end

	local pickups = {}
	for side = -1, 1, 2 do
		for _, spec in ipairs({
			{
				kind = "Health",
				title = "+ VIDA",
				color = Color3.fromRGB(93, 196, 124),
				position = Vector3.new(side * 28, 7, 0),
			},
			{ kind = "Ammo", title = "MUNIÇÃO", color = orange, position = Vector3.new(0, 7, side * 26) },
		}) do
			local pad = block(
				arena,
				spec.kind,
				Vector3.new(3.6, 3, 3.6),
				spec.position,
				spec.color,
				Enum.Material.SmoothPlastic
			)
			pad.CanCollide = false
			pad.CanQuery = false
			local sign = Instance.new("BillboardGui")
			sign.Size = UDim2.fromOffset(100, 25)
			sign.StudsOffset = Vector3.new(0, 2.6, 0)
			sign.MaxDistance = 42
			sign.Parent = pad
			local title = Instance.new("TextLabel")
			title.BackgroundTransparency = 1
			title.Font = Enum.Font.GothamBold
			title.Size = UDim2.fromScale(1, 1)
			title.Text = spec.title
			title.TextColor3 = spec.color
			title.TextSize = 14
			title.TextStrokeTransparency = 0.25
			title.Parent = sign
			table.insert(pickups, { part = pad, kind = spec.kind, sign = sign })
		end
	end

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
		spawn.Material = Enum.Material.SmoothPlastic
		spawn.Parent = arena
		table.insert(spawns, spawn)
	end
	return spawns, pickups
end

return Map
