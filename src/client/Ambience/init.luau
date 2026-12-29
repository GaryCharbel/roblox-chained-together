--!strict
--[[
	Lobby ambience: purely visual, client-only motion (koi, birds, swaying lanterns, sky lanterns).
	Nothing here affects gameplay or replicates to other players. Each effect finds its places in the
	world through CollectionService tags placed in Studio, so new spots need no code changes:

	  KoiZone         invisible part on the water surface; attribute Count (default 6)
	  BirdOrbit       invisible part at the circle centre; attributes Count, Radius, Speed
	  Sway            any hanging BasePart; attribute SwayPivot = studs above its centre (default 1)
	  SkyLanternZone  invisible part over water; attributes Count, Lifetime, RiseSpeed
]]

local RunService = game:GetService("RunService")
local Workspace = game:GetService("Workspace")

local Koi = require(script.Koi)
local Birds = require(script.Birds)
local Sway = require(script.Sway)
local SkyLanterns = require(script.SkyLanterns)

local Ambience = {}

export type Effect = {
	update: (t: number, dt: number) -> (),
	destroy: () -> (),
}

local started = false

function Ambience.start()
	if started then
		return
	end
	started = true

	local folder = Instance.new("Folder")
	folder.Name = "ClientAmbience"
	folder.Parent = Workspace

	-- Each effect is started and updated in isolation: if one fails, it is switched off and
	-- reported once, and the others keep running.
	local constructors: { { name: string, make: () -> Effect } } = {
		{
			name = "Koi",
			make = function()
				return Koi.new(folder)
			end,
		},
		{
			name = "Birds",
			make = function()
				return Birds.new(folder)
			end,
		},
		{
			name = "Sway",
			make = function()
				return Sway.new()
			end,
		},
		{
			name = "SkyLanterns",
			make = function()
				return SkyLanterns.new(folder)
			end,
		},
	}
	local running: { { name: string, effect: Effect } } = {}
	for _, c in constructors do
		local ok, result = pcall(c.make)
		if ok then
			table.insert(running, { name = c.name, effect = result })
		else
			warn(`[Ambience] {c.name} could not start and is switched off: {result}`)
		end
	end

	local clock = 0
	RunService.RenderStepped:Connect(function(dt: number)
		clock += dt
		for i = #running, 1, -1 do
			local entry = running[i]
			-- The wrapper's return type gives pcall a slot for the error message.
			local ok, err = pcall(function(): string?
				entry.effect.update(clock, dt)
				return nil
			end)
			if not ok then
				warn(`[Ambience] {entry.name} failed and is switched off: {err}`)
				pcall(entry.effect.destroy)
				table.remove(running, i)
			end
		end
	end)
end

return Ambience
