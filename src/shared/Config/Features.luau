--!strict
-- Animal-made habitat features (D-009): authoritative records in profile.plot.features, visuals
-- derived from them. Pure data (no requires). Footprints in cells; players cannot build on them.

export type FeatureDef = {
	kind: string,
	name: string,
	w: number,
	d: number,
	blocksPlayers: boolean,
	blocksAnimals: boolean,
	essential: boolean, -- must stay reachable by players and animals
	inspectText: string, -- shown when a player taps/clicks the feature
}

local Features: { [string]: FeatureDef } = {
	hollow = {
		kind = "hollow",
		name = "Hollow",
		w = 2,
		d = 2,
		blocksPlayers = false, -- a shallow dip: walkable while dry
		blocksAnimals = false,
		essential = true,
		inspectText = "This dip could hold water.",
	},
}

return table.freeze(Features)
