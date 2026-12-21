--!strict
-- Robux products (D-048). Product ids are created by the owner in the Creator Dashboard; until
-- then `productId` stays nil and the UI shows "Coming soon". Never invent ids. Granting waits for
-- the DataStore save path: ProcessReceipt must be idempotent and grant only after a safe save.

export type Product = { key: string, name: string, productId: number?, robux: number?, charges: number, blurb: string }

return {
	LUCKY_SNIPE = {
		key = "lucky_snipe",
		name = "Lucky Snipe",
		productId = nil, -- owner: create the developer product, then paste its id here
		robux = nil, -- shown once the product exists (the owner's reference card showed 14)
		charges = 1, -- casts that use the Lucky tables
		blurb = "Your next catch is Gold or better and HUGE or bigger!",
	} :: Product,
}
