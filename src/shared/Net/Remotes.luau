--!strict
-- Single list of every remote. The server creates them (Remotes.createAll); clients wait for them.
-- All are RemoteEvents (no server-to-client RemoteFunctions). Payload contracts are documented
-- in docs/Architecture.md section 5; every server handler validates and rate-limits (Server/Net).

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local FOLDER_NAME = "Remotes"

local Remotes = {}

-- name -> direction and payload (documentation; live remotes only)
Remotes.Definitions = table.freeze({
	ReturnToPlot = "C->S  ()  teleport the caller to their own gate",
	GoToPlatform = "C->S  ()  teleport the caller to the casting platform (not while casting or training)",
	PlaceItem = "C->S  (itemId: string, x: int, z: int, r: 0-3)  place from inventory on own plot",
	MoveItem = "C->S  (placementId: int, x: int, z: int, r: 0-3)  move/rotate an own placement (free)",
	StoreItem = "C->S  (placementId: int)  return an own placement to inventory",
	PlacementResult = "S->C  (action: string, ok: boolean, reason: string?, placementId: int?)",
	ClueAction = "C->S  (action: 'dismiss' | 'resume' | 'showme')",
	Inspect = "C->S  (featureId: int)  the caller looked at a feature on their own plot",
	ShowMe = "S->C  (cells: string 'x,z;x,z')  plot-local cells to highlight briefly",
	PlantCrop = "C->S  (bed: int 0-6, plantId: string?)  plant on an empty bed of own plot (bed 0 = first free bed; nil plant = best owned)",
	StoreCrop = "C->S  (bed: int 1-6)  return a planted crop to the bag; its bait stays unlocked",
	EquipBait = "C->S  (plantId: string)  equip an unlocked bait",
	StartCast = "C->S  (wildId: int)  start aiming at a wild animal (caller must be at the casting platform)",
	MoveLure = "C->S  (x, y, z: number)  current lure position in world space (~10/s while casting)",
	CancelCast = "C->S  ()  stop the current cast (not while the animal is eating)",
	CastUpdate = "S->C  (event: 'aiming'|'noticed'|'bite'|'caught'|'lost'|'refused'|'suggest'|'ended', data: any)",
	PlaceAnimal = "C->S  (animalId: string)  move an owned animal from the bag into the pen",
	StoreAnimal = "C->S  (animalId: string)  move a resident from the pen back into the bag",
	PlaceBest = "C->S  ()  fill the pen with the highest-earning animals",
	DropCarry = "C->S  ()  stop carrying the just-caught animal (it stays in the bag)",
	ClaimAdvent = "C->S  ()  open today's Advent Calendar door (server decides the day)",
	AdventResult = "S->C  (ok: boolean, reason: string?, door: int?, cash: string?, lucky: int?)",
	ClaimIndexReward = "C->S  (biomeId: string)  claim an Index area completion reward (server checks every species is discovered)",
	SetSetting = "C->S  (key: string, value: string)  change one player setting (Config/Settings: listed keys and values only)",
	IndexViewed = "C->S  (biomeId: string)  the player opened this area in the Index (clears its NEW stickers)",
	IndexRewardResult = "S->C  (ok: boolean, reason: string?, biomeId: string?, cash: string?, lucky: int?)",
	VisitPlot = "C->S  (slot: int)  teleport to another player's gate as a visitor (look only)",
	VisitResult = "S->C  (ok: boolean, reason: string?, ownerName: string?)",
	UpgradeCapacity = "C->S  ()  buy the next +2 pen upgrade with cash",
	SellAnimal = "C->S  (animalId: string, confirmed: boolean?)  sell a bag animal (valuable ones need confirmed = true)",
	SellAll = "C->S  (confirmed: true)  sell every plain duplicate in the bag (never favourites, the carried animal or the last of a species)",
	SetFavorite = "C->S  (animalId: string, on: boolean)  ♥ an animal so it never sells",
	HabitatResult = "S->C  (action: 'place' | 'store' | 'best' | 'capacity' | 'sell' | 'sellall' | 'favorite', ok: boolean, reason: string?, animalId: string?)  reason 'confirm' on sell = ask the player first",
	BuyRod = "C->S  (tier: int 1-16)  buy a rod with earned cash",
	EquipRod = "C->S  (tier: int 1-16)  equip an owned rod",
	StartTraining = "C->S  ()  start training (caller stands in their own station circle, not casting)",
	StopTraining = "C->S  ()  leave the training station",
	AckCatch = "C->S  (animalId: string | 'all')  the player saw this catch's hatch (C2: removes it from profile.unseen)",
	Throw = "C->S  (clickAt: number)  THROW! press during a cast's meter (server time; server clamps and judges the zone)",
	BuyStation = "C->S  (tier: int 1-12)  upgrade the training station with earned cash",
	TrainingResult = "S->C  (action: 'start' | 'stop' | 'buy', ok: boolean, reason: string?, tier: int?)",
	TrainingUpdate = "S->C  (gain: string, ticks: int)  Range paid by training ticks",
	BuyPlant = "C->S  (plantId: string)  buy a bait plant with earned cash (grants a placeable plant)",
	ShopResult = "S->C  (action: 'buy' | 'equip' | 'plant', ok: boolean, reason: string?, item: int | string?)",
	CropResult = "S->C  (action: 'plant' | 'store' | 'equip', ok: boolean, reason: string?)",
})

function Remotes.createAll(): { [string]: RemoteEvent }
	assert(game:GetService("RunService"):IsServer(), "Remotes.createAll is server-only")
	local folder = ReplicatedStorage:FindFirstChild(FOLDER_NAME)
	if not folder then
		folder = Instance.new("Folder")
		folder.Name = FOLDER_NAME
		folder.Parent = ReplicatedStorage
	end
	local created = {}
	for name in Remotes.Definitions do
		local remote = folder:FindFirstChild(name)
		if not remote then
			remote = Instance.new("RemoteEvent")
			remote.Name = name
			remote.Parent = folder
		end
		created[name] = remote :: RemoteEvent
	end
	return created
end

-- Client: waits (bounded) for a remote created by the server.
function Remotes.get(name: string): RemoteEvent?
	assert(Remotes.Definitions[name], "Unknown remote " .. name)
	local folder = ReplicatedStorage:WaitForChild(FOLDER_NAME, 30)
	if not folder then
		warn("[Remotes] Remotes folder missing")
		return nil
	end
	local remote = folder:WaitForChild(name, 30)
	return remote :: RemoteEvent?
end

return Remotes
