--!strict
-- Windows: only one menu window open at a time (owner bug report, 2026-12-02). Each window
-- registers a close function; opening one closes every other registered window first.

local GuiService = game:GetService("GuiService")
local UserInputService = game:GetService("UserInputService")

local Windows = {}

-- Gives a button controller focus only when a gamepad is in use. Setting GuiService.SelectedObject
-- with a mouse/keyboard/touch puts Roblox into UI navigation mode (selection box, WASD/arrows move
-- the selection instead of the character) — owner bug, 2026-12-02.
function Windows.select(object: GuiObject?)
	local last = UserInputService:GetLastInputType()
	local gamepad = string.sub(last.Name, 1, 7) == "Gamepad"
	if gamepad or object == nil then
		GuiService.SelectedObject = object
	end
end

local closers: { [string]: () -> () } = {}

function Windows.register(name: string, close: () -> ())
	closers[name] = close
end

-- Call right before showing `name`.
function Windows.opening(name: string)
	for other, close in closers do
		if other ~= name then
			close()
		end
	end
end

function Windows.closeAll()
	for _, close in closers do
		close()
	end
end

return Windows
