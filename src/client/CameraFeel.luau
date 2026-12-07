local RunService = game:GetService("RunService")
local UserInputService = game:GetService("UserInputService")
local Workspace = game:GetService("Workspace")

local CameraFeel = {}
local scopedCamera
local normalFov
local normalSensitivity
local shoulderHumanoid
local shoulderOffset = Vector3.zero
local mouseLocked = false
local recoil = Vector2.zero
local leftKick = false
local kickedCamera
local baseFrame
local kickedFrame
local hiddenParts = {}

local function blend(rate, dt)
	return 1 - math.exp(-rate * dt)
end

function CameraFeel.kick(config, scoped)
	leftKick = not leftKick
	local scale = if scoped then 0.52 else 1
	local pitch = math.min(recoil.X + config.Recoil.X * scale, 4)
	local yaw = recoil.Y + config.Recoil.Y * scale * (if leftKick then -1 else 1)
	recoil = Vector2.new(pitch, yaw)
end

local function restoreRecoil()
	if kickedCamera and kickedCamera.CFrame == kickedFrame then
		kickedCamera.CFrame = baseFrame
	end
	kickedCamera = nil
end

function CameraFeel.resetRecoil()
	restoreRecoil()
	recoil = Vector2.zero
end

RunService:BindToRenderStep("ArenaCameraRestore", Enum.RenderPriority.Camera.Value - 1, function()
	restoreRecoil()
	local camera = Workspace.CurrentCamera
	local root = shoulderHumanoid and shoulderHumanoid.RootPart
	if camera and root then
		local offset = camera.CFrame.RightVector * shoulderOffset.X + Vector3.yAxis * shoulderOffset.Y
		shoulderHumanoid.CameraOffset = root.CFrame:VectorToObjectSpace(offset)
	end
	for part, transparency in pairs(hiddenParts) do
		if part.Parent then
			part.LocalTransparencyModifier = transparency
		end
	end
	table.clear(hiddenParts)
end)

local function avoidAvatarClipping(camera, humanoid)
	local character = humanoid.Parent
	local head = character and character:FindFirstChild("Head")
	if not head then
		return 0
	end
	local distance = (camera.CFrame.Position - head.Position).Magnitude
	local clearance = math.clamp((distance - 1.75) / 2.25, 0, 1)
	local fade = math.clamp((3.25 - distance) / 1.5, 0, 1)
	if fade > 0 then
		for _, part in ipairs(character:GetDescendants()) do
			if part:IsA("BasePart") and not part:FindFirstAncestorOfClass("Tool") then
				local transparency = part.LocalTransparencyModifier
				hiddenParts[part] = transparency
				part.LocalTransparencyModifier = math.max(transparency, fade)
			end
		end
	end
	return clearance
end

function CameraFeel.update(dt, humanoid, shoulder, scopeFov, desktop)
	local camera = Workspace.CurrentCamera
	if scopedCamera and scopedCamera ~= camera then
		scopedCamera.FieldOfView = normalFov
		scopedCamera = nil
	end
	if scopeFov and not scopedCamera then
		scopedCamera = camera
		normalFov = camera.FieldOfView
	end
	if scopedCamera then
		local target = scopeFov or normalFov
		local fov = scopedCamera.FieldOfView
		local nextFov = fov + (target - fov) * blend(16, dt)
		if not scopeFov and math.abs(nextFov - target) < 0.1 then
			scopedCamera.FieldOfView = target
			scopedCamera = nil
		else
			scopedCamera.FieldOfView = nextFov
		end
	end

	if scopeFov and desktop then
		if not normalSensitivity then
			normalSensitivity = UserInputService.MouseDeltaSensitivity
			UserInputService.MouseDeltaSensitivity = normalSensitivity * 0.55
		end
	elseif normalSensitivity then
		UserInputService.MouseDeltaSensitivity = normalSensitivity
		normalSensitivity = nil
	end

	if shoulderHumanoid ~= humanoid then
		if shoulderHumanoid then
			shoulderHumanoid.CameraOffset = Vector3.zero
		end
		shoulderHumanoid = humanoid
		shoulderOffset = Vector3.zero
	end
	if humanoid then
		local clearance = if shoulder and camera then avoidAvatarClipping(camera, humanoid) else 0
		local offset = Vector3.new(1.9, 0.6, 0) * clearance
		shoulderOffset = shoulderOffset:Lerp(offset, blend(14, dt))
	end
	if shoulder and desktop then
		UserInputService.MouseBehavior = Enum.MouseBehavior.LockCenter
		mouseLocked = true
	elseif mouseLocked then
		mouseLocked = false
		if UserInputService.MouseBehavior == Enum.MouseBehavior.LockCenter then
			UserInputService.MouseBehavior = Enum.MouseBehavior.Default
		end
	end

	if camera and recoil.Magnitude > 0.01 then
		baseFrame = camera.CFrame
		camera.CFrame = baseFrame * CFrame.Angles(math.rad(recoil.X), math.rad(recoil.Y), 0)
		kickedFrame = camera.CFrame
		kickedCamera = camera
		recoil *= 1 - blend(12, dt)
	else
		recoil = Vector2.zero
	end
end

return CameraFeel
