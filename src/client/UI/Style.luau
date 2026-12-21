--!strict
-- Style: Folk Stud UI building blocks adapted to this game (folk-stud-ui skill rules):
-- white sheet with a thick black outline, labels with a bevel stroke, chunky buttons with a dark
-- lip and a press pop (centre-anchored, scaled by UIScale so they grow from the middle), badges.
-- Studs: the owner-approved stud image (Config/UIAssets, D-028) tiles over sheets (faint) and
-- pressable buttons (stronger). Read-only things and the X stay flat (Folk Stud rule).

local TweenService = game:GetService("TweenService")

local Theme = require(script.Parent.Theme)
local UIAssets = require(game:GetService("ReplicatedStorage"):WaitForChild("Shared").Config.UIAssets)

local Style = {}

function Style.corner(parent: Instance, px: number?)
	local c = Instance.new("UICorner")
	c.CornerRadius = UDim.new(0, px or 14)
	c.Parent = parent
end

-- Tiled stud overlay filling `parent` (behind its other children). `inset` undoes the parent's
-- UIPadding so the studs still reach the edges.
function Style.studs(parent: GuiObject, tile: Vector2?, transparency: number?, cornerPx: number?, inset: number?): ImageLabel
	local i = inset or 0
	local img = Instance.new("ImageLabel")
	img.Name = "Studs"
	img.BackgroundTransparency = 1
	img.Image = UIAssets.STUDS
	img.ScaleType = Enum.ScaleType.Tile
	local t = tile or UIAssets.BUTTON_TILE
	img.TileSize = UDim2.fromOffset(t.X, t.Y)
	img.ImageTransparency = transparency or UIAssets.BUTTON_TRANSPARENCY
	img.Position = UDim2.fromOffset(-i, -i)
	img.Size = UDim2.new(1, 2 * i, 1, 2 * i)
	img.ZIndex = parent.ZIndex - 1 -- behind siblings (children still draw over the parent)
	img.Active = false
	Style.corner(img, cornerPx or 14)
	img.Parent = parent
	return img
end

function Style.outline(parent: Instance, thickness: number?)
	local s = Instance.new("UIStroke")
	s.Color = Color3.new(0, 0, 0)
	s.Thickness = thickness or Theme.StrokeThickness
	s.ApplyStrokeMode = Enum.ApplyStrokeMode.Border
	s.LineJoinMode = Enum.LineJoinMode.Round
	s.Parent = parent
end

function Style.pad(parent: Instance, px: number)
	local p = Instance.new("UIPadding")
	p.PaddingLeft, p.PaddingRight = UDim.new(0, px), UDim.new(0, px)
	p.PaddingTop, p.PaddingBottom = UDim.new(0, px), UDim.new(0, px)
	p.Parent = parent
end

function Style.list(parent: Instance, horizontal: boolean, gap: number, center: boolean?)
	local l = Instance.new("UIListLayout")
	l.FillDirection = if horizontal then Enum.FillDirection.Horizontal else Enum.FillDirection.Vertical
	l.Padding = UDim.new(0, gap)
	l.SortOrder = Enum.SortOrder.LayoutOrder
	if center then
		l.HorizontalAlignment = Enum.HorizontalAlignment.Center
		l.VerticalAlignment = Enum.VerticalAlignment.Center
	end
	l.Parent = parent
	return l
end

-- White text with the bevel stroke (no AutomaticSize on wide boxes: labels hug their text).
function Style.text(text: string, size: number, parent: Instance?, color: Color3?): TextLabel
	local l = Instance.new("TextLabel")
	l.BackgroundTransparency = 1
	l.Font = Theme.Font
	l.TextSize = size
	l.TextColor3 = color or Color3.new(1, 1, 1)
	l.Text = text
	l.AutomaticSize = Enum.AutomaticSize.XY
	l.Size = UDim2.fromOffset(0, 0)
	local s = Instance.new("UIStroke")
	s.Name = "UIStroke"
	s.Thickness = if size >= 24 then Theme.TextStroke else 2.5
	s.LineJoinMode = Enum.LineJoinMode.Bevel
	s.Parent = l
	if parent then
		l.Parent = parent
	end
	return l
end

-- White sheet: soft vertical gradient, rounded, thin navy outline (P3), faint studs, shadow.
function Style.sheet(name: string, parent: Instance?): Frame
	local f = Instance.new("Frame")
	f.Name = name
	f.BackgroundColor3 = Theme.Colors.Panel
	Style.corner(f, 22)
	Style.outline(f, 5)
	local g = Instance.new("UIGradient")
	g.Color = ColorSequence.new(Theme.Soft.SheetTop, Theme.Soft.SheetBottom)
	g.Rotation = 90
	g.Parent = f
	Style.studs(f, UIAssets.SHEET_TILE, UIAssets.SHEET_TRANSPARENCY, 22)
	if parent then
		f.Parent = parent
	end
	return f
