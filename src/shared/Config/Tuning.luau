--!strict
-- Tunable numbers (playtest defaults). Grid constants live in Shared/Grid.

local Tuning = {
	Camera = {
		MAX_ZOOM = 55, -- studs; was the Roblox default 400 (owner, 2026-12-02: no zooming out so far)
	},
	Plots = {
		COUNT = 4,
	},
	Data = {
		-- "auto" = DataStore when reachable, else memory with a warning (C1, D-051). "memory" / "datastore" force one.
		ADAPTER = "auto",
		STORE_NAME = "PlayerData_v1",
		AUTOSAVE_SECONDS = 60,
		LEASE_SECONDS = 300, -- must be longer than AUTOSAVE_SECONDS
		LOAD_ATTEMPTS = 3,
		-- C2 (D-059): a catch is saved soon after it is committed (not only at the next autosave),
		-- at most once per SAVE_MIN_GAP per player (DataStore write budget).
		CATCH_SAVE_DELAY = 2,
		SAVE_MIN_GAP = 15,
	},
	-- Items granted once to every profile (profile.grants flag = item's starterFlag).
	-- The reed is granted later, when the first hollow is dug (M2).
	StarterGrants = { "berry_bush", "grass_tuft" },
	-- Berry bush timeline in seconds after planting (BushGrowth).
	Bush = {
		YOUNG_AT = 1.2,
		FULL_AT = 2.4,
		RIPEN_SECONDS = 20,
	},
	Sim = {
		TICK_SECONDS = 0.25, -- shared 4 Hz simulation tick
	},
	-- Bramble Rabbit timeline (seconds). Targets: arrives ~25 s after planting, digs ~15 s
	-- after settling (docs/First Playable.md). RabbitBrain reads these.
	Rabbit = {
		HOP_SECONDS = 0.32, -- per grid cell
		PEEK_SECONDS = 2.5, -- ears in the tall grass before hopping in
		EAT_SECONDS = 3,
		VISIT_TIMEOUT = 30, -- without cover beside the bush it leaves...
		RETURN_SECONDS = 15, -- ...and comes back (a missed visit gives another chance)
		DIG_DELAY = 12, -- after settling
		REJOIN_DIG_DELAY = 5,
		TWITCH_SECONDS = 1.6, -- ear twitch toward the dig spot first
		DIG_SECONDS = 4,
		RETRY_SECONDS = 5,
		IDLE_MIN = 4,
		IDLE_MAX = 9,
	},
	Rewards = {
		RABBIT_FIRST_RESIDENCY = 20,
	},
	-- Running trail behind every player (D-061), coloured by the equipped rod (Config/RodLooks
	-- accent → tip). A Trail only draws while the character moves, so standing still shows nothing.
	Trail = {
		LIFETIME = 0.35, -- seconds a segment stays
		WIDTH = 1.1, -- studs at the head (tapers to 0)
		HEIGHT = 1.6, -- studs between the two attachments (centred on the root, slightly low)
		LIGHT_EMISSION = 0.4,
	},
	-- Per-player token buckets: `burst` requests at once, refilling at `perSecond`.
	RateLimits = {
		ReturnToPlot = { burst = 2, perSecond = 0.5 },
		GoToPlatform = { burst = 2, perSecond = 0.5 },
		PlaceItem = { burst = 4, perSecond = 3 },
		MoveItem = { burst = 4, perSecond = 3 },
		StoreItem = { burst = 3, perSecond = 2 },
		ClueAction = { burst = 3, perSecond = 1 },
		Inspect = { burst = 3, perSecond = 1 },
		PlantCrop = { burst = 3, perSecond = 2 },
		StoreCrop = { burst = 3, perSecond = 2 },
		EquipBait = { burst = 3, perSecond = 2 },
		StartCast = { burst = 4, perSecond = 2 },
		MoveLure = { burst = 20, perSecond = 15 },
		CancelCast = { burst = 3, perSecond = 2 },
		Throw = { burst = 3, perSecond = 2 },
		AckCatch = { burst = 6, perSecond = 2 },
		PlaceAnimal = { burst = 4, perSecond = 3 },
		StoreAnimal = { burst = 4, perSecond = 3 },
		PlaceBest = { burst = 2, perSecond = 1 },
		SellAnimal = { burst = 6, perSecond = 3 },
		SellAll = { burst = 2, perSecond = 0.5 },
		SetFavorite = { burst = 6, perSecond = 3 },
		DropCarry = { burst = 2, perSecond = 1 },
		ClaimAdvent = { burst = 2, perSecond = 0.5 },
		ClaimIndexReward = { burst = 3, perSecond = 0.5 },
		IndexViewed = { burst = 4, perSecond = 1 },
		SetSetting = { burst = 10, perSecond = 4 },
		VisitPlot = { burst = 2, perSecond = 0.5 },
		UpgradeCapacity = { burst = 2, perSecond = 1 },
		BuyRod = { burst = 3, perSecond = 1 },
		EquipRod = { burst = 4, perSecond = 2 },
		BuyPlant = { burst = 3, perSecond = 1 },
		StartTraining = { burst = 3, perSecond = 1 },
		StopTraining = { burst = 3, perSecond = 1 },
		BuyStation = { burst = 3, perSecond = 1 },
	},
}

return table.freeze(Tuning)
