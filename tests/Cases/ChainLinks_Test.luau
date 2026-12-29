-- Tests for ReplicatedStorage.Shared.Chain.ChainLinks, written against its documented contract.
return function(t)
	local ChainLinks = require(game:GetService("ReplicatedStorage").Shared.Chain.ChainLinks)
	local expect = t.expect

	-- Line: each member chained to the next, in party order.
	t.test("line links each member to the next", function()
		expect.deepEqual(ChainLinks.links({ 11, 22, 33, 44 }, "line"), {
			{ a = 11, b = 22 },
			{ a = 22, b = 33 },
			{ a = 33, b = 44 },
		})
	end)

	-- Hub: every member chained to the first.
	t.test("hub links every member to the first", function()
		expect.deepEqual(ChainLinks.links({ 11, 22, 33, 44 }, "hub"), {
			{ a = 11, b = 22 },
			{ a = 11, b = 33 },
			{ a = 11, b = 44 },
		})
	end)

	-- Two members make one link in either formation.
	t.test("two members make a single link", function()
		expect.deepEqual(ChainLinks.links({ 5, 9 }, "line"), { { a = 5, b = 9 } })
		expect.deepEqual(ChainLinks.links({ 5, 9 }, "hub"), { { a = 5, b = 9 } })
	end)

	-- Nobody to chain to: no links.
	t.test("zero or one member gives no links", function()
		expect.deepEqual(ChainLinks.links({}, "line"), {})
		expect.deepEqual(ChainLinks.links({ 7 }, "line"), {})
		expect.deepEqual(ChainLinks.links({ 7 }, "hub"), {})
	end)

	-- Party order is kept as given, including negative (Studio test) ids.
	t.test("keeps party order with negative ids", function()
		expect.deepEqual(ChainLinks.links({ -1, -3, -2 }, "line"), {
			{ a = -1, b = -3 },
			{ a = -3, b = -2 },
		})
	end)

	-- Only the first four members are used.
	t.test("a fifth member is ignored", function()
		local line = ChainLinks.links({ 1, 2, 3, 4, 5 }, "line")
		expect.equal(#line, 3)
		expect.deepEqual(line[3], { a = 3, b = 4 })
		local hub = ChainLinks.links({ 1, 2, 3, 4, 5 }, "hub")
		expect.equal(#hub, 3)
		expect.deepEqual(ChainLinks.partners(hub, 5), {})
	end)

	-- A repeated id is ignored rather than chained to itself.
	t.test("repeated ids are ignored", function()
		expect.deepEqual(ChainLinks.links({ 1, 1, 2 }, "line"), { { a = 1, b = 2 } })
	end)

	-- An unknown formation produces no links, and validate explains it.
	t.test("unknown formation gives no links and a validate message", function()
		expect.deepEqual(ChainLinks.links({ 1, 2, 3 }, "circle"), {})
		expect.truthy(ChainLinks.validate("circle") ~= nil)
	end)

	-- Flexible is planned, not available: validate rejects it with a message, links doesn't fall back.
	t.test("flexible is rejected by validate, not silently replaced", function()
		local message = ChainLinks.validate("flexible")
		expect.truthy(type(message) == "string" and string.find(message, "flexible", 1, true) ~= nil)
		expect.deepEqual(ChainLinks.links({ 1, 2, 3 }, "flexible"), {})
	end)

	-- The available formations pass validation.
	t.test("validate accepts line and hub", function()
		expect.equal(ChainLinks.validate("line"), nil)
		expect.equal(ChainLinks.validate("hub"), nil)
	end)

	-- Partners lists everyone a member is chained to.
	t.test("partners lists a member's links", function()
		local line = ChainLinks.links({ 1, 2, 3, 4 }, "line")
		expect.deepEqual(ChainLinks.partners(line, 1), { 2 })
		expect.deepEqual(ChainLinks.partners(line, 2), { 1, 3 })
		local hub = ChainLinks.links({ 1, 2, 3, 4 }, "hub")
		expect.deepEqual(ChainLinks.partners(hub, 1), { 2, 3, 4 })
		expect.deepEqual(ChainLinks.partners(hub, 4), { 1 })
	end)

	-- Every member's links fit in the attributes the server writes.
	t.test("no member has more links than link attributes", function()
		for _, formation in { "line", "hub" } do
			local links = ChainLinks.links({ 1, 2, 3, 4 }, formation)
			for _, id in { 1, 2, 3, 4 } do
				expect.truthy(#ChainLinks.partners(links, id) <= #ChainLinks.Attributes)
			end
		end
	end)
end
