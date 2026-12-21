--!strict
-- NetService: creates all remotes and wraps every handler with a per-player rate limit.
-- Handlers receive the caller as the first argument (identity is never taken from the payload)
-- and must validate the rest with Guard before acting.

local Players = game:GetService("Players")

local Shared = game:GetService("ReplicatedStorage"):WaitForChild("Shared")
local Remotes = require(Shared.Net.Remotes)
local Tuning = require(Shared.Config.Tuning)
local Guard = require(script.Parent.Guard)

local NetService = {}

local remotes: { [string]: RemoteEvent } = {}
local limiters: { Guard.Limiter } = {}

function NetService.Init()
	remotes = Remotes.createAll()
end

function NetService.Start()
	Players.PlayerRemoving:Connect(function(player)
		for _, limiter in limiters do
			limiter:forget(player)
		end
	end)
end

-- Registers the single server handler for a client-to-server remote.
function NetService.on(name: string, handler: (Player, ...any) -> ())
	local remote = remotes[name]
	assert(remote, "Remote not defined in Shared/Net/Remotes: " .. name)
	local limits = Tuning.RateLimits[name]
	assert(limits, "No rate limit configured in Tuning.RateLimits for " .. name)
	local limiter = Guard.newLimiter(limits.burst, limits.perSecond)
	table.insert(limiters, limiter)
	remote.OnServerEvent:Connect(function(player, ...)
		if not limiter:allow(player) then
			return -- silently drop spam
		end
		local ok, err = pcall(handler, player, ...)
		if not ok then
			warn(("[NetService] %s handler error for %s: %s"):format(name, player.Name, tostring(err)))
		end
	end)
end

function NetService.fire(name: string, player: Player, ...: any)
	local remote = remotes[name]
	assert(remote, "Remote not defined: " .. name)
	remote:FireClient(player, ...)
end

return NetService
