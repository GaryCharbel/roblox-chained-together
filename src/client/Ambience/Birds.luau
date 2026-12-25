--!strict
-- Small birds circling around every part tagged BirdOrbit (attributes Count, Radius, Speed).
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Workspace = game:GetService("Workspace")

local AmbienceMath = require(ReplicatedStorage.Shared.Ambience.AmbienceMath)
local Attr = require(script.Parent.Attr)
local Tagged = require(script.Parent.Tagged)

type Bird = {
	parts: { BasePart },
	center: Vector3,
	radius: number,
	speed: number,
	phase: number,
	bob: number,
	flapRate: number,
	span: number,
}

local function makePart(parent: Instance, size: Vector3, color: Color3): BasePart
	local p = Instance.new("Part")
	p.Anchored = true
	p.CanCollide = false
	p.CanQuery = false
	p.CanTouch = false
	p.CastShadow = false
	p.Material = Enum.Material.SmoothPlastic
	p.Color = color
	p.Size = size
	p.Parent = parent
	return p
end

local Birds = {}

function Birds.new(parent: Instance)
	local rng = Random.new()
	local birds: { Bird } = {}
	local parts: { BasePart } = {}
	local cframes: { CFrame } = {}
	local dirty = true

	local stopWatching = Tagged.watch("BirdOrbit", function(inst)
		if not Attr.expectPart(inst, "BirdOrbit") then
			return nil
		end
		local anchor = inst :: BasePart
		local count = Attr.number(anchor, "Count", 5, 0, 30, true)
		local radius = Attr.number(anchor, "Radius", 60, 4, 2000)
		local speed = Attr.number(anchor, "Speed", 0.12, -2, 2)
		local dark = Color3.fromRGB(40, 38, 44)
		local mine: { Bird } = {}
		for _ = 1, count do
			local scale = rng:NextNumber(0.8, 1.2)
			local b: Bird = {
				parts = {
					makePart(parent, Vector3.new(0.5, 0.4, 1.6) * scale, dark),
					makePart(parent, Vector3.new(2.2, 0.08, 0.8) * scale, dark),
					makePart(parent, Vector3.new(2.2, 0.08, 0.8) * scale, dark),
				},
				center = anchor.Position + Vector3.new(0, rng:NextNumber(-8, 8), 0),
				radius = radius * rng:NextNumber(0.7, 1.15),
				speed = speed * rng:NextNumber(0.85, 1.15),
				phase = rng:NextNumber(0, math.pi * 2),
				bob = rng:NextNumber(1, 4),
				flapRate = rng:NextNumber(2.2, 3.4),
				span = 1.1 * scale,
			}
			table.insert(birds, b)
			table.insert(mine, b)
		end
		dirty = true
		return function()
			for _, b in mine do
				local i = table.find(birds, b)
				if i then
					table.remove(birds, i)
				end
				for _, p in b.parts do
					p:Destroy()
				end
			end
			dirty = true
		end
	end)

	local function update(t: number, _dt: number)
		if dirty then
			table.clear(parts)
			for _, b in birds do
				table.move(b.parts, 1, 3, #parts + 1, parts)
			end
			table.clear(cframes)
			dirty = false
		end
		if #birds == 0 then
			return
		end
		for i, b in birds do
			local pos, dir = AmbienceMath.orbit(b.center, b.radius, t, b.speed, b.phase, b.bob)
			local body = CFrame.lookAt(pos, pos + dir)
			local wing = AmbienceMath.flap(t, b.phase, b.flapRate)
			cframes[i * 3 - 2] = body
			cframes[i * 3 - 1] = body * CFrame.Angles(0, 0, wing) * CFrame.new(-b.span, 0, 0)
			cframes[i * 3] = body * CFrame.Angles(0, 0, -wing) * CFrame.new(b.span, 0, 0)
		end
		Workspace:BulkMoveTo(parts, cframes, Enum.BulkMoveMode.FireCFrameChanged)
	end

	return { update = update, destroy = stopWatching }
end

return Birds
