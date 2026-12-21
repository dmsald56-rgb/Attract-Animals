--!strict
-- AuraSpinner: turns the aura rune rings (Shared/Effects/Aura) on this client. Anchored rings
-- (planted crops) rotate by CFrame from their starting pose; welded rings (held rods) rotate
-- their AuraWeld. Rings far from the camera are skipped. Reduced motion slows them down.

local CollectionService = game:GetService("CollectionService")
local GuiService = game:GetService("GuiService")
local ClientSettings = require(script.Parent.Parent.Settings.ClientSettings) -- C5 settings (D-065)
local RunService = game:GetService("RunService")
local Workspace = game:GetService("Workspace")

local Auras = require(game:GetService("ReplicatedStorage"):WaitForChild("Shared").Config.Auras)

local AuraSpinner = {}

type Entry = { base: CFrame, weld: Weld? }
local entries: { [BasePart]: Entry } = {}

local function add(inst: Instance)
	if not inst:IsA("BasePart") then
		return
	end
	local weld = inst:FindFirstChild("AuraWeld")
	if weld and weld:IsA("Weld") then
		entries[inst] = { base = weld.C0, weld = weld }
	else
		entries[inst] = { base = inst.CFrame }
	end
end

function AuraSpinner.start()
	CollectionService:GetInstanceAddedSignal(Auras.TAG):Connect(add)
	CollectionService:GetInstanceRemovedSignal(Auras.TAG):Connect(function(inst)
		entries[inst :: BasePart] = nil
	end)
	for _, inst in CollectionService:GetTagged(Auras.TAG) do
		add(inst)
	end
	RunService.RenderStepped:Connect(function()
		local camera = Workspace.CurrentCamera
		if not camera or next(entries) == nil then
			return
		end
		local t = os.clock()
		local slow = if ClientSettings.reducedMotion() then 0.25 else 1
		local cam = camera.CFrame.Position
		for part, e in entries do
			if not part.Parent then
				entries[part] = nil
				continue
			end
			if (part.Position - cam).Magnitude > 160 then
				continue
			end
			local spin = (part:GetAttribute("AuraSpin") :: number?) or 1
			local turn = CFrame.Angles(0, t * spin * slow, 0)
			if e.weld then
				e.weld.C0 = e.base * turn
			elseif part.Anchored then
				part.CFrame = e.base * turn
			end
		end
	end)
	print("[Client] AuraSpinner ready")
end

return AuraSpinner
