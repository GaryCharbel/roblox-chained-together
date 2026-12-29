--!strict
--[[
	Custom loading screen. Lives in ReplicatedFirst so it runs before anything else loads:
	it replaces Roblox's default screen at once, shows the title over the mountain art with
	rotating tips and a progress bar, and fades out when the game, its assets and the player's
	character are ready (never sooner than Config.MinimumSeconds, never later than MaximumSeconds).
]]

local ContentProvider = game:GetService("ContentProvider")
local GuiService = game:GetService("GuiService")
local Players = game:GetService("Players")
local ReplicatedFirst = game:GetService("ReplicatedFirst")
local RunService = game:GetService("RunService")
local StarterGui = game:GetService("StarterGui")
local TweenService = game:GetService("TweenService")
local UserInputService = game:GetService("UserInputService")

-- ReplicatedFirst's children replicate before its scripts run, so direct requires are safe
-- (and keep the modules' types visible to the type checker).
local Config = require(script.Config)
local LoadingMath = require(script.LoadingMath)

ReplicatedFirst:RemoveDefaultLoadingScreen()

local player = Players.LocalPlayer
local playerGui = player:WaitForChild("PlayerGui") :: PlayerGui

local reducedMotion = false
pcall(function()
	reducedMotion = (GuiService :: any).ReducedMotionEnabled == true
end)

-- Palette: deep dawn indigo to warm rose, gold accents.
local INK = Color3.fromRGB(14, 12, 34)
local INDIGO = Color3.fromRGB(38, 34, 96)
local ROSE = Color3.fromRGB(214, 132, 140)
local GOLD = Color3.fromRGB(255, 206, 128)
local CREAM = Color3.fromRGB(250, 240, 226)

local function new(className: string, props: { [string]: any }, children: { any }?): any
	local inst = Instance.new(className)
	for k, v in props do
		(inst :: any)[k] = v
	end
	if children then
		for _, c in children do
			(c :: Instance).Parent = inst
		end
	end
	return inst
end

-- Looping tweens, cancelled when the screen closes.
local tweens: { Tween } = {}
local function play(tween: Tween): Tween
	table.insert(tweens, tween)
	tween:Play()
	return tween
end

local function corner(radius: UDim?): UICorner
	return new("UICorner", { CornerRadius = radius or UDim.new(1, 0) })
end

------------------------------------------------------------------------------------------------
-- Build the screen
------------------------------------------------------------------------------------------------
local gui = new("ScreenGui", {
	Name = "LoadingScreen",
	IgnoreGuiInset = true,
	ResetOnSpawn = false,
	DisplayOrder = 1000,
	ZIndexBehavior = Enum.ZIndexBehavior.Sibling,
})
-- A plain Frame while loading (a full-screen CanvasGroup would redraw off-screen every frame,
-- which is costly on phones); it moves into a CanvasGroup only for the final fade.
local root = new("Frame", {
	Name = "Root",
	Size = UDim2.fromScale(1, 1),
	BackgroundColor3 = INK,
	BorderSizePixel = 0,
	Parent = gui,
})

-- Controls and text that must stay clear of notches and rounded corners live in a second
-- ScreenGui that respects the device's safe area; the background above fills the whole screen.
local hudGui = new("ScreenGui", {
	Name = "LoadingScreenHud",
	IgnoreGuiInset = true,
	ScreenInsets = Enum.ScreenInsets.DeviceSafeInsets,
	ResetOnSpawn = false,
	DisplayOrder = 1001,
	ZIndexBehavior = Enum.ZIndexBehavior.Sibling,
})
local hud = new("Frame", {
	Name = "Hud",
	Size = UDim2.fromScale(1, 1),
	BackgroundTransparency = 1,
	Parent = hudGui,
})

-- Background art: tiles laid side by side at native resolution, sized to cover the screen
-- (like a crop) and slightly oversized so it can drift slowly.
local art = new("Frame", {
	Name = "Art",
	AnchorPoint = Vector2.new(0.5, 0.5),
	Position = UDim2.fromScale(0.5, 0.5),
	BackgroundTransparency = 1,
	Parent = root,
})
local artScale = new("UIScale", { Scale = 1.04, Parent = art })
local columns = math.max(Config.BackgroundColumns, 1)
local rows = math.max(math.ceil(#Config.BackgroundTiles / columns), 1)
for i, image in Config.BackgroundTiles do
	local column = (i - 1) % columns
	local row = (i - 1) // columns
	new("ImageLabel", {
		Name = "Tile" .. i,
		Image = image,
		ScaleType = Enum.ScaleType.Stretch,
		Position = UDim2.fromScale(column / columns, row / rows),
		Size = UDim2.fromScale(1 / columns, 1 / rows),
		BackgroundTransparency = 1,
		Parent = art,
	})
end
local function coverScreen()
	local screen = gui.AbsoluteSize
	local artSize = Config.BackgroundSize
	if screen.X <= 0 or screen.Y <= 0 or artSize.X <= 0 or artSize.Y <= 0 then
		return
	end
	local scale = math.max(screen.X / artSize.X, screen.Y / artSize.Y)
	art.Size = UDim2.fromOffset(math.ceil(artSize.X * scale) + 2, math.ceil(artSize.Y * scale) + 2)
end
gui:GetPropertyChangedSignal("AbsoluteSize"):Connect(coverScreen)

-- Colour wash over the art: indigo sky fading to a rose horizon.
new("Frame", {
	Name = "Wash",
	Size = UDim2.fromScale(1, 1),
	BackgroundColor3 = Color3.new(1, 1, 1),
	BorderSizePixel = 0,
	Parent = root,
}, {
	new("UIGradient", {
		Rotation = 90,
		Color = ColorSequence.new({
			ColorSequenceKeypoint.new(0, INDIGO),
			ColorSequenceKeypoint.new(0.62, Color3.fromRGB(70, 52, 120)),
			ColorSequenceKeypoint.new(1, ROSE),
		}),
		Transparency = NumberSequence.new({
			NumberSequenceKeypoint.new(0, 0.72),
			NumberSequenceKeypoint.new(0.55, 0.9),
			NumberSequenceKeypoint.new(1, 0.8),
		}),
	}),
})

-- Vignette: darken the edges so the centre glows.
for _, side in { { 0, 90 }, { 1, 270 }, { 0, 0 }, { 1, 180 } } do
	local vertical = side[2] == 90 or side[2] == 270
	new("Frame", {
		Name = "Vignette",
		AnchorPoint = Vector2.new(side[1], side[1]),
		Position = UDim2.fromScale(side[1], side[1]),
		Size = if vertical then UDim2.fromScale(1, 0.32) else UDim2.fromScale(0.22, 1),
		BackgroundColor3 = INK,
		BorderSizePixel = 0,
		Parent = root,
	}, {
		new("UIGradient", {
			Rotation = side[2],
			Transparency = NumberSequence.new({
				NumberSequenceKeypoint.new(0, 0.5),
				NumberSequenceKeypoint.new(1, 1),
			}),
		}),
	})
end

-- Stars in the upper sky, a few of them four-pointed sparkles.
local stars =
	new("Frame", { Name = "Stars", Size = UDim2.fromScale(1, 0.6), BackgroundTransparency = 1, Parent = root })
local rng = Random.new(7)
local twinklers: { GuiObject } = {}
for i = 1, 46 do
	local size = rng:NextNumber(1.5, 3.2)
	local star = new("Frame", {
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.fromScale(rng:NextNumber(0.02, 0.98), rng:NextNumber(0.02, 0.95)),
		Size = UDim2.fromOffset(size, size),
		BackgroundColor3 = CREAM,
		BackgroundTransparency = rng:NextNumber(0.2, 0.6),
		BorderSizePixel = 0,
		Parent = stars,
	}, { corner() })
	table.insert(twinklers, star)
	if i % 12 == 0 then
		local len = rng:NextNumber(18, 34)
		for _, rot in { 0, 90 } do
			new("Frame", {
				AnchorPoint = Vector2.new(0.5, 0.5),
				Position = UDim2.fromScale(0.5, 0.5),
				Size = UDim2.fromOffset(len, 1.5),
				Rotation = rot,
				BackgroundColor3 = CREAM,
				BorderSizePixel = 0,
				Parent = star,
			}, {
				new("UIGradient", {
					Transparency = NumberSequence.new({
						NumberSequenceKeypoint.new(0, 1),
						NumberSequenceKeypoint.new(0.5, 0),
						NumberSequenceKeypoint.new(1, 1),
					}),
				}),
			})
		end
	end
end

-- Centre block: kicker, title, ornament, credit.
local centre = new("Frame", {
	Name = "Centre",
	AnchorPoint = Vector2.new(0.5, 0.5),
	Position = UDim2.fromScale(0.5, 0.44),
	Size = UDim2.fromScale(0.8, 0.52),
	BackgroundTransparency = 1,
	Parent = hud,
}, {
	new("UIListLayout", {
		FillDirection = Enum.FillDirection.Vertical,
		HorizontalAlignment = Enum.HorizontalAlignment.Center,
		VerticalAlignment = Enum.VerticalAlignment.Center,
		Padding = UDim.new(0.025, 0),
		SortOrder = Enum.SortOrder.LayoutOrder,
	}),
})

new("TextLabel", {
	Name = "Kicker",
	LayoutOrder = 1,
	Size = UDim2.fromScale(1, 0.08),
	BackgroundTransparency = 1,
	Text = string.gsub(Config.Kicker, ".", "%0 "):sub(1, -2),
	TextScaled = true,
	Font = Enum.Font.GothamMedium,
	TextColor3 = GOLD,
	TextTransparency = 0.1,
	Parent = centre,
})

local title = new("TextLabel", {
	Name = "Title",
	LayoutOrder = 2,
	Size = UDim2.fromScale(1, 0.48),
	BackgroundTransparency = 1,
	Text = Config.Title,
	TextScaled = true,
	Font = Enum.Font.Bodoni,
	TextColor3 = Color3.new(1, 1, 1),
	Parent = centre,
}, {
	new("UIGradient", {
		Rotation = 90,
		Color = ColorSequence.new({
			ColorSequenceKeypoint.new(0, Color3.new(1, 1, 1)),
			ColorSequenceKeypoint.new(0.65, CREAM),
			ColorSequenceKeypoint.new(1, GOLD),
		}),
	}),
	new("UIStroke", { Color = Color3.fromRGB(40, 22, 60), Thickness = 3, Transparency = 0.25 }),
})

-- A designed logo replaces the title text when one is set.
if Config.LogoImage ~= "" then
	title.Visible = false
	new("ImageLabel", {
		Name = "Logo",
		LayoutOrder = 2,
		Size = UDim2.fromScale(1, 0.48),
		BackgroundTransparency = 1,
		Image = Config.LogoImage,
		ScaleType = Enum.ScaleType.Fit,
		Parent = centre,
	}, { new("UIAspectRatioConstraint", { AspectRatio = Config.LogoAspect }) })
end

-- Ornament: two fading rules either side of a short chain of links.
local ornament = new("Frame", {
	Name = "Ornament",
	LayoutOrder = 3,
	Size = UDim2.fromScale(0.62, 0.05),
	BackgroundTransparency = 1,
	Parent = centre,
}, {
	new("UIListLayout", {
		FillDirection = Enum.FillDirection.Horizontal,
		HorizontalAlignment = Enum.HorizontalAlignment.Center,
		VerticalAlignment = Enum.VerticalAlignment.Center,
		Padding = UDim.new(0, 4),
		SortOrder = Enum.SortOrder.LayoutOrder,
	}),
})
local function rule(order: number, flip: boolean)
	new("Frame", {
		LayoutOrder = order,
		Size = UDim2.new(0.34, 0, 0, 2),
		BackgroundColor3 = GOLD,
		BorderSizePixel = 0,
		Parent = ornament,
	}, {
		new("UIGradient", {
			Transparency = NumberSequence.new({
				NumberSequenceKeypoint.new(0, if flip then 0 else 1),
				NumberSequenceKeypoint.new(1, if flip then 1 else 0),
			}),
		}),
	})
end
rule(1, false)
for i = 1, 5 do
	local horizontal = i % 2 == 1
	new("Frame", {
		LayoutOrder = 1 + i,
		Size = if horizontal then UDim2.fromOffset(16, 9) else UDim2.fromOffset(9, 16),
		BackgroundTransparency = 1,
		Parent = ornament,
	}, {
		corner(),
		new("UIStroke", { Color = GOLD, Thickness = 2, Transparency = 0.05 }),
	})
end
rule(7, true)

if Config.Studio ~= "" then
	if Config.StudioLogo ~= "" then
		-- The studio wordmark (crown and C.R.W.N.), never smaller than readable on phones.
		new("ImageLabel", {
			Name = "Credit",
			LayoutOrder = 4,
			Size = UDim2.fromScale(1, 0.17),
			BackgroundTransparency = 1,
			Image = Config.StudioLogo,
			ScaleType = Enum.ScaleType.Fit,
			Parent = centre,
		}, {
			new("UIAspectRatioConstraint", { AspectRatio = Config.StudioLogoAspect }),
			new("UISizeConstraint", { MinSize = Vector2.new(110, 46) }),
		})
	else
		new("TextLabel", {
			Name = "Credit",
			LayoutOrder = 4,
			Size = UDim2.fromScale(1, 0.07),
			BackgroundTransparency = 1,
			Text = string.upper(Config.Studio),
			TextScaled = true,
			Font = Enum.Font.GothamBold,
			TextColor3 = CREAM,
			TextTransparency = 0.1,
			Parent = centre,
		}, { new("UITextSizeConstraint", { MinTextSize = 16, MaxTextSize = 40 }) })
	end
	if Config.StudioMotto ~= "" then
		new("TextLabel", {
			Name = "Motto",
			LayoutOrder = 5,
			Size = UDim2.fromScale(1, 0.045),
			BackgroundTransparency = 1,
			Text = string.gsub(string.upper(Config.StudioMotto), ".", "%0 "):sub(1, -2),
			TextScaled = true,
			Font = Enum.Font.GothamMedium,
			TextColor3 = GOLD,
			TextTransparency = 0.05,
			Parent = centre,
		}, {
			new("UITextSizeConstraint", { MinTextSize = 12, MaxTextSize = 24 }),
			new("UIStroke", { Color = INK, Thickness = 1, Transparency = 0.5 }),
		})
	end
end

-- Bottom: progress bar, percentage, and the rotating tip line.
local bottom = new("Frame", {
	Name = "Bottom",
	AnchorPoint = Vector2.new(0.5, 1),
	Position = UDim2.new(0.5, 0, 1, -28),
	Size = UDim2.new(0.7, 0, 0, 92),
	BackgroundTransparency = 1,
	Parent = hud,
})
local track = new("Frame", {
	Name = "Track",
	AnchorPoint = Vector2.new(0.5, 0),
	Position = UDim2.fromScale(0.5, 0),
	Size = UDim2.new(0.42, 0, 0, 4),
	BackgroundColor3 = CREAM,
	BackgroundTransparency = 0.78,
	BorderSizePixel = 0,
	Parent = bottom,
}, { corner() })
local fill = new("Frame", {
	Name = "Fill",
	Size = UDim2.fromScale(0, 1),
	BackgroundColor3 = GOLD,
	BorderSizePixel = 0,
	Parent = track,
}, {
	corner(),
	new("UIGradient", {
		Color = ColorSequence.new(Color3.fromRGB(255, 160, 110), GOLD),
	}),
})
local percentLabel = new("TextLabel", {
	Name = "Percent",
	AnchorPoint = Vector2.new(0.5, 0),
	Position = UDim2.new(0.5, 0, 0, 10),
	Size = UDim2.new(0.3, 0, 0, 16),
	BackgroundTransparency = 1,
	Text = "LOADING 0%",
	TextScaled = true,
	Font = Enum.Font.GothamMedium,
	TextColor3 = CREAM,
	TextTransparency = 0.35,
	Parent = bottom,
})
local tipRow = new("Frame", {
	Name = "TipRow",
	AnchorPoint = Vector2.new(0.5, 1),
	Position = UDim2.fromScale(0.5, 1),
	Size = UDim2.new(1, 0, 0, 30),
	BackgroundTransparency = 1,
	Parent = bottom,
})
local tipIcon = new("Frame", {
	Name = "Lantern",
	AnchorPoint = Vector2.new(0.5, 1),
	Position = UDim2.new(0.5, 0, 0, -6),
	Size = UDim2.fromOffset(10, 14),
	BackgroundColor3 = Color3.fromRGB(255, 150, 80),
	BorderSizePixel = 0,
	Parent = tipRow,
}, { corner(UDim.new(0.45, 0)), new("UIStroke", { Color = GOLD, Thickness = 1, Transparency = 0.3 }) })
local tipLabel = new("TextLabel", {
	Name = "Tip",
	Size = UDim2.fromScale(1, 1),
	BackgroundTransparency = 1,
	Text = "",
	TextScaled = true,
	TextWrapped = true,
	Font = Enum.Font.Gotham,
	TextColor3 = CREAM,
	Parent = tipRow,
}, { new("UITextSizeConstraint", { MinTextSize = 14, MaxTextSize = 20 }) })

-- Spinner: a ring whose stroke fades round to a tail, turning in the corner.
local spinner = new("Frame", {
	Name = "Spinner",
	AnchorPoint = Vector2.new(1, 1),
	Position = UDim2.new(1, -36, 1, -36),
	Size = UDim2.fromOffset(30, 30),
	BackgroundTransparency = 1,
	Parent = hud,
}, { corner() })
local spinStroke = new("UIStroke", { Color = CREAM, Thickness = 3, Parent = spinner })
local spinGradient = new("UIGradient", {
	Transparency = NumberSequence.new({
		NumberSequenceKeypoint.new(0, 0),
		NumberSequenceKeypoint.new(0.5, 0.55),
		NumberSequenceKeypoint.new(1, 1),
	}),
	Parent = spinStroke,
})

-- Skip button, offered only if loading runs long.
local skip = new("TextButton", {
	Name = "Skip",
	AnchorPoint = Vector2.new(1, 1),
	Position = UDim2.new(1, -24, 1, -78),
	Size = UDim2.fromOffset(120, 44),
	BackgroundColor3 = INK,
	BackgroundTransparency = 0.4,
	Text = "SKIP",
	Font = Enum.Font.GothamBold,
	TextSize = 15,
	TextColor3 = CREAM,
	Visible = false,
	AutoButtonColor = true,
	Parent = hud,
}, { corner(UDim.new(0, 8)), new("UIStroke", { Color = CREAM, Transparency = 0.6, Thickness = 1 }) })

gui.Parent = playerGui
hudGui.Parent = playerGui
coverScreen()

-- Hide Roblox's own HUD while loading, remembering each element's setting so exactly that state
-- comes back afterwards. SetCoreGuiEnabled can fail this early, so retry briefly.
local savedCoreGui: { [Enum.CoreGuiType]: boolean } = {}
local function hideCoreGui()
	for _ = 1, 20 do
		local ok = pcall(function()
			for _, kind in Enum.CoreGuiType:GetEnumItems() do
				if kind ~= Enum.CoreGuiType.All then
					savedCoreGui[kind] = StarterGui:GetCoreGuiEnabled(kind)
				end
			end
			StarterGui:SetCoreGuiEnabled(Enum.CoreGuiType.All, false)
		end)
		if ok then
			return
		end
		task.wait(0.1)
	end
end
local function restoreCoreGui()
	for kind, enabled in savedCoreGui do
		pcall(StarterGui.SetCoreGuiEnabled, StarterGui, kind, enabled)
	end
end
task.spawn(hideCoreGui)

-- Failsafe, armed as soon as the screen is up: whatever goes wrong below (even an error before
-- the per-frame loop starts), the screen always closes and the HUD comes back.
local finish: (() -> ())? = nil
task.delay(Config.MaximumSeconds + 5, function()
	if finish then
		finish()
	elseif gui.Parent then
		restoreCoreGui()
		gui:Destroy()
		hudGui:Destroy()
	end
end)

------------------------------------------------------------------------------------------------
-- Animate and track loading
------------------------------------------------------------------------------------------------
if not reducedMotion then
	play(
		TweenService:Create(
			artScale,
			TweenInfo.new(40, Enum.EasingStyle.Sine, Enum.EasingDirection.InOut, -1, true),
			{ Scale = 1.12 }
		)
	)
	play(
		TweenService:Create(
			art,
			TweenInfo.new(40, Enum.EasingStyle.Sine, Enum.EasingDirection.InOut, -1, true),
			{ Position = UDim2.fromScale(0.485, 0.49) }
		)
	)
	for _, star in twinklers do
		play(
			TweenService:Create(
				star,
				TweenInfo.new(
					rng:NextNumber(1.2, 3.4),
					Enum.EasingStyle.Sine,
					Enum.EasingDirection.InOut,
					-1,
					true,
					rng:NextNumber(0, 2)
				),
				{ BackgroundTransparency = 0.9 }
			)
		)
	end
	title.TextTransparency = 1
	TweenService
		:Create(title, TweenInfo.new(1.4, Enum.EasingStyle.Quint, Enum.EasingDirection.Out), { TextTransparency = 0 })
		:Play()
end

-- Tips and lore interleaved: tip, lore, tip, lore...
local lines: { string } = {}
for i = 1, math.max(#Config.Tips, #Config.Lore) do
	if Config.Tips[i] then
		table.insert(lines, Config.Tips[i])
	end
	if Config.Lore[i] then
		table.insert(lines, Config.Lore[i])
	end
end
local tipOffset = rng:NextInteger(0, math.max(#lines - 1, 0))
local shownTip = 0
local function showTip(index: number)
	if index == shownTip then
		return
	end
	shownTip = index
	local fadeOut = TweenService:Create(tipLabel, TweenInfo.new(0.35), { TextTransparency = 1 })
	fadeOut:Play()
	fadeOut.Completed:Once(function()
		tipLabel.Text = lines[index]
		TweenService:Create(tipLabel, TweenInfo.new(0.5), { TextTransparency = 0.05 }):Play()
	end)
end
if #lines > 0 then
	tipLabel.Text = lines[LoadingMath.tipIndex(0, Config.TipPeriod, #lines, tipOffset)]
	shownTip = LoadingMath.tipIndex(0, Config.TipPeriod, #lines, tipOffset)
else
	tipIcon.Visible = false
end

local startedAt = os.clock()
local peakQueue = 0
local shown = 0
local finished = false
local skipped = false

skip.Activated:Connect(function()
	skipped = true
end)

local function stageGameLoaded(): number
	return if game:IsLoaded() then 1 else 0
end
local coreReadySince: number? = nil
local function stageAssets(elapsed: number, coreReady: boolean): number
	local remaining = ContentProvider.RequestQueueSize
	peakQueue = math.max(peakQueue, remaining)
	-- A live server keeps queueing small requests (streaming, late images), so a nearly empty
	-- queue counts as done, and so does any queue once the game and character have been ready
	-- for a few seconds. Never count assets done in the first second, before requests start.
	if coreReady then
		coreReadySince = coreReadySince or elapsed
	else
		coreReadySince = nil
	end
	if elapsed > 1 and (remaining <= 2 or (coreReadySince and elapsed - coreReadySince > 4)) then
		return 1
	end
	return LoadingMath.queueFraction(peakQueue, remaining)
end
local function stageCharacter(): number
	local character = player.Character
	if character and character:FindFirstChild("HumanoidRootPart") then
		return 1
	end
	return 0
end

finish = function()
	if finished then
		return
	end
	finished = true
	for _, tween in tweens do
		tween:Cancel()
	end
	-- Fade both layers together. CanvasGroups are used only for this short fade.
	local fades: { Tween } = {}
	for _, layer in { root, hud } do
		local group = new("CanvasGroup", {
			Name = "Fade",
			Size = UDim2.fromScale(1, 1),
			BackgroundTransparency = 1,
			Parent = layer.Parent,
		})
		layer.Parent = group
		local fade = TweenService:Create(
			group,
			TweenInfo.new(0.9, Enum.EasingStyle.Quad, Enum.EasingDirection.Out),
			{ GroupTransparency = 1 }
		)
		fade:Play()
		table.insert(fades, fade)
	end
	fades[#fades].Completed:Wait()
	restoreCoreGui()
	gui:Destroy()
	hudGui:Destroy()
end

local function step(dt: number): boolean
	local elapsed = os.clock() - startedAt

	if not reducedMotion then
		spinGradient.Rotation = (spinGradient.Rotation + dt * 300) % 360
	end
	if #lines > 0 then
		showTip(LoadingMath.tipIndex(elapsed, Config.TipPeriod, #lines, tipOffset))
	end

	local gameLoaded, character = stageGameLoaded(), stageCharacter()
	local assets = stageAssets(elapsed, gameLoaded == 1 and character == 1)
	local target = LoadingMath.target(gameLoaded, assets, character)
	shown = LoadingMath.ease(shown, target, 0.6, dt)
	fill.Size = UDim2.fromScale(shown, 1)
	percentLabel.Text = `LOADING {LoadingMath.percent(shown)}%`

	if elapsed > Config.SkipAfterSeconds and not skip.Visible then
		skip.Visible = true
		if UserInputService.PreferredInput == Enum.PreferredInput.Gamepad then
			GuiService.SelectedObject = skip
		end
	end

	local ready = shown >= 1 and elapsed >= Config.MinimumSeconds
	return ready or skipped or elapsed >= Config.MaximumSeconds
end

local connection: RBXScriptConnection
connection = RunService.RenderStepped:Connect(function(dt: number)
	local ok, done = pcall(step, dt)
	if not ok then
		warn(`[LoadingScreen] closing early after an error: {done}`)
	end
	if (not ok or done) and finish then
		connection:Disconnect()
		task.spawn(finish)
	end
end)
