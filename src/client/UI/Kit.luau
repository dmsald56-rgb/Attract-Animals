--!strict
-- Kit: builds our HUD and windows from the UIverse HUD kit templates (owner-provided, 2026-12-02,
-- D-035). The templates in ReplicatedStorage.Shared.UI.UIverseKit are visual instances only — every
-- script, remote and sound was stripped on import; all behaviour is ours.
-- Credit (kit licence): UI by UIverse, icons by @gvesster. Free to use in games; do not resell the
-- pack or extract its icons.

local TweenService = game:GetService("TweenService")

local Shared = game:GetService("ReplicatedStorage"):WaitForChild("Shared")
local templates = Shared:WaitForChild("UI"):WaitForChild("UIverseKit")

local Kit = {}

-- The kit's 8×8 icon sheet (128 px cells), names in the kit's own order.
Kit.ICON_SHEET = "rbxassetid://80802791043649"
local ICONS = {
	"gift", "rebirth", "book", "backpack", "wheel", "calendar", "gear", "teleport",
	"potion_purple", "potion_green", "potion_orange", "star", "crown", "magnet", "cash", "coin",
	"sword", "gem", "lock", "question", "tree", "wave", "bomb", "fire",
	"rainbow", "volcano", "crate", "trash", "trade", "upgrade", "bag", "home",
	"flag", "trophy", "face", "key", "check", "cross", "plus", "search",
}
local INDEX: { [string]: number } = {}
for i, n in ICONS do
	INDEX[n] = i - 1
end

-- Vivid two-tone gradients in the kit's style (top, bottom).
Kit.COLORS = {
	orange = { Color3.fromRGB(255, 230, 90), Color3.fromRGB(255, 150, 20) },
	green = { Color3.fromRGB(150, 255, 110), Color3.fromRGB(40, 190, 70) },
	red = { Color3.fromRGB(255, 110, 120), Color3.fromRGB(225, 30, 55) },
	blue = { Color3.fromRGB(110, 190, 255), Color3.fromRGB(30, 100, 230) },
	purple = { Color3.fromRGB(210, 150, 255), Color3.fromRGB(130, 60, 220) },
	grey = { Color3.fromRGB(150, 150, 155), Color3.fromRGB(90, 90, 95) },
	gold = { Color3.fromRGB(255, 240, 140), Color3.fromRGB(255, 190, 40) },
	pink = { Color3.fromRGB(255, 120, 230), Color3.fromRGB(200, 40, 190) },
	magenta = { Color3.fromRGB(230, 90, 255), Color3.fromRGB(150, 30, 200) },
}

