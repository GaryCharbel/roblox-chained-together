--!strict
-- Hanging parts tagged Sway (attribute SwayPivot = studs above their centre, default 1) swing gently.
-- Only the local copy moves; parts that stream out are dropped and picked up again when they return.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Workspace = game:GetService("Workspace")

local AmbienceMath = require(ReplicatedStorage.Shared.Ambience.AmbienceMath)
local Attr = require(script.Parent.Attr)
local Tagged = require(script.Parent.Tagged)

type Swinger = {
	part: BasePart,
	pivot: CFrame,
	offset: CFrame,
	phase: number,
	amplitude: number,
	frequency: number,
}

local Sway = {}

function Sway.new()
	local rng = Random.new()
	local swingers: { Swinger } = {}
	local parts: { BasePart } = {}
	local cframes: { CFrame } = {}
	local dirty = true

	local stopWatching = Tagged.watch("Sway", function(inst)
		if not Attr.expectPart(inst, "Sway") then
			return nil
		end
		local part = inst :: BasePart
		local height = Attr.number(part, "SwayPivot", 1, 0, 50)
		-- pivot straight above the centre in world space, whatever the part's tilt
		local pivot = CFrame.new(part.Position + Vector3.yAxis * height) * part.CFrame.Rotation
		local s: Swinger = {
			part = part,
			pivot = pivot,
			offset = pivot:Inverse() * part.CFrame,
			phase = rng:NextNumber(0, math.pi * 2),
			amplitude = rng:NextNumber(0.05, 0.11),
			frequency = rng:NextNumber(0.25, 0.45),
		}
		table.insert(swingers, s)
		dirty = true
		return function()
			local i = table.find(swingers, s)
			if i then
				table.remove(swingers, i)
			end
			-- if only the tag was removed, put the part back where it hangs at rest
			if s.part.Parent then
				s.part.CFrame = s.pivot * s.offset
			end
			dirty = true
		end
	end)

	local function update(t: number, _dt: number)
		if dirty then
			table.clear(parts)
			for _, s in swingers do
				table.insert(parts, s.part)
			end
			table.clear(cframes)
			dirty = false
		end
		if #swingers == 0 then
			return
		end
		for i, s in swingers do
			local a = AmbienceMath.swayAngle(t, s.phase, s.amplitude, s.frequency)
			local b = AmbienceMath.swayAngle(t, s.phase * 1.7, s.amplitude * 0.6, s.frequency * 0.8)
			cframes[i] = s.pivot * CFrame.Angles(b, 0, a) * s.offset
		end
		Workspace:BulkMoveTo(parts, cframes, Enum.BulkMoveMode.FireCFrameChanged)
	end

	return { update = update, destroy = stopWatching }
end

return Sway
