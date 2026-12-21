--!strict
-- UI image ids. Only owner-approved ids go here (never invented; docs/Asset Registry.md).
--   STUDS: "Stud (Transparent)" image 3014551673 (decal 3014551680), a public Roblox asset listed in
--          the folk-stud-ui skill's references/asset-ids.md; 2 × 2 studs per image.
--          Approved by the owner for this game on 2026-12-02 (D-028).

return table.freeze({
	STUDS = "rbxassetid://3014551673",
	-- Tile sizes and strengths from the Folk Stud style rules.
	SHEET_TILE = Vector2.new(50, 46),
	SHEET_TRANSPARENCY = 0.8,
	BUTTON_TILE = Vector2.new(48, 48),
	BUTTON_TRANSPARENCY = 0.65,
})
