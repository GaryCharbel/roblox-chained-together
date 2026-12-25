-- Tests for ReplicatedStorage.Shared.Ambience.AmbienceMath.
-- Written against each function's documented contract, not its current output.
return function(t)
	local ReplicatedStorage = game:GetService("ReplicatedStorage")
	local AmbienceMath = require(ReplicatedStorage.Shared.Ambience.AmbienceMath)
	local expect = t.expect
	-- Vector3 components are 32-bit floats, so results built from them are only exact to about 1e-4.
	local VEC_TOL = 1e-4

	-- A pendulum at its zero phase and time starts at rest in the middle.
	t.test("sway starts centred at time zero with no phase", function()
		expect.near(AmbienceMath.swayAngle(0, 0, 0.3, 1), 0, 1e-9)
	end)

	-- A quarter swing later it reaches its full amplitude.
	t.test("sway reaches the amplitude a quarter period in", function()
		expect.near(AmbienceMath.swayAngle(0.25, 0, 0.3, 1), 0.3, 1e-9)
	end)

	-- The swing never exceeds its amplitude.
	t.test("sway stays within the amplitude", function()
		for i = 0, 100 do
			local a = AmbienceMath.swayAngle(i * 0.173, 1.1, 0.2, 0.7)
			expect.truthy(math.abs(a) <= 0.2 + 1e-9)
		end
	end)

	-- Orbit positions keep the requested horizontal distance from the centre.
	t.test("orbit keeps its radius on the horizontal plane", function()
		local centre = Vector3.new(10, 50, -20)
		for i = 0, 20 do
			local p = AmbienceMath.orbit(centre, 30, i * 0.37, 0.5, 0.2, 2)
			local flat = Vector3.new(p.X - centre.X, 0, p.Z - centre.Z)
			expect.near(flat.Magnitude, 30, VEC_TOL)
		end
	end)

	-- The direction of travel is a unit vector tangent to the circle.
	t.test("orbit direction is a unit tangent", function()
		local centre = Vector3.new(0, 0, 0)
		local p, dir = AmbienceMath.orbit(centre, 12, 1.3, 0.8, 0, 0)
		expect.near(dir.Magnitude, 1, VEC_TOL)
		local radial = Vector3.new(p.X, 0, p.Z).Unit
		expect.near(radial:Dot(dir), 0, VEC_TOL)
	end)

	-- Reversing angular speed reverses the direction of travel at the same point.
	t.test("negative angular speed travels the other way", function()
		local _, forward = AmbienceMath.orbit(Vector3.zero, 5, 0, 1, 0.4, 0)
		local _, backward = AmbienceMath.orbit(Vector3.zero, 5, 0, -1, 0.4, 0)
		expect.near(forward:Dot(backward), -1, VEC_TOL)
	end)

	-- A zero or negative radius is not a valid orbit.
	t.test("orbit rejects a non-positive radius", function()
		expect.throws(function()
			AmbienceMath.orbit(Vector3.zero, 0, 0, 1, 0, 0)
		end)
	end)

	-- Wing angles stay inside the flap range.
	t.test("flap stays within 0.6 radians", function()
		for i = 0, 50 do
			expect.truthy(math.abs(AmbienceMath.flap(i * 0.11, 0.3, 3)) <= 0.6 + 1e-9)
		end
	end)

	-- The shortest turn from just below a full circle to just above zero is small and positive.
	t.test("angleDelta wraps across a full turn", function()
		expect.near(AmbienceMath.angleDelta(math.pi * 2 - 0.1, 0.1), 0.2, 1e-9)
	end)

	-- Turning the other way is negative.
	t.test("angleDelta is negative for a clockwise turn", function()
		expect.near(AmbienceMath.angleDelta(0.5, 0.2), -0.3, 1e-9)
	end)

	-- A swimmer already facing its target keeps its heading and moves speed * dt.
	t.test("steer moves straight when already facing the target", function()
		local pos, heading = AmbienceMath.steer(Vector3.zero, 0, Vector3.new(0, 0, 10), 1, 4, 0.5)
		expect.near(heading, 0, 1e-9)
		expect.near(pos.Z, 2, VEC_TOL)
		expect.near(pos.X, 0, VEC_TOL)
	end)

	-- Turning is limited to maxTurnRate * dt per step.
	t.test("steer limits how far it turns in one step", function()
		local _, heading = AmbienceMath.steer(Vector3.zero, 0, Vector3.new(10, 0, 0), 1, 1, 0.25)
		expect.near(heading, 0.25, 1e-9)
	end)

	-- Height differences do not affect steering; swimmers stay level.
	t.test("steer keeps the swimmer level", function()
		local pos = AmbienceMath.steer(Vector3.new(0, -1, 0), 0, Vector3.new(0, 30, 10), 1, 2, 1)
		expect.near(pos.Y, -1, VEC_TOL)
	end)

	-- A target at the swimmer's own spot does not produce NaN.
	t.test("steer handles a target at the current position", function()
		local pos, heading = AmbienceMath.steer(Vector3.new(1, 0, 1), 0.7, Vector3.new(1, 0, 1), 1, 1, 0.1)
		expect.near(heading, 0.7, 1e-9)
		expect.truthy(pos.X == pos.X and pos.Z == pos.Z)
	end)

	-- Points on the edge of the rectangle count as inside; points beyond do not.
	t.test("insideRectXZ includes the edge and excludes beyond it", function()
		local c, s = Vector3.new(0, 0, 0), Vector3.new(10, 1, 4)
		expect.truthy(AmbienceMath.insideRectXZ(Vector3.new(5, 99, 2), c, s))
		expect.falsy(AmbienceMath.insideRectXZ(Vector3.new(5.01, 0, 0), c, s))
		expect.falsy(AmbienceMath.insideRectXZ(Vector3.new(0, 0, -2.01), c, s))
	end)

	-- A new lantern is invisible, then fully visible mid-life.
	t.test("lantern fades in from invisible", function()
		local _, a0 = AmbienceMath.lanternLife(0, 20, 1, 0)
		local _, aMid = AmbienceMath.lanternLife(10, 20, 1, 0)
		expect.near(a0, 1, 1e-9)
		expect.near(aMid, 0, 1e-9)
	end)

	-- At the end of its life it is invisible again, and stays so afterwards.
	t.test("lantern is invisible at and after the end of its life", function()
		local _, aEnd = AmbienceMath.lanternLife(20, 20, 1, 0)
		local _, aAfter = AmbienceMath.lanternLife(35, 20, 1, 0)
		expect.near(aEnd, 1, 1e-9)
		expect.near(aAfter, 1, 1e-9)
	end)

	-- Lanterns rise at riseSpeed studs per second.
	t.test("lantern rises at its rise speed", function()
		local offset = AmbienceMath.lanternLife(8, 20, 1.5, 0)
		expect.near(offset.Y, 12, VEC_TOL)
	end)

	-- A zero lifetime is not valid.
	t.test("lanternLife rejects a non-positive lifetime", function()
		expect.throws(function()
			AmbienceMath.lanternLife(1, 0, 1, 0)
		end)
	end)
end
