local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Workspace = game:GetService("Workspace")

local shared = ReplicatedStorage:WaitForChild("Arena")
local weapons = require(shared.Weapons)
local Map = require(script.Parent.Map)
local Rounds = require(script.Parent.Rounds)

local RESPAWN_TIME = 3
local SPAWN_PROTECTION = 2
local random = Random.new()
local sessions = {}

Players.CharacterAutoLoads = false
local spawns = Map.build()
local rounds = Rounds.new(shared)

local remote = Instance.new("RemoteEvent")
remote.Name = "Combat"
remote.Parent = shared

local function makeWeapon(id)
	local config = weapons.Definitions[id]
	local tool = Instance.new("Tool")
	tool.Name = config.Name
	tool.CanBeDropped = false
	tool:SetAttribute("WeaponId", id)
	tool:SetAttribute("Ammo", config.Magazine)
	tool:SetAttribute("Reloading", false)

	local handle = Instance.new("Part")
	handle.Name = "Handle"
	handle.Size = config.Size
	handle.Color = config.Color
	handle.Material = Enum.Material.Neon
	handle.CanCollide = false
	handle.CanTouch = false
	handle.CanQuery = false
	handle.Massless = true
	handle.Parent = tool
	return tool, { config = config, ammo = config.Magazine, nextShot = 0, reloading = false }
end

local function equipLoadout(player, session, character)
	local backpack = player:WaitForChild("Backpack")
	local humanoid = character:FindFirstChildOfClass("Humanoid")
	if
		player.Character ~= character
		or not humanoid
		or humanoid.Health <= 0
		or sessions[player] ~= session
	then
		return
	end
	for _, id in ipairs(weapons.Loadout) do
		local tool, state = makeWeapon(id)
		session.weapons[tool] = state
		tool.Parent = backpack
	end
end

