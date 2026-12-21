--!strict
-- SimulationService: one shared server tick (Tuning.Sim.TICK_SECONDS, 4 Hz) for scheduled
-- activity (bush growth now; arrivals and animal timers in M1.3). Handlers get the server time.
-- No per-object loops or per-frame work (docs/Architecture.md section 7).

local Workspace = game:GetService("Workspace")

local Shared = game:GetService("ReplicatedStorage"):WaitForChild("Shared")
local Tuning = require(Shared.Config.Tuning)

local SimulationService = {}

local handlers: { { name: string, fn: (number) -> () } } = {}
local running = false

function SimulationService.register(name: string, fn: (number) -> ())
	table.insert(handlers, { name = name, fn = fn })
end

function SimulationService.Start()
	if running then
		return
	end
	running = true
	task.spawn(function()
		while running do
			task.wait(Tuning.Sim.TICK_SECONDS)
			local now = Workspace:GetServerTimeNow()
			for _, handler in handlers do
				local ok, err = pcall(handler.fn, now)
				if not ok then
					warn(("[SimulationService] %s failed: %s"):format(handler.name, tostring(err)))
				end
			end
		end
	end)
	print("[SimulationService] Tick started")
end

return SimulationService
