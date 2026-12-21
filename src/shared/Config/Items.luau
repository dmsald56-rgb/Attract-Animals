--!strict
-- Habitat item definitions (stable string ids). Footprints are in grid cells; playtest defaults.
-- Pure data (no requires), so Lune tests can load it.

export type ItemDef = {
	id: string,
	name: string,
	w: number, -- footprint width in cells (before rotation)
	d: number, -- footprint depth in cells (before rotation)
	rotatable: boolean,
	blocksPlayers: boolean, -- players can't walk through it
	blocksAnimals: boolean, -- animals can't walk through it (tufts and reeds are walkable cover)
	essential: boolean, -- granted once, always recoverable, free to reposition, must stay reachable
	starterFlag: string?, -- one-time grant flag in profile.grants
}

local Items: { [string]: ItemDef } = {
	berry_bush = {
		id = "berry_bush",
		name = "Berry bush",
		w = 2,
		d = 2,
		rotatable = false,
		blocksPlayers = true,
		blocksAnimals = true,
		essential = true,
		starterFlag = "starter_bush",
	},
	grass_tuft = {
		id = "grass_tuft",
		name = "Grass tuft",
		w = 1,
		d = 1,
		rotatable = true,
		blocksPlayers = false,
		blocksAnimals = false,
		essential = true,
		starterFlag = "starter_grass",
	},
	reed = {
		id = "reed",
		name = "Reed",
		w = 1,
		d = 1,
		rotatable = true,
		blocksPlayers = false,
		blocksAnimals = false,
		essential = true,
		starterFlag = "starter_reed",
	},
}

-- Display order in the tool tray.
local ORDER = { "berry_bush", "grass_tuft", "reed" }

return table.freeze({
	defs = table.freeze(Items),
	order = table.freeze(ORDER),
})
