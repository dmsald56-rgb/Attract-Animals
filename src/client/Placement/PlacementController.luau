--!strict
-- PlacementController: client side of building (docs/GameDesign.md section 6).
--   Touch: tap a cell to preview, then Confirm or Cancel.  Mouse: preview follows the cursor,
--   click to place, R rotates, Esc cancels.  Tap/click your own item to Move, Rotate or Put away.
-- The preview is validated locally with Shared/PlacementRules for instant feedback; the server
-- re-validates every request and answers with PlacementResult. Camera control stays with the player.

local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local UserInputService = game:GetService("UserInputService")
local Workspace = game:GetService("Workspace")

local Shared = game:GetService("ReplicatedStorage"):WaitForChild("Shared")
local Items = require(Shared.Config.Items)
local Features = require(Shared.Config.Features)
local Palette = require(Shared.Config.Palette)
local Grid = require(Shared.Grid)
local Reachability = require(Shared.Reachability)
local PlacementRules = require(Shared.PlacementRules)
local ItemModels = require(Shared.ItemModels)
local Remotes = require(Shared.Net.Remotes)

local Client = script.Parent.Parent
local Tray = require(Client.UI.Tray)
local Theme = require(Client.UI.Theme)

local PlacementController = {}

local player = Players.LocalPlayer
local rules = PlacementRules.new({ Grid = Grid, Reachability = Reachability, Items = Items.defs, Features = Features })

type Mode = "idle" | "placing" | "selected"

local tray: Tray.Tray
local remotes: { [string]: RemoteEvent } = {}

local mode: Mode = "idle"
local itemId: string? = nil
local rotation = 0
local movingId: number? = nil
local cellX: number?, cellZ: number? = nil, nil
local valid = false
local invalidReason: string? = nil
local pending = false
local selected: Model? = nil

local previewFolder: Folder? = nil
local ghost: Model? = nil
local plate: BasePart? = nil
local plateLabel: TextLabel? = nil
local highlight: Highlight? = nil
local dimmedModel: Model? = nil

local function plotFolder(): Instance?
	local plotId = player:GetAttribute("PlotId")
	if typeof(plotId) ~= "number" then
		return nil
	end
	local world = Workspace:FindFirstChild("World")
	local plots = world and world:FindFirstChild("Plots")
	return plots and plots:FindFirstChild("Plot_" .. plotId)
end

local function plotOrigin(): CFrame?
	local folder = plotFolder()
	local origin = folder and folder:GetAttribute("Origin")
	return if typeof(origin) == "CFrame" then origin else nil
end

local function itemsFolder(): Instance?
	local folder = plotFolder()
	return folder and folder:FindFirstChild("Items")
end

-- Animal-made features on the own plot (read from replicated model attributes).
local function currentFeatures(): { PlacementRules.FeatureRef }
	local list = {}
	local folder = plotFolder()
	local features = folder and folder:FindFirstChild("Features")
	if features then
		for _, model in features:GetChildren() do
			local kind, x, z = model:GetAttribute("Kind"), model:GetAttribute("X"), model:GetAttribute("Z")
			if typeof(kind) == "string" and typeof(x) == "number" and typeof(z) == "number" then
				table.insert(list, { kind = kind, x = x, z = z })
			end
		end
	end
	return list
end

local function currentPlacements(): { PlacementRules.Placement }
	local list = {}
	local folder = itemsFolder()
	if folder then
		for _, model in folder:GetChildren() do
			local id, item = model:GetAttribute("PlacementId"), model:GetAttribute("ItemId")
			local x, z, r = model:GetAttribute("X"), model:GetAttribute("Z"), model:GetAttribute("R")
			if typeof(id) == "number" and typeof(item) == "string" and typeof(x) == "number" and typeof(z) == "number" and typeof(r) == "number" then
				table.insert(list, { id = id, itemId = item, x = x, z = z, r = r })
			end
		end
	end
	return list
end

local function usingTouch(): boolean
	return UserInputService:GetLastInputType() == Enum.UserInputType.Touch
end

local function fire(name: string, ...: any)
	local remote = remotes[name]
	if remote then
		remote:FireServer(...)
	end
end

-- Preview -------------------------------------------------------------------------------