end

-- Small coloured badge (grade, size, trait).
function Style.badge(text: string, color: Color3, parent: Instance?): Frame
	local f = Instance.new("Frame")
	f.Name = "Badge"
	f.BackgroundColor3 = color
	f.AutomaticSize = Enum.AutomaticSize.XY
	f.Size = UDim2.fromOffset(0, 0)
	Style.corner(f, 8)
	Style.outline(f, 3)
	local p = Instance.new("UIPadding")
	p.PaddingLeft, p.PaddingRight = UDim.new(0, 8), UDim.new(0, 8)
	p.PaddingTop, p.PaddingBottom = UDim.new(0, 2), UDim.new(0, 2)
	p.Parent = f
	Style.text(text, 18, f)
	if parent then
		f.Parent = parent
	end
	return f
end

-- Chunky button: vivid face on a dark lip, white stroked label, pops on hover/press.
-- Returns the clickable TextButton (the lip frame is its parent holder's child).
-- `plain` = no studs (the X close button).
function Style.button(text: string, color: Color3, width: number?, parent: Instance?, plain: boolean?): TextButton
	local w = width or 160
	local h = Theme.MinTouchTarget
	local b = Instance.new("TextButton")
	b.Name = "Button"
	b.AnchorPoint = Vector2.new(0.5, 0.5)
	b.Size = UDim2.fromOffset(w, h)
	b.BackgroundColor3 = color
	b.AutoButtonColor = false
	b.Text = ""
	Style.corner(b, 16)
	Style.outline(b, 4)
	-- P3: light-to-shade gradient on the face so buttons look rounded, not flat blocks.
	local face = Instance.new("UIGradient")
	face.Color = ColorSequence.new(Color3.new(1, 1, 1), Color3.fromRGB(205, 205, 215))
	face.Rotation = 90
	face.Parent = b
	local lip = Instance.new("Frame")
	lip.Name = "Lip"
	lip.BackgroundColor3 = color:Lerp(Color3.new(0, 0, 0), 0.35)
	lip.BorderSizePixel = 0
	lip.Size = UDim2.new(1, 0, 0, 8)
	lip.Position = UDim2.new(0, 0, 1, -8)
	lip.ZIndex = b.ZIndex
	Style.corner(lip, 12)
	lip.Parent = b
	if not plain then
		Style.studs(b, UIAssets.BUTTON_TILE, UIAssets.BUTTON_TRANSPARENCY, 14)
	end
	local label = Style.text(text, 24, b)
	label.Name = "Label"
	label.AnchorPoint = Vector2.new(0.5, 0.5)
	label.Position = UDim2.new(0.5, 0, 0.45, 0)
	label.ZIndex = b.ZIndex + 1
	local scale = Instance.new("UIScale")
	scale.Parent = b
	local function to(v: number)
		TweenService:Create(scale, TweenInfo.new(0.08, Enum.EasingStyle.Quad), { Scale = v }):Play()
	end
	b.MouseEnter:Connect(function()
		to(1.06)
	end)
	b.MouseLeave:Connect(function()
		to(1)
	end)
	b.SelectionGained:Connect(function()
		to(1.06)
	end)
	b.SelectionLost:Connect(function()
		to(1)
	end)
	b.MouseButton1Down:Connect(function()
		to(0.94)
	end)
	b.MouseButton1Up:Connect(function()
		to(1.06)
	end)
	-- Controller selection ring = hover look + a strong gold outline.
	local ring = Instance.new("Frame")
	ring.Name = "SelectionRing"
	ring.BackgroundTransparency = 1
	ring.Size = UDim2.new(1, 8, 1, 8)
	ring.Position = UDim2.fromOffset(-4, -4)
	Style.corner(ring, 16)
	local rs = Instance.new("UIStroke")
	rs.Color = Color3.fromHex("#FFC83D")
	rs.Thickness = 4
	rs.Parent = ring
	b.SelectionImageObject = ring
	if parent then
		b.Parent = parent
	end
	return b
end

function Style.setButtonText(b: TextButton, text: string)
	-- lihfolk-ignore: findfirstchild-chain (nil-checked below)
	local l = b:FindFirstChild("Label") :: TextLabel?
	if l then
		l.Text = text
	end
end

return Style
