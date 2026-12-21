--!strict
-- Background music playlist (owner request 2026-12-02; licences in docs/Asset Registry.md#Audio).
-- Kevin MacLeod tracks are CC BY 4.0: keep the credit line in the game description / credits.
-- Ids come only from the owner (never invented); a track on "rbxassetid://REPLACE_ME" is skipped,
-- and a track that won't load (private / removed audio) is skipped after LOAD_TIMEOUT.

export type Track = { name: string, id: string, volume: number }

local Music = {
	VOLUME = 0.35, -- master music volume (tracks multiply it)
	FADE = 2, -- seconds to fade between tracks
	GAP = 1.5, -- seconds of quiet between tracks
	LOAD_TIMEOUT = 12, -- seconds to wait for a track to load before skipping it
	CREDIT = "Music by Kevin MacLeod (incompetech.com), licensed under Creative Commons: By Attribution 4.0.",
	-- Owner-provided ids (2026-12-02). Names/creators from Roblox's public asset details. APM,
	-- DistroKid and Monstercat uploads are Roblox's licensed music library. 160714423 was left out:
	-- Roblox shows it "(Removed for copyright)".
	TRACKS = {
		{ name = "Pixelland (Kevin MacLeod)", id = "rbxassetid://460937772", volume = 1 }, -- third-party upload; CC BY credit
		{ name = "Morning Mood", id = "rbxassetid://1846088038", volume = 1 },
		{ name = "The Four Seasons - Spring", id = "rbxassetid://9045766074", volume = 1 },
		{ name = "Classic Easter", id = "rbxassetid://1836009208", volume = 1 },
		{ name = "Turkish March", id = "rbxassetid://1842150151", volume = 1 },
		{ name = "Gymnopedie No. 1", id = "rbxassetid://9045766377", volume = 1 },
		{ name = "Clair De Lune", id = "rbxassetid://1838457617", volume = 1 },
		{ name = "Candyland", id = "rbxassetid://112791021679473", volume = 1 },
		{ name = "Hope", id = "rbxassetid://99445078556609", volume = 1 },
		{ name = "Infectious", id = "rbxassetid://79451196298919", volume = 1 },
		{ name = "Life", id = "rbxassetid://111531789034719", volume = 1 },
		{ name = "Nitro Fun - Easter Egg", id = "rbxassetid://7024220835", volume = 1 },
		{ name = "Nitro Fun - Safe & Sound", id = "rbxassetid://7024233823", volume = 1 },
	} :: { Track },
}

return table.freeze(Music)
