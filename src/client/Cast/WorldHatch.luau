--!strict
-- WorldHatch: the catch hatches where the animal stood (owner request 2026-12-02). Presentation
-- only — the catch is already committed on the server. The camera swings to the spot, the rod's
-- dice roll (DiceRoll: real per-draw grades, smooth spin-down, best die glows), then a studded
-- egg drops in, swells (size cue), wobbles three times while the crack spreads, bursts with a
-- flash, rays in the rarity colour and stud confetti; the animal pops out and turns while its
-- name (in the rarity colour) and rarity float above it. Skip button / B / Esc jumps ahead.

local Players = game:GetService("Players")
local UserInputService = game:GetService("UserInputService")
local Workspace = game:GetService("Workspace")

local Shared = game:GetService("ReplicatedStorage"):WaitForChild("Shared")
local QualityConfig = require(Shared.Config.Quality)
local HatchConfig = require(Shared.Config.Hatch)

local Client = script.Parent.Parent
local Theme = require(Client.UI.Theme)
local Style = require(Client.UI.Style)
local EggHatch = require(Client.UI.EggHatch)
local CastCamera = require(script.Parent.CastCamera)
local Cutscene = require(script.Parent.Cutscene)
local HatchLaunch = require(Shared.Core.HatchLaunch)
local GuiService = game:GetService("GuiService")
local ClientSettings = require(script.Parent.Parent.Settings.ClientSettings) -- C5 settings (D-065)
local TweenService = game:GetService("TweenService")
local TraitsModule = require(Shared.Core.Traits)
local WildModels = require(Shared.WildModels)
local traits = TraitsModule.new(QualityConfig)

local SIZE_ORDER: { string } = {}
for _, sz in QualityConfig.SIZES do
	table.insert(SIZE_ORDER, sz.id)
end

-- Egg growth per size step (display only; huge sizes stay on screen).
local function eggMult(scale: number): number
	return math.clamp(scale ^ 0.8, 0.75, HatchConfig.EGG_MAX)
end

local function oneIn(p: number): string
	if p <= 0 then
		return "∞"
	end
	local n = 1 / p
	if n >= 1e6 then
		return (string.gsub(string.format("%.1fM", n / 1e6), "%.0M$", "M"))
	elseif n >= 1e4 then
		return (string.gsub(string.format("%.1fK", n / 1e3), "%.0K$", "K"))
	end
	return tostring(math.max(1, math.floor(n + 0.5)))
end

-- "2,340" (commas) up to a million, then the short form ("4.5M").
local function countText(n: number): string
	if n >= 1e6 then
		return oneIn(1 / n)
	end
	local s = tostring(math.floor(n))
	local out = s:reverse():gsub("(%d%d%d)", "%1,"):reverse()
	return (out:gsub("^,", ""))
end

-- A big word that pops beside the egg and fades ("BIG!", "SHINY!").
local wordSide = 1
local function popWord(text: string, color: Color3)
	local gui = Instance.new("ScreenGui")
	gui.Name = "HatchWord"
	gui.ResetOnSpawn = false
	gui.DisplayOrder = 10
	gui.IgnoreGuiInset = true
	wordSide = -wordSide
	local l = Style.text(text, 64, gui, color)
	l.AnchorPoint = Vector2.new(0.5, 0.5)
	l.Position = UDim2.fromScale(0.5 + wordSide * 0.24, 0.42)
	l.Rotation = wordSide * -8
	local stroke = l:FindFirstChildOfClass("UIStroke")
	if stroke then
		stroke.Thickness = 6
	end
	local s = Instance.new("UIScale")
	s.Scale = 0.2
	s.Parent = l
	gui.Parent = Players.LocalPlayer:WaitForChild("PlayerGui")
	TweenService:Create(s, TweenInfo.new(0.28, Enum.EasingStyle.Back), { Scale = 1 }):Play()
	task.delay(0.75, function()
		TweenService:Create(l, TweenInfo.new(0.3), { TextTransparency = 1 }):Play()
		if stroke then
			TweenService:Create(stroke, TweenInfo.new(0.3), { Transparency = 1 }):Play()
		end
		task.delay(0.35, function()
			gui:Destroy()
		end)
	end)
