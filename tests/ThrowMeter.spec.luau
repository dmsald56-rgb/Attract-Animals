--!strict
return function(t: any, M: any)
	local TM = M.ThrowMeter
	local cfg = M.ThrowMeterConfig

	t.test("marker sweeps 0 → 1 → 0 once per period", function()
		t.eq(TM.position(10, 10, 1.6), 0)
		t.ok(math.abs(TM.position(10.4, 10, 1.6) - 0.5) < 1e-9)
		t.ok(math.abs(TM.position(10.8, 10, 1.6) - 1) < 1e-9)
		t.ok(math.abs(TM.position(11.2, 10, 1.6) - 0.5) < 1e-9)
		t.ok(math.abs(TM.position(11.6, 10, 1.6)) < 1e-9)
	end)

	t.test("bar is symmetric: PERFECT centre, GOOD both sides, POOR at the ends", function()
		t.eq(cfg.ZONES[TM.zoneAt(0.5, cfg)].id, "perfect")
		t.eq(cfg.ZONES[TM.zoneAt(0.5 + cfg.ZONES[1].halfWidth, cfg)].id, "perfect")
		t.eq(cfg.ZONES[TM.zoneAt(0.35, cfg)].id, "good")
		t.eq(cfg.ZONES[TM.zoneAt(0.65, cfg)].id, "good")
		t.eq(cfg.ZONES[TM.zoneAt(0.02, cfg)].id, "poor")
		t.eq(cfg.ZONES[TM.zoneAt(0.98, cfg)].id, "poor")
		t.eq(cfg.ZONES[#cfg.ZONES].halfWidth, 0.5) -- the last zone reaches both ends
	end)

	t.test("multipliers: PERFECT 2x, GOOD 1x, POOR 0.5x", function()
		local start = 100
		local _, perfect = TM.judge(start + cfg.PERIOD / 4, start, start + cfg.PERIOD / 4 + 0.05, cfg)
		t.eq(perfect, 2)
		local _, poor = TM.judge(start, start, start + 0.01, cfg)
		t.eq(poor, 0.5)
		local _, good = TM.judge(start + cfg.PERIOD * 0.15, start, start + cfg.PERIOD * 0.15, cfg)
		t.eq(good, 1)
	end)

	t.test("server clamps click times: no future, no older than MAX_LAG, never before the start", function()
		t.eq(TM.clampTime(50, 10, 12, cfg), 12)
		t.eq(TM.clampTime(1, 10, 12, cfg), 12 - cfg.MAX_LAG)
		t.eq(TM.clampTime(9, 10, 10.1, cfg), 10)
		t.eq(TM.clampTime("x", 10, 12, cfg), 12)
		t.eq(TM.clampTime(0 / 0, 10, 12, cfg), 12)
		t.eq(TM.clampTime(math.huge, 10, 12, cfg), 12)
	end)

	t.test("an old perfect moment can't be claimed after the marker moved on", function()
		local start = 0
		local perfectAt = cfg.PERIOD / 4 -- centre crossing
		local now = perfectAt + cfg.MAX_LAG + 0.2 -- marker is well past the centre by now
		local zone = TM.judge(perfectAt, start, now, cfg)
		t.ok(cfg.ZONES[zone].id ~= "perfect")
	end)

	t.test("timeout throws as POOR", function()
		local zone, mult = TM.timeoutZone(cfg)
		t.eq(cfg.ZONES[zone].id, "poor")
		t.eq(mult, 0.5)
	end)
end
