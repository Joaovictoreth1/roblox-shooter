local Debris = game:GetService("Debris")
local Workspace = game:GetService("Workspace")

local effects = Instance.new("Folder")
effects.Name = "ArenaEffects"
effects.Parent = Workspace

local function part(name, color, size, position)
	local item = Instance.new("Part")
	item.Name = name
	item.Anchored = true
	item.CanCollide = false
	item.CanTouch = false
	item.CanQuery = false
	item.CastShadow = false
	item.Material = Enum.Material.Neon
	item.Color = color
	item.Size = size
	item.Position = position
	item.Parent = effects
	return item
end

local function sound(parent, id, pitch, volume)
	local audio = Instance.new("Sound")
	audio.SoundId = id
	audio.PlaybackSpeed = pitch
	audio.Volume = volume
	audio.RollOffMaxDistance = 100
	audio.Parent = parent
	audio:Play()
end

return function(origin, paths, config, audio)
	local flash = part("MuzzleFlash", config.Color, Vector3.one * 0.72, origin)
	flash.Shape = Enum.PartType.Ball
	local light = Instance.new("PointLight")
	light.Color = config.Color
	light.Range = 9
	light.Brightness = 3
	light.Parent = flash
	sound(flash, config.ShotSound or audio.Shot, config.Pitch or 1, 0.45)
	task.delay(0.06, function()
		flash.Transparency = 1
		light.Enabled = false
	end)
	Debris:AddItem(flash, 1)

	local playedImpact = false
	for _, path in ipairs(paths) do
		local destination, impacted = path[1], path[2]
		local distance = (destination - origin).Magnitude
		if distance > 0.05 then
			local tracer =
				part("Tracer", config.Color, Vector3.new(0.07, 0.07, distance), (origin + destination) / 2)
			tracer.CFrame = CFrame.lookAt(tracer.Position, destination)
			Debris:AddItem(tracer, 0.065)
		end
		if impacted then
			local impact = part("Impact", config.Color, Vector3.one * 0.42, destination)
			impact.Shape = Enum.PartType.Ball
			if not playedImpact then
				sound(impact, audio.Impact, 1.4, 0.18)
				playedImpact = true
			end
			task.delay(0.14, function()
				impact.Transparency = 1
			end)
			Debris:AddItem(impact, 0.8)
		end
	end
end
