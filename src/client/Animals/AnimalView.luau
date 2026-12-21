--!strict
-- AnimalView: renders every plot's animals from replicated server state (D-008).
-- The server publishes logical state as attributes on Plots/Plot_n/Animals/<species>
-- (Path "x,z;x,z", PathStart, HopTime, Action, ActionStart, LookX/LookZ, Present).
-- This module turns that into motion with ONE render loop for all animals:
--   hops along the path (arc), two tail bobs after landing, ears peeking out of shaking grass,
--   head bobs while eating, an ear twitch toward the dig spot, a rocking dig with soil specks.
-- Poses are cosmetic; the server owns where the animal is. Respects ReducedMotionEnabled
-- (smaller hops, no wobbling grass or particles) and slows updates for far-away animals.

local GuiService = game:GetService("GuiService")
local ClientSettings = require(script.Parent.Parent.Settings.ClientSettings) -- C5 settings (D-065)
local RunService = game:GetService("RunService")
local Workspace = game:GetService("Workspace")

local Shared = game:GetService("ReplicatedStorage"):WaitForChild("Shared")
local Grid = require(Shared.Grid)
local RabbitModel = require(script.Parent.RabbitModel)

local AnimalView = {}

local ENTRY_DROP = -1.2 -- the woodland strip is 1.2 studs below the plot surface
local HOP_HEIGHT = 1.1
local FAR_DISTANCE = 140

type Cell = { x: number, z: number }
type Record = {
	config: Configuration,
	plotFolder: Instance,
	handle: RabbitModel.Handle,
	pathText: string,
	path: { Cell },
	yaw: number,
	grass: { [BasePart]: CFrame },
	frame: number,
}

local records: { [Configuration]: Record } = {}
local container: Folder

local function parsePath(text: string): { Cell }
	local cells = {}
	for pair in string.gmatch(text, "[^;]+") do
		local x, z = string.match(pair, "^(%-?%d+),(%-?%d+)$")
		if x and z then
			table.insert(cells, { x = tonumber(x) :: number, z = tonumber(z) :: number })
		end
	end
	return cells
end

local function origin(rec: Record): CFrame?
	local o = rec.plotFolder:GetAttribute("Origin")
	return if typeof(o) == "CFrame" then o else nil
end

-- World point (on the ground) of a cell centre; entry-row cells sit on the lower woodland strip.
local function cellPoint(o: CFrame, c: Cell): Vector3
	local right, forward = Grid.cellOffset(c.x, c.z)
	local y = if c.z >= Grid.SIZE then ENTRY_DROP else 0
	return (o * CFrame.new(right, y, -forward)).Position
end

local function lookPoint(o: CFrame, x: number, z: number): Vector3
	local half = Grid.SIZE / 2
	return (o * CFrame.new((x - half) * Grid.CELL, 0, -(z - half) * Grid.CELL)).Position
end

local function restoreGrass(rec: Record)
	for part, cf in rec.grass do
		part.CFrame = cf
	end
	rec.grass = {}
end

local function collectGrass(rec: Record, near: Vector3)
	local entry = rec.plotFolder:FindFirstChild("AnimalEntry")
	if not entry then
		return
	end
	for _, d in entry:GetChildren() do
		if d:IsA("BasePart") and d.Name == "TallGrass" then
			local p = d.Position
			if (Vector2.new(p.X, p.Z) - Vector2.new(near.X, near.Z)).Magnitude < 4.5 then
				rec.grass[d] = d.CFrame
			end
		end
	end
end

local function setShown(rec: Record, shown: boolean)
	local parent = if shown then container else nil
	if rec.handle.model.Parent ~= parent then
		rec.handle.model.Parent = parent
	end
end

