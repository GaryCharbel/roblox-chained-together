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

	local effects: { Effect } = {
		Koi.new(folder),
		Birds.new(folder),
		Sway.new(),
		SkyLanterns.new(folder),
	}

	local clock = 0
	RunService.RenderStepped:Connect(function(dt: number)
		clock += dt
		for _, effect in effects do
			effect.update(clock, dt)
		end
	end)
end

return Ambience
