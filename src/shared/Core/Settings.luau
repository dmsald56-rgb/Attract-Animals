--!strict
-- Settings: pure rules for player settings (C5, D-065). The caller passes Config/Settings.
--   valid(key, value) -> boolean     a known setting and one of its values
--   defaults()        -> { [key]: value }
--   sanitize(raw)     -> clean, changed   unknown keys and bad values dropped, missing filled
-- Used by the server (SetSetting, load) and the client (SettingsJson) so both agree.

local Settings = {}

function Settings.new(config: any)
	local byKey: { [string]: any } = {}
	for _, o in config.ORDER do
		byKey[o.key] = o
	end
	local api = {}

	function api.valid(key: any, value: any): boolean
		if typeof(key) ~= "string" or typeof(value) ~= "string" then
			return false
		end
		local o = byKey[key]
		return o ~= nil and table.find(o.values, value) ~= nil
	end

	function api.defaults(): { [string]: string }
		local out = {}
		for _, o in config.ORDER do
			out[o.key] = o.default
		end
		return out
	end

	function api.sanitize(raw: any): ({ [string]: string }, boolean)
		local out = api.defaults()
		local changed = typeof(raw) ~= "table"
		if typeof(raw) == "table" then
			for k, v in raw do
				if api.valid(k, v) then
					out[k] = v
				else
					changed = true
				end
			end
			for k in out do
				if raw[k] == nil then
					changed = true
				end
			end
		end
		return out, changed
	end

	return api
end

return Settings
