--!strict
-- DataService: owns every player's profile for the session.
-- Pattern from LihFolk vault "Session Locking and Profile Libraries" / "Saving Correctly -
-- Autosave and BindToClose":
--   * load + lease in one adapter call; distinct ready / locked / failed results
--   * locked or failed loads NEVER write defaults over stored data (player is told to rejoin)
--   * every save is fenced by the session token; a lost lease stops all writes (canMutate = false)
--   * autosave interval < lease and renews it; leave-save releases it; BindToClose saves all
-- Player attributes published for the client: DataStatus, DataAdapter, Coins, Cash, Range.
-- C2 (D-059): `saveSoon(player)` saves shortly after an important change (a catch), at most once
-- per SAVE_MIN_GAP; `beforeRelease(fn)` callbacks run before the leave / shutdown save so a
-- service can finish work that must be kept (an animal already eating the bait).

local HttpService = game:GetService("HttpService")
local Players = game:GetService("Players")

local Shared = game:GetService("ReplicatedStorage"):WaitForChild("Shared")
local Tuning = require(Shared.Config.Tuning)
local ProfileSchema = require(script.Parent.ProfileSchema)

export type Adapter = {
	name: string,
	label: string,
	load: (self: any, key: string, token: string, leaseSeconds: number) -> (string, any),
	save: (self: any, key: string, token: string, data: any, release: boolean, leaseSeconds: number) -> (boolean, string?),
	release: (self: any, key: string, token: string) -> boolean,
}

type Session = {
	key: string,
	token: string,
	profile: ProfileSchema.Profile,
	active: boolean, -- false once the lease is lost or the session is closing
	saving: boolean,
	lastSave: number, -- os.clock() of the last successful save
	queued: boolean, -- a saveSoon is pending
}

local DataService = {}

local adapter: Adapter
local sessions: { [Player]: Session } = {}
local loadedCallbacks: { (Player, ProfileSchema.Profile) -> () } = {}
local releaseCallbacks: { (Player) -> () } = {}

local function runBeforeRelease(player: Player)
	for _, callback in releaseCallbacks do
		local ok, err = pcall(callback, player)
		if not ok then
			warn("[DataService] beforeRelease callback failed: " .. tostring(err))
		end
	end
end
local closing = false

local function keyFor(player: Player): string
	return "player_" .. player.UserId
end

local function setStatus(player: Player, status: string)
	player:SetAttribute("DataStatus", status)
end

local function saveSession(player: Player, session: Session, release: boolean): boolean
	if not session.active and not release then
		return false
	end
	session.profile.meta.savedAt = os.time()
	local storable, where = ProfileSchema.storable(session.profile)
	if not storable then
		warn(("[DataService] %s's profile can't be saved (bad value at %s); skipped this save"):format(player.Name, tostring(where)))
		return false
	end
	local ok, err = adapter:save(session.key, session.token, session.profile, release, Tuning.Data.LEASE_SECONDS)
	if not ok then
		if err == "lost" then
			-- Another session owns this key now: stop all writes for this player.
			session.active = false
			setStatus(player, "lost")
			warn(("[DataService] Lease lost for %s; writes stopped"):format(player.Name))
		else
			warn(("[DataService] Save failed for %s: %s"):format(player.Name, tostring(err)))
		end
		return false
	end
	session.lastSave = os.clock()
	return true
end

local function loadPlayer(player: Player)
	setStatus(player, "loading")
	player:SetAttribute("DataAdapter", adapter.name)
	local key = keyFor(player)
	local token = HttpService:GenerateGUID(false)

	local status, payload = "failed", nil
	for attempt = 1, Tuning.Data.LOAD_ATTEMPTS do
		local ok, s, p = pcall(adapter.load, adapter, key, token, Tuning.Data.LEASE_SECONDS)
		if ok then
			status, payload = s, p
		else
			status, payload = "failed", s
		end
		if status == "ready" then
			break
		end
		if attempt < Tuning.Data.LOAD_ATTEMPTS then
			task.wait(attempt * 2)
		end
		if not player.Parent then
			return
		end
	end

	if status ~= "ready" then
		-- Never create a fresh profile here: that would overwrite the stored one.
		setStatus(player, status) -- "locked" or "failed"
		warn(("[DataService] Could not load %s (%s): %s"):format(player.Name, status, tostring(payload)))
		return
	end

	local result, profile, notes = ProfileSchema.migrate(payload, os.time())
	if result == "newer" or result == "corrupt" or not profile then
		-- Keep the stored data untouched and release the lease without writing.
		setStatus(player, result)
		warn(("[DataService] Profile for %s not usable (%s): %s"):format(player.Name, result, table.concat(notes, "; ")))
		pcall(adapter.release, adapter, key, token)
		return
	end
	for _, note in notes do
		print(("[DataService] %s: %s"):format(player.Name, note))
	end

	local session: Session = { key = key, token = token, profile = profile, active = true, saving = false, lastSave = os.clock(), queued = false }
	if not player.Parent then
		-- Left while loading: release the lease without writing.
		pcall(adapter.release, adapter, key, token)
		return
	end
	sessions[player] = session
	player:SetAttribute("Coins", profile.coins)
	player:SetAttribute("Cash", profile.cash)
	player:SetAttribute("Range", profile.range)
	setStatus(player, "ready")
	for _, callback in loadedCallbacks do
		task.spawn(callback, player, profile)
	end
