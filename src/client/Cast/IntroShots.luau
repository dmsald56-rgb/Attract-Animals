--!strict
-- IntroShots: P5 short cutscenes for two first-time moments (D-057). Display only, skippable
-- (Skip / B / Esc), letterboxed, reduced motion = cuts.
--   laneFlyover()  the first time a player with no catches steps onto the casting strip: the camera
--                  flies down the lane over Meadow and the next areas ("Woodland · 120 Range"),
--                  then returns: "Train at Target Practice to cast farther!"
--   firstPen()     the first pet placed in an empty pen (the player owns exactly one animal): a
--                  slow orbit around it with its $/s
-- Once per session each; no save data (a player who already has a catch never sees the fly-over).

local HttpService = game:GetService("HttpService")
local Players = game:GetService("Players")
local Workspace = game:GetService("Workspace")

local Shared = game:GetService("ReplicatedStorage"):WaitForChild("Shared")
local WorldConfig = require(Shared.Config.World)
local MapLayout = require(Shared.Core.MapLayout)
local Biomes = require(Shared.Config.Catalog.Biomes)
local NumberFormat = require(Shared.Core.NumberFormat)

local CastCamera = require(script.Parent.CastCamera)
local Cutscene = require(script.Parent.Cutscene)

local IntroShots = {}

local player = Players.LocalPlayer
local layout = MapLayout.build(WorldConfig, 15)
local playing = false
local flyoverDone = false
local penDone = false

local function root(): BasePart?
	local c = player.Character
	local r = c and c:FindFirstChild("HumanoidRootPart")
	return if r and r:IsA("BasePart") then r else nil
end

local function centre(i: number): Vector3?
	local b = layout.bands[i]
	if not b then
		return nil
	end
	return Vector3.new((b.minX + b.maxX) / 2, WorldConfig.BAND_TOP, (b.minZ + b.maxZ) / 2)
end

local function run(build: (skipped: () -> boolean) -> ())
	if playing then
		return
	end
	playing = true
	local skipped, cleanup = Cutscene.skipControl()
	Cutscene.open()
	local ok, err = pcall(build, skipped)
	if not ok then
		warn("[IntroShots] " .. tostring(err))
	end
	cleanup()
	Cutscene.close()
	CastCamera.release()
	playing = false
end

function IntroShots.isPlaying(): boolean
	return playing
end

-- Should the fly-over play now? (first time on the strip this session, never caught anything)
function IntroShots.wantsFlyover(): boolean
	if flyoverDone or playing then
		return false
	end
	local found = player:GetAttribute("IndexList")
	return found == "" -- nil = data not loaded yet
end

function IntroShots.laneFlyover()
	if flyoverDone then
		return
	end
	flyoverDone = true
	run(function(skipped)
		local c1, c2, c3 = centre(1), centre(2), centre(3)
		local r = root()
		if not c1 or not c2 or not c3 or not r then
			return
		end
		local dir = Vector3.new(c2.X - c1.X, 0, c2.Z - c1.Z).Unit
		local function over(c: Vector3): (Vector3, Vector3)
			return c - dir * 34 + Vector3.new(0, 30, 0), c + dir * 6
		end
		local start = r.Position
		local f1, a1 = over(c1)
		local f2, a2 = over(c2)
		local f3, a3 = over(c3)
		local back = start - dir * 14 + Vector3.new(0, 9, 0)
		local function step(from: Vector3, at: Vector3, time: number, text: string?)
			if skipped() then
				return
			end
			Cutscene.caption(text)
			-- ease from wherever the camera is now
			local cam = Workspace.CurrentCamera
			local p0 = if cam then cam.CFrame.Position else from
			local a0 = if cam then p0 + cam.CFrame.LookVector * 30 else at
			Cutscene.path({ { from = p0, at = a0, time = 0 }, { from = from, at = at, time = time } }, skipped)
		end
		Cutscene.path({ { from = start - dir * 10 + Vector3.new(0, 14, 0), at = c1, time = 0.6 } }, skipped)
		step(f1, a1, 1.6, Biomes.list[1].name .. " - your first animals live here")
		step(f2, a2, 1.8, ("%s · %s Range"):format(Biomes.list[2].name, NumberFormat.short(Biomes.list[2].entry)))
		step(f3, a3, 1.6, ("%s · %s Range"):format(Biomes.list[3].name, NumberFormat.short(Biomes.list[3].entry)))
		step(back, start + dir * 20, 1.6, "Train at Target Practice to cast farther!")
		local t = 0
		while t < 0.8 and not skipped() do
			t += task.wait()
		end
	end)
end

local function animalCount(): number
	local json = player:GetAttribute("AnimalsJson")
	if typeof(json) ~= "string" then
		return 0
	end
	local ok, list = pcall(HttpService.JSONDecode, HttpService, json)
	return if ok and typeof(list) == "table" then #list else 0
end

-- The resident model nearest the player (the pet just placed).
local function nearestResident(): Model?
	local container = Workspace:FindFirstChild("WildModels")
	local r = root()
	if not container or not r then
		return nil
	end
	local best: Model?, bestD = nil, math.huge
	for _, m in container:GetChildren() do
		if m:IsA("Model") and string.sub(m.Name, 1, 4) == "Res_" then
			local d = (m:GetPivot().Position - r.Position).Magnitude
			if d < bestD then
				best, bestD = m, d
			end
		end
	end
	return if bestD < 120 then best else nil
end

function IntroShots.firstPen()
	if penDone then
		return
	end
	penDone = true
	task.wait(0.6) -- let the pet appear and hop in
	run(function(skipped)
		local pet = nearestResident()
		if not pet then
			return
		end
		local _, size = pet:GetBoundingBox()
		local at = pet:GetPivot().Position + Vector3.new(0, size.Y * 0.5, 0)
		local radius = math.max(10, size.Y * 3)
		local shots = {}
		for i = 0, 3 do
			local angle = math.rad(200 + i * 40)
			table.insert(shots, { from = at + Vector3.new(math.cos(angle) * radius, radius * 0.45, math.sin(angle) * radius), at = at, time = if i == 0 then 0.4 else 1.2 })
		end
		local rate = player:GetAttribute("IncomeRate")
		local text = if typeof(rate) == "string" and rate ~= "0" then ("Your first pet! It earns %s"):format(NumberFormat.cashPerSecond(rate)) else "Your first pet!"
		Cutscene.caption(text, Color3.fromHex("#FFE14D"))
		Cutscene.path(shots, skipped)
	end)
end

function IntroShots.start()
	local lastPen = player:GetAttribute("PenCount")
	player:GetAttributeChangedSignal("PenCount"):Connect(function()
		local now = player:GetAttribute("PenCount")
		if lastPen == 0 and now == 1 and animalCount() == 1 and not penDone then
			task.spawn(IntroShots.firstPen)
		end
		lastPen = now
	end)
end

return IntroShots
