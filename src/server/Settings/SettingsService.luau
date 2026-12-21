--!strict
-- SettingsService (C5, D-065): player settings saved in profile.settings (save v11). On load the
-- table is sanitized (Core/Settings: known keys and values only, defaults filled) and published as
-- the Player attribute SettingsJson. Remote SetSetting(key, value): validated against
-- Config/Settings, rate limited (NetService), then saved with the profile (autosave / leave).
-- Settings are cosmetic: nothing here touches cash, animals or progress.

local HttpService = game:GetService("HttpService")

local Shared = game:GetService("ReplicatedStorage"):WaitForChild("Shared")
local SettingsRules = require(Shared.Core.Settings)
local SettingsConfig = require(Shared.Config.Settings)

local Server = script.Parent.Parent
local DataService = require(Server.Data.DataService)
local NetService = require(Server.Net.NetService)

local SettingsService = {}

local rules = SettingsRules.new(SettingsConfig)

local function publish(player: Player, profile: any)
	player:SetAttribute("SettingsJson", HttpService:JSONEncode(profile.settings))
end

local function set(player: Player, key: any, value: any)
	if not rules.valid(key, value) then
		return
	end
	local profile = DataService.get(player)
	if not profile or not DataService.canMutate(player) then
		return
	end
	if profile.settings[key] == value then
		return
	end
	profile.settings[key] = value
	publish(player, profile)
end

function SettingsService.Start()
	DataService.onLoaded(function(player, profile)
		profile.settings = (rules.sanitize(profile.settings))
		publish(player, profile)
	end)
	NetService.on("SetSetting", set)
	print("[SettingsService] ready")
end

return SettingsService