-- Sets an ImageLabel to a named icon from the sheet (or a full image id).
function Kit.setIcon(image: ImageLabel, icon: string)
	if string.sub(icon, 1, 13) == "rbxassetid://" then
		image.Image = icon
		image.ImageRectOffset = Vector2.zero
		image.ImageRectSize = Vector2.zero
		return
	end
	local i = INDEX[icon] or INDEX.question
	image.Image = Kit.ICON_SHEET
	image.ImageRectOffset = Vector2.new((i % 8) * 128, (i // 8) * 128)
	image.ImageRectSize = Vector2.new(128, 128)
end

local function recolor(root: Instance, colors: { Color3 })
	-- lihfolk-ignore: findfirstchild-chain (result is nil-checked before use)
	local bg = root:FindFirstChild("ButtonBackground")
	-- lihfolk-ignore: findfirstchild-chain (result is nil-checked before use)
	local grad = bg and bg:FindFirstChild("BackgroundGradient")
	if grad and grad:IsA("UIGradient") then
		grad.Color = ColorSequence.new(colors[1], colors[2])
	end
	if root:IsA("GuiObject") then
		root.BackgroundColor3 = colors[2]:Lerp(Color3.new(0, 0, 0), 0.45) -- the dark lip under the face
	end
end

-- Press / hover pop on the frame's own UIScale (kit buttons have one called ButtonScale).
local function pop(frame: GuiObject, hit: GuiButton)
	local scale = frame:FindFirstChildOfClass("UIScale") or Instance.new("UIScale")
	scale.Parent = frame
	local function to(v: number)
		TweenService:Create(scale, TweenInfo.new(0.08, Enum.EasingStyle.Quad), { Scale = v }):Play()
	end
	hit.MouseEnter:Connect(function()
		to(1.07)
	end)
	hit.MouseLeave:Connect(function()
		to(1)
	end)
	hit.MouseButton1Down:Connect(function()
		to(0.9)
	end)
	hit.MouseButton1Up:Connect(function()
		to(1.07)
	end)
	hit.SelectionGained:Connect(function()
		to(1.07)
	end)
	hit.SelectionLost:Connect(function()
		to(1)
	end)
	local ring = Instance.new("Frame")
	ring.BackgroundTransparency = 1
	ring.Size = UDim2.new(1, 10, 1, 10)
	ring.Position = UDim2.fromOffset(-5, -5)
	local s = Instance.new("UIStroke")
	s.Color = Color3.fromHex("#FFC83D")
	s.Thickness = 4
	s.Parent = ring
	hit.SelectionImageObject = ring
end

export type Button = { frame: Frame, hit: TextButton, label: TextLabel?, icon: ImageLabel? }

-- kind: "Button" (square, 94 px), "WideButton" (204 × 81), "SmallButton" (52 px, icon only).
function Kit.button(kind: string, text: string, icon: string?, color: string, size: Vector2?): Button
	local frame = templates:WaitForChild(kind):Clone() :: Frame
	frame.Name = text
	frame.AnchorPoint = Vector2.new(0.5, 0.5)
	if size then
		frame.Size = UDim2.fromOffset(size.X, size.Y)
	end
	recolor(frame, Kit.COLORS[color] or Kit.COLORS.orange)
	-- lihfolk-ignore: findfirstchild-chain (result is nil-checked before use)
	local label = frame:FindFirstChild("Label") :: TextLabel?
	if label then
		label.Text = text
	end
	-- lihfolk-ignore: findfirstchild-chain (result is nil-checked before use)
	local image = frame:FindFirstChild("Icon") :: ImageLabel?
	if image then
		if icon then
			Kit.setIcon(image, icon)
		else
			image.Visible = false
		end
	end
	-- lihfolk-ignore: findfirstchild-chain (result is nil-checked before use)
	local hit = frame:FindFirstChild("HitTarget") :: TextButton?
	if not hit then
		local h = Instance.new("TextButton")
		h.Name = "HitTarget"
		h.BackgroundTransparency = 1
		h.Text = ""
		h.Size = UDim2.fromScale(1, 1)
		h.ZIndex = 20
		h.Parent = frame
		hit = h
	end
	pop(frame, hit :: TextButton)
	return { frame = frame, hit = hit :: TextButton, label = label, icon = image }
end

-- Red "!" badge on a kit button.
function Kit.badge(parent: GuiObject): Frame
	local b = Instance.new("Frame")
	b.Name = "Alert"
	b.AnchorPoint = Vector2.new(0.5, 0.5)
	b.Position = UDim2.new(1, -6, 0, 6)
	b.Size = UDim2.fromOffset(28, 28)
	b.BackgroundColor3 = Color3.fromRGB(255, 40, 60)
	b.ZIndex = 25
	local c = Instance.new("UICorner")
	c.CornerRadius = UDim.new(1, 0)
	c.Parent = b
	local o = Instance.new("UIStroke")
	o.Thickness = 2.5
	o.Color = Color3.new(1, 1, 1)
	o.ApplyStrokeMode = Enum.ApplyStrokeMode.Border
	o.Parent = b
	local t = Instance.new("TextLabel")
	t.BackgroundTransparency = 1
	t.Size = UDim2.fromScale(1, 1)
	t.Text = "!"
	t.TextScaled = true
	t.Font = Enum.Font.FredokaOne
	t.TextColor3 = Color3.new(1, 1, 1)
	t.ZIndex = 26
	local ts = Instance.new("UIStroke")
	ts.Thickness = 2
	ts.Parent = t
	t.Parent = b
	b.Visible = false
	b.Parent = parent
	return b
end

function Kit.cashCounter(): Frame
	local f = templates:WaitForChild("CashCounter"):Clone() :: Frame
	return f
end

function Kit.toast(): Frame
	local f = templates:WaitForChild("Toast"):Clone() :: Frame
	f.Visible = false
	return f
end

export type Window = { frame: Frame, body: Frame, close: TextButton, title: TextLabel? }

-- Window shell: coloured header (icon, title + shadow, close button, shine), dark studded body.
function Kit.window(title: string, icon: string, color: string, size: Vector2): Window
	local w = templates:WaitForChild("Window"):Clone() :: Frame
	w.Name = title .. "Window"
	w.Size = UDim2.fromOffset(size.X, size.Y)
	w.AnchorPoint = Vector2.new(0.5, 0.5)
	w.Position = UDim2.fromScale(0.5, 0.5)
	-- lihfolk-ignore: findfirstchild-chain (result is nil-checked before use)
	local header = w:FindFirstChild("Header") :: Frame
	if header then
		recolor(header, Kit.COLORS[color] or Kit.COLORS.orange)
		for _, name in { "Title", "TitleShadow" } do
			-- lihfolk-ignore: findfirstchild-chain (result is nil-checked before use)
			local t = header:FindFirstChild(name)
			if t and t:IsA("TextLabel") then
				t.Text = title
			end
		end
		-- lihfolk-ignore: findfirstchild-chain (result is nil-checked before use)
		local img = header:FindFirstChild("Icon")
		if img and img:IsA("ImageLabel") then
			Kit.setIcon(img, icon)
		end
	end
	-- lihfolk-ignore: findfirstchild-chain (result is nil-checked before use)
	local closeFrame = header and header:FindFirstChild("CloseButton")
	local close = Instance.new("TextButton")
	close.Name = "CloseHit"
	close.BackgroundTransparency = 1
	close.Text = ""
	close.Size = UDim2.fromScale(1, 1)
	close.ZIndex = 30
	close.Parent = closeFrame or w
	if closeFrame and closeFrame:IsA("GuiObject") then
		pop(closeFrame, close)
	end
	local found = w:FindFirstChild("Body")
	local body: Frame
	if found and found:IsA("Frame") then
		body = found
	else
		body = Instance.new("Frame")
		body.Name = "Body"
		body.BackgroundTransparency = 1
		body.Position = UDim2.fromOffset(0, 82)
		body.Size = UDim2.new(1, 0, 1, -82)
		body.Parent = w
	end
	-- lihfolk-ignore: findfirstchild-chain (result is nil-checked before use)
	local t = header and header:FindFirstChild("Title")
	return { frame = w, body = body, close = close, title = if t and t:IsA("TextLabel") then t else nil }
end

-- Open pop for a window (skipped with reduced motion by the caller if wanted).
function Kit.popIn(frame: GuiObject)
	-- lihfolk-ignore: findfirstchild-chain (result is nil-checked before use)
	local s = frame:FindFirstChild("PopScale") :: UIScale?
	if not s then
		return
	end
	s.Scale = 0.6
	TweenService:Create(s, TweenInfo.new(0.22, Enum.EasingStyle.Back, Enum.EasingDirection.Out), { Scale = 1 }):Play()
end

return Kit
