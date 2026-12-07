local dark = Color3.fromRGB(35, 42, 53)
local steel = Color3.fromRGB(91, 101, 114)

local function component(handle, name, size, offset, color, shape)
	local part = Instance.new("Part")
	part.Name = name
	part.Size = size
	part.Color = color
	part.Material = Enum.Material.SmoothPlastic
	part.CanCollide = false
	part.CanTouch = false
	part.CanQuery = false
	part.Massless = true
	part.CFrame = handle.CFrame * offset
	if shape then
		part.Shape = shape
	end
	part.Parent = handle.Parent
	local weld = Instance.new("WeldConstraint")
	weld.Part0 = handle
	weld.Part1 = part
	weld.Parent = part
end

return function(tool, config)
	local dimensions = config.Size
	local width, height, length = dimensions.X, dimensions.Y, dimensions.Z
	local handle = Instance.new("Part")
	handle.Name = "Handle"
	handle.Size = Vector3.new(width, height, 0.3)
	handle.Transparency = 1
	handle.CanCollide = false
	handle.CanTouch = false
	handle.CanQuery = false
	handle.Massless = true
	handle.Parent = tool

	local muzzle = Instance.new("Attachment")
	muzzle.Name = "Muzzle"
	muzzle.Position = Vector3.new(0, 0, -length * 0.58)
	muzzle.Parent = handle

	component(
		handle,
		"Corpo",
		Vector3.new(width, height * 0.46, length * 0.49),
		CFrame.new(0, 0, length * 0.025),
		dark
	)
	component(
		handle,
		"Trilho",
		Vector3.new(width * 0.91, height * 0.14, length * 0.46),
		CFrame.new(0, height * 0.29, length * 0.025),
		config.Color:Lerp(steel, 0.48)
	)
	component(
		handle,
		"Empunhadura",
		Vector3.new(width * 0.72, height * 0.71, 0.28),
		CFrame.new(0, -height * 0.38, length * 0.1) * CFrame.Angles(math.rad(-15), 0, 0),
		dark
	)

	local barrelWidth = width * (if config.Pellets then 0.76 else 0.46)
	component(
		handle,
		"Cano",
		Vector3.new(length * 0.38, barrelWidth, barrelWidth),
		CFrame.new(0, 0, -length * 0.39) * CFrame.Angles(0, math.rad(90), 0),
		steel,
		Enum.PartType.Cylinder
	)
	if config.Automatic or config.ScopeFov then
		component(
			handle,
			"Coronha",
			Vector3.new(width * 0.86, height * 0.49, length * 0.3),
			CFrame.new(0, -height * 0.06, length * 0.37),
			dark
		)
	end
	if config.Automatic then
		component(
			handle,
			"Carregador",
			Vector3.new(width * 0.8, height * 0.73, length * 0.15),
			CFrame.new(0, -height * 0.44, -length * 0.1) * CFrame.Angles(math.rad(11), 0, 0),
			steel
		)
	elseif config.Pellets then
		component(
			handle,
			"Bomba",
			Vector3.new(width * 0.95, height * 0.36, length * 0.27),
			CFrame.new(0, -height * 0.16, -length * 0.33),
			dark
		)
	elseif config.ScopeFov then
		component(
			handle,
			"Mira",
			Vector3.new(length * 0.28, width * 0.76, width * 0.76),
			CFrame.new(0, height * 0.57, length * 0.06) * CFrame.Angles(0, math.rad(90), 0),
			dark,
			Enum.PartType.Cylinder
		)
	end
end
