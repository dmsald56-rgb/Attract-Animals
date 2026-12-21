--!strict
-- UI tokens (Folk Stud style, docs/Art Direction.md - UI): white sheets, thick black outlines,
-- burning vivid colours, chunky buttons, text with a 3.7 px bevel stroke. Rarity colours are fixed
-- per grade and used everywhere (reveal, bag, index).

local Shared = game:GetService("ReplicatedStorage"):WaitForChild("Shared")
local Palette = require(Shared.Config.Palette)

local Theme = {
	Colors = {
		Panel = Color3.new(1, 1, 1),
		Text = Color3.new(0, 0, 0),
		Stroke = Color3.new(0, 0, 0),
		Coin = Palette.Gold,
		Accent = Palette.Grass,
		Go = Color3.fromHex("#2F9BFF"),
		Good = Color3.fromHex("#7BE83A"),
		Danger = Color3.fromHex("#FF4D4D"),
	},
	-- Common … Divine (Config/Quality.GRADES order). Never pastel.
	Rarity = {
		Color3.fromHex("#B8B8B8"),
		Color3.fromHex("#3DDC4A"),
		Color3.fromHex("#2F9BFF"),
		Color3.fromHex("#B44DFF"),
		Color3.fromHex("#FFB21F"),
		Color3.fromHex("#FF3D7F"),
		Color3.fromHex("#1FE3E3"),
		Color3.fromHex("#FFE14D"),
	},
	TextStroke = 3.7,
	-- P3 softer look (UI/Restyle): applied to every GUI as it appears.
	Soft = {
		Outline = Color3.fromHex("#1F2440"), -- deep navy instead of pure black
		BorderScale = 0.6,
		BorderMin = 1.5,
		BorderTransparency = 0.05,
		TextStrokeScale = 0.7,
		TextStrokeMin = 1.4,
		StudsTransparency = 0.9,
		SheetTop = Color3.fromHex("#FFFFFF"),
		SheetBottom = Color3.fromHex("#E6ECF7"),
	},
	Font = Enum.Font.FredokaOne,
	TextSize = {
		Small = 16,
		Body = 20,
		Large = 26,
	},
	Corner = UDim.new(0, 14),
	StrokeThickness = 3.5,
	MinTouchTarget = 56, -- px at UIScale 1 (>= 44 px on the smallest supported scale)
}

return table.freeze(Theme)