end

local SIZE_WORD_COLORS = { "#FFFFFF", "#7BE83A", "#4DC3FF", "#B44DFF", "#FF7A2E", "#FF3D7F", "#FFC83D" }
local FLAG_COLORS: { [string]: string } = { silver = "#DDE6F0", gold = "#FFC83D", ruby = "#FF2D55", rainbow = "#FF6BF0" }
local DiceRoll = require(script.Parent.DiceRoll)

local WorldHatch = {}

local SIZE_SCALE: { [string]: number } = {}
local SIZE_NAME: { [string]: string } = {}
for _, s in QualityConfig.SIZES do
	SIZE_SCALE[s.id] = s.scale
	SIZE_NAME[s.id] = s.name
end

local function nameTag(anchor: BasePart, data: any, accent: Color3, height: number)
	local board = Instance.new("BillboardGui")
	board.Name = "HatchName"
	board.Size = UDim2.fromOffset(320, 110)
	board.StudsOffsetWorldSpace = Vector3.new(0, height + 1.4, 0)
	board.LightInfluence = 0
	board.AlwaysOnTop = true
	board.Adornee = anchor
	local list = Instance.new("Frame")
	list.BackgroundTransparency = 1
	list.Size = UDim2.fromScale(1, 1)
	Style.list(list, false, 0, true)
	list.Parent = board
	local name = Style.text(tostring(data.speciesName), 46, list, accent) -- name in the rarity colour
	name.LayoutOrder = 1
	local words = { string.upper(tostring(data.gradeName)) }
	if data.size and data.size ~= "normal" then
		table.insert(words, SIZE_NAME[data.size] or data.size)
	end
	for _, f in QualityConfig.FLAGS do
		if data.flags and data.flags[f.id] then
			table.insert(words, f.name)
		end
	end
	local rarity = Style.text(table.concat(words, " · "), 28, list, Color3.new(1, 1, 1))
	rarity.LayoutOrder = 2
	local stroke = rarity:FindFirstChildOfClass("UIStroke")
	if stroke then
		stroke.Color = accent:Lerp(Color3.new(0, 0, 0), 0.45)
	end
	board.Parent = anchor
end

