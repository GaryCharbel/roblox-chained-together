--!strict
-- Hanging parts tagged Sway (attribute SwayPivot = studs above their centre, default 1) swing gently.
-- Only the local copy moves; parts that stream out are dropped and picked up again when they return.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Workspace = game:GetService("Workspace")

local AmbienceMath = require(ReplicatedStorage.Shared.Ambience.AmbienceMath)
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
		if not inst:IsA("BasePart") then
			return nil
		end
		local height = (inst:GetAttribute("SwayPivot") :: number?) or 1
		local pivot = inst.CFrame * CFrame.new(0, height, 0)
		local s: Swinger = {
			part = inst,
			pivot = pivot,
			offset = pivot:Inverse() * inst.CFrame,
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
