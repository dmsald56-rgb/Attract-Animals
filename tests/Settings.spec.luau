--!strict
return function(t: any, M: any)
	local S = M.Settings.new(M.SettingsConfig)

	t.test("every setting has a default that is one of its values; keys are unique", function()
		local seen = {}
		for _, o in M.SettingsConfig.ORDER do
			t.ok(not seen[o.key], o.key)
			seen[o.key] = true
			t.ok(table.find(o.values, o.default) ~= nil, o.key)
			t.eq(#o.values, #o.names, o.key)
		end
		t.eq(S.defaults().reveals, "full")
		t.eq(S.defaults().motion, "auto")
	end)

	t.test("valid accepts only known keys with listed values", function()
		t.ok(S.valid("music", "low"))
		t.ok(S.valid("reveals", "skip"))
		t.eq(S.valid("music", "loud"), false)
		t.eq(S.valid("cash", "1000000"), false)
		t.eq(S.valid("music", 1), false)
		t.eq(S.valid(nil, "on"), false)
	end)

	t.test("sanitize keeps good values, drops the rest and fills defaults", function()
		local clean, changed = S.sanitize({ music = "off", particles = "lots", hacker = "on" })
		t.eq(clean.music, "off")
		t.eq(clean.particles, "all")
		t.eq(clean.hacker, nil)
		t.eq(clean.labels, "on")
		t.eq(changed, true)
		local full = S.defaults()
		local same, changed2 = S.sanitize(full)
		t.deepEq(same, full)
		t.eq(changed2, false)
		local fromNil = S.sanitize(nil)
		t.deepEq(fromNil, full)
	end)
end
