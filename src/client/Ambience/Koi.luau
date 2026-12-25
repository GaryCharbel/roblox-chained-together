--!strict
-- Koi gliding just under the surface inside every part tagged KoiZone (attribute Count, default 6).
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Workspace = game:GetService("Workspace")

local AmbienceMath = require(ReplicatedStorage.Shared.Ambience.AmbienceMath)
local Attr = require(script.Parent.Attr)
local Tagged = require(script.Parent.Tagged)

local TURN_RATE = 0.9 -- radians per second

local PATTERNS = {
	{ Color3.fromRGB(255, 120, 40), Color3.fromRGB(250, 245, 235) },
	{ Color3.fromRGB(250, 245, 235), Color3.fromRGB(220, 40, 30) },
	{ Color3.fromRGB(255, 190, 60), Color3.fromRGB(255, 190, 60) },
	{ Color3.fromRGB(30, 28, 30), Color3.fromRGB(255, 130, 50) },
}

type Fish = {
	parts: { BasePart },
	tailOffset: number,
	position: Vector3,
	heading: number,
	target: Vector3,
	speed: number,
	phase: number,
	zone: BasePart,
	sinceTarget: number,
}

local function makePart(parent: Instance, size: Vector3, color: Color3, mesh: Enum.MeshType?): BasePart
	local p = Instance.new("Part")
	p.Anchored = true
	p.CanCollide = false
	p.CanQuery = false
	p.CanTouch = false
	p.CastShadow = false
	p.Material = Enum.Material.SmoothPlastic
	p.Size = Vector3.one
	p.Color = color
	local m = Instance.new("SpecialMesh")
	m.MeshType = mesh or Enum.MeshType.Sphere
	m.Scale = size
	m.Parent = p
	p.Parent = parent
	return p
end

local function randomPointIn(zone: BasePart, rng: Random): Vector3
	local half = zone.Size / 2
	return zone.CFrame:PointToWorldSpace(
		Vector3.new(rng:NextNumber(-half.X, half.X) * 0.9, 0, rng:NextNumber(-half.Z, half.Z) * 0.9)
	)
end

local Koi = {}

function Koi.new(parent: Instance)
	local rng = Random.new()
	local fish: { Fish } = {}
	local parts: { BasePart } = {}
	local cframes: { CFrame } = {}
	local dirty = true

	local stopWatching = Tagged.watch("KoiZone", function(inst)
		if not Attr.expectPart(inst, "KoiZone") then
			return nil
		end
		local zone = inst :: BasePart
		local mine: { Fish } = {}
		local count = Attr.number(zone, "Count", 6, 0, 40, true)
		for _ = 1, count do
			local pattern = PATTERNS[rng:NextInteger(1, #PATTERNS)]
			local length = rng:NextNumber(3, 4.5)
			local f: Fish = {
				parts = {
					makePart(parent, Vector3.new(length * 0.38, length * 0.22, length), pattern[1]),
					makePart(parent, Vector3.new(length * 0.3, length * 0.18, length * 0.45), pattern[2]),
					makePart(
						parent,
						Vector3.new(length * 0.05, length * 0.3, length * 0.4),
						pattern[1],
						Enum.MeshType.Wedge
					),
				},
				tailOffset = length * 0.55,
				position = randomPointIn(zone, rng),
				heading = rng:NextNumber(0, math.pi * 2),
				target = randomPointIn(zone, rng),
				speed = rng:NextNumber(1.2, 2.4),
				phase = rng:NextNumber(0, math.pi * 2),
				zone = zone,
				sinceTarget = 0,
			}
			table.insert(fish, f)
			table.insert(mine, f)
		end
		dirty = true
		return function()
			for _, f in mine do
				local i = table.find(fish, f)
				if i then
					table.remove(fish, i)
				end
				for _, p in f.parts do
					p:Destroy()
				end
			end
			dirty = true
		end
	end)

	local function update(t: number, dt: number)
		if dirty then
			table.clear(parts)
			for _, f in fish do
				table.move(f.parts, 1, 3, #parts + 1, parts)
			end
			table.clear(cframes)
			dirty = false
		end
		if #fish == 0 then
			return
		end
		for i, f in fish do
			-- A fish can't turn tighter than speed / turnRate, so it arrives within that radius;
			-- a timeout also catches any target it keeps circling.
			f.sinceTarget += dt
			local arrival = f.speed / TURN_RATE + 0.75
			if (f.target - f.position).Magnitude < arrival or f.sinceTarget > 12 then
				f.target = randomPointIn(f.zone, rng)
				f.sinceTarget = 0
			end
			f.position, f.heading = AmbienceMath.steer(f.position, f.heading, f.target, TURN_RATE, f.speed, dt)
			local wiggle = AmbienceMath.swayAngle(t, f.phase, 0.12, 1.6)
			local base = CFrame.new(f.position) * CFrame.Angles(0, f.heading + wiggle, 0)
			local tailSwing = AmbienceMath.swayAngle(t, f.phase, 0.5, 2.4)
			cframes[i * 3 - 2] = base
			cframes[i * 3 - 1] = base * CFrame.new(0, 0.06, 0.15)
			cframes[i * 3] = base * CFrame.new(0, 0, -f.tailOffset) * CFrame.Angles(0, tailSwing, 0)
		end
		Workspace:BulkMoveTo(parts, cframes, Enum.BulkMoveMode.FireCFrameChanged)
	end

	return { update = update, destroy = stopWatching }
end

return Koi