end

local function onPlayerRemoving(player: Player)
	local session = sessions[player]
	if not session then
		return
	end
	if session.active then
		runBeforeRelease(player) -- e.g. finish a catch that is already eating (C2)
	end
	sessions[player] = nil
	if session.active then
		saveSession(player, session, true)
	end
	session.active = false
end

function DataService.Init(useAdapter: Adapter)
	adapter = useAdapter
	assert(Tuning.Data.AUTOSAVE_SECONDS < Tuning.Data.LEASE_SECONDS, "Autosave must renew the lease before it expires")
end

function DataService.Start()
	print(("[DataService] Adapter: %s - %s"):format(adapter.name, adapter.label))
	Players.PlayerAdded:Connect(function(player)
		loadPlayer(player)
	end)
	for _, player in Players:GetPlayers() do
		task.spawn(loadPlayer, player)
	end
	Players.PlayerRemoving:Connect(onPlayerRemoving)

	task.spawn(function()
		while not closing do
			task.wait(Tuning.Data.AUTOSAVE_SECONDS)
			for player, session in sessions do
				if session.active and not session.saving then
					session.saving = true
					task.spawn(function()
						saveSession(player, session, false)
						session.saving = false
					end)
				end
			end
		end
	end)

	game:BindToClose(function()
		closing = true
		local pending = 0
		for player, session in sessions do
			if session.active then
				runBeforeRelease(player)
				pending += 1
				task.spawn(function()
					saveSession(player, session, true)
					session.active = false
					pending -= 1
				end)
			end
		end
		local deadline = os.clock() + 25
		while pending > 0 and os.clock() < deadline do
			task.wait(0.1)
		end
	end)
end

-- Called with (player, profile) once a profile is ready (also for players who loaded earlier).
function DataService.onLoaded(callback: (Player, ProfileSchema.Profile) -> ())
	table.insert(loadedCallbacks, callback)
	for player, session in sessions do
		task.spawn(callback, player, session.profile)
	end
end

-- Called with (player) right before the leave / shutdown save, while the profile is still writable.
function DataService.beforeRelease(callback: (Player) -> ())
	table.insert(releaseCallbacks, callback)
end

-- Saves soon (CATCH_SAVE_DELAY), but never more often than SAVE_MIN_GAP per player; the autosave
-- still runs as usual. Used after a catch so it survives a server crash (C2).
function DataService.saveSoon(player: Player)
	local session = sessions[player]
	if not session or not session.active or session.queued or closing then
		return
	end
	session.queued = true
	local wait = math.max(Tuning.Data.CATCH_SAVE_DELAY, session.lastSave + Tuning.Data.SAVE_MIN_GAP - os.clock())
	task.delay(wait, function()
		session.queued = false
		if sessions[player] ~= session or not session.active or session.saving then
			return
		end
		session.saving = true
		saveSession(player, session, false)
		session.saving = false
	end)
end

-- The live profile, or nil if not loaded / not writable. Mutate only through services.
function DataService.get(player: Player): ProfileSchema.Profile?
	local session = sessions[player]
	return if session and session.active then session.profile else nil
end

function DataService.canMutate(player: Player): boolean
	local session = sessions[player]
	return session ~= nil and session.active
end

-- Publishes small replicated values after a mutation.
function DataService.sync(player: Player)
	local session = sessions[player]
	if session then
		player:SetAttribute("Coins", session.profile.coins)
		player:SetAttribute("Cash", session.profile.cash)
		player:SetAttribute("Range", session.profile.range)
	end
end

function DataService.adapterLabel(): string
	return adapter.label
end

return DataService
