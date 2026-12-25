--!strict
-- Paper sky lanterns drifting up from every part tagged SkyLanternZone (attributes Count, Lifetime, RiseSpeed),
-- fading out high up and relaunching from a new spot.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Workspace = game:GetService("Workspace")

local AmbienceMath = require(ReplicatedStorage.Shared.Ambience.AmbienceMath)
local Attr = require(script.Parent.Attr)
local Tagged = require(script.Parent.Tagged)

type Lantern = {
	part: BasePart,
	light: PointLight,
	zone: BasePart,
	origin: Vector3,
	age: number,
	lifetime: number,
	rise: number,
	drift: number,
}

local function randomPointIn(zone: BasePart, rng: Random): Vector3
	local half = zone.Size / 2
	return zone.CFrame:PointToWorldSpace(
		Vector3.new(rng:NextNumber(-half.X, half.X), 0, rng:NextNumber(-half.Z, half.Z))
	)
end

local SkyLanterns = {}

function SkyLanterns.new(parent: Instance)
	local rng = Random.new()
	local lanterns: { Lantern } = {}
	local parts: { BasePart } = {}
	local cframes: { CFrame } = {}
	local dirty = true

	local stopWatching = Tagged.watch("SkyLanternZone", function(inst)
		if not Attr.expectPart(inst, "SkyLanternZone") then
			return nil
		end
		local zone = inst :: BasePart
		local count = Attr.number(zone, "Count", 14, 0, 60, true)
		local lifetime = Attr.number(zone, "Lifetime", 60, 5, 600)
		local rise = Attr.number(zone, "RiseSpeed", 1.6, 0.1, 20)
		local mine: { Lantern } = {}
		for _ = 1, count do
			local p = Instance.new("Part")
			p.Anchored = true
			p.CanCollide = false
			p.CanQuery = false
			p.CanTouch = false
			p.CastShadow = false
			p.Material = Enum.Material.Neon
			p.Color = Color3.fromRGB(255, 150, 70)
			p.Size = Vector3.new(1.4, 1.8, 1.4)
			p.Transparency = 1
			p.Parent = parent
			local light = Instance.new("PointLight")
			light.Color = Color3.fromRGB(255, 150, 80)
			light.Range = 10
			light.Brightness = 0
			light.Parent = p
			local l: Lantern = {
				part = p,
				light = light,
				zone = zone,
				origin = randomPointIn(zone, rng),
				age = rng:NextNumber(0, lifetime), -- staggered so they don't all launch together
				lifetime = lifetime * rng:NextNumber(0.8, 1.2),
				rise = rise * rng:NextNumber(0.8, 1.2),
				drift = rng:NextNumber(2, 6),
			}
			table.insert(lanterns, l)
			table.insert(mine, l)
		end
		dirty = true
		return function()
			for _, l in mine do
				local i = table.find(lanterns, l)
				if i then
					table.remove(lanterns, i)
				end
				l.part:Destroy()
			end
			dirty = true
		end
	end)

	local function update(_t: number, dt: number)
		if dirty then
			table.clear(parts)
			for _, l in lanterns do
				table.insert(parts, l.part)
			end
			table.clear(cframes)
			dirty = false
		end
		if #lanterns == 0 then
			return
		end
		for i, l in lanterns do
			l.age += dt
			if l.age >= l.lifetime then
				l.age = 0
				l.origin = randomPointIn(l.zone, rng)
			end
			local offset, transparency = AmbienceMath.lanternLife(l.age, l.lifetime, l.rise, l.drift)
			cframes[i] = CFrame.new(l.origin + offset)
			l.part.Transparency = transparency
			l.light.Brightness = 0.8 * (1 - transparency)
		end
		Workspace:BulkMoveTo(parts, cframes, Enum.BulkMoveMode.FireCFrameChanged)
	end

	return { update = update, destroy = stopWatching }
end

return SkyLanterns