local function setDimmed(model: Model?)
	if dimmedModel then
		for _, d in dimmedModel:GetDescendants() do
			if d:IsA("BasePart") then
				d.LocalTransparencyModifier = 0
			end
		end
	end
	dimmedModel = model
	if model then
		for _, d in model:GetDescendants() do
			if d:IsA("BasePart") then
				d.LocalTransparencyModifier = 0.7
			end
		end
	end
end

local function clearPreview()
	if previewFolder then
		previewFolder:Destroy()
	end
	previewFolder, ghost, plate, plateLabel = nil, nil, nil, nil
	setDimmed(nil)
end

local function buildGridLines(origin: CFrame, parent: Instance)
	local half = Grid.SIZE * Grid.CELL / 2
	for i = 0, Grid.SIZE do
		local offset = -half + i * Grid.CELL
		for _, along in { true, false } do
			local line = Instance.new("Part")
			line.Name = "GridLine"
			line.Anchored = true
			line.CanCollide = false
			line.CanQuery = false
			line.CanTouch = false
			line.CastShadow = false
			line.Material = Enum.Material.SmoothPlastic
			line.Color = Palette.Ink
			line.Transparency = 0.8
			line.Size = if along then Vector3.new(0.08, 0.02, half * 2) else Vector3.new(half * 2, 0.02, 0.08)
			line.CFrame = origin * (if along then CFrame.new(offset, 0.04, 0) else CFrame.new(0, 0.04, offset))
			line.Parent = parent
		end
	end
end

local function buildPreview(forItem: string)
	clearPreview()
	local origin = plotOrigin()
	if not origin then
		return
	end
	local folder = Instance.new("Folder")
	folder.Name = "PlacementPreview"
	previewFolder = folder

	buildGridLines(origin, folder)

	local model = ItemModels.build(forItem)
	ItemModels.makeGhost(model)
	model.Parent = folder
	ghost = model

	local def = Items.defs[forItem]
	local p = Instance.new("Part")
	p.Name = "Footprint"
	p.Anchored = true
	p.CanCollide = false
	p.CanQuery = false
	p.CanTouch = false
	p.CastShadow = false
	p.Material = Enum.Material.SmoothPlastic
	p.Transparency = 0.3
	p.Size = Vector3.new(def.w * Grid.CELL - 0.3, 0.06, def.d * Grid.CELL - 0.3)
	p.Parent = folder
	plate = p

	local billboard = Instance.new("BillboardGui")
	billboard.Size = UDim2.fromOffset(240, 40)
	billboard.StudsOffsetWorldSpace = Vector3.new(0, 6.5, 0)
	billboard.AlwaysOnTop = true
	billboard.Adornee = p
	billboard.Parent = folder
	local label = Instance.new("TextLabel")
	label.Size = UDim2.fromScale(1, 1)
	label.BackgroundColor3 = Theme.Colors.Panel
	label.BackgroundTransparency = 0.1
	label.TextColor3 = Theme.Colors.Text
	label.Font = Theme.Font
	label.TextScaled = true
	label.Visible = false
	local corner = Instance.new("UICorner")
	corner.CornerRadius = UDim.new(0, 10)
	corner.Parent = label
	label.Parent = billboard
	plateLabel = label

	folder.Parent = Workspace
end

local refreshTray: () -> ()

local function updatePreview()
	local origin = plotOrigin()
	if mode ~= "placing" or not itemId or not ghost or not plate or not origin then
		return
	end
	if not cellX or not cellZ then
		ghost.Parent = nil
		plate.Transparency = 1
		valid, invalidReason = false, nil
		if plateLabel then
			plateLabel.Visible = false
		end
		return
	end
	local cf = ItemModels.cframeFor(origin, itemId, cellX, cellZ, rotation)
	ghost.Parent = previewFolder
	ghost:PivotTo(cf)
	-- Plate top at +0.16 studs: clear of the StarterPatch top (+0.10) and the grid lines (+0.05).
	plate.CFrame = cf * CFrame.new(0, 0.13, 0)
	local ok, reason = rules:validate(currentPlacements(), { itemId = itemId, x = cellX, z = cellZ, r = rotation, movingId = movingId }, currentFeatures())
	valid, invalidReason = ok, reason
	-- Valid = light paper plate; invalid = dark ink plate plus the reason in words (never colour alone).
	plate.Color = if ok then Palette.Canvas else Palette.Ink
	plate.Transparency = if ok then 0.3 else 0.15
	if plateLabel then
		plateLabel.Text = reason or ""
		plateLabel.Visible = not ok and reason ~= nil
	end
