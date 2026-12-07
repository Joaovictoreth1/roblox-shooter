local UserInputService = game:GetService("UserInputService")

local Hud = {}
local dark = Color3.fromRGB(15, 20, 32)
local edge = Color3.fromRGB(47, 66, 84)
local white = Color3.fromRGB(240, 249, 255)
local muted = Color3.fromRGB(176, 197, 219)
local teal = Color3.fromRGB(80, 242, 222)
local orange = Color3.fromRGB(255, 159, 91)
local green = Color3.fromRGB(95, 255, 134)

local function frame(parent, size, position, color)
	local item = Instance.new("Frame")
	item.Size = size
	item.Position = position
	item.BackgroundColor3 = color
	item.BorderSizePixel = 0
	item.Parent = parent
	return item
end

local function panel(parent, width, height, x, offsetX, y, offsetY)
	local item = frame(parent, UDim2.fromOffset(width, height), UDim2.new(x, offsetX, y, offsetY), dark)
	item.AnchorPoint = Vector2.new(x, y)
	item.BackgroundTransparency = 0.12
	local corner = Instance.new("UICorner")
	corner.CornerRadius = UDim.new(0, 8)
	corner.Parent = item
	local stroke = Instance.new("UIStroke")
	stroke.Color = edge
	stroke.Parent = item
	return item
end

local function label(parent, content, size, color, position, bounds, align)
	local item = Instance.new("TextLabel")
	item.BackgroundTransparency = 1
	item.Font = Enum.Font.GothamBold
	item.Text = content
	item.TextSize = size
	item.TextColor3 = color
	item.TextXAlignment = align or Enum.TextXAlignment.Left
	item.TextTruncate = Enum.TextTruncate.AtEnd
	item.Position = position
	item.Size = bounds
	item.Parent = parent
	return item
end

