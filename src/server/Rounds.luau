local Players = game:GetService("Players")
local Workspace = game:GetService("Workspace")

local ROUND_TIME = 300
local INTERMISSION = 12
local KILL_TARGET = 20

local Rounds = {}
Rounds.__index = Rounds

function Rounds.new(state)
	state:SetAttribute("KillTarget", KILL_TARGET)
	local self = setmetatable({ state = state, phase = "Waiting", endsAt = 0 }, Rounds)
	self:setPhase("Waiting", 0, "")
	return self
end

function Rounds:setPhase(phase, duration, result)
	self.phase = phase
	self.endsAt = if duration > 0 then Workspace:GetServerTimeNow() + duration else 0
	self.state:SetAttribute("RoundResult", result)
	self.state:SetAttribute("RoundEndsAt", self.endsAt)
	self.state:SetAttribute("RoundPhase", phase)
end

function Rounds:addPlayer(player)
	local stats = Instance.new("Folder")
	stats.Name = "leaderstats"
	for _, name in ipairs({ "Kills", "Deaths" }) do
		local count = Instance.new("IntValue")
		count.Name = name
		count.Parent = stats
	end
	stats.Parent = player
end

function Rounds:isActive()
	return self.phase == "Active" and Workspace:GetServerTimeNow() < self.endsAt
end

function Rounds:addDeath(player)
	player.leaderstats.Deaths.Value += 1
end

function Rounds:addKill(player)
	local kills = player.leaderstats.Kills
	kills.Value += 1
	if kills.Value >= KILL_TARGET then
		self:setPhase("Intermission", INTERMISSION, player.Name .. " venceu!")
	end
end

function Rounds:start()
	for _, player in ipairs(Players:GetPlayers()) do
		local stats = player:FindFirstChild("leaderstats")
		if stats then
			stats.Kills.Value = 0
			stats.Deaths.Value = 0
		end
	end
	self:setPhase("Active", ROUND_TIME, "")
end

function Rounds:finish()
	local winner = nil
	local high = 0
	local tied = false
	for _, player in ipairs(Players:GetPlayers()) do
		local stats = player:FindFirstChild("leaderstats")
		local kills = if stats then stats.Kills.Value else 0
		if kills > high then
			winner, high, tied = player, kills, false
		elseif kills == high then
			tied = true
		end
	end
	local result = if winner and not tied then winner.Name .. " venceu!" else "Empate!"
	self:setPhase("Intermission", INTERMISSION, result)
end

function Rounds:run()
	while true do
		local hasPlayers = #Players:GetPlayers() > 0
		if not hasPlayers and self.phase ~= "Waiting" then
			self:setPhase("Waiting", 0, "")
		elseif hasPlayers and self.phase == "Waiting" then
			self:setPhase("Intermission", INTERMISSION, "Preparando a arena")
		elseif self.phase == "Intermission" and Workspace:GetServerTimeNow() >= self.endsAt then
			self:start()
		elseif self.phase == "Active" and not self:isActive() then
			self:finish()
		end
		task.wait(0.25)
	end
end

return Rounds