local function update(rec: Record, now: number, reducedMotion: boolean)
	local cfg = rec.config
	local o = origin(rec)
	if not o or cfg:GetAttribute("Present") ~= true then
		setShown(rec, false)
		restoreGrass(rec)
		return
	end
	setShown(rec, true)

	local text = cfg:GetAttribute("Path")
	if typeof(text) == "string" and text ~= rec.pathText then
		rec.pathText = text
		rec.path = parsePath(text)
	end
	local path = rec.path
	if #path == 0 then
		setShown(rec, false)
		return
	end

	local hop = (cfg:GetAttribute("HopTime") :: number?) or 0.32
	local pathStart = (cfg:GetAttribute("PathStart") :: number?) or now
	local action = (cfg:GetAttribute("Action") :: string?) or "sit"
	local actionStart = (cfg:GetAttribute("ActionStart") :: number?) or now
	local elapsed = now - pathStart
	local hops = #path - 1
	local position: Vector3
	local lift, pitch = 0, 0
	local moving = hops > 0 and elapsed < hops * hop

	if moving then
		local seg = math.clamp(math.floor(elapsed / hop), 0, hops - 1)
		local t = math.clamp((elapsed - seg * hop) / hop, 0, 1)
		local a, b = cellPoint(o, path[seg + 1]), cellPoint(o, path[seg + 2])
		position = a:Lerp(b, t)
		lift = math.sin(t * math.pi) * (if reducedMotion then 0.35 else HOP_HEIGHT)
		pitch = math.sin(t * math.pi) * -0.15
		local dir = b - a
		if dir.Magnitude > 0.01 then
			rec.yaw = math.atan2(-dir.X, -dir.Z)
		end
	else
		position = cellPoint(o, path[#path])
		local lx, lz = cfg:GetAttribute("LookX"), cfg:GetAttribute("LookZ")
		if typeof(lx) == "number" and typeof(lz) == "number" then
			local dir = lookPoint(o, lx, lz) - position
			if Vector2.new(dir.X, dir.Z).Magnitude > 0.5 then
				rec.yaw = math.atan2(-dir.X, -dir.Z)
			end
		end
	end

	-- Tail bobs twice right after the last landing.
	local tailLift = 0
	local sinceLanding = elapsed - hops * hop
	if hops > 0 and sinceLanding >= 0 and sinceLanding < 0.6 then
		tailLift = math.abs(math.sin(sinceLanding / 0.3 * math.pi)) * 0.25
	end

	local since = now - actionStart
	local bodyDrop, foldedEar, uprightEar = 0, 0, 0
	if action == "peek" then
		-- Ears rise out of the tall grass at the woodland edge.
		bodyDrop = 1.5 - math.clamp(since / 1.0, 0, 1) * 0.85
		if next(rec.grass) == nil and not reducedMotion then
			collectGrass(rec, position)
		end
		for part, cf in rec.grass do
			part.CFrame = cf * CFrame.Angles(math.sin(now * 18 + cf.X) * 0.12, 0, math.cos(now * 15 + cf.Z) * 0.1)
		end
	elseif next(rec.grass) ~= nil then
		restoreGrass(rec)
	end
	if not moving then
		if action == "eat" or action == "graze" then
			pitch = 0.2 + math.abs(math.sin(since * 5)) * 0.12
		elseif action == "twitch" then
			foldedEar = math.sin(since * 26) * 0.4
			uprightEar = math.sin(since * 20) * 0.1
		elseif action == "dig" then
			pitch = 0.35 + math.sin(since * 14) * (if reducedMotion then 0.04 else 0.12)
		elseif action == "nap" then
			bodyDrop = 0.15
			pitch = 0.08
		end
	end
	rec.handle.dirt.Enabled = action == "dig" and not moving and not reducedMotion

	local cf = CFrame.new(position + Vector3.new(0, lift, 0)) * CFrame.Angles(0, rec.yaw, 0)
	RabbitModel.pose(rec.handle, {
		cframe = cf,
		bodyDrop = bodyDrop,
		pitch = pitch,
		foldedEar = foldedEar,
		uprightEar = uprightEar,
		tailLift = tailLift,
	})
end

local function track(config: Instance, plotFolder: Instance)
	if not config:IsA("Configuration") or records[config] then
		return
	end
	if config:GetAttribute("Species") ~= "rabbit" then
		return -- other species arrive in M2
	end
	records[config] = {
		config = config,
		plotFolder = plotFolder,
		handle = RabbitModel.build(),
		pathText = "",
		path = {},
		yaw = 0,
		grass = {},
		frame = 0,
	}
end

local function untrack(config: Instance)
	local rec = records[config :: Configuration]
	if rec then
		restoreGrass(rec)
		rec.handle.model:Destroy()
		records[config :: Configuration] = nil
	end
end

local function watchPlot(plotFolder: Instance)
	local animals = plotFolder:WaitForChild("Animals", 30)
	if not animals then
		return
	end
	animals.ChildAdded:Connect(function(child)
		track(child, plotFolder)
	end)
	animals.ChildRemoved:Connect(untrack)
	for _, child in animals:GetChildren() do
		track(child, plotFolder)
	end
end

function AnimalView.start()
	container = Instance.new("Folder")
	container.Name = "AnimalViews"
	container.Parent = Workspace

	task.spawn(function()
		local world = Workspace:WaitForChild("World", 60)
		local plots = world and world:WaitForChild("Plots", 30)
		if not plots then
			warn("[AnimalView] World/Plots not found")
			return
		end
		plots.ChildAdded:Connect(function(plot)
			task.spawn(watchPlot, plot)
		end)
		for _, plot in plots:GetChildren() do
			task.spawn(watchPlot, plot)
		end
	end)

	RunService.RenderStepped:Connect(function()
		local now = Workspace:GetServerTimeNow()
		local reducedMotion = ClientSettings.reducedMotion()
		local camera = Workspace.CurrentCamera
		local camPos = if camera then camera.CFrame.Position else Vector3.zero
		for _, rec in records do
			rec.frame += 1
			local primary = rec.handle.model.PrimaryPart
			local far = primary ~= nil and rec.handle.model.Parent ~= nil and (primary.Position - camPos).Magnitude > FAR_DISTANCE
			if not far or rec.frame % 4 == 0 then
				update(rec, now, reducedMotion)
			end
		end
	end)
end

return AnimalView
