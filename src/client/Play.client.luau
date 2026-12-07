local ContextActionService = game:GetService("ContextActionService")
local GuiService = game:GetService("GuiService")
local HttpService = game:GetService("HttpService")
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
local pointMuzzle = require(shared:WaitForChild("WeaponPose"))
local remote = shared:WaitForChild("Combat")
local hud = require(playerGui:WaitForChild("ArenaGui"):WaitForChild("Hud")).create(playerGui, weapons)
local cameraFeel = require(script.Parent.CameraFeel)
local effects = require(script.Parent.Effects)

local firing = false
local aimingDownSight = false
local scoped = false
local selectedSlot = 0
local nextShot = 0
local firstPerson = true
local initialMinZoom = player.CameraMinZoomDistance
local initialMaxZoom = player.CameraMaxZoomDistance
local function updateCameraMode()
	local maxZoom = if firstPerson then initialMaxZoom else math.min(10, initialMaxZoom)
	player.CameraMaxZoomDistance = maxZoom
	player.CameraMinZoomDistance = if firstPerson then initialMinZoom else math.min(6, maxZoom)
	player.CameraMode = if firstPerson then Enum.CameraMode.LockFirstPerson else Enum.CameraMode.Classic
end

updateCameraMode()
StarterGui:SetCoreGuiEnabled(Enum.CoreGuiType.Health, false)
StarterGui:SetCoreGuiEnabled(Enum.CoreGuiType.Backpack, false)

local function equipped()
	local character = player.Character
	local humanoid = character and character:FindFirstChildOfClass("Humanoid")
	local tool = if humanoid and humanoid.Health > 0 then character:FindFirstChildOfClass("Tool") else nil
	local id = tool and tool:GetAttribute("WeaponId")
	return tool, id and weapons.Definitions[id], humanoid, character
end

local aimParams = RaycastParams.new()
aimParams.FilterType = Enum.RaycastFilterType.Exclude

local function aimTarget(camera, character, range)
	local point = camera.ViewportSize / 2
	local cursorRay = camera:ViewportPointToRay(point.X, point.Y)
	local viewRay = cursorRay.Direction * range
	aimParams.FilterDescendantsInstances = { character }
	local hit = Workspace:Raycast(cursorRay.Origin, viewRay, aimParams)
	return if hit then hit.Position else cursorRay.Origin + viewRay, cursorRay.Direction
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
		or Workspace:GetServerTimeNow() >= (shared:GetAttribute("RoundEndsAt") or 0)
		or (tool:GetAttribute("ReloadEndsAt") or 0) > 0
		or (tool:GetAttribute("Ammo") or 0) <= 0
	then
		return
	end

	local target, viewDirection = aimTarget(camera, character, config.Range)
	local aim = target - head.Position
	local direction = if aim:Dot(viewDirection) > 0.01 then aim.Unit else viewDirection

	nextShot = now + config.FireInterval
	local muzzle = pointMuzzle(tool, character, target, direction)
	if muzzle then
		effects.drawMuzzle(muzzle, config, weapons.Audio)
	end
	cameraFeel.kick(config, scoped)
	remote:FireServer("Fire", tool, direction)
	return true
end

remote.OnClientEvent:Connect(function(action, a, b, c, d, e)
	if action == "Shot" then
		local config = weapons.Definitions[c]
		if config then
			if d ~= player.UserId then
				effects.drawMuzzle(a, config, weapons.Audio)
			end
			effects.drawPaths(a, b, e, config, weapons.Audio)
		end
	elseif action == "Hit" then
		hud.showHit(a, b)
	elseif action == "Damage" then
		local camera = Workspace.CurrentCamera
		local root = player.Character and player.Character:FindFirstChild("HumanoidRootPart")
		if camera and root then
			local offset = a - root.Position
			hud.showDirection(
				math.atan2(camera.CFrame.RightVector:Dot(offset), camera.CFrame.LookVector:Dot(offset))
			)
		end
	elseif action == "Elimination" then
		hud.addElimination(a, b, c)
		if a == player.Name then
			hud.showElimination(b, c)
		end
	elseif action == "Pickup" then
		hud.showPickup(a, b)
	end
end)

local function blocked()
	return GuiService.MenuIsOpen or UserInputService:GetFocusedTextBox() ~= nil
end

local function beginFire()
	local tool, config, _, character = equipped()
	if config then
		firing = true
		fire(tool, config, character)
	end
end

UserInputService.InputBegan:Connect(function(input, processed)
	if processed or blocked() then
		return
	end
	if input.KeyCode == Enum.KeyCode.V then
		firstPerson = not firstPerson
		updateCameraMode()
		return
	end
	if input.UserInputType == Enum.UserInputType.MouseButton1 then
		beginFire()
	elseif input.UserInputType == Enum.UserInputType.MouseButton2 then
		aimingDownSight = true
	end
end)

UserInputService.InputEnded:Connect(function(input)
	if input.UserInputType == Enum.UserInputType.MouseButton1 then
		firing = false
	elseif input.UserInputType == Enum.UserInputType.MouseButton2 then
		aimingDownSight = false
	end
end)
UserInputService.WindowFocusReleased:Connect(function()
	firing = false
	aimingDownSight = false
end)
player.CharacterAdded:Connect(function()
	cameraFeel.resetRecoil()
	firing = false
	aimingDownSight = false
	selectedSlot = 0
	nextShot = 0
end)

