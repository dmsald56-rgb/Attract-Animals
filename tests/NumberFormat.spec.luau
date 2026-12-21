--!strict
return function(t: any, M: any)
	local F = M.NumberFormat
	local B = M.BigNum

	t.test("short display truncates to two decimals and trims zeros", function()
		t.eq(F.short("0"), "0")
		t.eq(F.short("999"), "999")
		t.eq(F.short("1000"), "1K")
		t.eq(F.short("999999"), "999.99K")
		t.eq(F.short("1000000"), "1M")
		t.eq(F.short("1250000"), "1.25M")
		t.eq(F.short("1205000"), "1.2M")
		t.eq(F.short("1009999"), "1M")
		t.eq(F.short("750" .. string.rep("0", 15)), "750Qd")
		t.eq(F.short("34" .. string.rep("0", 20)), "3.4Sx")
		t.eq(F.short("2" .. string.rep("0", 24)), "2Sp")
		t.eq(F.short(B.pow10(30)), "1No")
	end)

	t.test("one below a gate never shows the gate value", function()
		t.eq(F.short((B.sub("5" .. string.rep("0", 15), "1"))), "4.99Qd")
		t.eq(F.short((B.sub("120", "1"))), "119")
		t.eq(F.exact((B.sub("1200", "1"))), "1,199")
	end)

	t.test("beyond 999.99No keeps grouped No units", function()
		t.eq(F.short(B.pow10(33)), "1,000No")
		t.eq(F.short("1234" .. string.rep("0", 31)), "12,340No")
	end)

	t.test("cash, per second and long names", function()
		t.eq(F.cashPerSecond("42" .. string.rep("0", 17)), "$4.2Qi/s")
		t.eq(F.cash("250"), "$250")
		t.eq(F.long("1250000"), "1.25 Million")
		t.eq(F.long("999"), "999")
	end)
end
