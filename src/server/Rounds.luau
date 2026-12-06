local HttpService = game:GetService("HttpService")
local Players = game:GetService("Players")
local Workspace = game:GetService("Workspace")
local Stats = require(script.Parent.Stats)

local ROUND_TIME = 300
local INTERMISSION = 12
local KILL_TARGET = 20

local Rounds = {}
Rounds.__index = Rounds

function Rounds.new(state)
	state:SetAttribute("KillTarget", KILL_TARGET)
	local self = setmetatable({ state = state, phase = "Waiting", endsAt = 0, streaks = {} }, Rounds)
	self:setPhase("Waiting", 0, "")
	return self
end

function Rounds:setPhase(phase, duration, result, summary)
	self.phase = phase
	self.endsAt = if duration > 0 then Workspace:GetServerTimeNow() + duration else 0
	self.state:SetAttribute("RoundResult", result)
	self.state:SetAttribute("RoundSummary", if summary then HttpService:JSONEncode(summary) else "")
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
	Stats.addPlayer(player)
end

function Rounds:removePlayer(player)
	self.streaks[player] = nil
	Stats.removePlayer(player)
end

function Rounds:isActive()
	return self.phase == "Active" and Workspace:GetServerTimeNow() < self.endsAt
end

function Rounds:addDeath(player)
	player.leaderstats.Deaths.Value += 1
	self.streaks[player] = nil
	Stats.increment(player, "pendingDeaths")
end

function Rounds:addKill(player)
	local kills = player.leaderstats.Kills
	kills.Value += 1
	local streak = (self.streaks[player] or 0) + 1
	self.streaks[player] = streak
	Stats.increment(player, "pendingKills")
	if kills.Value >= KILL_TARGET then
		self:finish(player.Name)
	end
	return streak
end

function Rounds:start()
	table.clear(self.streaks)
	for _, player in ipairs(Players:GetPlayers()) do
		local stats = player:FindFirstChild("leaderstats")
		if stats then
			stats.Kills.Value = 0
			stats.Deaths.Value = 0
		end
	end
	self:setPhase("Active", ROUND_TIME, "")
end

function Rounds:finish(winner)
	local ranking = {}
	for _, player in ipairs(Players:GetPlayers()) do
		local stats = player:FindFirstChild("leaderstats")
		if stats then
			table.insert(
				ranking,
				{ name = player.Name, kills = stats.Kills.Value, deaths = stats.Deaths.Value }
			)
		end
	end
	table.sort(ranking, function(a, b)
		if a.kills ~= b.kills then
			return a.kills > b.kills
		elseif a.deaths ~= b.deaths then
			return a.deaths < b.deaths
		end
		return a.name < b.name
	end)
	local first, second = ranking[1], ranking[2]
	if not winner and first and first.kills > 0 and (not second or first.kills > second.kills) then
		winner = first.name
	end
	local result = if winner then winner .. " venceu!" else "Empate!"
	self:setPhase("Intermission", INTERMISSION, result, { ranking[1], ranking[2], ranking[3] })
end

function Rounds:run()
	Stats.run()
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
