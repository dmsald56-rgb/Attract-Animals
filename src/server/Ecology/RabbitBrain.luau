--!strict
-- RabbitBrain: pure state machine for the Bramble Rabbit (no requires, no Roblox APIs).
-- docs/GameDesign.md section 5:
--   arrive  when a ripe, reachable berry bush exists (guaranteed, no random roll)
--   visit   eat at that bush (journal: Seen)
--   settle  when a reachable grass tuft is beside that bush (journal: Resident, +20 once)
--   dig     once: twitch its folded ear toward a free reachable 2x2 spot, then dig a hollow
-- Editing is always allowed: every step re-checks the snapshot. A resident never loses
-- residency; if its home grass is gone it waits at a safe spot by the woodland edge.
--
-- step() mutates the brain and returns events for the service to apply:
--   { type = "appeared" } { type = "seen" } { type = "settled", grassId } { type = "left" }
--   { type = "dug", x, z } { type = "blocked", reason }
-- Every visible change bumps `version` so the service knows when to replicate.

local RabbitBrain = {}

export type Cell = { x: number, z: number }
export type Tuning = {
	HOP_SECONDS: number,
	PEEK_SECONDS: number,
	EAT_SECONDS: number,
	VISIT_TIMEOUT: number,
	RETURN_SECONDS: number,
	DIG_DELAY: number,
	TWITCH_SECONDS: number,
	DIG_SECONDS: number,
	RETRY_SECONDS: number,
	IDLE_MIN: number,
	IDLE_MAX: number,
}
export type Event = { type: string, [string]: any }

export type Brain = {
	phase: string, -- absent | peeking | approaching | visiting | settling | leaving | resident | twitching | toDig | digging
	cell: Cell?, -- logical cell (destination of the current path)
	path: { Cell }?,
	pathStart: number,
	plannedPath: { Cell }?,
	action: string, -- peek | hop | eat | sit | graze | nap | twitch | dig
	actionStart: number,
	look: Cell?, -- point to face, in cell units
	phaseStart: number,
	bushId: number?,
	grassId: number?,
	homeId: number?,
	resident: boolean,
	hollowDug: boolean,
	digAt: number,
	digSpot: Cell?,
	nextArrivalAt: number,
	nextIdleAt: number,
	seen: boolean,
	waiting: string?,
	version: number,
}

export type Context = {
	now: number,
	snap: any, -- Predicates.Snapshot
	P: any, -- Predicates instance
	tuning: Tuning,
	random: () -> number, -- 0..1, injected so tests are deterministic
}

function RabbitBrain.new(opts: { resident: boolean?, homeId: number?, hollowDug: boolean?, now: number?, digDelay: number? }): Brain
	local now = opts.now or 0
	return {
		phase = if opts.resident then "resident" else "absent",
		cell = nil,
		path = nil,
		pathStart = now,
		plannedPath = nil,
		action = "sit",
		actionStart = now,
		look = nil,
		phaseStart = now,
		bushId = nil,
		grassId = nil,
		homeId = opts.homeId,
		resident = opts.resident == true,
		hollowDug = opts.hollowDug == true,
		digAt = now + (opts.digDelay or 0),
		digSpot = nil,
		nextArrivalAt = now,
		nextIdleAt = now,
		seen = opts.resident == true,
		waiting = nil,
		version = 0,
	}
end

local function bump(b: Brain)
	b.version += 1
end

local function setAction(b: Brain, now: number, action: string, look: Cell?)
	b.action = action
	b.actionStart = now
	b.look = look
	bump(b)
end

