--!strict
-- Adds a UIScale to a ScreenGui that follows the viewport (phone 0.8 ... large PC 1.35).

local GuiService = game:GetService("GuiService")
local Workspace = game:GetService("Workspace")

local Scale = {}

function Scale.attach(gui: ScreenGui)
	local scale = Instance.new("UIScale")
	scale.Parent = gui
	local viewportConnection: RBXScriptConnection? = nil
	local function rescale()
		local camera = Workspace.CurrentCamera
		if camera then
			local viewport = camera.ViewportSize
			scale.Scale = math.clamp(math.min(viewport.X / 900, viewport.Y / 520), 0.8, 1.35)
		end
	end
	local function bindCamera()
		if viewportConnection then
			viewportConnection:Disconnect()
		end
		local camera = Workspace.CurrentCamera
		if camera then
			viewportConnection = camera:GetPropertyChangedSignal("ViewportSize"):Connect(rescale)
		end
		rescale()
	end
	Workspace:GetPropertyChangedSignal("CurrentCamera"):Connect(bindCamera)
	bindCamera()
end

-- Size of the screen a CoreUISafeInsets gui can use (viewport minus the top bar inset), in px.
function Scale.safeSize(): Vector2
	local camera = Workspace.CurrentCamera
	if not camera then
		return Vector2.new(1024, 768)
	end
	local inset = GuiService:GetGuiInset()
	return camera.ViewportSize - Vector2.new(0, inset.Y)
end

-- Keeps a menu window (UIScale `fit`) inside the safe area with a margin (B5 mobile pass): the
-- window's design box `box` (window + room around it) is fitted to the safe size, clamped to
-- [lo, hi]. Follows viewport changes and camera swaps.
function Scale.fitWindow(fit: UIScale, box: Vector2, lo: number, hi: number)
	local function rescale()
		local safe = Scale.safeSize()
		fit.Scale = math.clamp(math.min(safe.X / box.X, safe.Y / box.Y), lo, hi)
	end
	local connection: RBXScriptConnection? = nil
	local function bind()
		if connection then
			connection:Disconnect()
		end
		local camera = Workspace.CurrentCamera
		if camera then
			connection = camera:GetPropertyChangedSignal("ViewportSize"):Connect(rescale)
		end
		rescale()
	end
	Workspace:GetPropertyChangedSignal("CurrentCamera"):Connect(bind)
	bind()
end

return Scale
