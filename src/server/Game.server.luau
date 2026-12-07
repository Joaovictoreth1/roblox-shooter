local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Workspace = game:GetService("Workspace")

local shared = ReplicatedStorage:WaitForChild("Arena")
local weapons = require(shared.Weapons)
local pointMuzzle = require(shared.WeaponPose)
local Map = require(script.Parent.Map)
local Rounds = require(script.Parent.Rounds)
local makeWeaponModel = require(script.Parent.WeaponModel)

local RESPAWN_TIME = 3
local SPAWN_PROTECTION = 2
local random = Random.new()
local sessions = {}

Players.CharacterAutoLoads = false
local spawns, pickups = Map.build()
local rounds = Rounds.new(shared)

local remote = Instance.new("RemoteEvent")
remote.Name = "Combat"
remote.Parent = shared

local function makeWeapon(id)
	local config = weapons.Definitions[id]
	local tool = Instance.new("Tool")
	tool.Name = config.Name
	tool.CanBeDropped = false
	tool.Grip = CFrame.identity
	tool:SetAttribute("WeaponId", id)
	tool:SetAttribute("Ammo", config.Magazine)
	tool:SetAttribute("ReloadEndsAt", 0)

	makeWeaponModel(tool, config)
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
		if id == weapons.Loadout[1] then
			humanoid:EquipTool(tool)
		end
	end
end

