--!strict
--[[
	Reads designer-set attributes safely. A missing value uses the default; a wrong type or an
	out-of-range value is replaced and reported once in the output, naming the instance, so a typo
	in Studio never breaks the effect.
]]
local Attr = {}

local warned: { [string]: boolean } = {}

function Attr.warnOnce(key: string, message: string)
	if not warned[key] then
		warned[key] = true
		warn(message)
	end
end

-- A number attribute clamped to [min, max]; integer = true floors it.
function Attr.number(inst: Instance, name: string, default: number, min: number, max: number, integer: boolean?): number
	local raw = inst:GetAttribute(name)
	local value = default
	if raw ~= nil then
		if typeof(raw) == "number" and raw == raw then
			value = raw
		else
			Attr.warnOnce(
				inst:GetFullName() .. "." .. name,
				`[Ambience] {inst:GetFullName()}: attribute {name} should be a number but is {typeof(raw)} "{tostring(
					raw
				)}". Using {default}. Fix it in the Properties panel.`
			)
		end
	end
	local clamped = math.clamp(value, min, max)
	if clamped ~= value then
		Attr.warnOnce(
			inst:GetFullName() .. "." .. name .. ".range",
			`[Ambience] {inst:GetFullName()}: attribute {name} = {value} is outside {min} to {max}. Using {clamped}.`
		)
	end
	if integer then
		clamped = math.floor(clamped)
	end
	return clamped
end

-- Reports a tag placed on something that is not a BasePart (for example a Model).
function Attr.expectPart(inst: Instance, tag: string): boolean
	if inst:IsA("BasePart") then
		return true
	end
	Attr.warnOnce(
		inst:GetFullName() .. ".tag." .. tag,
		`[Ambience] {inst:GetFullName()} has the {tag} tag but is a {inst.ClassName}. Put the tag on a Part instead.`
	)
	return false
end

return Attr
