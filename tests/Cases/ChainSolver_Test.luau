-- Tests for ReplicatedStorage.Shared.Chain.ChainSolver, written against its documented contract.
return function(t)
	local ChainSolver = require(game:GetService("ReplicatedStorage").Shared.Chain.ChainSolver)
	local expect = t.expect
	local VEC_TOL = 1e-4 -- Vector3 maths is 32-bit
	local P = ChainSolver.DefaultParams -- Slack 10, MaxLength 16
	local DT = 1 / 60

	local function imp(posB: Vector3, velA: Vector3?, velB: Vector3?)
		return ChainSolver.impulse(Vector3.zero, velA or Vector3.zero, 10, posB, velB or Vector3.zero, 10, P, DT)
	end

	-- Inside the slack the chain hangs loose.
	t.test("no impulse within the slack", function()
		expect.equal(imp(Vector3.new(9.9, 0, 0)), Vector3.zero)
	end)

	-- A rope never pushes: bodies moving together inside the stretch zone get no outward push.
	t.test("never pushes the bodies apart", function()
		local j = imp(Vector3.new(11, 0, 0), Vector3.new(30, 0, 0), Vector3.zero) -- A rushing toward B
		expect.truthy(j.X >= -VEC_TOL)
	end)

	-- Past the slack the pull on A points toward B.
	t.test("pulls body A toward body B past the slack", function()
		local j = imp(Vector3.new(0, 0, 13))
		expect.truthy(j.Z > 0)
		expect.near(j.X, 0, VEC_TOL)
		expect.near(j.Y, 0, VEC_TOL)
	end)

	-- More stretch pulls harder.
	t.test("pull grows with stretch", function()
		expect.truthy(imp(Vector3.new(14, 0, 0)).X > imp(Vector3.new(12, 0, 0)).X)
	end)

	-- The impulse on A is the mirror of the one on B: swapping the bodies flips its sign.
	t.test("impulse is equal and opposite when the bodies swap", function()
		local posB = Vector3.new(3, 12, -4)
		local velA, velB = Vector3.new(1, 0, 2), Vector3.new(-2, 5, 0)
		local ab = ChainSolver.impulse(Vector3.zero, velA, 8, posB, velB, 12, P, DT)
		local ba = ChainSolver.impulse(posB, velB, 12, Vector3.zero, velA, 8, P, DT)
		expect.near((ab + ba).Magnitude, 0, VEC_TOL)
	end)

	-- Past the limit, separating speed is cancelled: the relative velocity change covers it.
	t.test("cancels separating speed past the max length", function()
		local j = imp(Vector3.new(17, 0, 0), Vector3.zero, Vector3.new(20, 0, 0)) -- B flying away
		local mu = ChainSolver.reducedMass(10, 10)
		-- Relative velocity change along the chain is |J| / mu; it must cover the 20 studs/s separation.
		expect.truthy(j.X / mu >= 20 - VEC_TOL)
	end)

	-- Same inputs, same output: the solver must agree on server and client.
	t.test("is deterministic", function()
		local a = imp(Vector3.new(15, 2, 1), Vector3.new(0, -3, 0), Vector3.new(4, 0, 0))
		local b = imp(Vector3.new(15, 2, 1), Vector3.new(0, -3, 0), Vector3.new(4, 0, 0))
		expect.equal(a, b)
	end)

	-- Reduced mass of equal masses is half of one.
	t.test("reducedMass of equal masses is half", function()
		expect.near(ChainSolver.reducedMass(10, 10), 5, 1e-9)
	end)

	-- A non-positive mass is a programming error.
	t.test("reducedMass rejects a non-positive mass", function()
		expect.throws(function()
			ChainSolver.reducedMass(0, 10)
		end)
	end)

	-- The default tuning is valid, and a max shorter than the slack is rejected.
	t.test("validate accepts defaults and rejects a short max length", function()
		expect.equal(ChainSolver.validate(P), nil)
		local bad = table.clone(P)
		bad.MaxLength = 5
		expect.truthy(ChainSolver.validate(bad) ~= nil)
	end)

	-- Out-of-range correction share is rejected.
	t.test("validate rejects LimitCorrection outside 0..1", function()
		local bad = table.clone(P)
		bad.LimitCorrection = 1.5
		expect.truthy(ChainSolver.validate(bad) ~= nil)
	end)

	-- Zero distance (bodies at the same spot) is handled without NaN.
	t.test("handles coincident bodies", function()
		expect.equal(imp(Vector3.zero), Vector3.zero)
	end)

	-- A non-positive time step is a programming error.
	t.test("rejects a non-positive dt", function()
		expect.throws(function()
			ChainSolver.impulse(Vector3.zero, Vector3.zero, 1, Vector3.new(20, 0, 0), Vector3.zero, 1, P, 0)
		end)
	end)
end
