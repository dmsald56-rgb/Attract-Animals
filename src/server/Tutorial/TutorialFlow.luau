--!strict
-- TutorialFlow: pure first-session objectives (no requires, no Roblox APIs).
-- docs/First Playable.md: one short instruction at a time; let players act early (a step whose
-- outcome already happened is skipped); waiting never expires a step; stuck players get a more
-- explicit hint. Steps only move forward and are derived from real game facts, so rejoining
-- mid-tutorial always restores the right objective.

local TutorialFlow = {}

export type Facts = {
	bushPlaced: boolean,
	bushRipe: boolean,
	rabbitSeen: boolean,
	rabbitResident: boolean,
	hollowDug: boolean,
	hollowInspected: boolean,
	noDigCell: boolean,
}

-- showMe: what "Show me" highlights (resolved to cells by TutorialService).
export type Clue = { text: string, icon: string, showMe: string }

TutorialFlow.STEPS = table.freeze({
	"plant_bush",
	"watch_berries",
	"place_grass",
	"follow_rabbit",
	"inspect_hollow",
	"hollow_clue", -- last M1 clue; M2 continues from here (buy a water pail)
})

TutorialFlow.STUCK_SECONDS = 45

local DONE: { [string]: (Facts) -> boolean } = {
	plant_bush = function(f)
		return f.bushPlaced or f.rabbitSeen
	end,
	watch_berries = function(f)
		return f.rabbitSeen
	end,
	place_grass = function(f)
		return f.rabbitResident
	end,
	follow_rabbit = function(f)
		return f.hollowDug
	end,
	inspect_hollow = function(f)
		return f.hollowInspected
	end,
	hollow_clue = function(_f)
		return false
	end,
}

local function indexOf(step: string): number
	for i, s in TutorialFlow.STEPS do
		if s == step then
			return i
		end
	end
	return 1 -- unknown (corrupt or removed) step: start from the beginning; done steps skip fast
end

-- Advances past every step whose outcome has already happened. Never goes backwards.
function TutorialFlow.advance(step: string, facts: Facts): string
	local i = indexOf(step)
	while i < #TutorialFlow.STEPS and DONE[TutorialFlow.STEPS[i]](facts) do
		i += 1
	end
	return TutorialFlow.STEPS[i]
end

-- The clue for a step: short sentence + icon + what Show me points at.
function TutorialFlow.clue(step: string, facts: Facts, secondsOnStep: number): Clue
	if step == "plant_bush" then
		return { text = "Plant a berry bush", icon = "🌱", showMe = "starter_spot" }
	elseif step == "watch_berries" then
		if not facts.bushPlaced then
			return { text = "Plant your berry bush again", icon = "🌱", showMe = "starter_spot" }
		elseif not facts.bushRipe then
			return { text = "Wait for the berries to ripen", icon = "🍓", showMe = "bush" }
		end
		return { text = "Something stirs at the woodland edge", icon = "👀", showMe = "woodland" }
	elseif step == "place_grass" then
		if secondsOnStep >= TutorialFlow.STUCK_SECONDS then
			return { text = "Put the grass tuft right beside the bush", icon = "🌿", showMe = "grass_spots" }
		end
		return { text = "It keeps looking for cover", icon = "🌿", showMe = "grass_spots" }
	elseif step == "follow_rabbit" then
		if facts.noDigCell then
			return { text = "The rabbit needs a free patch of ground", icon = "🐇", showMe = "clear_cell" }
		end
		return { text = "Follow the rabbit", icon = "🐇", showMe = "rabbit" }
	elseif step == "inspect_hollow" then
		return { text = "Look at what the rabbit dug", icon = "🔍", showMe = "hollow" }
	end
	return { text = "This dip could hold water", icon = "💧", showMe = "hollow" }
end

return table.freeze(TutorialFlow)