local hotkeys = { Enum.KeyCode.One, Enum.KeyCode.Two, Enum.KeyCode.Three, Enum.KeyCode.Four }
local function selectSlot(slot)
	selectedSlot = slot
	remote:FireServer("Equip", slot)
end

ContextActionService:BindActionAtPriority("ArenaSlots", function(_, state, input)
	if blocked() then
		return Enum.ContextActionResult.Pass
	end
	if state == Enum.UserInputState.Begin then
		selectSlot(table.find(hotkeys, input.KeyCode))
	end
	return Enum.ContextActionResult.Sink
end, false, Enum.ContextActionPriority.High.Value, table.unpack(hotkeys))

local function touchAction(name, title, position, handler, ...)
	ContextActionService:BindAction(name, function(_, state)
		if state == Enum.UserInputState.Begin and blocked() then
			return Enum.ContextActionResult.Pass
		end
		handler(state)
		return Enum.ContextActionResult.Sink
	end, true, ...)
	ContextActionService:SetTitle(name, title)
	ContextActionService:SetPosition(name, position)
end

touchAction("ArenaFire", "TIRO", UDim2.new(1, -160, 1, -201), function(state)
	if state == Enum.UserInputState.Begin then
		beginFire()
	elseif state == Enum.UserInputState.End or state == Enum.UserInputState.Cancel then
		firing = false
	end
end, Enum.KeyCode.ButtonR2)
touchAction("ArenaReload", "RECARGA", UDim2.new(1, -152, 1, -134), function(state)
	local tool, config = equipped()
	if state == Enum.UserInputState.Begin and config then
		remote:FireServer("Reload", tool)
	end
end, Enum.KeyCode.R, Enum.KeyCode.ButtonX)
touchAction("ArenaNext", "ARMA", UDim2.new(1, -221, 1, -168), function(state)
	if state == Enum.UserInputState.Begin then
		local tool = equipped()
		local actualSlot = tool and table.find(weapons.Loadout, tool:GetAttribute("WeaponId"))
		selectSlot((actualSlot or selectedSlot) % #weapons.Loadout + 1)
	end
end, Enum.KeyCode.ButtonY)
touchAction("ArenaScope", "ZOOM", UDim2.new(1, -92, 1, -240), function(state)
	if state == Enum.UserInputState.Begin then
		aimingDownSight = true
	elseif state == Enum.UserInputState.End or state == Enum.UserInputState.Cancel then
		aimingDownSight = false
	end
end, Enum.KeyCode.ButtonL2)

local function updateSummary()
	local encoded = shared:GetAttribute("RoundSummary")
	hud.showSummary(if encoded and encoded ~= "" then HttpService:JSONDecode(encoded) else nil)
end
shared:GetAttributeChangedSignal("RoundSummary"):Connect(updateSummary)
updateSummary()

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
	hud.totals.Text = string.format(
		"TOTAL  %d ELIM.  /  %d MORTES",
		player:GetAttribute("TotalKills") or 0,
		player:GetAttribute("TotalDeaths") or 0
	)
end

RunService:BindToRenderStep("ArenaReticle", Enum.RenderPriority.Camera.Value + 1, function(dt)
	local tool, config, humanoid, character = equipped()
	local camera = Workspace.CurrentCamera
	local inputBlocked = blocked()
	local aiming = config ~= nil and camera ~= nil and not inputBlocked
	local scopeFov = if aiming and aimingDownSight then config.ScopeFov else nil
	scoped = scopeFov ~= nil
	local desktop = UserInputService.PreferredInput == Enum.PreferredInput.KeyboardAndMouse
	cameraFeel.update(dt, humanoid, aiming and not firstPerson, scopeFov, desktop)
	hud.scope.Visible = scoped
	hud.reticle.Visible = aiming
	local reloadEndsAt = if tool then tool:GetAttribute("ReloadEndsAt") or 0 else 0
	hud.showReload(
		if config and reloadEndsAt > 0
			then math.clamp(1 - (reloadEndsAt - Workspace:GetServerTimeNow()) / config.ReloadTime, 0, 1)
			else nil
	)
	UserInputService.MouseIconEnabled = not aiming
	if aiming then
		local shot = firing and config.Automatic and fire(tool, config, character)
		if not shot and not firstPerson then
			local target, direction = aimTarget(camera, character, config.Range)
			pointMuzzle(tool, character, target, direction)
		end
	elseif inputBlocked then
		firing = false
		aimingDownSight = false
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
	hud.showLoadout(tool and tool:GetAttribute("WeaponId"))
	local reloading = config ~= nil and (tool:GetAttribute("ReloadEndsAt") or 0) > 0
	hud.ammo.TextSize = if reloading then 13 else 21
	hud.ammo.Text = if not config
		then "—"
		elseif reloading then "RECARREGANDO"
		else string.format("%02d / %02d", tool:GetAttribute("Ammo") or 0, config.Magazine)
	updateRound()
	task.wait(0.1)
end
