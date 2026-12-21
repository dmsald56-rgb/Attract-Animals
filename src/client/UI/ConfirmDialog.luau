--!strict
-- ConfirmDialog (C3, D-063): a small yes / no card over everything ("Sell your Gold BIG Fox for
-- $1.2K?"). show(title, body, yesText, yesColor, onYes) replaces any open dialog. Yes runs onYes;
-- No, B or Esc closes. Controller selection starts on No (the safe choice) and is restored after.

local GuiService = game:GetService("GuiService")
local Players = game:GetService("Players")
local UserInputService = game:GetService("UserInputService")

local Theme = require(script.Parent.Theme)
local Style = require(script.Parent.Style)
local Scale = require(script.Parent.Scale)

local ConfirmDialog = {}

local current: (() -> ())? = nil
local closedAt = -math.huge

-- True while a dialog is open or was closed a moment ago (so the same B / Esc press doesn't
-- also close the window behind it; input handlers run in no fixed order).
function ConfirmDialog.blocking(): boolean
	return current ~= nil or os.clock() - closedAt < 0.2
end

function ConfirmDialog.close()
	if current then
		current()
	end
end

function ConfirmDialog.show(title: string, body: string, yesText: string, yesColor: Color3?, onYes: () -> ())
	ConfirmDialog.close()
	local previous = GuiService.SelectedObject
	local gui = Instance.new("ScreenGui")
	gui.Name = "ConfirmDialog"
	gui.ResetOnSpawn = false
	gui.DisplayOrder = 14
	gui.ScreenInsets = Enum.ScreenInsets.CoreUISafeInsets
	local shade = Instance.new("TextButton") -- blocks clicks behind the card
	shade.Text = ""
	shade.AutoButtonColor = false
	shade.Size = UDim2.fromScale(1, 1)
	shade.BackgroundColor3 = Color3.new(0, 0, 0)
	shade.BackgroundTransparency = 0.55
	shade.Selectable = false
	shade.Parent = gui
	local sheet = Style.sheet("Card", gui)
	sheet.AnchorPoint = Vector2.new(0.5, 0.5)
	sheet.Position = UDim2.fromScale(0.5, 0.5)
	sheet.Size = UDim2.fromOffset(440, 230)
	local fit = Instance.new("UIScale")
	fit.Parent = sheet
	Scale.fitWindow(fit, Vector2.new(480, 270), 0.6, 1.2)
	local t = Style.text(title, 30, sheet, Color3.fromHex("#FFE14D"))
	t.AnchorPoint = Vector2.new(0.5, 0)
	t.Position = UDim2.new(0.5, 0, 0, 14)
	local b = Style.text(body, 22, sheet, Color3.new(1, 1, 1))
	b.AnchorPoint = Vector2.new(0.5, 0)
	b.Position = UDim2.new(0.5, 0, 0, 62)
	b.TextXAlignment = Enum.TextXAlignment.Center
	b.TextWrapped = true
	b.AutomaticSize = Enum.AutomaticSize.Y
	b.Size = UDim2.new(1, -40, 0, 0)
	local yes = Style.button(yesText, yesColor or Theme.Colors.Danger, 170, sheet)
	yes.Position = UDim2.new(0.5, 95, 1, -46)
	local no = Style.button("Cancel", Color3.fromHex("#9A9A9A"), 170, sheet)
	no.Position = UDim2.new(0.5, -95, 1, -46)
	gui.Parent = Players.LocalPlayer:WaitForChild("PlayerGui")
	if UserInputService.GamepadEnabled then
		GuiService.SelectedObject = no
	end

	local conn: RBXScriptConnection? = nil
	local closed = false
	local function close()
		if closed then
			return
		end
		closed = true
		current = nil
		closedAt = os.clock()
		if conn then
			conn:Disconnect()
		end
		gui:Destroy()
		if UserInputService.GamepadEnabled then
			GuiService.SelectedObject = if previous and previous.Parent then previous else nil
		end
	end
	current = close
	yes.Activated:Connect(function()
		close()
		onYes()
	end)
	no.Activated:Connect(close)
	shade.Activated:Connect(close)
	conn = UserInputService.InputBegan:Connect(function(input)
		if input.KeyCode == Enum.KeyCode.ButtonB or input.KeyCode == Enum.KeyCode.Escape then
			close()
		end
	end)
end

return ConfirmDialog
