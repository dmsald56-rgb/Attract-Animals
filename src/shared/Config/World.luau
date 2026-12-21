--!strict
-- V6 map contract (docs/Master Prompt V6.md §4). Graybox defaults in studs; tune after playtests.
-- World axes: plots sit in one row along X with their front edges on Z = FRONT_Z, facing +Z.
-- The plaza lies in front of them, the casting platform across the plaza, and the lane runs
-- along +Z through the 15 biome bands.

return {
	MAX_PLAYERS = 6, -- also set Game Settings → Places → Max Players = 6 (owner step)
	PLOT_COUNT = 6,
	PLOT_SIZE = 44, -- smaller plots: shorter walks (owner, 2026-12-02)
	PLOT_GAP = 4,
	FRONT_Z = 0,
	PLAZA_DEPTH = 24,
	-- Casting strip across the whole lane edge (owner reference, 2026-12-02: no raised platform)
	PLATFORM_WIDTH = 100, -- = LANE_WIDTH
	PLATFORM_DEPTH = 10,
	LANE_WIDTH = 100,
	BAND_LENGTH = 64, -- vertically thinner bands (owner, 2026-12-02; was 120)
	GATE_WIDTH = 8,

	-- Heights of walkable tops (distinct so overlapping surfaces never share a plane).
	PLOT_TOP = 1.2,
	PLAZA_TOP = 0.5,
	PLATFORM_TOP = 0.9, -- top of the casting strip tiles (0.4 above the hub ground)
	-- The lane is a sunken valley below the hub (owner, 2026-12-02): the platform and plots look down
	-- on the animals. BAND_TOP is the lane floor; the hub stays at PLAZA_TOP/PLOT_TOP/PLATFORM_TOP.
	BAND_TOP = -16,

	-- Side buildings (x centre, label). They stand on the platform row, left and right of it.
	SHOPS = {
		-- One "Shop" stall sells rods and plants (owner, 2026-12-02: the Plant Shop stall was removed).
		{ id = "shop", label = "Shop", x = -62 },
		{ id = "sell_stall", label = "Sell Stall", x = 62 },
		-- Index and Leaderboard stalls replaced by one leaderboard board (owner, 2026-12-02):
		-- `kind = "board"` builds a big sign (LeaderboardService fills it), `w` = half width.
		{ id = "leaderboard", label = "Leaderboard", x = 108, w = 20, kind = "board" },
	},

	-- Graybox ground colour per band (hex). Bands 1–2 are the playable ones in Milestone A.
	BAND_COLORS = {
		"#79D92B", -- Meadow
		"#42AD28", -- Woodland
		"#5FA37A", -- Wetlands
		"#2E8B3D", -- Jungle
		"#D9B45A", -- Savanna
		"#E8CF8A", -- Desert
		"#E6F2F5", -- Tundra
		"#3A8FD9", -- Ocean
		"#5A3A33", -- Volcano
		"#9C8455", -- Prehistoric
		"#6FCF8E", -- Enchanted Forest
		"#8E7CC3", -- Crystal Caverns
		"#BFE6FF", -- Sky Islands
		"#2B2F6B", -- Galaxy
		"#FFE9A8", -- Celestial
	},
	-- Borders (owner, 2026-12-02): stud walls around the hub; themed walls along the lane; players
	-- can't walk into the lane (invisible barrier) and the lure stays between the lane walls.
	HUB_MARGIN = 4, -- studs of ground around the plot row and plaza inside the hub walls
	HUB_BACK = 8, -- studs behind the plots before the back wall
	HUB_WALL_HEIGHT = 14,
	LANE_WALL_HEIGHT = 19, -- from the sunken lane floor up to just above hub level (a low rim from the hub)
	WALL_THICKNESS = 4,
	LURE_MARGIN = 1.5, -- the lure keeps this far inside the lane walls
	-- Burrows where wild animals come in and leave (owner, 2026-12-02): DENS_PER_SIDE per band in
	-- each side wall, spread along the band.
	DENS_PER_SIDE = 1,
	DEN_DEPTH = 1, -- burrow opening: depth into the wall face, height, width (studs)
	DEN_HEIGHT = 6,
	DEN_WIDTH = 7,

	-- Per-band theme: floor tile colours (checker), wall base / cap / accent colours, wall style.
	-- Styles: cliff, logs, reeds, vines, mesa, brick, ice, coral, lava, bones, mushrooms,
	-- crystals, clouds, stars, gold. Original designs, studded like the rest of the world.
	BAND_THEMES = {
		{ floor = { "#79D92B", "#94E83B" }, wall = { "#8C5839", "#79D92B", "#42AD28" }, style = "cliff" }, -- Meadow
		{ floor = { "#3E9E2E", "#4FB53A" }, wall = { "#7A4A26", "#2E6E22", "#C58C48" }, style = "logs" }, -- Woodland
		{ floor = { "#4F8F6A", "#5FA37A" }, wall = { "#5A4A30", "#3E7A3A", "#9BD94A" }, style = "reeds" }, -- Wetlands
		{ floor = { "#2E8B3D", "#26753A" }, wall = { "#5E6B5E", "#2E8B3D", "#7BE83A" }, style = "vines" }, -- Jungle
		{ floor = { "#D9B45A", "#E6C46A" }, wall = { "#C2702E", "#E09A4A", "#8C4A1E" }, style = "mesa" }, -- Savanna
		{ floor = { "#E8CF8A", "#F2DCA0" }, wall = { "#C9A25E", "#E0BE7A", "#9C7A3E" }, style = "brick" }, -- Desert
		{ floor = { "#E6F2F5", "#CFE7F0" }, wall = { "#9FD3E8", "#FFFFFF", "#7FC8FF" }, style = "ice" }, -- Tundra
		{ floor = { "#3A8FD9", "#4AA3E8" }, wall = { "#E8D8A8", "#FF7A8A", "#FFB23D" }, style = "coral" }, -- Ocean
		{ floor = { "#3A2A28", "#4A3430" }, wall = { "#1E1A1E", "#2E262A", "#FF6A1F" }, style = "lava" }, -- Volcano
		{ floor = { "#9C8455", "#AE9562" }, wall = { "#7A6040", "#A8905E", "#F2EAD8" }, style = "bones" }, -- Prehistoric
		{ floor = { "#6FCF8E", "#8ADFA4" }, wall = { "#4A7A5A", "#B44DFF", "#FF7AD8" }, style = "mushrooms" }, -- Enchanted Forest
		{ floor = { "#4A3A6A", "#5A4A7A" }, wall = { "#2E2448", "#5A4A8A", "#7FE3FF" }, style = "crystals" }, -- Crystal Caverns
		{ floor = { "#DFF4FF", "#C8EAFF" }, wall = { "#FFFFFF", "#EAF6FF", "#9FD3FF" }, style = "clouds" }, -- Sky Islands
		{ floor = { "#1E2252", "#2B2F6B" }, wall = { "#14173A", "#2B2F6B", "#FFE14D" }, style = "stars" }, -- Galaxy
		{ floor = { "#FFF2C8", "#FFE9A8" }, wall = { "#F2E2B8", "#FFC83D", "#FFFFFF" }, style = "gold" }, -- Celestial
	},

	-- Plot zones, in studs: x = offset along world X from the plot centre; depth = distance inward
	-- from the front edge (toward -Z); out = distance in front of the fence (toward the plaza).
	CROP_AREA = { x = -10, depth = 14, width = 18, length = 12 },
	CROP_BEDS = { cols = 3, rows = 2, width = 5, length = 4 }, -- 6 beds inside CROP_AREA (bed 1 = front-left)
	RESIDENT_AREA = { x = 10, depth = 26, width = 20, length = 24 },
	STATION_OFFSET = { x = -16, out = 7 }, -- circle in front of the fence, left of the gate
	SIGN_OFFSET = { x = 12, out = 3 }, -- owner/income sign in front of the fence, right of the gate
	CAPACITY_OFFSET = { x = 20, out = 3 },
	STATION_RADIUS = 5,

	-- Golden-hour sun at the far end of the lane (owner reference, 2026-12-02). Atmosphere.luau
	-- searches ClockTime/latitude for this elevation (degrees above the horizon, toward +Z).
	SUN = {
		ELEVATION = 14,
		SUN_SIZE = 32, -- Sky.SunAngularSize (default 21, max 60): a big bright disc
		BRIGHTNESS = 3,
		SUN_TINT = "#FFD08A",
		OUTDOOR_AMBIENT = "#B8A890",
		AMBIENT = "#6E6458",
	},
}