local function spawnPlayer(player)
	local session = sessions[player]
	if not session or player.Parent ~= Players then
		return
	end
	session.weapons = {}
	session.nextShot = 0
	session.countedDeath = nil
	player.RespawnLocation = spawns[random:NextInteger(1, #spawns)]
	player:LoadCharacterAsync()
	if player.Character and sessions[player] == session then
		equipLoadout(player, session, player.Character)
	end
end

local function prepareCharacter(player, session, character)
	local humanoid = character:WaitForChild("Humanoid")
	local protection = Instance.new("ForceField")
	protection.Parent = character
	task.delay(SPAWN_PROTECTION, function()
		protection:Destroy()
	end)

	humanoid.Died:Once(function()
		task.defer(function()
			if sessions[player] == session and session.countedDeath ~= character and rounds:isActive() then
				rounds:addDeath(player)
			end
		end)
		task.delay(RESPAWN_TIME, spawnPlayer, player)
	end)
end

local function setupPlayer(player)
	if sessions[player] then
		return
	end
	rounds:addPlayer(player)
	local session = { weapons = {}, nextShot = 0 }
	sessions[player] = session
	player.CharacterAdded:Connect(function(character)
		prepareCharacter(player, session, character)
	end)
	if player.Character then
		task.spawn(function()
			local character = player.Character
			prepareCharacter(player, session, character)
			equipLoadout(player, session, character)
		end)
	else
		task.spawn(spawnPlayer, player)
	end
end

local function reload(session, tool, state)
	if state.reloading or state.ammo >= state.config.Magazine then
		return
	end
	state.reloading = true
	tool:SetAttribute("Reloading", true)
	task.delay(state.config.ReloadTime, function()
		if session.weapons[tool] ~= state or tool.Parent == nil then
			return
		end
		state.ammo = state.config.Magazine
		state.reloading = false
		tool:SetAttribute("Ammo", state.ammo)
		tool:SetAttribute("Reloading", false)
	end)
end

local function applySpread(direction, degrees)
	local radius = math.tan(math.rad(degrees)) * math.sqrt(random:NextNumber())
	local angle = random:NextNumber(0, math.pi * 2)
	local up = if math.abs(direction.Y) > 0.99 then Vector3.xAxis else Vector3.yAxis
	local basis = CFrame.lookAlong(Vector3.zero, direction, up)
	return (
		basis.LookVector
		+ basis.RightVector * (radius * math.cos(angle))
		+ basis.UpVector * (radius * math.sin(angle))
	).Unit
end

local function dealDamage(attacker, result, config)
	local part = result.Instance
	local targetCharacter = part:FindFirstAncestorOfClass("Model")
	while targetCharacter and not targetCharacter:FindFirstChildOfClass("Humanoid") do
		targetCharacter = targetCharacter:FindFirstAncestorOfClass("Model")
	end
	local target = targetCharacter and Players:GetPlayerFromCharacter(targetCharacter)
	local targetSession = target and sessions[target]
	local humanoid = targetCharacter and targetCharacter:FindFirstChildOfClass("Humanoid")
	if not targetSession or target == attacker or not humanoid or humanoid.Health <= 0 then
		return
	end

	local critical = part == targetCharacter:FindFirstChild("Head")
	local before = humanoid.Health
	humanoid:TakeDamage(config.Damage * (if critical then config.HeadshotMultiplier else 1))
	if humanoid.Health >= before then
		return
	end
	remote:FireClient(attacker, "Hit", critical)
	if humanoid.Health <= 0 then
		targetSession.countedDeath = targetCharacter
		rounds:addDeath(target)
		remote:FireAllClients("Elimination", attacker.Name, target.Name)
		rounds:addKill(attacker)
	end
end

local function fire(player, character, session, tool, state, direction)
	if typeof(direction) ~= "Vector3" then
		return
	end
	local magnitude = direction.Magnitude
	if not (magnitude >= 0.99 and magnitude <= 1.01) then
		return
	end

	local now = os.clock()
	local head = character:FindFirstChild("Head")
	if not head or not head:IsA("BasePart") or state.ammo < 1 or state.reloading then
		return
	end
	local readyAt = math.max(session.nextShot, state.nextShot)
	if now + 0.025 < readyAt then
		return
	end

	local config = state.config
	local nextShot = math.max(now, readyAt) + config.FireInterval
	state.nextShot = nextShot
	session.nextShot = nextShot
	state.ammo -= 1
	tool:SetAttribute("Ammo", state.ammo)

	local origin = head.Position
	local ray = applySpread(direction.Unit, config.Spread) * config.Range
	local params = RaycastParams.new()
	params.FilterType = Enum.RaycastFilterType.Exclude
	params.FilterDescendantsInstances = { character }
	local result = Workspace:Raycast(origin, ray, params)
	local destination = if result then result.Position else origin + ray
	remote:FireAllClients("Shot", origin, destination, config.Color)
	if result and (destination - origin).Magnitude <= config.Range then
		dealDamage(player, result, config)
	end
end

remote.OnServerEvent:Connect(function(player, action, requestedTool, direction)
	if action ~= "Fire" and action ~= "Reload" then
		return
	end
	local session = sessions[player]
	local character = player.Character
	local humanoid = character and character:FindFirstChildOfClass("Humanoid")
	if not session or not humanoid or humanoid.Health <= 0 then
		return
	end
	local tool = character:FindFirstChildOfClass("Tool")
	local state = tool and session.weapons[tool]
	if not state or tool ~= requestedTool then
		return
	end
	if action == "Reload" then
		reload(session, tool, state)
	elseif rounds:isActive() then
		fire(player, character, session, tool, state, direction)
	end
end)

Players.PlayerAdded:Connect(setupPlayer)
Players.PlayerRemoving:Connect(function(player)
	local session = sessions[player]
	if session then
		session.weapons = {}
		sessions[player] = nil
	end
end)
for _, player in ipairs(Players:GetPlayers()) do
	setupPlayer(player)
end
rounds:run()
