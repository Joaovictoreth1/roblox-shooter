local DataStoreService = game:GetService("DataStoreService")

local Stats = {}
local store
local profiles = {}
local warned = false

local function getStore()
	if not store then
		store = DataStoreService:GetDataStore("ArenaNeonTotals_v1")
	end
	return store
end

local function total(data, key)
	local value = if type(data) == "table" then data[key] else nil
	return if type(value) == "number" and value >= 0 and value < math.huge then math.floor(value) else 0
end

local function reportUnavailable()
	if not warned then
		warn(
			"Arena Neon: DataStore indisponível; a partida e as estatísticas da sessão continuam funcionando."
		)
		warned = true
	end
end

local function publish(player, profile)
	player:SetAttribute("TotalKills", profile.kills + profile.pendingKills)
	player:SetAttribute("TotalDeaths", profile.deaths + profile.pendingDeaths)
end

function Stats.addPlayer(player)
	local profile = { kills = 0, deaths = 0, pendingKills = 0, pendingDeaths = 0, busy = true }
	profiles[player] = profile
	publish(player, profile)
	task.spawn(function()
		local ok, data = pcall(function()
			return getStore():GetAsync("u_" .. player.UserId)
		end)
		if ok then
			profile.kills = total(data, "kills")
			profile.deaths = total(data, "deaths")
			if player.Parent then
				publish(player, profile)
			end
		else
			reportUnavailable()
		end
		profile.busy = false
	end)
end

function Stats.increment(player, field)
	local profile = profiles[player]
	if profile then
		profile[field] += 1
		publish(player, profile)
	end
end

local function save(player, profile, deadline)
	while profile.busy and deadline and os.clock() < deadline do
		task.wait(0.1)
	end
	if profile.busy or profiles[player] ~= profile then
		return
	end
	local kills, deaths = profile.pendingKills, profile.pendingDeaths
	if kills == 0 and deaths == 0 then
		return
	end
	profile.busy = true
	local ok, data = pcall(function()
		return getStore():UpdateAsync("u_" .. player.UserId, function(current)
			return {
				kills = total(current, "kills") + kills,
				deaths = total(current, "deaths") + deaths,
			}
		end)
	end)
	if ok then
		profile.kills = total(data, "kills")
		profile.deaths = total(data, "deaths")
		profile.pendingKills -= kills
		profile.pendingDeaths -= deaths
		if player.Parent then
			publish(player, profile)
		end
	else
		reportUnavailable()
	end
	profile.busy = false
end

function Stats.removePlayer(player)
	local profile = profiles[player]
	if profile then
		profile.leaving = true
		save(player, profile, os.clock() + 10)
		if not profile.busy and profile.pendingKills == 0 and profile.pendingDeaths == 0 then
			profiles[player] = nil
		end
	end
end

function Stats.run()
	task.spawn(function()
		while true do
			task.wait(60)
			for player, profile in pairs(profiles) do
				task.spawn(function()
					save(player, profile)
					if
						profile.leaving
						and not profile.busy
						and profile.pendingKills == 0
						and profile.pendingDeaths == 0
					then
						profiles[player] = nil
					end
				end)
			end
		end
	end)
	game:BindToClose(function()
		local deadline = os.clock() + 25
		local remaining = 0
		for player, profile in pairs(profiles) do
			remaining += 1
			task.spawn(function()
				save(player, profile, deadline)
				remaining -= 1
			end)
		end
		while remaining > 0 and os.clock() < deadline do
			task.wait(0.1)
		end
	end)
end

return Stats
