--!strict
--[[
	Pure maths for the lobby's ambient motion: hanging things swaying, birds orbiting,
	koi wandering, sky lanterns rising. No engine state, no randomness, no clock reads:
	every function takes time and inputs as arguments so it can be unit tested.

	Heading convention: an angle in radians about the Y axis where 0 faces +Z and
	pi/2 faces +X, so forward = (sin heading, 0, cos heading).
]]

local AmbienceMath = {}

local TAU = math.pi * 2

-- Angle (radians) of a gently swaying pendulum at time t.
-- amplitude is the peak angle, frequency is swings per second, phase offsets objects from each other.
function AmbienceMath.swayAngle(t: number, phase: number, amplitude: number, frequency: number): number
	return math.sin(t * frequency * TAU + phase) * amplitude
end

-- Position on a horizontal circle around center at time t, with a small vertical bob,
-- plus the unit direction of travel. Negative angularSpeed orbits the other way.
function AmbienceMath.orbit(
	center: Vector3,
	radius: number,
	t: number,
	angularSpeed: number,
	phase: number,
	bob: number
): (Vector3, Vector3)
	assert(radius > 0, "orbit radius must be greater than zero")
	local a = t * angularSpeed + phase
	local position = center + Vector3.new(math.cos(a) * radius, math.sin(a * 2) * bob, math.sin(a) * radius)
	local sign = if angularSpeed < 0 then -1 else 1
	local direction = Vector3.new(-math.sin(a), 0, math.cos(a)) * sign
	return position, direction
end

-- Wing angle (radians) for a bird flapping rate times per second.
function AmbienceMath.flap(t: number, phase: number, rate: number): number
	return math.sin(t * rate * TAU + phase) * 0.6
end

-- Smallest signed difference from heading a to heading b, in (-pi, pi].
function AmbienceMath.angleDelta(a: number, b: number): number
	local d = (b - a) % TAU
	if d > math.pi then
		d -= TAU
	end
	return d
end

-- Moves a swimmer one step toward target: turns by at most maxTurnRate * dt radians,
-- then advances speed * dt studs along the new heading. Returns new position and heading.
function AmbienceMath.steer(
	position: Vector3,
	heading: number,
	target: Vector3,
	maxTurnRate: number,
	speed: number,
	dt: number
): (Vector3, number)
	local toTarget = target - position
	local newHeading = heading
	if toTarget.X ~= 0 or toTarget.Z ~= 0 then
		local desired = math.atan2(toTarget.X, toTarget.Z)
		local maxTurn = maxTurnRate * dt
		local turn = math.clamp(AmbienceMath.angleDelta(heading, desired), -maxTurn, maxTurn)
		newHeading = heading + turn
	end
	local forward = Vector3.new(math.sin(newHeading), 0, math.cos(newHeading))
	return position + forward * speed * dt, newHeading
end

-- True when p lies inside the rectangle of the given size centred on center, ignoring height.
function AmbienceMath.insideRectXZ(p: Vector3, center: Vector3, size: Vector3): boolean
	return math.abs(p.X - center.X) <= size.X / 2 and math.abs(p.Z - center.Z) <= size.Z / 2
end

-- A sky lantern's offset from its launch point and its transparency at a given age.
-- It fades in over the first 10% of its life, holds, and fades out over the last 25%.
-- Ages past lifetime are fully transparent.
function AmbienceMath.lanternLife(age: number, lifetime: number, riseSpeed: number, drift: number): (Vector3, number)
	assert(lifetime > 0, "lantern lifetime must be greater than zero")
	local clampedAge = math.clamp(age, 0, lifetime)
	local u = clampedAge / lifetime
	local offset =
		Vector3.new(math.sin(clampedAge * 0.3) * drift, clampedAge * riseSpeed, math.cos(clampedAge * 0.23) * drift)
	local transparency
	if u < 0.1 then
		transparency = 1 - u / 0.1
	elseif u > 0.75 then
		transparency = (u - 0.75) / 0.25
	else
		transparency = 0
	end
	return offset, math.clamp(transparency, 0, 1)
end

return AmbienceMath
