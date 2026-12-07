local Debris = game:GetService("Debris")
local TweenService = game:GetService("TweenService")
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

local function drawMuzzle(origin, config, audio)
	local flash = part("MuzzleFlash", config.Color, Vector3.one * config.Flash, origin)
	flash.Shape = Enum.PartType.Ball
	local light = Instance.new("PointLight")
	light.Color = config.Color
	light.Range = 9
	light.Brightness = 3
	light.Parent = flash
	local report = config.Report
	sound(flash, config.ShotSound or audio.Shot, report.Pitch, report.Volume)
	if report.Pulse then
		sound(flash, audio.Impact, report.PulsePitch, report.Pulse)
	end
	task.delay(0.045, function()
		flash.Transparency = 1
		light.Enabled = false
	end)
	Debris:AddItem(flash, 1)
end

local function drawPaths(origin, paths, facing, config, audio)
	local playedImpact = false
	for _, path in ipairs(paths) do
		local destination, impacted = path[1], path[2]
		local delta = destination - origin
		local distance = delta.Magnitude
		if delta:Dot(facing) > 0.05 then
			local tracer =
				part("Tracer", config.Color, Vector3.new(0.07, 0.07, distance), (origin + destination) / 2)
			tracer.CFrame = CFrame.lookAt(tracer.Position, destination)
			TweenService:Create(tracer, TweenInfo.new(0.09), { Transparency = 1 }):Play()
			Debris:AddItem(tracer, 0.1)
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

return { drawMuzzle = drawMuzzle, drawPaths = drawPaths }
