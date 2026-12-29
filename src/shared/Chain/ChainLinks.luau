--!strict
--[[
	Chain links: which members of a party are chained to which, for a given formation.
	Pure and formation-agnostic: the chain solver only ever sees the resulting list of pairs, so a new
	formation is one function in FORMATIONS and nothing else changes.

	Members are ids (numbers, e.g. UserIds; Studio test players have negative ids) in party order.
	At most MaxMembers are used; extra members are ignored, and repeated ids after the first are ignored.

	Formations:
	  "line"  each member to the next: 1-2, 2-3, 3-4
	  "hub"   every member to the first: 1-2, 1-3, 1-4
	"flexible" (players choose their own links) is planned after M1 and is not available yet:
	validate() rejects it with a message rather than quietly using another formation.

	Also holds the attribute names the server writes on each HumanoidRootPart (one partner id per
	attribute), shared by the simulation and the visual renderer.
]]

local ChainLinks = {}

export type Link = { a: number, b: number }

ChainLinks.MaxMembers = 4

-- A member's links, one partner id per attribute on its HumanoidRootPart. In line and hub with
-- MaxMembers players, a member has at most MaxMembers - 1 links.
ChainLinks.Attributes = table.freeze({ "ChainLinkA", "ChainLinkB", "ChainLinkC" })

local FORMATIONS: { [string]: (members: { number }) -> { Link } } = {
	line = function(members)
		local links = {}
		for i = 1, #members - 1 do
			table.insert(links, { a = members[i], b = members[i + 1] })
		end
		return links
	end,
	hub = function(members)
		local links = {}
		for i = 2, #members do
			table.insert(links, { a = members[1], b = members[i] })
		end
		return links
	end,
}

local PLANNED: { [string]: string } = {
	flexible = "The flexible formation is not available yet (planned after M1); use line or hub",
}

-- Returns nil when the formation can be used, or a message saying why not and what to use instead.
function ChainLinks.validate(formation: string): string?
	if FORMATIONS[formation] then
		return nil
	end
	local planned = PLANNED[formation]
	if planned then
		return planned
	end
	return `Unknown chain formation "{formation}"; use line or hub`
end

-- Linked pairs for the members in this formation. Each pair appears once, as { a = earlier member,
-- b = later member } in party order. Fewer than 2 members, or a formation validate() rejects, gives {}.
function ChainLinks.links(members: { number }, formation: string): { Link }
	local build = FORMATIONS[formation]
	if build == nil then
		return {}
	end
	local used: { number } = {}
	local seen: { [number]: boolean } = {}
	for _, id in members do
		if #used >= ChainLinks.MaxMembers then
			break
		end
		if not seen[id] then
			seen[id] = true
			table.insert(used, id)
		end
	end
	if #used < 2 then
		return {}
	end
	return build(used)
end

-- Partner ids of one member in a link list, in link order (empty when it has none).
function ChainLinks.partners(links: { Link }, member: number): { number }
	local result = {}
	for _, link in links do
		if link.a == member then
			table.insert(result, link.b)
		elseif link.b == member then
			table.insert(result, link.a)
		end
	end
	return result
end

return table.freeze(ChainLinks)
