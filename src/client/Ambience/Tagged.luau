--!strict
--[[
	Tracks every instance with a CollectionService tag, including ones that stream in later
	and ones that stream out. Calls onAdded(instance) once per arrival and the cleanup function
	it returns when the instance leaves (untagged, destroyed or streamed out).
]]
local CollectionService = game:GetService("CollectionService")

local Tagged = {}

function Tagged.watch(tag: string, onAdded: (Instance) -> (() -> ())?): () -> ()
	local cleanups: { [Instance]: () -> () } = {}

	local function add(inst: Instance)
		if cleanups[inst] then
			return
		end
		local cleanup = onAdded(inst)
		cleanups[inst] = cleanup or function() end
	end
	local function remove(inst: Instance)
		local cleanup = cleanups[inst]
		if cleanup then
			cleanups[inst] = nil
			cleanup()
		end
	end

	local addedConn = CollectionService:GetInstanceAddedSignal(tag):Connect(add)
	local removedConn = CollectionService:GetInstanceRemovedSignal(tag):Connect(remove)
	for _, inst in CollectionService:GetTagged(tag) do
		add(inst)
	end

	return function()
		addedConn:Disconnect()
		removedConn:Disconnect()
		for inst in cleanups do
			remove(inst)
		end
	end
end

return Tagged
