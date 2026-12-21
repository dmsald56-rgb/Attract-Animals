--!strict
-- ClientSettings (C5, D-065): the player's settings on this client. Reads the Player attribute
-- SettingsJson (sanitized with Core/Settings, defaults until the save loads); `set` applies at once
-- and asks the server to save it (SetSetting). Every effect asks here instead of reading Roblox
-- directly:
--   get(key)          current value ("on", "full", …)
--   reducedMotion()   motion "on" → true, "off" → false, "auto" → GuiService.ReducedMotionEnabled
--   onChanged(fn)     fn(key, value) after any change (local or from the server)
-- No requires from other client folders (everything may require this).

local GuiService = game:GetService("GuiService")
local HttpService = game:GetService("HttpService")
local Players = game:GetService("Players")

local Shared = game:GetService("ReplicatedStorage"):WaitForChild("Shared")
local SettingsRules = require(Shared.Core.Settings)
local SettingsConfig = require(Shared.Config.Settings)
local Remotes = require(Shared.Net.Remotes)

local ClientSettings = {}

local player = Players.LocalPlayer
local rules = SettingsRules.new(SettingsConfig)
local current: { [string]: string } = rules.defaults()
local listeners: { (string, string) -> () } = {}

local function emit(key: string, value: string)
	for _, fn in listeners do
		task.spawn(fn, key, value)
	end
end

local function readServer()
	local raw = player:GetAttribute("SettingsJson")
	if typeof(raw) ~= "string" then
		return
	end
	local ok, decoded = pcall(HttpService.JSONDecode, HttpService, raw)
	local clean = rules.sanitize(if ok then decoded else nil)
	for k, v in clean do
		if current[k] ~= v then
			current[k] = v
			emit(k, v)
		end
	end
end

function ClientSettings.get(key: string): string
	return current[key] or ""
end

function ClientSettings.reducedMotion(): boolean
	local m = current.motion
	if m == "on" then
		return true
	elseif m == "off" then
		return false
	end
	return GuiService.ReducedMotionEnabled
end

function ClientSettings.set(key: string, value: string)
	if not rules.valid(key, value) or current[key] == value then
		return
	end
	current[key] = value
	emit(key, value)
	task.spawn(function()
		local remote = Remotes.get("SetSetting") :: RemoteEvent?
		if remote then
			remote:FireServer(key, value)
		end
	end)
end

function ClientSettings.onChanged(fn: (string, string) -> ())
	table.insert(listeners, fn)
end

player:GetAttributeChangedSignal("SettingsJson"):Connect(readServer)
readServer()

return ClientSettings
