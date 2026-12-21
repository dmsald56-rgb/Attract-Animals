--!strict
-- CastCamera: scripted camera for casting and hatching.
--   follow(getFocus)  top-down view that follows the lure (from behind the platform side, slightly
--                     tilted so the lane reads "up" on screen); smooth, frame-rate independent
--   look(from, at, instant?)  a fixed shot (the egg hatching where the animal stood); instant = cut
--   release()         hands the camera back to the player (Custom)
-- Reduced motion: no easing, the camera cuts.

local GuiService = game:GetService("GuiService")
local ClientSettings = require(script.Parent.Parent.Settings.ClientSettings) -- C5 settings (D-065)
local RunService = game:GetService("RunService")
local Workspace = game:GetService("Workspace")

local CastCamera = {}

local HEIGHT = 24 -- closer top-down view so the target fills more of the screen (owner request)
local BACK = 9
local BIND = "AttractCastCamera"

local bound = false
local desiredFn: (() -> CFrame?)? = nil

local function step(dt: number)
	local camera = Workspace.CurrentCamera
	if not camera or not desiredFn then
		return
	end
	local want = desiredFn()
	if not want then
		return
	end
	if ClientSettings.reducedMotion() then
		camera.CFrame = want
	else
		camera.CFrame = camera.CFrame:Lerp(want, math.clamp(dt * 5, 0, 1))
	end
end

local function bind()
	local camera = Workspace.CurrentCamera
	if camera then
		camera.CameraType = Enum.CameraType.Scriptable
	end
	if not bound then
		bound = true
		RunService:BindToRenderStep(BIND, Enum.RenderPriority.Camera.Value + 1, step)
	end
end

function CastCamera.follow(getFocus: () -> Vector3?)
	desiredFn = function()
		local f = getFocus()
		if not f then
			return nil
		end
		return CFrame.lookAt(f + Vector3.new(0, HEIGHT, -BACK), f)
	end
	bind()
end

-- `instant` = no easing this frame (a chase shot of something fast, e.g. the launching egg).
function CastCamera.look(from: Vector3, at: Vector3, instant: boolean?)
	local want = CFrame.lookAt(from, at)
	desiredFn = function()
		return want
	end
	bind()
	local camera = Workspace.CurrentCamera
	if instant and camera then
		camera.CFrame = want
	end
end

function CastCamera.release()
	desiredFn = nil
	if bound then
		bound = false
		RunService:UnbindFromRenderStep(BIND)
	end
	local camera = Workspace.CurrentCamera
	if camera then
		camera.CameraType = Enum.CameraType.Custom
	end
end

function CastCamera.active(): boolean
	return bound
end

return CastCamera
