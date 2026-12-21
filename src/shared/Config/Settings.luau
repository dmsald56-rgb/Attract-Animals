--!strict
-- Player settings (C5, D-065; V7 §9 "Settings include sound, reduced motion, particles, labels
-- and skip reveals"). Each setting has a fixed list of values; the first row of ORDER is shown
-- first. Defaults match the game before Settings existed. Saved in profile.settings (save v11).

export type Option = { key: string, title: string, values: { string }, names: { string }, default: string }

local ORDER: { Option } = {
	{ key = "music", title = "Music", values = { "off", "low", "medium", "high" }, names = { "Off", "Low", "Medium", "High" }, default = "high" },
	{ key = "motion", title = "Reduced motion", values = { "auto", "on", "off" }, names = { "Auto", "On", "Off" }, default = "auto" },
	{ key = "particles", title = "Particles", values = { "all", "fewer", "off" }, names = { "All", "Fewer", "Off" }, default = "all" },
	{ key = "labels", title = "Animal labels", values = { "on", "off" }, names = { "On", "Off" }, default = "on" },
	{ key = "numbers", title = "Floating numbers", values = { "on", "off" }, names = { "On", "Off" }, default = "on" },
	{ key = "reveals", title = "Reveals", values = { "full", "short", "skip" }, names = { "Full", "Short", "Skip" }, default = "full" },
	{ key = "intros", title = "Intro cutscenes", values = { "on", "off" }, names = { "On", "Off" }, default = "on" },
}

return table.freeze({
	ORDER = ORDER,
	MUSIC_LEVELS = { off = 0, low = 0.33, medium = 0.66, high = 1 }, -- × Config/Music.VOLUME
	FEWER_PARTICLES = 0.4, -- emission rate factor for "Fewer"
	SHORT_REVEAL = 0.5, -- hold-time factor for "Short" reveals (no sky launch)
})
