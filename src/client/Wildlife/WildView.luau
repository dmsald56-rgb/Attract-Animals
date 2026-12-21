--!strict
-- WildView: builds and animates the wild animals from the server's Configuration nodes in
-- Workspace.World.Wildlife (positions come from walk legs + server time; D-008 pattern).
-- No name tags (names and rarity show at the hatch). Hops while walking, faces the walk direction; "interested" turns the head up toward the lure
-- and swivels the ears; "eating" bobs the head. Each model carries attribute WildId so input can
-- pick it. One render loop; animals far from the camera skip the cosmetic motion.

local RunService = game:GetService("RunService")
local GuiService = game:GetService("GuiService")
local ClientSettings = require(script.Parent.Parent.Settings.ClientSettings) -- C5 settings (D-065)
local Workspace = game:GetService("Workspace")

local Shared = game:GetService("ReplicatedStorage"):WaitForChild("Shared")
local Wander = require(Shared.Core.Wander)
local WildModels = require(Shared.WildModels)
local WildlifeConfig = require(Shared.Config.Wildlife)
local VoxelRegistry = require(Shared.Voxel.Registry)
local ModelBuild = require(Shared.Voxel.ModelBuild)
local ModelAnimator = require(Shared.Voxel.ModelAnimator)

local WildView = {}

type Rec = {
	node: Configuration,
	model: Model,
	height: number,
	base: { [BasePart]: CFrame },
	head: CFrame?,
	-- voxel (lihfolk-stud-voxel) models: one rigid assembly moved by its root, clips by the animator
	root: BasePart?,
	animator: any?,
	voxel: VoxelRegistry.Entry?,
	clip: string?,
	bornAt: number, -- P4: residents hop in when they are placed
}

local records: { [Configuration]: Rec } = {}
local startedAt = os.clock()
local HOP_TIME = 0.9

-- P4: a just-placed resident hops twice as it arrives (0 when not hopping).
local function hopLift(rec: Rec, reduced: boolean): number
	if rec.bornAt == 0 or reduced then
		return 0
	end
	local age = os.clock() - rec.bornAt
	if age >= HOP_TIME then
		rec.bornAt = 0
		return 0
	end
	return math.abs(math.sin(age / HOP_TIME * math.pi * 2)) * 2.2 * (1 - age / HOP_TIME) * (rec.height / 3.5)
end
local container: Folder

local function legOf(node: Configuration): Wander.Leg
	return {
		fromX = node:GetAttribute("FromX") or 0,
		fromZ = node:GetAttribute("FromZ") or 0,
		toX = node:GetAttribute("ToX") or 0,
		toZ = node:GetAttribute("ToZ") or 0,
		start = node:GetAttribute("LegStart") or 0,
		duration = node:GetAttribute("LegDuration") or 0,
		nextAt = 0,
	}
end

local function add(node: Instance)
	if not node:IsA("Configuration") or records[node] then
		return
	end
	local species = node:GetAttribute("Species")
	if typeof(species) ~= "string" then
		return
	end
	local scale = node:GetAttribute("Scale")
	local sizeScale = if typeof(scale) == "number" and scale > 0 then scale else 1
	if node:GetAttribute("WildId") ~= nil then
		sizeScale *= WildlifeConfig.WILD_DISPLAY_SCALE -- wild animals read bigger down the lane
	end
	local voxel = VoxelRegistry[species]
	local model: Model, height: number
	local root: BasePart? = nil
	local animator = nil
	if voxel then
		-- Studded voxel model (built-in Studs surfaces, no asset ids), scaled to its shown height.
		model = ModelBuild(voxel.data, CFrame.new(), species)
		local extents = model:GetExtentsSize()
		local fit = voxel.height / math.max(extents.Y, 0.1)
		model:ScaleTo(fit * sizeScale)
		height = voxel.height * sizeScale
		root = model.PrimaryPart
		-- Voxel parts are built CanQuery=false (cheap), so hover/tap raycasts need a hitbox: an
		-- invisible box a little larger than the animal, welded to the moving root. Highlight skips
		-- fully transparent parts, so the outline still traces the animal itself.
		if root then
			local size = model:GetExtentsSize()
			local hit = Instance.new("Part")
			hit.Name = "Hitbox"
			hit.Transparency = 1
			hit.CanCollide, hit.CanTouch, hit.CanQuery = false, false, true
			hit.Anchored, hit.Massless = false, true
			hit.Size = Vector3.new(size.X * 1.15 + 0.5, size.Y * 1.1, size.Z * 1.15 + 0.5)
			hit.CFrame = root.CFrame * CFrame.new(0, size.Y * 0.55, 0)
			local weld = Instance.new("WeldConstraint")
			weld.Part0, weld.Part1 = root, hit
			weld.Parent = hit
			hit.Parent = model
		end
		local ok, result = pcall(ModelAnimator.new, model, voxel.data, voxel.clips)
		if ok then
			animator = result
			animator:Play(voxel.idle, true, 0)
		else
			warn("[WildView] animator failed for " .. species .. ": " .. tostring(result))
		end
	else
		model, height = WildModels.build(species)
		if sizeScale ~= 1 then
			model:ScaleTo(sizeScale) -- residents show their size (pivot = feet)
			height *= sizeScale
		end
	end
	model:SetAttribute("Height", height)
	local wildId = node:GetAttribute("WildId")
	model:SetAttribute("WildId", wildId)
	model.Name = if wildId then "Wild_" .. tostring(wildId) else "Res_" .. tostring(node:GetAttribute("AnimalId"))
	local base = {}
	if not voxel then
		for _, p in model:GetDescendants() do
			if p:IsA("BasePart") then
				base[p] = p.CFrame -- relative to the model origin (built at the origin)
			end
		end
	end
	-- No name tags over wild animals (owner, 2026-12-02): the name and rarity appear at the hatch.
	model.Parent = container
	local headPart = model:FindFirstChild("Head")
	records[node] = {
		node = node,
		model = model,
		height = height,
		base = base,
		head = if headPart and headPart:IsA("BasePart") then base[headPart] else nil,
		root = root,
		animator = animator,
		voxel = voxel,
		clip = if voxel then voxel.idle else nil,
		bornAt = if node:GetAttribute("AnimalId") ~= nil and os.clock() - startedAt > 3 then os.clock() else 0,
	}
