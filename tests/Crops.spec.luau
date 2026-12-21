--!strict
return function(t: any, M: any)
	local Crops = M.Crops.new({ bait = M.Gear.bait, bedCount = 6 })

	local function fresh()
		return { owned = {}, beds = {}, baitUnlocked = {}, equipped = "" }
	end

	t.test("planting the free carrot unlocks and equips carrot bait", function()
		local s = fresh()
		Crops.grant(s, "carrot")
		t.eq(Crops.bestUnplaced(s), "carrot")
		local ok, reason, info = Crops.plant(s, 2, "carrot")
		t.ok(ok, reason)
		t.eq(s.beds["2"], "carrot")
		t.ok(info.unlocked)
		t.ok(info.equipped)
		t.eq(s.equipped, "carrot")
		t.eq(Crops.equippedTier(s), 1)
		t.eq(Crops.unplaced(s, "carrot"), 0)
	end)

	t.test("a plant can't be placed twice, or on a used or missing bed", function()
		local s = fresh()
		Crops.grant(s, "carrot")
		t.ok(Crops.plant(s, 1, "carrot"))
		t.eq(select(2, Crops.plant(s, 2, "carrot")), "You have no Carrot to plant")
		Crops.grant(s, "carrot")
		t.eq(select(2, Crops.plant(s, 1, "carrot")), "That bed already has a plant")
		t.eq(select(2, Crops.plant(s, 7, "carrot")), "No such crop bed")
		t.eq(select(2, Crops.plant(s, 1.5, "carrot")), "No such crop bed")
		t.eq(select(2, Crops.plant(s, 3, "rock")), "Unknown plant")
	end)

	t.test("plant twice, store the carrot, still equip carrot bait (V6 regression)", function()
		local s = fresh()
		Crops.grant(s, "carrot")
		Crops.grant(s, "carrot")
		t.ok(Crops.plant(s, 1, "carrot"))
		local _, _, second = Crops.plant(s, 2, "carrot")
		t.eq(second.unlocked, false)
		t.ok(Crops.store(s, 1))
		t.ok(Crops.store(s, 2))
		t.eq(Crops.placedCount(s, "carrot"), 0)
		t.eq(s.baitUnlocked.carrot, true)
		t.ok(Crops.equip(s, "carrot"))
		t.eq(s.equipped, "carrot")
		t.eq(Crops.unplaced(s, "carrot"), 2)
	end)

	t.test("moving = store + replant, bait kept", function()
		local s = fresh()
		Crops.grant(s, "carrot")
		Crops.plant(s, 1, "carrot")
		Crops.store(s, 1)
		t.ok(Crops.plant(s, 5, "carrot"))
		t.eq(s.beds["5"], "carrot")
		t.eq(s.beds["1"], nil)
		t.eq(s.equipped, "carrot")
	end)

	t.test("locked bait can't be equipped; better bait auto-equips, worse doesn't", function()
		local s = fresh()
		t.eq(select(2, Crops.equip(s, "strawberry")), "Plant a Strawberry first to unlock its bait")
		Crops.grant(s, "strawberry")
		Crops.grant(s, "carrot")
		Crops.plant(s, 1, "strawberry")
		t.eq(s.equipped, "strawberry")
		local _, _, info = Crops.plant(s, 2, "carrot")
		t.eq(info.equipped, false)
		t.eq(s.equipped, "strawberry")
		t.ok(Crops.equip(s, "carrot"))
		t.eq(Crops.equippedTier(s), 1)
	end)

	t.test("storing an empty bed is refused", function()
		local s = fresh()
		t.eq(select(2, Crops.store(s, 3)), "That bed is empty")
	end)

	t.test("sanitize repairs tampered or stale data", function()
		local s = {
			owned = { carrot = 1, rock = 3, strawberry = -1 },
			beds = { ["1"] = "carrot", ["2"] = "carrot", ["9"] = "carrot", x = "carrot", ["3"] = "rock" },
			baitUnlocked = { carrot = true, rock = true },
			equipped = "strawberry",
		}
		local notes = Crops.sanitize(s)
		t.ok(#notes >= 4)
		t.eq(s.owned.rock, nil)
		t.eq(s.owned.strawberry, nil)
		t.eq(Crops.placedCount(s, "carrot"), 1, "extra carrot returned to the bag")
		t.eq(s.beds["9"], nil)
		t.eq(s.beds.x, nil)
		t.eq(s.baitUnlocked.rock, nil)
		t.eq(s.equipped, "")
	end)

	t.test("first empty bed fills from bed 1, nil when all are planted", function()
		local s = fresh()
		t.eq(Crops.firstEmptyBed(s), 1)
		for i = 1, 6 do
			Crops.grant(s, "carrot")
		end
		Crops.plant(s, 1, "carrot")
		Crops.plant(s, 3, "carrot")
		t.eq(Crops.firstEmptyBed(s), 2)
		for _, b in { 2, 4, 5, 6 } do
			Crops.plant(s, b, "carrot")
		end
		t.eq(Crops.firstEmptyBed(s), nil)
	end)
end