local function chooseSpawn(player)
	local opponents = {}
	for other in pairs(sessions) do
		local character = other ~= player and other.Character
		local humanoid = character and character:FindFirstChildOfClass("Humanoid")
		local root = humanoid and humanoid.Health > 0 and humanoid.RootPart
		if root then
			table.insert(opponents, root.Position)
		end
	end

	local start = random:NextInteger(1, #spawns)
	local bestSpawn = spawns[start]
	local bestDistance = -1
	for offset = 0, #spawns - 1 do
		local spawn = spawns[(start + offset - 1) % #spawns + 1]
		local nearest = math.huge
		for _, position in ipairs(opponents) do
			local delta = position - spawn.Position
			nearest = math.min(nearest, delta:Dot(delta))
		end
		if nearest > bestDistance then
			bestSpawn = spawn
			bestDistance = nearest
		end
	end
	return bestSpawn
end

local function spawnPlayer(player)
	local session = sessions[player]
	if not session or player.Parent ~= Players then
		return
	end
	session.weapons = {}
	session.nextShot = 0
	session.countedDeath = nil
	player.RespawnLocation = chooseSpawn(player)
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
	tool:SetAttribute("ReloadEndsAt", Workspace:GetServerTimeNow() + state.config.ReloadTime)
	task.delay(state.config.ReloadTime, function()
		if session.weapons[tool] ~= state or tool.Parent == nil then
			return
		end
		state.ammo = state.config.Magazine
		state.reloading = false
		tool:SetAttribute("Ammo", state.ammo)
		tool:SetAttribute("ReloadEndsAt", 0)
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

local function collectHit(part, config, hits)
	local targetCharacter = part:FindFirstAncestorOfClass("Model")
	while targetCharacter and not targetCharacter:FindFirstChildOfClass("Humanoid") do
		targetCharacter = targetCharacter:FindFirstAncestorOfClass("Model")
	end
	local target = targetCharacter and Players:GetPlayerFromCharacter(targetCharacter)
	local humanoid = targetCharacter and targetCharacter:FindFirstChildOfClass("Humanoid")
	if not target or not sessions[target] or not humanoid or humanoid.Health <= 0 then
		return
	end

	local critical = part == targetCharacter:FindFirstChild("Head")
	local hit = hits[target]
	if not hit then
		hit = { humanoid = humanoid, character = targetCharacter, damage = 0, critical = false }
		hits[target] = hit
	end
	hit.damage += config.Damage * (if critical then config.HeadshotMultiplier else 1)
	hit.critical = hit.critical or critical
end

local function dealDamage(attacker, origin, hits)
	for target, hit in pairs(hits) do
		if not rounds:isActive() then
			break
		end
		local humanoid = hit.humanoid
		local before = humanoid.Health
		humanoid:TakeDamage(hit.damage)
		local damage = before - humanoid.Health
		if damage > 0 then
			remote:FireClient(attacker, "Hit", hit.critical, damage)
			remote:FireClient(target, "Damage", origin)
			if humanoid.Health <= 0 then
				sessions[target].countedDeath = hit.character
				rounds:addDeath(target)
				local streak = rounds:addKill(attacker)
				remote:FireAllClients("Elimination", attacker.Name, target.Name, streak)
			end
		end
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
	local params = RaycastParams.new()
	params.FilterType = Enum.RaycastFilterType.Exclude
	params.FilterDescendantsInstances = { character }
	local paths, hits = {}, {}
	direction = direction.Unit
	for _ = 1, config.Pellets or 1 do
		local ray = applySpread(direction, config.Spread) * config.Range
		local result = Workspace:Raycast(origin, ray, params)
		local destination = if result then result.Position else origin + ray
		table.insert(paths, { destination, result ~= nil })
		if result and (destination - origin).Magnitude <= config.Range then
			collectHit(result.Instance, config, hits)
		end
	end
	local visualTarget = paths[1][1]
	if config.Pellets then
		local result = Workspace:Raycast(origin, direction * config.Range, params)
		visualTarget = if result then result.Position else origin + direction * config.Range
	end
	local muzzle, facing = pointMuzzle(tool, character, visualTarget, direction)
	if muzzle then
		remote:FireAllClients("Shot", muzzle, paths, tool:GetAttribute("WeaponId"), player.UserId, facing)
	end
	dealDamage(player, origin, hits)
end

local function bindPickup(pickup)
	local pad = pickup.part
	local available = true
	pad.Touched:Connect(function(part)
		if not available or not rounds:isActive() then
			return
		end
		local character = part:FindFirstAncestorOfClass("Model")
		local player = character and Players:GetPlayerFromCharacter(character)
		local humanoid = character and character:FindFirstChildOfClass("Humanoid")
		local root = character and character:FindFirstChild("HumanoidRootPart")
		local session = player and sessions[player]
		if
			not session
			or not humanoid
			or humanoid.Health <= 0
			or not root
			or not ((root.Position - pad.Position).Magnitude <= 5)
		then
			return
		end
		local restored = 0
		if pickup.kind == "Health" then
			if humanoid.Health >= humanoid.MaxHealth then
				return
			end
			restored = math.min(40, humanoid.MaxHealth - humanoid.Health)
			humanoid.Health += restored
		else
			for tool, state in pairs(session.weapons) do
				if not state.reloading and state.ammo < state.config.Magazine then
					restored += state.config.Magazine - state.ammo
					state.ammo = state.config.Magazine
					tool:SetAttribute("Ammo", state.ammo)
				end
			end
			if restored == 0 then
				return
			end
		end
		available = false
		remote:FireClient(player, "Pickup", pickup.kind, restored)
		pad.Transparency = 1
		pickup.sign.Enabled = false
		task.delay(18, function()
			pad.Transparency = 0
			pickup.sign.Enabled = true
			available = true
		end)
	end)
end

for _, pickup in ipairs(pickups) do
	bindPickup(pickup)
end

remote.OnServerEvent:Connect(function(player, action, requestedTool, direction)
	if action ~= "Fire" and action ~= "Reload" and action ~= "Equip" then
		return
	end
	local session = sessions[player]
	local character = player.Character
	local humanoid = character and character:FindFirstChildOfClass("Humanoid")
	if not session or not humanoid or humanoid.Health <= 0 then
		return
	end
	if action == "Equip" then
		local now = os.clock()
		if now < (session.nextEquip or 0) then
			return
		end
		local id = if typeof(requestedTool) == "number"
				and requestedTool >= 1
				and requestedTool <= #weapons.Loadout
			then weapons.Loadout[requestedTool]
			else nil
		local backpack = player:FindFirstChildOfClass("Backpack")
		if not id or not backpack then
			return
		end
		for tool in pairs(session.weapons) do
			if tool.Parent == backpack and tool:GetAttribute("WeaponId") == id then
				session.nextEquip = now + 0.08
				humanoid:EquipTool(tool)
				break
			end
		end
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
		rounds:removePlayer(player)
	end
end)
for _, player in ipairs(Players:GetPlayers()) do
	setupPlayer(player)
end
rounds:run()