end

local function remove(node: Instance)
	local rec = records[node :: Configuration]
	if rec then
		rec.model:Destroy()
		records[node :: Configuration] = nil
	end
end

local function update(rec: Rec, t: number, camPos: Vector3, reduced: boolean, dt: number)
	local node = rec.node
	local leg = legOf(node)
	local x, z = Wander.position(leg, t)
	local y = node:GetAttribute("GroundY") or 0
	local walking = t > leg.start and t < leg.start + leg.duration
	local state = node:GetAttribute("State")
	local far = (camPos - Vector3.new(x, y, z)).Magnitude > 220
	if rec.root and rec.voxel then
		-- Rigid assembly: moving the anchored root carries every welded part; clips do the motion.
		rec.root.CFrame = CFrame.new(x, y + hopLift(rec, reduced), z) * CFrame.Angles(0, Wander.heading(leg), 0)
		local want = if state == "eating" then rec.voxel.eat elseif state == "interested" then rec.voxel.notice elseif walking and not reduced then rec.voxel.move else rec.voxel.idle
		if rec.animator then
			if want ~= rec.clip then
				rec.clip = want
				rec.animator:Play(want, true, 0.2)
			end
			if not far then
				rec.animator:Step(dt)
			end
		end
		return
	end
	local lift = hopLift(rec, reduced)
	if walking and not far then
		lift += math.abs(math.sin(t * 9)) * (if reduced then 0.15 else 0.6)
	end
	local root = CFrame.new(x, y + lift, z) * CFrame.Angles(0, Wander.heading(leg), 0)
	-- Head pose: rotate the head group about the head's own centre (look up at the lure, or
	-- bob while eating), so eyes, muzzle, beak and ears move with it.
	local headTurn: CFrame? = nil
	if not far and rec.head and (state == "interested" or state == "eating") then
		local pitch = if state == "eating" then math.rad(15 - math.abs(math.sin(t * 14)) * 30) else math.rad(25)
		local raise = if state == "eating" then 0.3 else 0.25
		headTurn = CFrame.new(0, raise, 0) * rec.head * CFrame.Angles(pitch, 0, 0) * rec.head:Inverse()
	end
	for part, rel in rec.base do
		local cf = rel
		local name = part.Name
		if headTurn and (name == "Head" or name == "Muzzle" or name == "Beak" or name == "Eye") then
			cf = headTurn * rel
		elseif headTurn and (name == "EarL" or name == "EarR") then
			local side = if name == "EarL" then -1 else 1
			cf = headTurn * rel * CFrame.Angles(math.rad(-20), 0, math.rad(side * -15)) -- ears swivel toward the food
		end
		part.CFrame = root * cf
	end
end

function WildView.start()
	container = Instance.new("Folder")
	container.Name = "WildModels"
	container.Parent = Workspace
	task.spawn(function()
		local world = Workspace:WaitForChild("World", 60)
		local wild = world and world:WaitForChild("Wildlife", 30)
		if not wild then
			warn("[WildView] No Wildlife folder")
			return
		end
		WildView.track(wild)
		-- Residents in every habitat (visitors see them too).
		local plots = world:WaitForChild("Plots", 30)
		if plots then
			for _, plot in plots:GetChildren() do
				local animals = plot:WaitForChild("Animals", 10)
				if animals and animals:IsA("Folder") then
					WildView.track(animals)
				end
			end
		end
	end)
	RunService.RenderStepped:Connect(function(dt)
		local camera = Workspace.CurrentCamera
		if not camera or next(records) == nil then
			return
		end
		local t = Workspace:GetServerTimeNow()
		local reduced = ClientSettings.reducedMotion()
		for _, rec in records do
			update(rec, t, camera.CFrame.Position, reduced, dt)
		end
	end)
end

-- Renders every Configuration node in a folder (wild animals or residents).
function WildView.track(folder: Instance)
	folder.ChildAdded:Connect(add)
	folder.ChildRemoved:Connect(remove)
	for _, node in folder:GetChildren() do
		add(node)
	end
end

-- Model for a wild id (for targeting), and the node's ground height.
function WildView.find(id: number): (Model?, Configuration?)
	for node, rec in records do
		if node:GetAttribute("WildId") == id then
			return rec.model, node
		end
	end
	return nil, nil
end

function WildView.container(): Folder
	return container
end

function WildView.all(): { [Configuration]: { model: Model } }
	return records :: any
end

return WildView