local function go(b: Brain, now: number, path: { Cell })
	b.path = path
	b.pathStart = now
	b.cell = path[#path]
	b.action = "hop"
	b.actionStart = now
	bump(b)
end

local function place(b: Brain, now: number, cell: Cell)
	b.path = { cell }
	b.pathStart = now
	b.cell = cell
	bump(b)
end

function RabbitBrain.pathDone(b: Brain, now: number, tuning: Tuning): boolean
	local path = b.path
	return path == nil or now >= b.pathStart + (#path - 1) * tuning.HOP_SECONDS
end

local function setPhase(b: Brain, now: number, phase: string)
	b.phase = phase
	b.phaseStart = now
end

local function sameCell(a: Cell?, b: Cell?): boolean
	return a ~= nil and b ~= nil and a.x == b.x and a.z == b.z
end

-- Choose a bush, preferring one that already has grass beside it (binds the visit to that pair).
local function chooseBush(ctx: Context): any
	local bushes = ctx.P:ripeReachableBushes(ctx.snap)
	for _, bush in bushes do
		if #ctx.P:grassBeside(ctx.snap, bush) > 0 then
			return bush
		end
	end
	return bushes[1]
end

local function leave(b: Brain, ctx: Context, events: { Event })
	local from = b.cell
	local path = if from then ctx.P:pathOut(ctx.snap, from) else nil
	setPhase(b, ctx.now, "leaving")
	b.bushId, b.grassId = nil, nil
	if path then
		go(b, ctx.now, path)
	else
		-- Boxed in (e.g. an item was placed on top of it): slip away immediately.
		b.path, b.cell = nil, nil
		bump(b)
	end
end

local function finishLeaving(b: Brain, ctx: Context, events: { Event })
	setPhase(b, ctx.now, "absent")
	b.cell, b.path = nil, nil
	b.nextArrivalAt = ctx.now + ctx.tuning.RETURN_SECONDS
	bump(b)
	table.insert(events, { type = "left" })
end

local function approachBush(b: Brain, ctx: Context, bush: any): boolean
	local path = ctx.P:pathNextTo(ctx.snap, b.cell, ctx.P:placementCells(bush))
	if not path then
		return false
	end
	b.bushId = bush.id
	setPhase(b, ctx.now, "approaching")
	go(b, ctx.now, path)
	return true
end

-- Home grass for a resident (grass it settled in; any reachable tuft if that one is gone).
local function homeGrass(b: Brain, ctx: Context): any
	local home = ctx.P:findPlacement(ctx.snap, b.homeId)
	if home and home.itemId == "grass_tuft" then
		return home
	end
	for _, p in ctx.snap.placements do
		if p.itemId == "grass_tuft" then
			return p
		end
	end
	return nil
end

local function stepVisitor(b: Brain, ctx: Context, events: { Event })
	local now, tuning, P, snap = ctx.now, ctx.tuning, ctx.P, ctx.snap
	if b.phase == "absent" then
		if now < b.nextArrivalAt then
			return
		end
		local bush = chooseBush(ctx)
		if not bush then
			return
		end
		local path = P:pathNextTo(snap, nil, P:placementCells(bush))
		if not path then
			return
		end
		b.bushId = bush.id
		b.plannedPath = path
		setPhase(b, now, "peeking")
		place(b, now, path[1]) -- in the tall grass on the entry row
		setAction(b, now, "peek", P:placementCentre(bush))
		table.insert(events, { type = "appeared" })
	elseif b.phase == "peeking" then
		if now - b.phaseStart >= tuning.PEEK_SECONDS then
			local bush = P:findPlacement(snap, b.bushId)
			if bush and bush.ripe then
				if not approachBush(b, ctx, bush) then
					finishLeaving(b, ctx, events)
				end
			else
				finishLeaving(b, ctx, events)
			end
		end
	elseif b.phase == "approaching" then
		if RabbitBrain.pathDone(b, now, tuning) then
			local bush = P:findPlacement(snap, b.bushId)
			if bush and bush.ripe and b.cell and P:isNextTo(b.cell, P:placementCells(bush)) then
				setPhase(b, now, "visiting")
				setAction(b, now, "eat", P:placementCentre(bush))
				if not b.seen then
					b.seen = true
					table.insert(events, { type = "seen" })
				end
			else
				-- The bush moved or vanished while we hopped: try again or leave.
				local other = chooseBush(ctx)
				if not other or not approachBush(b, ctx, other) then
					leave(b, ctx, events)
				end
			end
		end
	elseif b.phase == "visiting" then
		local bush = P:findPlacement(snap, b.bushId)
		local stillHere = bush ~= nil and bush.ripe and b.cell ~= nil and P:isNextTo(b.cell :: Cell, P:placementCells(bush))
		if not stillHere then
			local other = chooseBush(ctx)
			if not other or not approachBush(b, ctx, other) then
				leave(b, ctx, events)
			end
			return
		end
		if now - b.phaseStart < tuning.EAT_SECONDS then
			return
		end
		local grass = P:grassBeside(snap, bush)[1]
		if grass then
			local gx, gz = grass.x, grass.z
			local path = P:pathTo(snap, b.cell, function(x, z)
				return x == gx and z == gz
			end)
			if path then
				b.grassId = grass.id
				setPhase(b, now, "settling")
				go(b, now, path)
				return
			end
		end
		if now - b.phaseStart >= tuning.VISIT_TIMEOUT then
			leave(b, ctx, events)
		elseif b.action ~= "graze" and now - b.actionStart >= tuning.EAT_SECONDS then
			-- Keeps looking for cover: idle near the bush (clue hook for the tutorial).
			setAction(b, now, "graze", P:placementCentre(bush))
		end
	elseif b.phase == "settling" then
		if RabbitBrain.pathDone(b, now, tuning) then
			local grass = P:findPlacement(snap, b.grassId)
			if grass and sameCell(b.cell, { x = grass.x, z = grass.z }) then
				b.resident = true
				b.homeId = grass.id
				setPhase(b, now, "resident")
				setAction(b, now, "sit")
				b.digAt = now + tuning.DIG_DELAY
				table.insert(events, { type = "settled", grassId = grass.id })
			else
				setPhase(b, now, "visiting") -- grass moved mid-hop; re-evaluate next tick
				b.phaseStart = now - tuning.EAT_SECONDS
			end
		end
	elseif b.phase == "leaving" then
		if RabbitBrain.pathDone(b, now, tuning) then
			finishLeaving(b, ctx, events)
		end
	end
end

local function stepResident(b: Brain, ctx: Context, events: { Event })
	local now, tuning, P, snap = ctx.now, ctx.tuning, ctx.P, ctx.snap
	if b.phase == "twitching" then
		if now - b.phaseStart >= tuning.TWITCH_SECONDS then
			local spot = b.digSpot
			if spot and P:isDigSpot(snap, spot.x, spot.z) then
				local sx, sz = spot.x, spot.z
				local path = P:pathTo(snap, b.cell, function(x, z)
					return x == sx and z == sz
				end)
				if path then
					setPhase(b, now, "toDig")
					go(b, now, path)
					return
				end
			end
			setPhase(b, now, "resident") -- spot taken meanwhile: choose again shortly
			b.digAt = now + tuning.RETRY_SECONDS
		end
		return
	elseif b.phase == "toDig" then
		if RabbitBrain.pathDone(b, now, tuning) then
			local spot = b.digSpot
			if spot and P:isDigSpot(snap, spot.x, spot.z) then
				setPhase(b, now, "digging")
				setAction(b, now, "dig", { x = spot.x + 1, z = spot.z + 1 })
			else
				setPhase(b, now, "resident")
				b.digAt = now + tuning.RETRY_SECONDS
			end
		end
		return
	elseif b.phase == "digging" then
		if now - b.phaseStart >= tuning.DIG_SECONDS then
			local spot = b.digSpot
			setPhase(b, now, "resident")
			if spot and P:isDigSpot(snap, spot.x, spot.z) then
				b.hollowDug = true
				b.waiting = nil
				setAction(b, now, "sit")
				table.insert(events, { type = "dug", x = spot.x, z = spot.z })
			else
				b.digAt = now + tuning.RETRY_SECONDS
			end
			b.digSpot = nil
		end
		return
	end

	-- phase == "resident": go home, dig once, idle.
	if not RabbitBrain.pathDone(b, now, tuning) then
		return
	end
	local home = homeGrass(b, ctx)
	if home then
		b.homeId = home.id
		if b.waiting == "home_missing" then
			b.waiting = nil
		end
	end

	if not b.hollowDug and now >= b.digAt then
		local spot = P:chooseDigSpot(snap)
		if spot then
			b.digSpot = spot
			b.waiting = nil
			setPhase(b, now, "twitching")
			setAction(b, now, "twitch", { x = spot.x + 1, z = spot.z + 1 })
			return
		end
		b.digAt = now + tuning.RETRY_SECONDS
		if b.waiting ~= "no_dig_cell" then
			b.waiting = "no_dig_cell"
			table.insert(events, { type = "blocked", reason = "no_dig_cell" })
		end
	end

	local target: Cell? = if home then { x = home.x, z = home.z } else nil
	if not target then
		-- Home grass gone: wait safely at the woodland edge; residency is kept.
		if b.waiting ~= "home_missing" and b.waiting ~= "no_dig_cell" then
			b.waiting = "home_missing"
		end
		if not b.cell or b.cell.z < P.size - 1 then
			local path = if b.cell then P:pathOut(snap, b.cell) else nil
			if path then
				go(b, now, path)
				return
			end
			place(b, now, { x = 0, z = P.size })
		end
	elseif not sameCell(b.cell, target) then
		local tx, tz = target.x, target.z
		local path = P:pathTo(snap, b.cell, function(x, z)
			return x == tx and z == tz
		end)
		if path then
			go(b, now, path)
			return
		end
		place(b, now, target) -- boxed in: settle at home directly
	end

	if now >= b.nextIdleAt then
		local roll = ctx.random()
		local action = if roll < 0.45 then "graze" elseif roll < 0.8 then "sit" else "nap"
		setAction(b, now, action, nil)
		b.nextIdleAt = now + tuning.IDLE_MIN + ctx.random() * (tuning.IDLE_MAX - tuning.IDLE_MIN)
	end
end

function RabbitBrain.step(b: Brain, ctx: Context): { Event }
	local events: { Event } = {}
	if b.resident then
		stepResident(b, ctx, events)
	else
		stepVisitor(b, ctx, events)
	end
	return events
end

return RabbitBrain
