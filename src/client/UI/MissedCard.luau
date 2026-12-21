--!strict
-- MissedCard (C2, D-059): on join, if the server lists catches you never saw (Player attribute
-- UnseenJson: you left mid-hatch, crashed, or left while the animal was eating), a card says
-- "While you were away…" with each animal (name, size, mutation). OK (or B / Esc) acknowledges them
-- all (AckCatch "all"). Shown once per session, after any hatch, never during a cast.

local GuiService = game:GetService("GuiService")
local HttpService = game:GetService("HttpService")
local Players = game:GetService("Players")
local UserInputService = game:GetService("UserInputService")

local Shared = game:GetService("ReplicatedStorage"):WaitForChild("Shared")
local Remotes = require(Shared.Net.Remotes)
local QualityConfig = require(Shared.Config.Quality)

local Theme = require(script.Parent.Theme)
local Style = require(script.Parent.Style)
local Scale = require(script.Parent.Scale)
local Windows = require(script.Parent.Windows)

local MissedCard = {}

local player = Players.LocalPlayer

local SIZE_NAME: { [string]: string } = {}
for _, s in QualityConfig.SIZES do
	SIZE_NAME[s.id] = s.name
end
local FLAG_NAME: { [string]: string } = {}
for _, f in QualityConfig.FLAGS do
	FLAG_NAME[f.id] = f.name
end

local function lineFor(e: any): string
	local parts = { tostring(e.n) }
	if e.sz and e.sz ~= "normal" then
		table.insert(parts, SIZE_NAME[e.sz] or tostring(e.sz))
	end
	if e.f and e.f ~= "" then
		table.insert(parts, FLAG_NAME[e.f] or tostring(e.f))
	end
	return "🐾 " .. table.concat(parts, " · ")
end

local function show(list: { any })
	local gui = Instance.new("ScreenGui")
	gui.Name = "MissedCard"
	gui.ResetOnSpawn = false
	gui.DisplayOrder = 12
	gui.ScreenInsets = Enum.ScreenInsets.CoreUISafeInsets
	local rows = math.min(#list, 6)
	local height = 150 + rows * 34
	local sheet = Style.sheet("Card", gui)
	sheet.AnchorPoint = Vector2.new(0.5, 0.5)
	sheet.Position = UDim2.fromScale(0.5, 0.5)
	sheet.Size = UDim2.fromOffset(420, height)
	local fit = Instance.new("UIScale")
	fit.Parent = sheet
	Scale.fitWindow(fit, Vector2.new(460, height + 40), 0.55, 1.2)
	local title = Style.text("While you were away…", 30, sheet, Color3.fromHex("#FFE14D"))
	title.AnchorPoint = Vector2.new(0.5, 0)
	title.Position = UDim2.new(0.5, 0, 0, 12)
	local sub = Style.text(("you caught %d animal%s. They're in your bag!"):format(#list, if #list == 1 then "" else "s"), 20, sheet, Color3.new(1, 1, 1))
	sub.AnchorPoint = Vector2.new(0.5, 0)
	sub.Position = UDim2.new(0.5, 0, 0, 50)
	for i = 1, rows do
		local l = Style.text(lineFor(list[i]), 22, sheet, Theme.Rarity[tonumber(list[i].g) or 1] or Color3.new(1, 1, 1))
		l.AnchorPoint = Vector2.new(0.5, 0)
		l.Position = UDim2.new(0.5, 0, 0, 80 + (i - 1) * 34)
	end
	if #list > rows then
		local more = Style.text(("+%d more"):format(#list - rows), 18, sheet, Color3.new(1, 1, 1))
		more.AnchorPoint = Vector2.new(0.5, 0)
		more.Position = UDim2.new(0.5, 0, 0, 80 + rows * 34 - 6)
	end
	local ok = Style.button("OK", Theme.Colors.Good, 160, sheet)
	ok.AnchorPoint = Vector2.new(0.5, 1)
	ok.Position = UDim2.new(0.5, 0, 1, -12)
	gui.Parent = player:WaitForChild("PlayerGui")
	Windows.select(ok)
	local closed = false
	local conn: RBXScriptConnection? = nil
	local function close()
		if closed then
			return
		end
		closed = true
		if conn then
			conn:Disconnect()
		end
		local ack = Remotes.get("AckCatch") :: RemoteEvent?
		if ack then
			ack:FireServer("all")
		end
		if GuiService.SelectedObject and GuiService.SelectedObject:IsDescendantOf(gui) then
			GuiService.SelectedObject = nil
		end
		gui:Destroy()
	end
	ok.Activated:Connect(close)
	conn = UserInputService.InputBegan:Connect(function(input)
		if input.KeyCode == Enum.KeyCode.ButtonB or input.KeyCode == Enum.KeyCode.Escape then
			close()
		end
	end)
end

function MissedCard.start()
	task.spawn(function()
		-- Wait for the server's list (sent once the save loads).
		local t = 0
		while player:GetAttribute("UnseenJson") == nil and t < 60 do
			t += task.wait(0.5)
		end
		local raw = player:GetAttribute("UnseenJson")
		if typeof(raw) ~= "string" then
			return
		end
		local okDecode, list = pcall(HttpService.JSONDecode, HttpService, raw)
		if not okDecode or typeof(list) ~= "table" or #list == 0 then
			return
		end
		task.wait(3) -- let the player arrive home first
		while player:GetAttribute("Hatching") or player:GetAttribute("Casting") do
			task.wait(1)
		end
		show(list)
	end)
end

return MissedCard
