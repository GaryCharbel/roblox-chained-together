--!strict
--[[
	Chain solver: the impulse a chain link applies between two bodies in one simulation step.
	Pure and deterministic (no engine state, no clock, no randomness), so it can run inside
	Server Authority's simulation on both server and client and give the same result, and be unit tested.

	Model: a rope that only pulls.
	  - Closer than Slack: no force (the chain hangs loose).
	  - Beyond Slack: a spring-damper pull, scaled by the pair's reduced mass so tuning doesn't
	    depend on character mass.
	  - Beyond MaxLength: the separating velocity is removed, plus a gentle correction back toward
	    MaxLength, so the chain behaves like a firm limit without a hard snap.
	The returned impulse acts on body A; body B receives the opposite impulse.
]]

local ChainSolver = {}

export type Params = {
	Slack: number, -- studs of loose chain before it starts to pull
	MaxLength: number, -- studs; the chain never stretches past this for long
	Stiffness: number, -- pull per stud of stretch, per unit of reduced mass (1/s^2)
	Damping: number, -- damping on the stretching speed, per unit of reduced mass (1/s)
	LimitCorrection: number, -- 0..1: share of overshoot past MaxLength corrected per second
}

ChainSolver.DefaultParams = table.freeze({
	Slack = 10,
	MaxLength = 16,
	Stiffness = 40,
	Damping = 6,
	LimitCorrection = 0.6,
} :: Params)

-- Validates tuning values; returns an error message, or nil when they are usable.
function ChainSolver.validate(params: Params): string?
	if not (params.Slack >= 0) then
		return "Slack must be zero or more"
	end
	if not (params.MaxLength > params.Slack) then
		return "MaxLength must be greater than Slack"
	end
	if not (params.Stiffness >= 0 and params.Damping >= 0) then
		return "Stiffness and Damping must be zero or more"
	end
	if not (params.LimitCorrection >= 0 and params.LimitCorrection <= 1) then
		return "LimitCorrection must be between 0 and 1"
	end
	return nil
end

-- Reduced mass of a pair: how heavy the link "feels" between them. Both masses must be positive.
function ChainSolver.reducedMass(massA: number, massB: number): number
	assert(massA > 0 and massB > 0, "masses must be greater than zero")
	return massA * massB / (massA + massB)
end

-- Impulse (a Vector3, mass x velocity) to apply to body A this step; apply its negative to body B.
-- Errors when dt is not positive or a mass is not positive (programming errors, checked by callers).
function ChainSolver.impulse(
	posA: Vector3,
	velA: Vector3,
	massA: number,
	posB: Vector3,
	velB: Vector3,
	massB: number,
	params: Params,
	dt: number
): Vector3
	assert(dt > 0, "dt must be greater than zero")
	local offset = posB - posA
	local distance = offset.Magnitude
	if distance <= params.Slack or distance == 0 then
		return Vector3.zero
	end
	local direction = offset / distance -- from A toward B
	local mu = ChainSolver.reducedMass(massA, massB)
	-- Positive when the bodies are moving apart along the chain.
	local separating = (velB - velA):Dot(direction)

	-- Spring-damper pull past the slack; a rope never pushes, so it's clamped at zero.
	local stretch = math.min(distance, params.MaxLength) - params.Slack
	local pull = math.max(0, mu * (params.Stiffness * stretch + params.Damping * separating)) * dt

	-- Past the limit: cancel separating speed and ease back toward MaxLength.
	if distance > params.MaxLength then
		local over = distance - params.MaxLength
		local cancel = mu * math.max(separating, 0)
		-- A closing speed of over * LimitCorrection studs per second.
		local correct = mu * over * params.LimitCorrection
		pull = math.max(pull, cancel + correct)
	end

	return direction * pull
end

return ChainSolver