end

-- Cell under a camera ray on the player's own plot (clamped to fit), or nil when off the plot.
local function cellFromRay(ray: Ray): (number?, number?)
	local origin = plotOrigin()
	if not origin or not itemId then
		return nil, nil
	end
	if math.abs(ray.Direction.Y) < 1e-4 then
		return nil, nil
	end
	local t = (origin.Position.Y - ray.Origin.Y) / ray.Direction.Y
	if t < 0 then
		return nil, nil
	end
	local hit = ray.Origin + ray.Direction * t
	local localPoint = origin:PointToObjectSpace(hit)
	local right, forward = localPoint.X, -localPoint.Z
	local half = Grid.SIZE * Grid.CELL / 2
	if math.abs(right) > half + 6 or math.abs(forward) > half + 6 then
		return nil, nil
	end
	local def = Items.defs[itemId]
	local rw, rd = Grid.rotatedSize(def.w, def.d, rotation)
	local x, z = Grid.anchorForCentre(right, forward, def.w, def.d, rotation)
	return math.clamp(x, 0, Grid.SIZE - rw), math.clamp(z, 0, Grid.SIZE - rd)
end

local function setCell(x: number?, z: number?)
	if x ~= cellX or z ~= cellZ then
		local hadCell = cellX ~= nil
		cellX, cellZ = x, z
		updatePreview()
		if hadCell ~= (cellX ~= nil) then
			refreshTray() -- Confirm enabled state changed; don't rebuild buttons on every move
		end
	end
end

-- Modes ---------------------------------------------------------------------------------

local function clearSelection()
	if highlight then
		highlight:Destroy()
		highlight = nil
	end
	selected = nil
end

local function cancel()
	clearPreview()
	clearSelection()
	mode = "idle"
	itemId, movingId, cellX, cellZ, rotation = nil, nil, nil, nil, 0
	pending = false
	refreshTray()
end

local function startPlacing(forItem: string, moving: Model?)
	clearSelection()
	mode = "placing"
	itemId = forItem
	movingId = if moving then moving:GetAttribute("PlacementId") :: number? else nil
	rotation = if moving then (moving:GetAttribute("R") :: number? or 0) else 0
	cellX = if moving then moving:GetAttribute("X") :: number? else nil
	cellZ = if moving then moving:GetAttribute("Z") :: number? else nil
	pending = false
	buildPreview(forItem)
	setDimmed(moving)
	updatePreview()
	refreshTray()
end

local function selectModel(model: Model)
	clearPreview()
	clearSelection()
	mode = "selected"
	selected = model
	local h = Instance.new("Highlight")
	h.Adornee = model
	h.FillTransparency = 1
	h.OutlineColor = Palette.Ink
	h.DepthMode = Enum.HighlightDepthMode.Occluded
	h.Parent = Workspace
	highlight = h
	refreshTray()
end

local function confirm()
	if mode ~= "placing" or pending or not itemId then
		return
	end
	if not cellX or not cellZ then
		tray:flashReason(if usingTouch() then "Tap a spot on your plot first" else "Point at a spot on your plot")
		return
	end
	if not valid then
		tray:flashReason(invalidReason or "You can't put it there")
		return
	end
	pending = true
	refreshTray()
	if movingId then
		fire("MoveItem", movingId, cellX, cellZ, rotation)
	else
		fire("PlaceItem", itemId, cellX, cellZ, rotation)
	end
end

local function rotate()
	if mode == "placing" and itemId then
		local def = Items.defs[itemId]
		if not def.rotatable then
			tray:flashReason("This can't be rotated")
			return
		end
		rotation = (rotation + 1) % 4
		if cellX and cellZ then
			local rw, rd = Grid.rotatedSize(def.w, def.d, rotation)
			cellX = math.clamp(cellX, 0, Grid.SIZE - rw)
			cellZ = math.clamp(cellZ, 0, Grid.SIZE - rd)
		end
		updatePreview()
		refreshTray()
	elseif mode == "selected" and selected and not pending then
		local id, x, z, r = selected:GetAttribute("PlacementId"), selected:GetAttribute("X"), selected:GetAttribute("Z"), selected:GetAttribute("R")
		if typeof(id) == "number" and typeof(x) == "number" and typeof(z) == "number" and typeof(r) == "number" then
			pending = true
			fire("MoveItem", id, x, z, (r + 1) % 4)
		end
	end