function Hud.create(playerGui, weapons)
	local screen = Instance.new("ScreenGui")
	screen.Name = "ArenaHUD"
	screen.IgnoreGuiInset = true
	screen.ScreenInsets = Enum.ScreenInsets.None
	screen.ResetOnSpawn = false
	screen.DisplayOrder = 10
	screen.Parent = playerGui

	local roundPanel = panel(screen, 250, 87, 0.5, 0, 0, 58)
	local center = Enum.TextXAlignment.Center
	label(
		roundPanel,
		"ARENA NEON  /  TODOS CONTRA TODOS",
		11,
		teal,
		UDim2.fromOffset(0, 7),
		UDim2.new(1, 0, 0, 17),
		center
	)
	local round = label(roundPanel, "", 24, white, UDim2.fromOffset(0, 24), UDim2.new(1, 0, 0, 26), center)
	local result = label(roundPanel, "", 12, muted, UDim2.fromOffset(8, 50), UDim2.new(1, -16, 0, 15), center)
	local totals = label(roundPanel, "", 11, muted, UDim2.fromOffset(8, 66), UDim2.new(1, -16, 0, 15), center)

	local podium = panel(screen, 292, 150, 0.5, 0, 0.5, 0)
	podium.Visible = false
	podium.ZIndex = 3
	local heading =
		label(podium, "TOP 3 DA RODADA", 18, teal, UDim2.fromOffset(16, 12), UDim2.new(1, -32, 0, 24))
	heading.ZIndex = 4
	local rows = {}
	for place = 1, 3 do
		local line = label(
			podium,
			"",
			14,
			white,
			UDim2.fromOffset(16, 39 + 31 * (place - 1)),
			UDim2.new(1, -32, 0, 28)
		)
		line.ZIndex = 4
		rows[place] = line
	end

	local healthPanel = panel(screen, 144, 58, 0, 16, 1, -22)
	local health = label(healthPanel, "VIDA", 14, white, UDim2.fromOffset(12, 7), UDim2.new(1, -24, 0, 23))
	local bar = frame(healthPanel, UDim2.new(1, -24, 0, 6), UDim2.fromOffset(12, 36), edge)
	local healthFill = frame(bar, UDim2.fromScale(1, 1), UDim2.fromScale(0, 0), teal)

	local ammoPanel = panel(screen, 148, 70, 1, -16, 1, -22)
	local weapon = label(ammoPanel, "SEM ARMA", 13, teal, UDim2.fromOffset(12, 8), UDim2.new(1, -24, 0, 17))
	local ammo = label(ammoPanel, "—", 21, white, UDim2.fromOffset(12, 28), UDim2.new(1, -24, 0, 30))
	local reloadBar = frame(ammoPanel, UDim2.new(1, -24, 0, 3), UDim2.fromOffset(12, 60), edge)
	local reloadFill = frame(reloadBar, UDim2.fromScale(0, 1), UDim2.fromOffset(0, 0), orange)
	reloadBar.Visible = false

	local slotStrip = panel(screen, 284, 36, 0.5, 0, 1, -96)
	local slots = {}
	for slot, id in ipairs(weapons.Loadout) do
		local config = weapons.Definitions[id]
		local card =
			frame(slotStrip, UDim2.fromOffset(66, 26), UDim2.fromOffset(5 + (slot - 1) * 69, 5), edge)
		local text = label(
			card,
			string.format("%d %s", slot, string.upper(config.Name:match("^%S+"))),
			10,
			white,
			UDim2.fromScale(0, 0),
			UDim2.fromScale(1, 1),
			center
		)
		slots[id] = { card = card, text = text, color = config.Color }
	end

	local notices = frame(screen, UDim2.fromOffset(268, 51), UDim2.fromScale(0.5, 0.68), dark)
	notices.AnchorPoint = Vector2.new(0.5, 0.68)
	notices.BackgroundTransparency = 1
	local elimination = label(notices, "", 15, teal, UDim2.fromOffset(0, 0), UDim2.new(1, 0, 0, 25), center)
	local pickup = label(notices, "", 13, green, UDim2.fromOffset(0, 25), UDim2.new(1, 0, 0, 23), center)
	elimination.TextStrokeTransparency = 0.2
	pickup.TextStrokeTransparency = 0.2
	local toastVersions = {}
	local function showToast(item, text)
		local version = (toastVersions[item] or 0) + 1
		toastVersions[item] = version
		item.Text = text
		task.delay(1.8, function()
			if toastVersions[item] == version then
				item.Text = ""
			end
		end)
	end

	local feed = frame(screen, UDim2.fromOffset(280, 100), UDim2.fromOffset(16, 154), dark)
	feed.BackgroundTransparency = 1

	local function layoutForInput()
		local touch = UserInputService.PreferredInput == Enum.PreferredInput.Touch
		slotStrip.Position = if touch then UDim2.new(0.5, 0, 0, 150) else UDim2.new(0.5, 0, 1, -96)
		slotStrip.AnchorPoint = Vector2.new(0.5, if touch then 0 else 1)
		feed.Position = UDim2.fromOffset(16, if touch then 194 else 154)
	end
	UserInputService:GetPropertyChangedSignal("PreferredInput"):Connect(layoutForInput)
	layoutForInput()
	local layout = Instance.new("UIListLayout")
	layout.Padding = UDim.new(0, 3)
	layout.SortOrder = Enum.SortOrder.LayoutOrder
	layout.Parent = feed

	local reticle = frame(screen, UDim2.fromOffset(0, 0), UDim2.fromScale(0.5, 0.5), dark)
	reticle.BackgroundTransparency = 1
	for _, line in ipairs({
		{ 2, 8, -1, -13 },
		{ 2, 8, -1, 5 },
		{ 8, 2, -13, -1 },
		{ 8, 2, 5, -1 },
	}) do
		local piece =
			frame(reticle, UDim2.fromOffset(line[1], line[2]), UDim2.fromOffset(line[3], line[4]), white)
		local outline = Instance.new("UIStroke")
		outline.Color = dark
		outline.Parent = piece
	end

	local hit = frame(reticle, UDim2.fromOffset(0, 0), UDim2.fromOffset(0, 0), dark)
	hit.BackgroundTransparency = 1
	hit.Visible = false
	local damageNumber = label(hit, "", 18, white, UDim2.fromOffset(14, -43), UDim2.fromOffset(66, 24))
	damageNumber.TextStrokeTransparency = 0.15
	local scope = frame(reticle, UDim2.fromOffset(136, 136), UDim2.fromOffset(0, 0), dark)
	scope.BackgroundTransparency = 1
	scope.AnchorPoint = Vector2.new(0.5, 0.5)
	scope.Visible = false
	local scopeCorner = Instance.new("UICorner")
	scopeCorner.CornerRadius = UDim.new(1, 0)
	scopeCorner.Parent = scope
	local scopeStroke = Instance.new("UIStroke")
	scopeStroke.Color = teal
	scopeStroke.Transparency = 0.35
	scopeStroke.Parent = scope

	local direction =
		label(screen, "▲", 25, Color3.fromRGB(255, 85, 103), UDim2.new(), UDim2.fromOffset(32, 32), center)
	direction.AnchorPoint = Vector2.new(0.5, 0.5)
	direction.TextStrokeTransparency = 0.2
	direction.Visible = false
	local markers = {}
	for x = -1, 1, 2 do
		for y = -1, 1, 2 do
			local marker = frame(hit, UDim2.fromOffset(9, 2), UDim2.fromOffset(x * 9, y * 9), teal)
			marker.AnchorPoint = Vector2.new(0.5, 0.5)
			marker.Rotation = x * y * 45
			table.insert(markers, marker)
		end
	end

	local hitId = 0
	local directionId = 0
	local entries = {}
	local order = 0
	local activeWeapon
	return {
		round = round,
		result = result,
		totals = totals,
		health = health,
		healthFill = healthFill,
		weapon = weapon,
		ammo = ammo,
		reticle = reticle,
		scope = scope,
		showLoadout = function(weaponId)
			if activeWeapon == weaponId then
				return
			end
			activeWeapon = weaponId
			for id, slot in pairs(slots) do
				local equipped = id == weaponId
				slot.card.BackgroundColor3 = if equipped then slot.color else edge
				slot.text.TextColor3 = if equipped then dark else white
			end
		end,
		showReload = function(progress)
			reloadBar.Visible = progress ~= nil
			if progress then
				reloadFill.Size = UDim2.fromScale(progress, 1)
			end
		end,
		showPickup = function(kind, amount)
			pickup.TextColor3 = if kind == "Health" then green else orange
			showToast(
				pickup,
				string.format("+%d %s", math.ceil(amount), if kind == "Health" then "VIDA" else "MUNIÇÃO")
			)
		end,
		showElimination = function(target, streak)
			local suffix = if streak > 1 then string.format("  ·  SEQUÊNCIA ×%d", streak) else ""
			showToast(elimination, "ELIMINOU " .. target .. suffix)
		end,
		showSummary = function(ranking)
			podium.Visible = ranking ~= nil
			for place, line in ipairs(rows) do
				local entry = ranking and ranking[place]
				line.Text = if entry
					then string.format(
						"%02d   %s   ·   %d E / %d M",
						place,
						entry.name,
						entry.kills,
						entry.deaths
					)
					else string.format("%02d   —", place)
			end
		end,
		showDirection = function(angle)
			directionId += 1
			local current = directionId
			direction.Position = UDim2.new(0.5, 78 * math.sin(angle), 0.5, -78 * math.cos(angle))
			direction.Rotation = math.deg(angle)
			direction.Visible = true
			task.delay(0.55, function()
				if current == directionId then
					direction.Visible = false
				end
			end)
		end,
		showHit = function(critical, damage)
			hitId += 1
			local current = hitId
			damageNumber.Text = tostring(math.round(damage))
			damageNumber.TextColor3 = if critical then orange else white
			for _, marker in ipairs(markers) do
				marker.BackgroundColor3 = if critical then orange else teal
			end
			hit.Visible = true
			task.delay(0.32, function()
				if current == hitId then
					hit.Visible = false
				end
			end)
		end,
		addElimination = function(attacker, target, streak)
			order += 1
			local item = label(
				feed,
				attacker .. "  >  " .. target .. (if streak >= 2 then "  •  x" .. tostring(streak) else ""),
				14,
				white,
				UDim2.fromOffset(0, 0),
				UDim2.new(1, 0, 0, 20)
			)
			item.TextStrokeTransparency = 0.25
			item.LayoutOrder = -order
			table.insert(entries, 1, item)
			if #entries > 4 then
				table.remove(entries):Destroy()
			end
			task.delay(5, function()
				local index = table.find(entries, item)
				if index then
					table.remove(entries, index)
					item:Destroy()
				end
			end)
		end,
	}
end

return Hud
