--!strict
--[[
	Pure logic for the loading screen: how full the progress bar should be, how it eases toward
	that target, and which tip is showing. No engine state and no clock reads, so it can be tested.
]]

local LoadingMath = {}

-- Fraction loaded (0..1) from the asset queue: how many were queued at the peak and how many remain.
-- An empty queue counts as fully loaded. More remaining than the peak is treated as nothing loaded.
function LoadingMath.queueFraction(peakQueued: number, remaining: number): number
	if peakQueued <= 0 then
		return 1
	end
	return math.clamp(1 - remaining / peakQueued, 0, 1)
end

-- Overall target progress from the loading stages, each 0..1, with fixed weights:
-- game data 40%, assets 40%, player's character ready 20%.
function LoadingMath.target(gameLoaded: number, assets: number, character: number): number
	local t = gameLoaded * 0.4 + assets * 0.4 + character * 0.2
	-- Snap away floating-point dust so a finished load is exactly 1 (the screen waits for 1).
	if t > 1 - 1e-9 then
		t = 1
	end
	return math.clamp(t, 0, 1)
end

-- Moves the shown progress toward the target without ever going backwards, at most rate per second.
function LoadingMath.ease(shown: number, target: number, rate: number, dt: number): number
	if target <= shown then
		return shown
	end
	return math.min(target, shown + rate * dt)
end

-- Index (1-based) of the tip to show after elapsed seconds, changing every period seconds,
-- cycling through count tips starting from offset (0-based).
function LoadingMath.tipIndex(elapsed: number, period: number, count: number, offset: number): number
	assert(count > 0, "there must be at least one tip")
	assert(period > 0, "tip period must be greater than zero")
	local step = math.floor(math.max(elapsed, 0) / period)
	return (step + offset) % count + 1
end

-- Whole-number percentage label for a 0..1 progress value.
function LoadingMath.percent(progress: number): number
	return math.floor(math.clamp(progress, 0, 1) * 100 + 1e-9)
end

return LoadingMath
