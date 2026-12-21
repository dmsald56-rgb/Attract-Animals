--!strict
return function(t: any, M: any)
	local ProfileSchema = M.ProfileSchema

	t.test("no stored data creates a fresh version-5 profile at 0 coins", function()
		local status, profile = ProfileSchema.migrate(nil, 1000)
		t.eq(status, "new")
		t.eq(profile.version, M.ProfileSchema.VERSION)
		t.eq(profile.coins, 0)
		t.eq(profile.tutorial.step, "plant_bush")
		t.eq(profile.meta.createdAt, 1000)
		t.eq(#profile.plot.placements, 0)
	end)

	t.test("defaults are independent copies", function()
		local a = ProfileSchema.defaults(0)
		local b = ProfileSchema.defaults(0)
		a.inventory.berry_bush = 1
		t.eq(b.inventory.berry_bush, nil)
	end)

	t.test("version-less data is migrated and keeps its values", function()
		local status, profile, notes = ProfileSchema.migrate({ coins = 5, flags = { x = true } }, 0)
		t.eq(status, "ok")
		t.eq(profile.version, M.ProfileSchema.VERSION)
		t.eq(profile.coins, 5)
		t.eq(profile.flags.x, true)
		t.eq(profile.tutorial.step, "plant_bush", "missing record filled")
		t.ok(#notes >= 1, "migration noted")
	end)

	t.test("unknown fields are preserved", function()
		local raw = ProfileSchema.defaults(0)
		raw.futureFeature = { level = 3 }
		local status, profile = ProfileSchema.migrate(raw, 0)
		t.eq(status, "ok")
		t.eq(profile.futureFeature.level, 3)
	end)

	t.test("migrate never mutates the stored input", function()
		local raw = { coins = 7 }
		ProfileSchema.migrate(raw, 0)
		t.eq(raw.version, nil)
		t.eq(raw.inventory, nil)
	end)

	t.test("data from a newer version is refused, not downgraded", function()
		local status, profile = ProfileSchema.migrate({ version = 99, coins = 50 }, 0)
		t.eq(status, "newer")
		t.eq(profile, nil)
	end)

	t.test("non-table or bad-version data is reported as corrupt", function()
		t.eq((ProfileSchema.migrate("oops", 0)), "corrupt")
		t.eq((ProfileSchema.migrate({ version = "1" }, 0)), "corrupt")
		t.eq((ProfileSchema.migrate({ version = 1.5 }, 0)), "corrupt")
	end)

	t.test("wrongly typed known fields are reset with a note", function()
		local raw = ProfileSchema.defaults(0)
		raw.coins = "lots"
		raw.tutorial = 4
		local status, profile, notes = ProfileSchema.migrate(raw, 0)
		t.eq(status, "ok")
		t.eq(profile.coins, 0)
		t.eq(profile.tutorial.step, "plant_bush")
		t.ok(#notes >= 2)
	end)

	t.test("invalid coin values are reset to 0", function()
		for _, bad in { -5, 2.5, 0 / 0 } do
			local raw = ProfileSchema.defaults(0)
			raw.coins = bad
			local _, profile = ProfileSchema.migrate(raw, 0)
			t.eq(profile.coins, 0)
		end
	end)

	t.test("v1 → v5 carries coins into exact cash and adds empty crops", function()
		local status, profile, notes = ProfileSchema.migrate({ version = 1, coins = 20, flags = { a = true } }, 0)
		t.eq(status, "ok")
		t.eq(profile.version, M.ProfileSchema.VERSION)
		t.eq(profile.cash, "20")
		t.eq(profile.range, "0")
		t.eq(profile.crops.equipped, "")
		t.deepEq(profile.crops.beds, {})
		t.eq(profile.flags.a, true)
		t.ok(#notes >= 1)
		-- loading the migrated profile again changes nothing
		local again, second = ProfileSchema.migrate(profile, 0)
		t.eq(again, "ok")
		t.eq(second.cash, "20")
		t.eq(second.version, M.ProfileSchema.VERSION)
	end)

	t.test("tampered cash or range resets to 0", function()
		local _, profile = ProfileSchema.migrate({ version = 2, cash = "-5", range = "1e9" }, 0)
		t.eq(profile.cash, "0")
		t.eq(profile.range, "0")
		local _, kept = ProfileSchema.migrate({ version = 2, cash = "123456789012345678901234567890" }, 0)
		t.eq(kept.cash, "123456789012345678901234567890")
	end)

	t.test("v5 → v6 remaps sizes and keeps only the most valuable mutation (D-048)", function()
		local raw = {
			version = 5,
			animals = {
				A1 = { species = "chick", size = "tiny", flags = { shiny = true, silver = true } },
				A2 = { species = "fox", size = "titanic", flags = { gold = true, cosmic = true } },
				A3 = { species = "cow", size = "cosmic_size", flags = { diamond = true } },
				A4 = { species = "pig", size = "huge", flags = {} },
			},
		}
		local status, profile = ProfileSchema.migrate(raw, 0)
		t.eq(status, "ok")
		t.eq(profile.version, M.ProfileSchema.VERSION)
		t.eq(profile.luckySnipes, 0)
		t.eq(profile.animals.A1.size, "normal")
		t.deepEq(profile.animals.A1.flags, { silver = true })
		t.eq(profile.animals.A2.size, "gigantic")
		t.deepEq(profile.animals.A2.flags, { rainbow = true })
		t.eq(profile.animals.A3.size, "colossal")
		t.deepEq(profile.animals.A3.flags, { ruby = true })
		t.eq(profile.animals.A4.size, "huge")
		t.deepEq(profile.animals.A4.flags, {})
		local _, bad = ProfileSchema.migrate({ version = 6, luckySnipes = -3 }, 0)
		t.eq(bad.luckySnipes, 0)
	end)

	t.test("a fresh profile can be written to a DataStore (C1)", function()
		local S = M.ProfileSchema
		local _, p = S.migrate(nil, 0)
		local ok, where = S.storable(p)
		t.ok(ok, where)
		t.eq((S.storable({ 1, 2, x = 3 })), false, "mixed keys are rejected")
		t.eq((S.storable({ [5] = true })), false, "sparse arrays are rejected")
		t.eq((S.storable({ a = 0 / 0 })), false, "NaN is rejected")
	end)
	t.test("v8 saves migrate to v9 with empty unseen / indexClaimed; bad unseen entries are dropped", function()
		local status, profile = ProfileSchema.migrate({ version = 8, cash = "42", playtime = 10 }, 0)
		t.eq(status, "ok")
		t.eq(profile.version, ProfileSchema.VERSION)
		t.eq(profile.cash, "42")
		t.deepEq(profile.unseen, {})
		t.deepEq(profile.indexClaimed, {})
		local _, p2, notes = ProfileSchema.migrate({ version = 9, unseen = { "A1", 5, "A2", string.rep("x", 40) } }, 0)
		t.deepEq(p2.unseen, { "A1", "A2" })
		t.ok(table.find(notes, "unseen: invalid entries dropped") ~= nil)
	end)

	t.test("v9 saves migrate to v10: empty indexLog, backfill requested once; new profiles need none", function()
		local status, profile = ProfileSchema.migrate({ version = 9, cash = "7" }, 0)
		t.eq(status, "ok")
		t.eq(profile.version, ProfileSchema.VERSION)
		t.deepEq(profile.indexLog, {})
		t.eq(profile.indexLogBackfill, true)
		local _, fresh = ProfileSchema.migrate(nil, 0)
		t.eq(fresh.indexLogBackfill, false)
		local _, p3, notes = ProfileSchema.migrate({ version = 10, indexLog = { chick = { n = 2, s = { normal = true }, f = {} }, bad = 5, rabbit = { n = "x", s = {}, f = {} } } }, 0)
		t.ok(p3.indexLog.chick ~= nil)
		t.eq(p3.indexLog.bad, nil)
		t.eq(p3.indexLog.rabbit, nil)
		t.ok(table.find(notes, "indexLog: invalid entries dropped") ~= nil)
	end)

	t.test("v10 saves migrate to v11 with empty settings; junk settings entries are dropped", function()
		local status, profile = ProfileSchema.migrate({ version = 10, cash = "3" }, 0)
		t.eq(status, "ok")
		t.eq(profile.version, 11)
		t.deepEq(profile.settings, {})
		local _, p2 = ProfileSchema.migrate({ version = 11, settings = { music = "low", [3] = "x", reveals = 5 } }, 0)
		t.eq(p2.settings.music, "low")
		t.eq(p2.settings.reveals, nil)
	end)
end
