--!strict
-- CarryBar: while the player carries a just-caught animal home (Player attribute Carrying, set
-- by the server's CarryService), a bar above the tray says what you carry and offers
-- "Place in pen" (PlaceAnimal) and "Keep in bag" (DropCarry). Buttons ≥ 44 px, controller-
-- selectable; the server validates everything (pen full → a toast).

local GuiService = game:GetService("GuiService")
local Players = game:GetService("Players")
local TweenService = game:GetService("TweenService")

local Shared = game:GetService("ReplicatedStorage"):WaitForChild("Shared")
local Remotes = require(Shared.Net.Remotes)

local Theme = require(script.Parent.Theme)
local Style = require(script.Parent.Style)
local Windows = require(script.Parent.Windows)
local Scale = require(script.Parent.Scale)
local Toast = require(script.Parent.Toast)

local CarryBar = {}

local player = Players.LocalPlayer

function CarryBar.start()
	local remotes: { [string]: RemoteEvent } = {}
	task.spawn(function()
		for _, name in { "PlaceAnimal", "DropCarry", "HabitatResult" } do
			remotes[name] = Remotes.get(name) :: RemoteEvent
		end
		if remotes.HabitatResult then
			remotes.HabitatResult.OnClientEvent:Connect(function(action, ok, reason, id)
				if action == "place" and not ok and id == player:GetAttribute("Carrying") then
					Toast.show(tostring(reason or "Can't place it right now"))
				elseif action == "place" and ok and id ~= nil and id == player:GetAttribute("CarryLast") then
					Toast.show("Home sweet home!")
				end
			end)
		end
	end)

	local gui = Instance.new("ScreenGui")
	gui.Name = "CarryBar"
	gui.ResetOnSpawn = false
	gui.DisplayOrder = 6
	gui.ScreenInsets = Enum.ScreenInsets.CoreUISafeInsets
	gui.Enabled = false
	local sheet = Style.sheet("Bar", gui)
	sheet.AnchorPoint = Vector2.new(0.5, 1)
	sheet.Position = UDim2.new(0.5, 0, 1, -128)
	sheet.Size = UDim2.fromOffset(460, 128)
	local fit = Instance.new("UIScale")
	fit.Parent = sheet
	-- Phone fit (B5): the 460 px bar must fit a 375 px portrait screen. A gui-level UIScale, like
	-- the HUD's, so the pop-in tween on `fit` stays independent.
	local phone = Instance.new("UIScale")
	phone.Parent = gui
	Scale.fitWindow(phone, Vector2.new(500, 420), 0.6, 1)
	local title = Style.text("Carrying your Rabbit!", 28, sheet, Color3.fromHex("#FFE14D"))
	title.AnchorPoint = Vector2.new(0.5, 0)
	title.Position = UDim2.new(0.5, 0, 0, 10)
	local row = Instance.new("Frame")
	row.BackgroundTransparency = 1
	row.AnchorPoint = Vector2.new(0.5, 1)
	row.Position = UDim2.new(0.5, 0, 1, -12)
	row.Size = UDim2.fromOffset(420, Theme.MinTouchTarget + 10)
	Style.list(row, true, 16, true)
	row.Parent = sheet
	local place = Style.button("Place in pen", Theme.Colors.Good, 190, row)
	local keep = Style.button("Keep in bag", Theme.Colors.Go, 190, row)
	gui.Parent = player:WaitForChild("PlayerGui")

	local function refresh()
		local id = player:GetAttribute("Carrying")
		-- Wait for the hatch to finish (client flag "Hatching", set by CastController) so the bar
		-- appears at home, not over the dice.
		local carrying = typeof(id) == "string" and player:GetAttribute("Hatching") ~= true
		if carrying then
			player:SetAttribute("CarryLast", id)
			title.Text = ("Carrying your %s!"):format(tostring(player:GetAttribute("CarryName") or "animal"))
			if not gui.Enabled then
				gui.Enabled = true
				fit.Scale = 0.6
				TweenService:Create(fit, TweenInfo.new(0.25, Enum.EasingStyle.Back), { Scale = 1 }):Play()
				Windows.select(place)
			end
		else
			gui.Enabled = false
			if GuiService.SelectedObject == place or GuiService.SelectedObject == keep then
				GuiService.SelectedObject = nil
			end
		end
	end
	place.Activated:Connect(function()
		local id = player:GetAttribute("Carrying")
		if typeof(id) == "string" and remotes.PlaceAnimal then
			remotes.PlaceAnimal:FireServer(id)
		end
	end)
	keep.Activated:Connect(function()
		if remotes.DropCarry then
			remotes.DropCarry:FireServer()
		end
		Toast.show("Kept in your bag - open Pets to place it later")
	end)
	player:GetAttributeChangedSignal("Carrying"):Connect(refresh)
	player:GetAttributeChangedSignal("CarryName"):Connect(refresh)
	player:GetAttributeChangedSignal("Hatching"):Connect(refresh)
	refresh()
	print("[Client] CarryBar ready")
end

return CarryBar
