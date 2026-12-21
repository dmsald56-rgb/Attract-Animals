--!strict
return function(t: any, M: any)
	local HL, cfg = M.HatchLaunch, M.HatchConfig

	t.test("rarer catches launch higher and longer, within the caps", function()
		local common = HL.plan(1, cfg)
		t.eq(common.duration, cfg.LAUNCH_MIN_TIME)
		t.eq(common.height, cfg.LAUNCH_BASE_HEIGHT)
		local rare = HL.plan(1000, cfg)
		t.ok(rare.duration > common.duration and rare.height > common.height)
		t.ok(math.abs(rare.decades - 3) < 1e-9)
		local absurd = HL.plan(1e30, cfg)
		t.eq(absurd.duration, cfg.LAUNCH_MAX_TIME)
		t.eq(absurd.height, cfg.LAUNCH_MAX_HEIGHT)
		t.eq(HL.plan(math.huge, cfg).height, cfg.LAUNCH_MAX_HEIGHT)
		t.eq(HL.plan(0 / 0, cfg).height, cfg.LAUNCH_BASE_HEIGHT, "NaN odds behave like 1 in 1")
	end)

	t.test("counter climbs from 1 to exactly the odds", function()
		t.eq(HL.counterAt(0, 2500), 1)
		t.eq(HL.counterAt(1, 2500), 2500)
		local last = 0
		for i = 0, 20 do
			local v = HL.counterAt(i / 20, 2500)
			t.ok(v >= last, "never goes down")
			last = v
		end
		t.eq(HL.counterAt(0.5, 1), 1)
	end)

	t.test("altitude eases from 0 to the planned height", function()
		t.eq(HL.heightAt(0, 100), 0)
		t.eq(HL.heightAt(1, 100), 100)
		t.eq(HL.heightAt(0.5, 100), 50)
		t.eq(HL.heightAt(2, 100), 100)
	end)

	t.test("sky layers follow the counter", function()
		t.eq(HL.layerAt(1, cfg), 1)
		t.eq(HL.layerAt(9, cfg), 1)
		t.eq(HL.layerAt(10, cfg), 2)
		t.eq(HL.layerAt(5000, cfg), 4)
		t.eq(HL.layerAt(1e9, cfg), #cfg.LAUNCH_LAYERS)
	end)
end
