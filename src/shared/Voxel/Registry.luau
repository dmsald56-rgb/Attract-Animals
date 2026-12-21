--!strict
-- Voxel model registry: species with a lihfolk-stud-voxel box-rig model (D-027). Everything else
-- falls back to the graybox WildModels. `height` = shown height in studs (the model is scaled to it);
-- clips name the Blender clips used for idle / moving / noticed / eating.
-- Sources: assets/source/animals/<band>/<species>.py → exports in assets/export/animals/<species>/.

local Models = script.Parent:WaitForChild("Models")

export type Entry = { data: any, clips: any, height: number, idle: string, move: string, notice: string, eat: string }

local entries: { [string]: Entry } = {
	rabbit = {
		data = require(Models:WaitForChild("RabbitData")) :: any,
		clips = require(Models:WaitForChild("RabbitClips")) :: any,
		height = 3.8,
		idle = "Idle",
		move = "Hop",
		notice = "EarWiggle",
		eat = "EarWiggle",
	},
	chick = {
		data = require(Models:WaitForChild("ChickData")) :: any,
		clips = require(Models:WaitForChild("ChickClips")) :: any,
		height = 3.0,
		idle = "Idle",
		move = "Walk",
		notice = "Flap",
		eat = "Quack",
	},
	duck = {
		data = require(Models:WaitForChild("DuckData")) :: any,
		clips = require(Models:WaitForChild("DuckClips")) :: any,
		height = 3.2,
		idle = "Idle",
		move = "Walk",
		notice = "Flap",
		eat = "Quack",
	},
	cow = {
		data = require(Models:WaitForChild("CowData")) :: any,
		clips = require(Models:WaitForChild("CowClips")) :: any,
		height = 3.6,
		idle = "Idle",
		move = "Walk",
		notice = "Moo",
		eat = "Graze",
	},
	pig = {
		data = require(Models:WaitForChild("PigData")) :: any,
		clips = require(Models:WaitForChild("PigClips")) :: any,
		height = 3.0,
		idle = "Idle",
		move = "Walk",
		notice = "Happy",
		eat = "Root",
	},
	fox = {
		data = require(Models:WaitForChild("FoxData")) :: any,
		clips = require(Models:WaitForChild("FoxClips")) :: any,
		height = 3.4,
		idle = "Idle",
		move = "Walk",
		notice = "Wag",
		eat = "Pounce",
	},
	owl = {
		data = require(Models:WaitForChild("OwlData")) :: any,
		clips = require(Models:WaitForChild("OwlClips")) :: any,
		height = 3.2,
		idle = "Idle",
		move = "Walk",
		notice = "HeadTurn",
		eat = "Flap",
	},
	raccoon = {
		data = require(Models:WaitForChild("RaccoonData")) :: any,
		clips = require(Models:WaitForChild("RaccoonClips")) :: any,
		height = 3.2,
		idle = "Idle",
		move = "Walk",
		notice = "Wag",
		eat = "Pounce",
	},
}

return entries