end

-- Looking at an animal-made feature: a speech-bubble note above it, and the server is told
-- (the tutorial's "inspect the hollow" step). Features can't be moved, so no selection.
local inspectToken = 0
local function inspectFeature(model: Model)
	local kind = model:GetAttribute("Kind")
	local def = if typeof(kind) == "string" then Features[kind] else nil
	local root = model.PrimaryPart
	if not def or not root then
		return
	end
	inspectToken += 1
	local token = inspectToken
	local old = Workspace:FindFirstChild("InspectNote")
	if old then
		old:Destroy()
	end
	local billboard = Instance.new("BillboardGui")
	billboard.Name = "InspectNote"
	billboard.Adornee = root
	billboard.Size = UDim2.fromOffset(260, 56)
	billboard.StudsOffsetWorldSpace = Vector3.new(0, 4, 0)
	billboard.AlwaysOnTop = true
	local label = Instance.new("TextLabel")
	label.Size = UDim2.fromScale(1, 1)
	label.BackgroundColor3 = Theme.Colors.Panel
	label.TextColor3 = Theme.Colors.Text
	label.Font = Theme.Font
	label.TextScaled = true
	label.Text = def.inspectText
	local pad = Instance.new("UIPadding")
	pad.PaddingLeft = UDim.new(0, 10)
	pad.PaddingRight = UDim.new(0, 10)
	pad.PaddingTop = UDim.new(0, 6)
	pad.PaddingBottom = UDim.new(0, 6)
	pad.Parent = label
	local corner = Instance.new("UICorner")
	corner.CornerRadius = UDim.new(0, 12)
	corner.Parent = label
	local stroke = Instance.new("UIStroke")
	stroke.Color = Theme.Colors.Stroke
	stroke.Thickness = 2
	stroke.ApplyStrokeMode = Enum.ApplyStrokeMode.Border
	stroke.Parent = label
	label.Parent = billboard
	billboard.Parent = Workspace
	task.delay(4, function()
		if inspectToken == token then
			billboard:Destroy()
		end
	end)
	local id = model:GetAttribute("FeatureId")
	if typeof(id) == "number" and model:GetAttribute("OwnerUserId") == player.UserId then
		fire("Inspect", id)
	end
end

local function trySelect(ray: Ray)
	local folder = itemsFolder()
	local plot = plotFolder()
	local features = plot and plot:FindFirstChild("Features")
	if not folder then
		return
	end
	local params = RaycastParams.new()
	params.FilterType = Enum.RaycastFilterType.Include
	params.FilterDescendantsInstances = if features then { folder, features } else { folder }
	local result = Workspace:Raycast(ray.Origin, ray.Direction * 1000, params)
	local model = result and result.Instance:FindFirstAncestorWhichIsA("Model")
	while model and model.Parent ~= folder and model.Parent ~= features do
		model = model.Parent and model.Parent:FindFirstAncestorWhichIsA("Model")
	end
	if model and features and model.Parent == features then
		if mode == "selected" then
			cancel()
		end
		inspectFeature(model)
	elseif model and model:GetAttribute("OwnerUserId") == player.UserId then
		selectModel(model)
	elseif mode == "selected" then
		cancel()
	end
end

refreshTray = function()
	if not tray then
		return
	end
	local ready = plotFolder() ~= nil and player:GetAttribute("Inv_berry_bush") ~= nil
	tray:setVisible(ready)
	if not ready then
		return
	end
	if mode == "placing" and itemId then
		local def = Items.defs[itemId]
		tray:setHint(if usingTouch() then "Tap a spot, then Confirm" else "Click to place - R rotates - Esc cancels")
		local buttons: { Tray.Button } = {}
		if def.rotatable then
			table.insert(buttons, { text = "Rotate", onClick = rotate })
		end
		table.insert(buttons, { text = if pending then "..." else "Confirm", onClick = confirm, enabled = cellX ~= nil and not pending })
		table.insert(buttons, { text = "Cancel", onClick = cancel })
		tray:setButtons(buttons)
	elseif mode == "selected" and selected then
		local item = selected:GetAttribute("ItemId")
		local def = if typeof(item) == "string" then Items.defs[item] else nil
		tray:setHint(if def then def.name else nil)
		local buttons: { Tray.Button } = {
			{ text = "Move", onClick = function()
				if selected and def then
					startPlacing(def.id, selected)
				end
			end },
		}
		if def and def.rotatable then
			table.insert(buttons, { text = "Rotate", onClick = rotate })
		end
		table.insert(buttons, { text = "Put away", onClick = function()
			local id = selected and selected:GetAttribute("PlacementId")
			if typeof(id) == "number" and not pending then
				pending = true
				fire("StoreItem", id)
			end
		end })
		table.insert(buttons, { text = "Close", onClick = cancel })
		tray:setButtons(buttons)
	else
		local buttons: { Tray.Button } = {}
		for _, id in Items.order do
			local count = player:GetAttribute("Inv_" .. id)
			if typeof(count) == "number" and count > 0 then
				local captured = id
				table.insert(buttons, {
					text = ("%s (%d)"):format(Items.defs[id].name, count),
					onClick = function()
						startPlacing(captured, nil)
					end,
				})
			end
		end
		tray:setHint(if #buttons > 0 then "Pick something to plant" else nil)
		tray:setButtons(buttons)
	end
end

local function onResult(action: string, ok: boolean, reason: string?)
	pending = false
	if ok then
		if action == "move" and mode == "selected" then
			refreshTray() -- rotate in place keeps the selection
		else
			cancel()
		end
	else
		tray:flashReason(reason or "That didn't work")
		refreshTray()
	end
end

function PlacementController.start()
	tray = Tray.new()

	task.spawn(function()
		for _, name in { "PlaceItem", "MoveItem", "StoreItem", "PlacementResult", "Inspect" } do
			local remote = Remotes.get(name)
			if remote then
				remotes[name] = remote
			end
		end
		local result = remotes.PlacementResult
		if result then
			result.OnClientEvent:Connect(onResult)
		end
	end)

	for _, id in Items.order do
		player:GetAttributeChangedSignal("Inv_" .. id):Connect(function()
			if mode == "idle" then
				refreshTray()
			end
		end)
	end
	player:GetAttributeChangedSignal("PlotId"):Connect(cancel)

	-- Mouse: preview follows the cursor while placing.
	RunService.RenderStepped:Connect(function()
		if mode ~= "placing" or usingTouch() then
			return
		end
		local camera = Workspace.CurrentCamera
		if not camera then
			return
		end
		local mouse = UserInputService:GetMouseLocation()
		setCell(cellFromRay(camera:ViewportPointToRay(mouse.X, mouse.Y)))
	end)

	UserInputService.InputBegan:Connect(function(input, processed)
		if processed then
			return
		end
		if input.UserInputType == Enum.UserInputType.MouseButton1 then
			local camera = Workspace.CurrentCamera
			if mode == "placing" then
				confirm()
			elseif camera then
				local mouse = UserInputService:GetMouseLocation()
				trySelect(camera:ViewportPointToRay(mouse.X, mouse.Y))
			end
		elseif input.KeyCode == Enum.KeyCode.R then
			rotate()
		elseif input.KeyCode == Enum.KeyCode.Escape then
			cancel()
		end
	end)

	-- Touch: tap previews a cell (placing) or selects an item (idle).
	UserInputService.TouchTap:Connect(function(positions, processed)
		if processed or #positions == 0 then
			return
		end
		local camera = Workspace.CurrentCamera
		if not camera then
			return
		end
		local pos = positions[1]
		local ray = camera:ScreenPointToRay(pos.X, pos.Y)
		if mode == "placing" then
			local x, z = cellFromRay(ray)
			if x then
				setCell(x, z)
			else
				tray:flashReason("Tap inside your plot")
			end
		else
			trySelect(ray)
		end
	end)

	-- Selected item removed (put away, or plot released): drop the selection.
	Workspace.DescendantRemoving:Connect(function(instance)
		if instance == selected then
			cancel()
		end
	end)

	local wasTouch = usingTouch()
	UserInputService.LastInputTypeChanged:Connect(function()
		local isTouch = usingTouch()
		if isTouch ~= wasTouch then
			wasTouch = isTouch
			if mode == "placing" then
				refreshTray() -- hint text differs for touch and mouse
			end
		end
	end)

	refreshTray()
	-- Inventory attributes may arrive after start.
	task.delay(1, refreshTray)
end

return PlacementController
