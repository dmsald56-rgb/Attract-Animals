--!strict
-- All 180 species (15 bands × 12, V6 §11 "Wildlife lane"). Catalogue identity only: a row here
-- does not mean the model, behaviour or biome shipped (tracked in docs/Asset Registry.md).
-- `baseCash` (cash/s, whole number) and `baitTier` (minimum bait tier) are set for the bands being
-- built; other bands stay nil until they are tuned. Meadow/Woodland values are PROPOSED starting
-- values (playtest to tune): starter chick $2/s per the brief; at least one carrot species per band.

local Biomes = {
	{ "meadow", { "Chick", "Rabbit", "Mouse", "Duck", "Sheep", "Cow", "Pig", "Goat", "Pony", "Goose", "Hedgehog", "Alpaca" } },
	{ "woodland", { "Fox", "Squirrel", "Raccoon", "Deer", "Owl", "Badger", "Skunk", "Beaver", "Wolf", "Bear", "Lynx", "Moose" } },
	{ "wetlands", { "Frog", "Toad", "Turtle", "Newt", "Otter", "Heron", "Stork", "Capybara", "Salamander", "Dragonfly", "Water Buffalo", "Spoonbill" } },
	{ "jungle", { "Monkey", "Parrot", "Toucan", "Sloth", "Tapir", "Jaguar", "Ocelot", "Chameleon", "Gorilla", "Orangutan", "Tree Frog", "Pangolin" } },
	{ "savanna", { "Meerkat", "Zebra", "Gazelle", "Ostrich", "Warthog", "Hyena", "Cheetah", "Lion", "Giraffe", "Rhino", "Elephant", "Wildebeest" } },
	{ "desert", { "Fennec", "Camel", "Jerboa", "Gecko", "Roadrunner", "Desert Hare", "Tortoise", "Oryx", "Sand Cat", "Falcon", "Armadillo", "Dromedary Spirit" } },
	{ "tundra", { "Arctic Fox", "Snow Hare", "Seal", "Penguin", "Walrus", "Reindeer", "Musk Ox", "Snowy Owl", "Polar Bear", "Snow Leopard", "Arctic Wolf", "Frost Yak" } },
	{ "ocean", { "Clownfish", "Seahorse", "Crab", "Lobster", "Jellyfish", "Octopus", "Dolphin", "Manta Ray", "Sea Turtle", "Narwhal", "Whale", "Reef Dragon" } },
	{ "volcano", { "Ember Gecko", "Ash Rabbit", "Lava Turtle", "Cinder Fox", "Magma Crab", "Flame Ram", "Basalt Bear", "Coal Beetle", "Firebird", "Obsidian Rhino", "Ember Lion", "Lava Dragon" } },
	{ "prehistoric", { "Dodo", "Trilobite", "Raptor", "Stegosaur", "Triceratops", "Pterosaur", "Ankylosaur", "Brachiosaur", "Mammoth", "Saber Cat", "Giant Sloth", "Rex" } },
	{ "enchanted_forest", { "Moss Rabbit", "Bloom Deer", "Mushroom Toad", "Leaf Fox", "Petal Owl", "Vine Serpent", "Acorn Golem", "Fairy Moth", "Blossom Bear", "Fern Elk", "Root Turtle", "Grove Dragon" } },
	{ "crystal_caverns", { "Quartz Mouse", "Ruby Bat", "Jade Frog", "Opal Fox", "Sapphire Crab", "Amethyst Owl", "Emerald Wolf", "Topaz Ram", "Diamond Bear", "Crystal Elk", "Prism Moth", "Geode Dragon" } },
	{ "sky_islands", { "Cloud Chick", "Breeze Rabbit", "Wind Fox", "Nimbus Sheep", "Sky Ray", "Storm Owl", "Thunder Ram", "Rainbow Crane", "Cloud Whale", "Sky Lion", "Tempest Eagle", "Aether Dragon" } },
	{ "galaxy", { "Star Mouse", "Comet Rabbit", "Nebula Cat", "Orbit Turtle", "Meteor Fox", "Lunar Wolf", "Solar Lion", "Cosmic Moth", "Saturn Ram", "Galaxy Whale", "Void Stag", "Nova Dragon" } },
	{ "celestial", { "Halo Chick", "Dawn Hare", "Aurora Fox", "Astral Deer", "Radiant Owl", "Eclipse Wolf", "Zenith Lion", "Stellar Elephant", "Heaven Whale", "Infinity Phoenix", "World Turtle", "Celestial Dragon" } },
}

-- PROPOSED tuning for the first two bands: { baseCash, baitTier }.
local Tuned: { [string]: { number } } = {
	chick = { 2, 1 },
	rabbit = { 3, 1 },
	mouse = { 2, 1 },
	duck = { 4, 1 },
	sheep = { 5, 2 },
	cow = { 6, 2 },
	pig = { 5, 1 },
	goat = { 6, 2 },
	pony = { 8, 3 },
	goose = { 7, 2 },
	hedgehog = { 9, 3 },
	alpaca = { 12, 4 },
	fox = { 15, 1 },
	squirrel = { 12, 1 },
	raccoon = { 18, 2 },
	deer = { 22, 2 },
	owl = { 25, 3 },
	badger = { 20, 2 },
	skunk = { 18, 2 },
	beaver = { 24, 3 },
	wolf = { 30, 3 },
	bear = { 40, 4 },
	lynx = { 35, 4 },
	moose = { 50, 5 },
}

-- Fixed rarity per species (owner, 2026-12-02): a species is always the same rarity; only size and
-- mutation change per catch. Grade index into Config/Quality.GRADES (1 Common, 2 Uncommon).
-- Rule for now: carrot-bait species (and untuned species in the first half of a band) are Common,
-- the rest Uncommon. Later bands may get higher rarities when they are tuned (PROPOSED).
local function rarityOf(index: number, baitTier: number?): number
	if baitTier then
		return if baitTier <= 1 then 1 else 2
	end
	return if index <= 6 then 1 else 2
end

export type Species = { id: string, name: string, biome: string, index: number, baseCash: number?, baitTier: number?, rarity: number }

local list: { Species } = {}
local byId: { [string]: Species } = {}
for _, row in Biomes do
	for i, name in row[2] do
		local id = string.lower((string.gsub(name, " ", "_")))
		local tuned = Tuned[id]
		local s: Species = {
			id = id,
			name = name,
			biome = row[1],
			index = i,
			baseCash = if tuned then tuned[1] else nil,
			baitTier = if tuned then tuned[2] else nil,
			rarity = rarityOf(i, if tuned then tuned[2] else nil),
		}
		assert(byId[id] == nil, "duplicate species id " .. id)
		table.insert(list, s)
		byId[id] = s
	end
end

return {
	list = list,
	byId = byId,
}
