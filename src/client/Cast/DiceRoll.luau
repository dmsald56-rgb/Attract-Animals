--!strict
-- DiceRoll: the luck roll after the bite (owner rules + reference video, 2026-12-02, D-038).
-- Presentation of the server's real roll: each rod die (gold first) flies in spinning with its
-- pips flickering, lands on its 2–6 roll and pops its multiplier above it (gold shows +1); a
-- LUCK counter multiplies up as each die lands; then the values merge into one big ×total.
-- Speed lines behind; skippable; nothing here grants anything.
-- Centred on screen (the scaled root is centre-anchored), and it moves more the more dice the rod
-- has (owner, 2026-12-02): `energy` 0 (1 die) → 1 (8 dice) scales spin, fly-in, screen shake,
-- speed-line speed and the bob of landed dice. Reduced motion keeps it calm.

local GuiService = game:GetService("GuiService")
local ClientSettings = require(script.Parent.Parent.Settings.ClientSettings) -- C5 settings (D-065)
local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local TweenService = game:GetService("TweenService")
local Workspace = game:GetService("Workspace")

local Shared = game:GetService("ReplicatedStorage"):WaitForChild("Shared")
local UIAssets = require(Shared.Config.UIAssets)

local Client = script.Parent.Parent
local Style = require(Client.UI.Style)

local DiceRoll = {}

local DIE = 92
local GOLD = Color3.fromHex("#FFB52E")
local GOLD_DARK = Color3.fromHex("#E07A10")
local IVORY = Color3.fromHex("#FFFFFF")
local IVORY_DARK = Color3.fromHex("#C9CFD8")

-- Pip positions on a 3×3 grid for faces 1–6.
local PIPS: { [number]: { number } } = {
	[1] = { 5 },
	[2] = { 1, 9 },
	[3] = { 1, 5, 9 },
	[4] = { 1, 3, 7, 9 },
	[5] = { 1, 3, 5, 7, 9 },
	[6] = { 1, 3, 4, 6, 7, 9 },
}

local function easeOutCubic(a: number): number
	return 1 - (1 - a) ^ 3
end

local function easeOutBack(a: number): number
	local c1, c3 = 1.70158, 2.70158
	return 1 + c3 * (a - 1) ^ 3 + c1 * (a - 1) ^ 2
end

local function short(n: number): string
	if n >= 1e6 then
		return (string.gsub(string.format("%.2fM", n / 1e6), "%.?0+M$", "M"))
	elseif n >= 1e4 then
		return (string.gsub(string.format("%.1fK", n / 1e3), "%.0K$", "K"))
	end
	return tostring(math.floor(n))
end

type Die = { frame: Frame, pips: { Frame }, scale: UIScale, gold: boolean }

