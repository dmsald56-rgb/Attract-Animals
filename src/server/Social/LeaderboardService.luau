--!strict
-- LeaderboardService (owner, 2026-12-02): the plaza board shows the players in this server in
-- three columns: Playtime (saved, profile.playtime), Money (cash on hand) and Rarest pet (lowest
-- "1 in N" collection benchmark among their animals). Server-built SurfaceGui, refreshed every
-- REFRESH seconds; playtime is credited to the profile on the same tick. Rules: Shared/Core/Leaderboard.

local Players = game:GetService("Players")
local Workspace = game:GetService("Workspace")

local Shared = game:GetService("ReplicatedStorage"):WaitForChild("Shared")
local BigNum = require(Shared.Core.BigNum)
local NumberFormat = require(Shared.Core.NumberFormat)
local Leaderboard = require(Shared.Core.Leaderboard)
local Traits = require(Shared.Core.Traits)
local QualityConfig = require(Shared.Config.Quality)
local Species = require(Shared.Config.Catalog.Species)

local Server = script.Parent.Parent
local DataService = require(Server.Data.DataService)

local LeaderboardService = {}

local REFRESH = 5
local ROWS = 6
local traits = Traits.new(QualityConfig)

local SIZE_NAME: { [string]: string } = {}
for _, s in QualityConfig.SIZES do
	SIZE_NAME[s.id] = s.name
end
local FLAG_NAME: { [string]: string } = {}
for _, f in QualityConfig.FLAGS do
	FLAG_NAME[f.id] = f.name
end

local columns: { { title: string, labels: { TextLabel } } } = {}
local lastTick: { [Player]: number } = {}

local function text(parent: Instance, value: string, size: number, color: Color3, order: number): TextLabel
	local l = Instance.new("TextLabel")
	l.BackgroundTransparency = 1
	l.Size = UDim2.new(1, 0, 0, size + 10)
	l.Font = Enum.Font.FredokaOne
	l.TextSize = size
	l.TextColor3 = color
	l.Text = value
	l.TextTruncate = Enum.TextTruncate.AtEnd
	l.LayoutOrder = order
	local stroke = Instance.new("UIStroke")
	stroke.Thickness = 2.5
	stroke.Color = Color3.new(0, 0, 0)
	stroke.Parent = l
	l.Parent = parent
	return l
end

local function build(face: BasePart)
	local gui = Instance.new("SurfaceGui")
	gui.Name = "Board"
	gui.Face = Enum.NormalId.Front
	gui.SizingMode = Enum.SurfaceGuiSizingMode.PixelsPerStud
	gui.PixelsPerStud = 40
	gui.LightInfluence = 0
	gui.Parent = face
	local title = text(gui, "🏆 LEADERBOARD 🏆", 64, Color3.fromHex("#FFE14D"), 0)
	title.Size = UDim2.new(1, 0, 0, 84)
	local row = Instance.new("Frame")
	row.BackgroundTransparency = 1
	row.Position = UDim2.new(0, 20, 0, 92)
	row.Size = UDim2.new(1, -40, 1, -110)
	local layout = Instance.new("UIListLayout")
	layout.FillDirection = Enum.FillDirection.Horizontal
	layout.Padding = UDim.new(0, 16)
	layout.Parent = row
	row.Parent = gui
	for i, spec in { { "⏱ Playtime", "#7FD8FF" }, { "💰 Money", "#7BE83A" }, { "⭐ Rarest Pet", "#FF8AD8" } } do
		local col = Instance.new("Frame")
		col.Size = UDim2.new(1 / 3, -11, 1, 0)
		col.BackgroundColor3 = Color3.fromHex("#2C3B5E")
		col.LayoutOrder = i
		local corner = Instance.new("UICorner")
		corner.CornerRadius = UDim.new(0, 18)
		corner.Parent = col
		local list = Instance.new("UIListLayout")
		list.SortOrder = Enum.SortOrder.LayoutOrder
		list.HorizontalAlignment = Enum.HorizontalAlignment.Center
		list.Parent = col
		local pad = Instance.new("UIPadding")
		pad.PaddingTop = UDim.new(0, 8)
		pad.PaddingLeft = UDim.new(0, 12)
		pad.PaddingRight = UDim.new(0, 12)
		pad.Parent = col
		text(col, spec[1], 44, Color3.fromHex(spec[2]), 0)
		local labels = {}
		for r = 1, ROWS do
			local l = text(col, "", 30, Color3.new(1, 1, 1), r)
			l.TextXAlignment = Enum.TextXAlignment.Left
			labels[r] = l
		end
		col.Parent = row
		columns[i] = { title = spec[1], labels = labels }
	end
end

local function rarestText(profile: any): (string, number)
	local best, p = Leaderboard.rarest(profile.animals, traits.benchmark)
	if not best then
		return "-", math.huge
	end
	local s = Species.byId[best.species]
	local bits = {}
	for _, f in QualityConfig.FLAGS do
		if best.flags and best.flags[f.id] then
			table.insert(bits, FLAG_NAME[f.id])
		end
	end
	if best.size ~= "normal" then
		table.insert(bits, SIZE_NAME[best.size] or best.size)
	end
	table.insert(bits, if s then s.name else best.species)
	local oneIn = if p > 0 then math.floor(1 / p + 0.5) else 0
	return ("%s (1 in %s)"):format(table.concat(bits, " "), NumberFormat.short(tostring(oneIn))), p
end

local function refresh()
	local now = os.clock()
	local times, money, rarest = {}, {}, {}
	for _, player in Players:GetPlayers() do
		local profile = DataService.get(player)
		if profile then
			local last = lastTick[player] or now
			profile.playtime = (tonumber(profile.playtime) or 0) + math.max(0, now - last)
			lastTick[player] = now
			local name = player.DisplayName
			table.insert(times, { name = name, value = profile.playtime, text = Leaderboard.playtime(profile.playtime) })
			table.insert(money, { name = name, value = profile.cash, text = NumberFormat.cash(profile.cash) })
			local label, p = rarestText(profile)
			table.insert(rarest, { name = name, value = p, text = label })
		end
	end
	local sets = {
		Leaderboard.top(times, function(a, b)
			return a > b
		end, ROWS),
		Leaderboard.top(money, function(a, b)
			return BigNum.compare(a, b) > 0
		end, ROWS),
		Leaderboard.top(rarest, function(a, b)
			return a < b
		end, ROWS),
	}
	for i, rows in sets do
		local col = columns[i]
		if col then
			for r = 1, ROWS do
				local entry = rows[r]
				col.labels[r].Text = if entry then ("%d. %s  %s"):format(r, entry.name, entry.text) else ""
			end
		end
	end
end

function LeaderboardService.Start()
	task.spawn(function()
		local world = Workspace:WaitForChild("World", 30)
		local plaza = world and world:WaitForChild("Plaza", 30)
		local board = plaza and plaza:WaitForChild("leaderboard", 30)
		local face = board and board:WaitForChild("Face", 10)
		if face and face:IsA("BasePart") then
			build(face)
		else
			warn("[LeaderboardService] No leaderboard board in the plaza")
		end
		Players.PlayerRemoving:Connect(function(player)
			-- credit the last few seconds before DataService saves on leave
			local profile = DataService.get(player)
			local last = lastTick[player]
			if profile and last then
				profile.playtime = (tonumber(profile.playtime) or 0) + math.max(0, os.clock() - last)
			end
			lastTick[player] = nil
		end)
		print("[LeaderboardService] ready")
		while true do
			refresh()
			task.wait(REFRESH)
		end
	end)
end

return LeaderboardService