-- Plays the hatch at `position` (ground under the caught animal). Yields until done or skipped.
-- Returns a cleanup function (call it when the card is showing).
function WorldHatch.play(data: any, position: Vector3): () -> ()
	local grade = tonumber(data.grade) or 1
	local accent = Theme.Rarity[grade] or Theme.Rarity[1]
	local sizeScale = SIZE_SCALE[data.size] or 1
	local skip = false
	local function stop(): boolean
		return skip
	end

	-- Skip button + B / Esc.
	local skipGui = Instance.new("ScreenGui")
	skipGui.Name = "HatchSkip"
	skipGui.ResetOnSpawn = false
	skipGui.DisplayOrder = 9
	skipGui.ScreenInsets = Enum.ScreenInsets.CoreUISafeInsets
	local skipButton = Style.button("Skip", Theme.Colors.Danger, 110, skipGui)
	-- Bottom centre, above the tray: the bottom-right corner belongs to the touch jump button (B5).
	skipButton.AnchorPoint = Vector2.new(0.5, 1)
	skipButton.Position = UDim2.new(0.5, 0, 1, -130)
	skipButton.Activated:Connect(function()
		skip = true
	end)
	skipGui.Parent = Players.LocalPlayer:WaitForChild("PlayerGui")
	local inputConn = UserInputService.InputBegan:Connect(function(input)
		if input.KeyCode == Enum.KeyCode.ButtonB or input.KeyCode == Enum.KeyCode.Escape then
			skip = true
		end
	end)

	-- Camera: low three-quarter shot from the side the player was looking from.
	local camera = Workspace.CurrentCamera
	local fromDir = Vector3.new(0, 0, -1)
	if camera then
		local d = camera.CFrame.Position - position
		local flat = Vector3.new(d.X, 0, d.Z)
		if flat.Magnitude > 0.1 then
			fromDir = flat.Unit
		end
	end
	local eye = position + fromDir * 15 + Vector3.new(0, 8, 0)
	CastCamera.look(eye, position + Vector3.new(0, 2.4, 0))

	-- The rod's dice roll first (real per-draw results from the server), then the egg hatches.
	local okDice, diceErr = pcall(DiceRoll.play, data, stop)
	if not okDice then
		warn("[WorldHatch] dice roll failed: " .. tostring(diceErr))
	end
	-- The egg, tinted like the animal, drops in with its odds above it.
	local main = WildModels.colorsOf(tostring(data.species))
	local hatch = EggHatch.inWorld(position, eye, accent, stop, main:Lerp(Color3.new(1, 1, 1), 0.2))
	local oddsBoard = Instance.new("BillboardGui")
	oddsBoard.Size = UDim2.fromOffset(300, 64)
	oddsBoard.StudsOffsetWorldSpace = Vector3.new(0, 8, 0)
	oddsBoard.AlwaysOnTop = true
	oddsBoard.LightInfluence = 0
	local oddsText = Style.text("", 48, oddsBoard, Color3.fromHex("#FFE9A8"))
	oddsText.AnchorPoint = Vector2.new(0.5, 0.5)
	oddsText.Position = UDim2.fromScale(0.5, 0.5)
	if hatch.anchor then
		oddsBoard.Adornee = hatch.anchor
		oddsBoard.Parent = hatch.anchor
	end
	local flagsSoFar: { [string]: boolean } = {}
	local function setOdds(sizeId: string)
		oddsText.Text = ("[1 in %s]"):format(oneIn(traits.benchmark(grade, sizeId, flagsSoFar)))
		local pop = oddsText:FindFirstChildOfClass("UIScale") or Instance.new("UIScale")
		pop.Parent = oddsText
		pop.Scale = 1.35
		TweenService:Create(pop, TweenInfo.new(0.25, Enum.EasingStyle.Back), { Scale = 1 }):Play()
	end
	local currentMult = 1
	local function aim(mult: number)
		currentMult = mult
		CastCamera.look(position + fromDir * (15 * math.max(1, mult)) + Vector3.new(0, 8 * math.max(1, mult), 0), position + Vector3.new(0, 2.4 * mult, 0))
	end
	hatch:drop()
	setOdds("normal")
	local function hold(seconds: number)
		local t = 0
		while t < seconds and not skip do
			t += task.wait()
		end
	end
	hold(HatchConfig.DROP_HOLD)

	-- Size steps: Normal → BIG! → LARGE! → … up to the caught size. Each step grows the egg, pops
	-- the size word, updates the odds and cracks it a little more.
	local finalIndex = table.find(SIZE_ORDER, tostring(data.size)) or 1
	local path: { number } = {}
	for i = 2, finalIndex do
		table.insert(path, i)
	end
	for k, i in path do
		if skip then
			break
		end
		local sz = QualityConfig.SIZES[i]
		local mult = eggMult(sz.scale)
		aim(mult)
		hatch:growTo(mult)
		hatch:crackStage(math.ceil(k / math.max(#path, 1) * 2))
		popWord(string.upper(sz.name), Color3.fromHex(SIZE_WORD_COLORS[i] or "#FFFFFF"))
		setOdds(sz.id)
		hold(HatchConfig.STEP_HOLD)
	end
	-- Mutation (at most one): it sparkles and raises the odds.
	for _, f in QualityConfig.FLAGS do
		if skip then
			break
		end
		if data.flags and data.flags[f.id] then
			flagsSoFar[f.id] = true
			hatch:shake(0.14)
			popWord(string.upper(f.name) .. "!", Color3.fromHex(FLAG_COLORS[f.id] or "#FFFFFF"))
			setOdds(tostring(data.size))
			hold(HatchConfig.FLAG_HOLD)
		end
	end
	flagsSoFar = {}
	for _, f in QualityConfig.FLAGS do
		if data.flags and data.flags[f.id] then
			flagsSoFar[f.id] = true
		end
	end
	setOdds(tostring(data.size))
	-- Build-up: wobbles, each harder, then the final crack and burst.
	for w = 1, HatchConfig.BUILD_UP_WOBBLES do
		if skip then
			break
		end
		hatch:shake(0.12 + w * 0.08)
		hold(0.12)
	end
	-- P5 egg launch (D-057): the egg rockets up while "1 in N" climbs to its odds; rarer catches
	-- go higher, longer and into darker skies; it bursts up there, then the animal is shown on the
	-- ground. Skippable; reduced motion keeps the ground burst.
	local launched = false
	if HatchConfig.LAUNCH and not skip and not ClientSettings.reducedMotion() then
		launched = true
		local odds = 1 / math.max(traits.benchmark(grade, tostring(data.size), flagsSoFar), 1e-300)
		local plan = HatchLaunch.plan(odds, HatchConfig)
		local layers = HatchConfig.LAUNCH_LAYERS
		local layer = 0
		oddsBoard.Enabled = false
		Cutscene.open()
		hatch:crackStage(2)
		hatch:launch(plan.duration, plan.height, function(a)
			return HatchLaunch.heightAt(a, plan.height)
		end, function(a, eggPos)
			local back = 16 * math.max(1, currentMult)
			CastCamera.look(eggPos + fromDir * back + Vector3.new(0, -4, 0), eggPos + Vector3.new(0, 2 * currentMult, 0), true)
			local value = HatchLaunch.counterAt(a, odds)
			Cutscene.counter("1 in " .. countText(value))
			local now = HatchLaunch.layerAt(value, HatchConfig)
			if now ~= layer then
				layer = now
				local l = layers[now]
				Cutscene.caption(l.name, Color3.fromHex(if now >= 4 then "#E9E1FF" else "#FFFFFF"))
				Cutscene.tint(Color3.fromHex(l.tint), l.alpha)
				Cutscene.stars(now >= 4)
			end
		end)
		hold(HatchConfig.LAUNCH_SKY_HOLD)
	end
	hatch:crackStage(3)
	hatch:shake(0.32)
	hatch:burst(nil, accent)
	if launched then
		hold(0.35)
		Cutscene.flash()
		Cutscene.close()
		hatch:land()
		-- cut back to the ground shot under the flash (no long swoop down from the sky)
		CastCamera.look(position + fromDir * (15 * currentMult) + Vector3.new(0, 8 * currentMult, 0), position + Vector3.new(0, 2.4 * currentMult, 0), true)
	end
	oddsBoard.Enabled = true
	local shownHeight = 3.8 * math.clamp(sizeScale ^ 0.8, 0.85, HatchConfig.ANIMAL_MAX)
	hatch:showAnimal(tostring(data.species), sizeScale, 3.8)
	if hatch.anchor then
		nameTag(hatch.anchor, data, accent, shownHeight - 2.6)
	end
	aim(math.max(1, shownHeight / 3.8 * 0.85)) -- P2: big animals need the camera further back
	-- Let the name and rarity sink in (skippable).
	local t = 0
	while t < HatchConfig.FINAL_HOLD and not skip do
		t += task.wait()
	end

	inputConn:Disconnect()
	skipGui:Destroy()
	return function()
		hatch:destroy()
		Cutscene.close()
		CastCamera.release()
	end
end

return WorldHatch
