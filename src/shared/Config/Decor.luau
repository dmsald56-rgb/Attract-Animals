--!strict
-- P6 world look (D-058): set dressing tuning. Display only; nothing here changes gameplay.
-- Prop kinds are built from parts in Server/World/Decor (stud-voxel, no meshes or asset ids),
-- coloured from each band's theme (Config/World.BAND_THEMES): base = wall[1], mid = wall[2],
-- accent = wall[3].

return {
	-- Three prop kinds per band style (the first is the most common).
	STYLE_KINDS = {
		cliff = { "bush", "flower", "rock" },
		logs = { "pine", "log", "mushroom" },
		reeds = { "reeds", "rock", "bush" },
		vines = { "bush", "reeds", "mushroom" },
		mesa = { "rock", "cactus", "bush" },
		brick = { "cactus", "rock", "bone" },
		ice = { "crystal", "rock", "pine" },
		coral = { "crystal", "rock", "reeds" },
		lava = { "rock", "crystal", "rock" },
		bones = { "bone", "rock", "pine" },
		mushrooms = { "mushroom", "flower", "crystal" },
		crystals = { "crystal", "rock", "crystal" },
		clouds = { "bush", "flower", "rock" },
		stars = { "crystal", "rock", "crystal" },
		gold = { "crystal", "flower", "bush" },
	} :: { [string]: { string } },
	-- Lane edge strips (between the wall and the animals' roaming area), per side.
	LANE_NEAR_BANDS = 3, -- the first bands (most seen) get more clumps
	LANE_CLUSTERS_NEAR = 4,
	LANE_CLUSTERS_FAR = 2,
	LANE_PER_CLUSTER = 4,
	LANE_RADIUS = 7,
	LANE_SPACING = 2.6,
	DEN_CLEAR = 6, -- extra studs kept clear on each side of a burrow's walkway
	MARKER_CLEAR = 5, -- kept clear behind each band's Range marker
	SEED = 61202,

	-- Plaza (hub): lanterns along both long edges, bunting between the lane-side ones, flower boxes
	-- by the stalls, benches at the two ends.
	LAMP_STEP = 24,
	LAMP_INSET = 10,
	LAMP_LIGHT_EVERY = 2, -- every 2nd lantern has a real PointLight (mobile light budget)
	GATE_CLEAR = 7, -- studs kept clear either side of a plot gate
	BUNTING_COLORS = { "#FF4D4D", "#FFC83D", "#3DA5FF", "#7BE83A", "#FF7AD8" },

	-- Colour grade + sky (Atmosphere.luau).
	GRADE = { contrast = 0.08, saturation = 0.12, tint = "#FFF6EC" },
	CLOUDS = { cover = 0.55, density = 0.45, color = "#FFF1DE" },
}
