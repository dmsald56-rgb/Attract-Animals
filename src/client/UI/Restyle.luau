--!strict
-- Restyle (P3 polish, owner 2026-12-02: "make the UIs look less blocky and AI generated"). One
-- pass over every GUI the client builds (ours and the UIverse kit templates), applied as they
-- appear in PlayerGui, so every window shares the softer look without rewriting each panel:
--   * thick pure-black outlines → thinner deep-navy outlines (Theme.Soft)
--   * text strokes thinner and navy, round joins
--   * stud overlays much fainter (texture, not pattern)
-- Gold selection rings and coloured strokes are left alone (only near-black strokes change).

local Players = game:GetService("Players")

local Theme = require(script.Parent.Theme)

local Restyle = {}

local soft = Theme.Soft

local function isDark(c: Color3): boolean
	return c.R + c.G + c.B < 0.3
end

local function apply(inst: Instance)
	if inst:GetAttribute("NoRestyle") then
		return
	end
	if inst:IsA("UIStroke") then
		if inst:GetAttribute("Restyled") or not isDark(inst.Color) then
			return
		end
		inst:SetAttribute("Restyled", true)
		local parent = inst.Parent
		local onText = parent ~= nil and (parent:IsA("TextLabel") or parent:IsA("TextButton") or parent:IsA("TextBox"))
			and inst.ApplyStrokeMode == Enum.ApplyStrokeMode.Contextual
		inst.Color = soft.Outline
		if onText then
			inst.Thickness = math.max(soft.TextStrokeMin, inst.Thickness * soft.TextStrokeScale)
			inst.LineJoinMode = Enum.LineJoinMode.Round
		else
			inst.Thickness = math.max(soft.BorderMin, inst.Thickness * soft.BorderScale)
			inst.Transparency = math.max(inst.Transparency, soft.BorderTransparency)
		end
	elseif inst:IsA("ImageLabel") and inst.Name == "Studs" then
		inst.ImageTransparency = math.max(inst.ImageTransparency, soft.StudsTransparency)
	end
end

function Restyle.start()
	local gui = Players.LocalPlayer:WaitForChild("PlayerGui")
	for _, d in gui:GetDescendants() do
		apply(d)
	end
	gui.DescendantAdded:Connect(function(d)
		-- defer: builders set Color/Thickness right after creating the stroke
		task.defer(apply, d)
	end)
	print("[Client] Restyle ready")
end

return Restyle
