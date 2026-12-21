--!strict
-- ParticleSetting (C5, D-065): applies the Particles setting to this client's view only.
--   all    as built
--   fewer  ParticleEmitter.Rate × FEWER_PARTICLES (bursts from :Emit stay as they are)
--   off    emitters draw nothing (Rate 0, Size 0 so :Emit bursts are invisible too) and Trails
--          (the running trails) are hidden
-- Originals are remembered in local attributes (BaseRate, BaseSize) so switching back restores
-- them. Watches the Workspace for new emitters (auras, hatch effects, trails) — a class check per
-- added instance, no per-frame work. Server-made effects are only changed on this screen.

local Workspace = game:GetService("Workspace")

local Shared = game:GetService("ReplicatedStorage"):WaitForChild("Shared")
local SettingsConfig = require(Shared.Config.Settings)

local ClientSettings = require(script.Parent.Parent.Settings.ClientSettings)

local ParticleSetting = {}

local ZERO = NumberSequence.new(0)
local baseSize: { [ParticleEmitter]: NumberSequence } = setmetatable({}, { __mode = "k" }) :: any
local trailBase: { [Trail]: boolean } = setmetatable({}, { __mode = "k" }) :: any

local function apply(inst: Instance)
	local mode = ClientSettings.get("particles")
	if inst:IsA("ParticleEmitter") then
		local rate = inst:GetAttribute("BaseRate")
		if typeof(rate) ~= "number" then
			rate = inst.Rate
			inst:SetAttribute("BaseRate", rate)
		end
		if not baseSize[inst] then
			baseSize[inst] = inst.Size
		end
		if mode == "off" then
			inst.Rate = 0
			inst.Size = ZERO
		else
			inst.Rate = if mode == "fewer" then (rate :: number) * SettingsConfig.FEWER_PARTICLES else rate :: number
			inst.Size = baseSize[inst]
		end
	elseif inst:IsA("Trail") then
		if trailBase[inst] == nil then
			trailBase[inst] = inst.Enabled
		end
		inst.Enabled = mode ~= "off" and trailBase[inst] == true
	end
end

local function applyAll()
	for _, d in Workspace:GetDescendants() do
		if d:IsA("ParticleEmitter") or d:IsA("Trail") then
			apply(d)
		end
	end
end

function ParticleSetting.start()
	Workspace.DescendantAdded:Connect(function(d)
		if d:IsA("ParticleEmitter") or d:IsA("Trail") then
			-- let the creator finish setting Rate / Size first
			task.defer(apply, d)
		end
	end)
	ClientSettings.onChanged(function(key)
		if key == "particles" then
			applyAll()
		end
	end)
	applyAll()
end

return ParticleSetting
