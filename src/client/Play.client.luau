local GuiService = game:GetService("GuiService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local StarterGui = game:GetService("StarterGui")
local UserInputService = game:GetService("UserInputService")
local Workspace = game:GetService("Workspace")

local player = Players.LocalPlayer
local playerGui = player:WaitForChild("PlayerGui")
local shared = ReplicatedStorage:WaitForChild("Arena")
local weapons = require(shared:WaitForChild("Weapons"))
local remote = shared:WaitForChild("Combat")
local hud = require(playerGui:WaitForChild("ArenaGui"):WaitForChild("Hud")).create(playerGui)

local effects = Instance.new("Folder")
effects.Name = "ArenaEffects"
effects.Parent = Workspace

local firing = false
local nextShot = 0
local firstPerson = true
local initialMinZoom = player.CameraMinZoomDistance
local function updateCameraMode()
	player.CameraMinZoomDistance = if firstPerson
		then initialMinZoom
		else math.min(6, player.CameraMaxZoomDistance)
	player.CameraMode = if firstPerson then Enum.CameraMode.LockFirstPerson else Enum.CameraMode.Classic
end

updateCameraMode()
StarterGui:SetCoreGuiEnabled(Enum.CoreGuiType.Health, false)

local function equipped()
	local character = player.Character
	local humanoid = character and character:FindFirstChildOfClass("Humanoid")
	local tool = humanoid and humanoid.Health > 0 and character:FindFirstChildOfClass("Tool")
	local id = tool and tool:GetAttribute("WeaponId")
	return tool, id and weapons.Definitions[id], humanoid, character
end

local function aimPosition(camera)
	return if firstPerson then camera.ViewportSize / 2 else UserInputService:GetMouseLocation()
end

local function fire(tool, config, character)
	local camera = Workspace.CurrentCamera
	local head = character:FindFirstChild("Head")
	local now = os.clock()
	if
		not camera
		or not head
		or now < nextShot
		or shared:GetAttribute("RoundPhase") ~= "Active"
		or tool:GetAttribute("Reloading")
		or (tool:GetAttribute("Ammo") or 0) <= 0
	then
		return
	end

	local point = aimPosition(camera)
	local cursorRay = camera:ViewportPointToRay(point.X, point.Y)
	local viewRay = cursorRay.Direction * config.Range
	local params = RaycastParams.new()
	params.FilterType = Enum.RaycastFilterType.Exclude
	params.FilterDescendantsInstances = { character }
	local hit = Workspace:Raycast(cursorRay.Origin, viewRay, params)
	local target = if hit then hit.Position else cursorRay.Origin + viewRay
	local aim = target - head.Position
	local direction = if aim:Dot(cursorRay.Direction) > 0.01 then aim.Unit else cursorRay.Direction

	nextShot = now + config.FireInterval
	remote:FireServer("Fire", tool, direction)
end

local function drawTracer(origin, destination, color)
	local distance = (destination - origin).Magnitude
	if distance < 0.05 then
		return
	end
	local tracer = Instance.new("Part")
	tracer.Name = "Tracer"
	tracer.Anchored = true
	tracer.CanCollide = false
	tracer.CanTouch = false
	tracer.CanQuery = false
	tracer.CastShadow = false
	tracer.Material = Enum.Material.Neon
	tracer.Color = color
	tracer.Size = Vector3.new(0.065, 0.065, distance)
	tracer.CFrame = CFrame.lookAt((origin + destination) / 2, destination)
	tracer.Parent = effects
	task.delay(0.075, function()
		tracer:Destroy()
	end)
end

remote.OnClientEvent:Connect(function(action, a, b, c)
	if action == "Shot" then
		drawTracer(a, b, c)
	elseif action == "Hit" then
		hud.showHit(a)
	elseif action == "Elimination" then
		hud.addElimination(a, b)
	end
end)

UserInputService.InputBegan:Connect(function(input, processed)
	if processed or GuiService.MenuIsOpen then
		return
	end
	if input.KeyCode == Enum.KeyCode.V then
		firstPerson = not firstPerson
		updateCameraMode()
		return
	end
	local tool, config, _, character = equipped()
	if not config then
		return
	end
	if input.KeyCode == Enum.KeyCode.R then
		remote:FireServer("Reload", tool)
	elseif input.UserInputType == Enum.UserInputType.MouseButton1 then
		firing = true
		fire(tool, config, character)
	end
end)

UserInputService.InputEnded:Connect(function(input)
	if input.UserInputType == Enum.UserInputType.MouseButton1 then
		firing = false
	end
end)
UserInputService.WindowFocusReleased:Connect(function()
	firing = false
end)
player.CharacterAdded:Connect(function()
	firing = false
	nextShot = 0
end)

local function updateRound()
	local phase = shared:GetAttribute("RoundPhase")
	local endsAt = shared:GetAttribute("RoundEndsAt") or 0
	local seconds = math.max(0, math.ceil(endsAt - Workspace:GetServerTimeNow()))
	local clock = string.format("%02d:%02d", math.floor(seconds / 60), seconds % 60)
	if phase == "Active" then
		hud.round.Text = clock
		hud.result.Text =
			string.format("PRIMEIRO A %d ELIMINAÇÕES", shared:GetAttribute("KillTarget") or 20)
	elseif phase == "Intermission" then
		hud.round.Text = "INTERVALO " .. clock
		hud.result.Text = shared:GetAttribute("RoundResult") or ""
	else
		hud.round.Text = "AGUARDANDO"
		hud.result.Text = ""
	end
end

RunService:BindToRenderStep("ArenaReticle", Enum.RenderPriority.Camera.Value + 1, function()
	local tool, config, _, character = equipped()
	local camera = Workspace.CurrentCamera
	local blocked = GuiService.MenuIsOpen or UserInputService:GetFocusedTextBox() ~= nil
	local aiming = config ~= nil and camera ~= nil and not blocked
	hud.reticle.Visible = aiming
	UserInputService.MouseIconEnabled = not aiming
	if aiming then
		local point = aimPosition(camera)
		hud.reticle.Position = UDim2.fromOffset(point.X, point.Y)
		if firing and config.Automatic then
			fire(tool, config, character)
		end
	elseif blocked then
		firing = false
	end
end)

while true do
	local tool, config, humanoid = equipped()
	local health = humanoid and humanoid.Health or 0
	local maxHealth = humanoid and humanoid.MaxHealth or 0
	hud.health.Text = string.format("VIDA  %d", math.ceil(health))
	hud.healthFill.Size =
		UDim2.fromScale(if maxHealth > 0 then math.clamp(health / maxHealth, 0, 1) else 0, 1)
	hud.weapon.Text = if config then string.upper(config.Name) else "SEM ARMA"
	local reloading = config ~= nil and tool:GetAttribute("Reloading")
	hud.ammo.TextSize = if reloading then 13 else 21
	hud.ammo.Text = if not config
		then "—"
		elseif reloading then "RECARREGANDO"
		else string.format("%02d / %02d", tool:GetAttribute("Ammo") or 0, config.Magazine)
	updateRound()
	task.wait(0.1)
end