local function buildDie(gold: boolean, parent: Instance): Die
	local f = Instance.new("Frame")
	f.Size = UDim2.fromOffset(DIE, DIE)
	f.BackgroundColor3 = if gold then GOLD else IVORY
	Style.corner(f, 14)
	Style.outline(f, 5)
	local g = Instance.new("UIGradient")
	g.Color = ColorSequence.new(if gold then GOLD else IVORY, if gold then GOLD_DARK else IVORY_DARK)
	g.Rotation = 90
	g.Parent = f
	Style.studs(f, UIAssets.BUTTON_TILE, 0.82, 14)
	local pips = {}
	for cell = 1, 9 do
		local p = Instance.new("Frame")
		p.AnchorPoint = Vector2.new(0.5, 0.5)
		p.Position = UDim2.fromScale(0.22 + ((cell - 1) % 3) * 0.28, 0.22 + ((cell - 1) // 3) * 0.28)
		p.Size = UDim2.fromScale(0.17, 0.17)
		p.BackgroundColor3 = if gold then Color3.fromHex("#5A2A00") else Color3.fromHex("#1E2230")
		p.Visible = false
		p.ZIndex = 3
		p.Parent = f
		pips[cell] = p
	end
	local scale = Instance.new("UIScale")
	scale.Scale = 0
	scale.Parent = f
	f.Parent = parent
	return { frame = f, pips = pips, scale = scale, gold = gold }
end

local function showFace(d: Die, n: number)
	local on = {}
	for _, c in PIPS[math.clamp(n, 1, 6)] do
		on[c] = true
	end
	for cell, p in d.pips do
		p.Visible = on[cell] == true
	end
end

local function bigText(text: string, size: number, parent: Instance, color: Color3?): TextLabel
	local l = Style.text(text, size, parent, color or Color3.new(1, 1, 1))
	l.AnchorPoint = Vector2.new(0.5, 0.5)
	local s = l:FindFirstChildOfClass("UIStroke")
	if s then
		s.Thickness = math.max(3, size / 9)
	end
	return l
end

-- Plays the roll. Yields until done (~1.6 s + 0.22 s per die) or `stop()` returns true.
function DiceRoll.play(data: any, stop: () -> boolean)
	local faces: { string } = data.dice or { "white" }
	local rolls: { number } = data.rolls or {}
	local values: { number } = data.values or {}

	local gui = Instance.new("ScreenGui")
	gui.Name = "DiceRoll"
	gui.ResetOnSpawn = false
	gui.DisplayOrder = 11
	gui.IgnoreGuiInset = true
	local energy = math.clamp((#faces - 1) / 7, 0, 1)
	local calm = ClientSettings.reducedMotion()
	local root = Instance.new("Frame")
	root.BackgroundTransparency = 1
	root.AnchorPoint = Vector2.new(0.5, 0.5) -- UIScale shrinks toward the centre, so the row stays centred
	root.Position = UDim2.fromScale(0.5, 0.5)
	root.Size = UDim2.fromScale(1, 1)
	root.Parent = gui
	local fit = Instance.new("UIScale")
	fit.Parent = root

	-- speed lines spinning behind (thin white bars around the centre)
	local lines = Instance.new("Frame")
	lines.BackgroundTransparency = 1
	lines.AnchorPoint = Vector2.new(0.5, 0.5)
	lines.Position = UDim2.fromScale(0.5, 0.5)
	lines.Size = UDim2.fromOffset(1400, 1400)
	for i = 0, 17 do
		local bar = Instance.new("Frame")
		bar.AnchorPoint = Vector2.new(0.5, 0.5)
		bar.Position = UDim2.fromScale(0.5, 0.5)
		bar.Size = UDim2.new(0, if i % 2 == 0 then 18 else 8, 1, 0)
		bar.Rotation = i * 10
		bar.BackgroundColor3 = Color3.new(1, 1, 1)
		bar.BorderSizePixel = 0
		local grad = Instance.new("UIGradient")
		grad.Rotation = 90
		grad.Transparency = NumberSequence.new({
			NumberSequenceKeypoint.new(0, 0.55),
			NumberSequenceKeypoint.new(0.42, 1),
			NumberSequenceKeypoint.new(0.58, 1),
			NumberSequenceKeypoint.new(1, 0.55),
		})
		grad.Parent = bar
		bar.Parent = lines
	end
	lines.Parent = root

	local luckLabel = bigText("LUCK ×1", 54, root, Color3.fromHex("#7BE83A"))
	luckLabel.Position = UDim2.fromScale(0.5, 0.2)

	local row = Instance.new("Frame")
	row.BackgroundTransparency = 1
	row.AnchorPoint = Vector2.new(0.5, 0.5)
	row.Position = UDim2.fromScale(0.5, 0.55)
	row.Size = UDim2.fromOffset(0, DIE + 70)
	row.AutomaticSize = Enum.AutomaticSize.X
	local list = Style.list(row, true, 16, true)
	list.VerticalAlignment = Enum.VerticalAlignment.Bottom
	row.Parent = root
	local camera = Workspace.CurrentCamera
	if camera then
		local v = camera.ViewportSize
		local need = #faces * (DIE + 16)
		fit.Scale = math.clamp(math.min(v.X * 0.9 / math.max(need, 1), v.Y / 700, 1.2), 0.35, 1.2)
	end
	gui.Parent = Players.LocalPlayer:WaitForChild("PlayerGui")

	local dice: { Die } = {}
	local tags: { TextLabel } = {}
	for i, face in faces do
		local holder = Instance.new("Frame")
		holder.BackgroundTransparency = 1
		holder.Size = UDim2.fromOffset(DIE, DIE + 60)
		holder.Parent = row
		local d = buildDie(face == "gold", holder)
		d.frame.AnchorPoint = Vector2.new(0.5, 1)
		d.frame.Position = UDim2.new(0.5, 0, 1, 0)
		dice[i] = d
		local tag = bigText("", 34, holder, if face == "gold" then Color3.fromHex("#FFE14D") else Color3.new(1, 1, 1))
		tag.Position = UDim2.new(0.5, 0, 0, 18)
		tag.Visible = false
		tags[i] = tag
	end

	local t0 = os.clock()
	local landAt: { number } = {}
	for i = 1, #dice do
		landAt[i] = 0.75 + (i - 1) * 0.22
	end
	local total = (landAt[#dice] or 0.75) + 0.35
	local landed: { boolean } = {}
	local lastFlick: { number } = {}
	local luck = 1
	local kick = 0 -- screen-shake pulse, set when a die lands
	local spinDeg = 720 + 900 * energy
	local flyIn = 220 + 280 * energy
	local shakeAmp = if calm then 0 else 2 + 14 * energy
	local bobAmp = if calm then 0 else 2 + 7 * energy
	while not stop() do
		local t = os.clock() - t0
		lines.Rotation = t * (50 + 170 * energy)
		local shake = shakeAmp * (1 - math.clamp(t / total, 0, 1)) + kick
		kick *= 0.82
		root.Position = UDim2.new(0.5, (math.random() * 2 - 1) * shake, 0.5, (math.random() * 2 - 1) * shake)
		if t >= total then
			break
		end
		for i, d in dice do
			local start = (i - 1) * 0.08
			local a = math.clamp((t - start) / landAt[i], 0, 1)
			if a <= 0 then
				continue
			end
			-- fly up from below, spin and ease to a stop
			d.scale.Scale = math.min(1, easeOutBack(math.clamp((t - start) / 0.3, 0, 1)))
			d.frame.Rotation = (1 - easeOutCubic(a)) * spinDeg
			d.frame.Position = UDim2.new(0.5, 0, 1, (1 - easeOutCubic(math.clamp((t - start) / 0.45, 0, 1))) * flyIn)
			if a < 1 then
				local interval = 0.04 + 0.18 * a * a
				if (lastFlick[i] or 0) + interval <= t then
					lastFlick[i] = t
					showFace(d, math.random(2, 6))
				end
			elseif landed[i] then
				-- landed dice keep bobbing, more with more dice
				d.frame.Position = UDim2.new(0.5, 0, 1, -math.abs(math.sin(t * 7 + i * 0.9)) * bobAmp)
				d.frame.Rotation = math.sin(t * 5 + i) * bobAmp * 0.8
			else
				landed[i] = true
				if not calm then
					kick += 5 + 16 * energy
				end
				d.frame.Rotation = 0
				showFace(d, rolls[i] or 2)
				d.scale.Scale = 1.3
				TweenService:Create(d.scale, TweenInfo.new(0.25, Enum.EasingStyle.Back), { Scale = 1 }):Play()
				local v = values[i] or rolls[i] or 2
				tags[i].Text = if d.gold then ("×%d"):format(v) .. "  (+1)" else ("×%d"):format(v)
				tags[i].Visible = true
				luck *= v
				luckLabel.Text = "LUCK ×" .. short(luck)
				local pop = Instance.new("UIScale")
				pop.Scale = 1.5
				pop.Parent = tags[i]
				TweenService:Create(pop, TweenInfo.new(0.25, Enum.EasingStyle.Back), { Scale = 1 }):Play()
			end
		end
		RunService.RenderStepped:Wait()
	end
	-- final state (also when skipped)
	root.Position = UDim2.fromScale(0.5, 0.5)
	for i, d in dice do
		d.frame.Rotation = 0
		d.frame.Position = UDim2.new(0.5, 0, 1, 0)
		d.scale.Scale = 1
		showFace(d, rolls[i] or 2)
		local v = values[i] or rolls[i] or 2
		tags[i].Text = if d.gold then ("×%d  (+1)"):format(v) else ("×%d"):format(v)
		tags[i].Visible = true
	end
	local finalLuck = tonumber(data.luck) or luck
	luckLabel.Text = "LUCK ×" .. short(finalLuck)
	-- the multipliers merge into one big total
	if not stop() then
		for _, tag in tags do
			TweenService:Create(tag, TweenInfo.new(0.3, Enum.EasingStyle.Quad, Enum.EasingDirection.In), { TextTransparency = 1 }):Play()
		end
		local totalText = bigText("×" .. short(finalLuck), 110, root, Color3.new(1, 1, 1))
		totalText.Position = UDim2.fromScale(0.5, 0.36)
		local rainbow = Instance.new("UIGradient")
		rainbow.Color = ColorSequence.new({
			ColorSequenceKeypoint.new(0, Color3.fromHex("#FF4D6A")),
			ColorSequenceKeypoint.new(0.25, Color3.fromHex("#FFC83D")),
			ColorSequenceKeypoint.new(0.5, Color3.fromHex("#7BE83A")),
			ColorSequenceKeypoint.new(0.75, Color3.fromHex("#4DC3FF")),
			ColorSequenceKeypoint.new(1, Color3.fromHex("#B44DFF")),
		})
		rainbow.Parent = totalText
		local pop = Instance.new("UIScale")
		pop.Scale = 0.2
		pop.Parent = totalText
		TweenService:Create(pop, TweenInfo.new(0.35, Enum.EasingStyle.Back), { Scale = 1 + 0.25 * energy }):Play()
		local hold = 0
		while hold < 0.9 and not stop() do
			hold += task.wait()
			rainbow.Rotation = (rainbow.Rotation + 4) % 360
		end
	end
	gui:Destroy()
end

return DiceRoll
