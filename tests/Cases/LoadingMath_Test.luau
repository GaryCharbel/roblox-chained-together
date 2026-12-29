-- Tests for ReplicatedFirst.LoadingScreen.LoadingMath, written against its documented contracts.
return function(t)
	local LoadingMath = require(game:GetService("ReplicatedFirst").LoadingScreen.LoadingMath)
	local expect = t.expect

	-- Nothing ever queued means there is nothing to wait for.
	t.test("queueFraction treats an empty queue as loaded", function()
		expect.equal(LoadingMath.queueFraction(0, 0), 1)
	end)

	-- A quarter of the peak remaining is three quarters loaded.
	t.test("queueFraction is the share already loaded", function()
		expect.near(LoadingMath.queueFraction(200, 50), 0.75, 1e-9)
	end)

	-- A queue that grew past its recorded peak never reports negative progress.
	t.test("queueFraction never goes below zero", function()
		expect.equal(LoadingMath.queueFraction(10, 40), 0)
	end)

	-- The stage weights add up to a full bar.
	t.test("target is full when every stage is done", function()
		expect.equal(LoadingMath.target(1, 1, 1), 1)
	end)

	-- Game data and assets each count for 40%, the character for 20%.
	t.test("target weights the stages 40/40/20", function()
		expect.near(LoadingMath.target(1, 0, 0), 0.4, 1e-9)
		expect.near(LoadingMath.target(0, 1, 0), 0.4, 1e-9)
		expect.near(LoadingMath.target(0, 0, 1), 0.2, 1e-9)
	end)

	-- The bar never moves backwards even if the target drops.
	t.test("ease never goes backwards", function()
		expect.equal(LoadingMath.ease(0.6, 0.3, 1, 0.1), 0.6)
	end)

	-- The bar moves at most rate * dt per step.
	t.test("ease limits how fast the bar fills", function()
		expect.near(LoadingMath.ease(0.2, 0.9, 0.5, 0.1), 0.25, 1e-9)
	end)

	-- The bar stops exactly at the target, never past it.
	t.test("ease does not overshoot the target", function()
		expect.near(LoadingMath.ease(0.95, 1, 2, 1), 1, 1e-9)
	end)

	-- The first tip shows at time zero with no offset.
	t.test("tipIndex starts at the first tip", function()
		expect.equal(LoadingMath.tipIndex(0, 5, 4, 0), 1)
	end)

	-- Tips advance once per period and wrap round.
	t.test("tipIndex advances each period and wraps", function()
		expect.equal(LoadingMath.tipIndex(5, 5, 4, 0), 2)
		expect.equal(LoadingMath.tipIndex(19.9, 5, 4, 0), 4)
		expect.equal(LoadingMath.tipIndex(20, 5, 4, 0), 1)
	end)

	-- The offset shifts where the cycle starts.
	t.test("tipIndex applies the starting offset", function()
		expect.equal(LoadingMath.tipIndex(0, 5, 4, 3), 4)
		expect.equal(LoadingMath.tipIndex(5, 5, 4, 3), 1)
	end)

	-- There must be tips to show.
	t.test("tipIndex rejects an empty tip list", function()
		expect.throws(function()
			LoadingMath.tipIndex(1, 5, 0, 0)
		end)
	end)

	-- Percent is a whole number and full progress is exactly 100.
	t.test("percent rounds down and reaches 100", function()
		expect.equal(LoadingMath.percent(0.999), 99)
		expect.equal(LoadingMath.percent(1), 100)
		expect.equal(LoadingMath.percent(0.57), 57)
	end)
end
