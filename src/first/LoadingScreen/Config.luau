--!strict
-- Everything the loading screen shows that may change: title, credit, art, tips and timing.
local Config = {
	-- Working title until the official name is chosen. Change it here only.
	Title = "ASCENT",
	Kicker = "A CO-OP CLIMB",
	-- Studio credit under the title: StudioLogo (the C.R.W.N. crown wordmark) when set, otherwise the
	-- Studio text; StudioMotto shows as real text underneath so it stays readable at any size.
	-- Empty Studio hides the credit entirely.
	Studio = "C.R.W.N.",
	StudioMotto = "Champions Rise When Needed",
	StudioLogo = "rbxassetid://94935767067569",
	StudioLogoAspect = 971 / 411, -- logo width / height

	-- Background art as side-by-side tiles (Roblox caps each image at 1024 px, so a sharp
	-- full-HD background is split into tiles). BackgroundSize is the full art size in pixels.
	-- Tiles are listed row by row, left to right; BackgroundColumns says how many per row.
	-- Art: painted Fuji at dusk with the torii and cherry blossoms (2048 x 1152, 2 x 2 tiles).
	BackgroundTiles = {
		"rbxassetid://117414083892899",
		"rbxassetid://97406808136369",
		"rbxassetid://84564104422621",
		"rbxassetid://115125802135725",
	},
	BackgroundColumns = 2,
	BackgroundSize = Vector2.new(2048, 1152),
	-- Optional logo image (transparent PNG). Empty string shows the Title text instead.
	LogoImage = "",
	LogoAspect = 2.4, -- logo width / height

	-- Shown at the bottom, alternating between a tip and a lore line.
	Tips = {
		"Keep the chain slack before a long jump, or your team pulls you short.",
		"Call your jumps. A chain only works when everyone moves together.",
		"Checkpoints save your climb. Leave any time and come back where you stopped.",
		"Hanging below a ledge? Your team can haul you back up.",
		"Explore Base Camp. Not every secret is on the main path.",
	},
	Lore = {
		"One climber reached the summit. They never came back down.",
		"The mountain moves when no one is watching.",
		"Every torii on the climb was raised by someone who did not reach the top.",
		"The fox at the pagoda has watched a thousand climbers leave.",
		"They say the summit keeps what it takes.",
	},
	TipPeriod = 5, -- seconds each line stays up

	MinimumSeconds = 3, -- show the screen at least this long, so it never flashes
	MaximumSeconds = 45, -- give up waiting and fade out anyway
	SkipAfterSeconds = 12, -- offer a skip button if loading is slow
}

return Config
