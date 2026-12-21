--!strict
-- MusicController: plays the background playlist from Shared/Config/Music in a shuffled loop with
-- fades, client-side only. Tracks still on rbxassetid://REPLACE_ME, or that fail to load, are skipped. The HUD Music button toggles mute;
-- the choice is kept for the session in the player attribute MusicMuted.

local Players = game:GetService("Players")
local SoundService = game:GetService("SoundService")
local TweenService = game:GetService("TweenService")

local Shared = game:GetService("ReplicatedStorage"):WaitForChild("Shared")
local Music = require(Shared.Config.Music)

local MusicController = {}

local player = Players.LocalPlayer
local group: SoundGroup
local playable: { Music.Track } = {}
local muted = false

local function shuffled(list: { Music.Track }): { Music.Track }
	local out = table.clone(list)
	for i = #out, 2, -1 do
		local j = math.random(1, i)
		out[i], out[j] = out[j], out[i]
	end
	return out
end

local function playTrack(track: Music.Track)
	local sound = Instance.new("Sound")
	sound.Name = "Music_" .. track.name
	sound.SoundId = track.id
	sound.Volume = 0
	sound.SoundGroup = group
	sound.Parent = SoundService
	-- Private or removed audio never loads: wait a little, then skip it.
	local waited = 0
	while not sound.IsLoaded and waited < Music.LOAD_TIMEOUT do
		waited += task.wait(0.25)
	end
	if not sound.IsLoaded or sound.TimeLength <= 0 then
		warn("[MusicController] skipped " .. track.name .. " (" .. track.id .. "): didn't load")
		sound:Destroy()
		return
	end
	sound:Play()
	TweenService:Create(sound, TweenInfo.new(Music.FADE), { Volume = track.volume }):Play()
	-- Fade out just before the end, then let the loop pick the next track.
	local length = sound.TimeLength
	task.wait(math.max(length - Music.FADE, 1))
	local fade = TweenService:Create(sound, TweenInfo.new(Music.FADE), { Volume = 0 })
	fade:Play()
	fade.Completed:Wait()
	sound:Destroy()
end

local function loop()
	local last: Music.Track? = nil
	while true do
		local order = shuffled(playable)
		if #order > 1 and order[1] == last then
			order[1], order[#order] = order[#order], order[1] -- never the same track twice in a row
		end
		for _, track in order do
			local ok, err = pcall(playTrack, track)
			if not ok then
				warn("[MusicController] " .. track.name .. " failed: " .. tostring(err))
			end
			last = track
			task.wait(Music.GAP)
		end
	end
end

function MusicController.setMuted(on: boolean)
	muted = on
	player:SetAttribute("MusicMuted", on)
	TweenService:Create(group, TweenInfo.new(0.4), { Volume = if on then 0 else Music.VOLUME }):Play()
end

function MusicController.toggle(): boolean
	MusicController.setMuted(not muted)
	return muted
end

function MusicController.isMuted(): boolean
	return muted
end

function MusicController.hasMusic(): boolean
	return #playable > 0
end

function MusicController.start()
	group = Instance.new("SoundGroup")
	group.Name = "Music"
	group.Volume = Music.VOLUME
	group.Parent = SoundService
	for _, track in Music.TRACKS do
		if track.id ~= "" and not string.find(track.id, "REPLACE_ME", 1, true) then
			table.insert(playable, track)
		end
	end
	if #playable == 0 then
		print("[MusicController] no music uploaded yet (Config/Music ids are REPLACE_ME)")
		return
	end
	task.spawn(loop)
end

return MusicController
