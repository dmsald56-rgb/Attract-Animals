--!strict
-- RodMotion (P4 polish): local, procedural animations of the held rod (no animation uploads).
-- The server welds the rod to the hand (RodService "RodGrip"); the client bends the weld's C0
-- for a throw when a cast starts and a quick reel shake when the animal bites. Local only.

local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local GuiService = game:GetService("GuiService")
local ClientSettings = require(script.Parent.Parent.Settings.ClientSettings) -- C5 settings (D-065)

local RodMotion = {}

local busy = false

local function grip(): Weld?
	local char = Players.LocalPlayer.Character
	local rod = char and char:FindFirstChild("HeldRod")
	local handle = rod and rod:FindFirstChild("Handle")
	local w = handle and handle:FindFirstChild("RodGrip")
	return if w and w:IsA("Weld") then w else nil
end

-- keys: { {time, pitchDegrees} } relative to the rest pose, eased between keys
local function play(keys: { { number } })
	local w = grip()
	if not w or busy or ClientSettings.reducedMotion() then
		return
	end
	busy = true
	local rest = w.C0
	local t0 = os.clock()
	local total = keys[#keys][1]
	local conn: RBXScriptConnection
	conn = RunService.RenderStepped:Connect(function()
		local t = os.clock() - t0
		if t >= total or not w.Parent then
			conn:Disconnect()
			if w.Parent then
				w.C0 = rest
			end
			busy = false
			return
		end
		local pitch = 0
		for i = 1, #keys - 1 do
			local a, b = keys[i], keys[i + 1]
			if t >= a[1] and t <= b[1] then
				local u = (t - a[1]) / (b[1] - a[1])
				u = u * u * (3 - 2 * u) -- smoothstep
				pitch = a[2] + (b[2] - a[2]) * u
				break
			end
		end
		w.C0 = rest * CFrame.Angles(math.rad(pitch), 0, 0)
	end)
end

-- Wind up behind the shoulder, snap forward past rest, settle.
function RodMotion.throw()
	play({ { 0, 0 }, { 0.22, 75 }, { 0.36, -45 }, { 0.55, -20 }, { 0.8, 0 } })
end

-- Quick reel shakes when the animal bites.
function RodMotion.reel()
	play({ { 0, 0 }, { 0.08, -12 }, { 0.16, 6 }, { 0.24, -12 }, { 0.32, 6 }, { 0.4, -16 }, { 0.6, 0 } })
end

return RodMotion
