--!strict
--[[
	ChainRenderer: draws each linked pair of players as a hanging chain of metal links.
	Client-only and purely visual: a small Verlet rope pinned to the two HumanoidRootParts each frame.
	It never affects gameplay (parts are anchored and collide, query and touch nothing); cosmetic chain
	skins will only ever change this file.

	Links come from the ChainLinkA/B/C attributes the server writes on each root (ChainLinks.Attributes).
	Each pair is drawn once, keyed by its lower UserId, and its parts go back to a pool when the link
	ends or either player's root is gone (left, respawning, or streamed out).
]]

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local Workspace = game:GetService("Workspace")

local ChainLinks = require(ReplicatedStorage.Shared.Chain.ChainLinks)
local ChainSolver = require(ReplicatedStorage.Shared.Chain.ChainSolver)

local SEGMENTS = 18
local GRAVITY = Vector3.new(0, -60, 0)
local ITERATIONS = 6
local DRAG = 0.98 -- share of velocity a point keeps each frame
local MAX_STEP = 1 / 30 -- keeps the rope stable through frame hitches
local HANG_OFFSET = Vector3.new(0, -0.6, 0) -- attach at the waist rather than the root's centre
local LINK_SIZE = Vector3.new(0.18, 0.45, 1)
-- The visual chain's full length matches the physical limit.
local CHAIN_LENGTH = ChainSolver.DefaultParams.MaxLength

type Visual = { points: { Vector3 }, previous: { Vector3 }, parts: { BasePart } }

local ChainRenderer = {}

local folder: Folder? = nil
local pool: { BasePart } = {}
local visuals: { [string]: Visual } = {}

local function rootOf(player: Player): BasePart?
	local character = player.Character
	if character == nil then
		return nil
	end
	local root = character:FindFirstChild("HumanoidRootPart")
	return if root and root:IsA("BasePart") then root else nil
end

local function newLinkPart(): BasePart
	local part = Instance.new("Part")
	part.Name = "ChainLink"
	part.Anchored = true
	part.CanCollide = false
	part.CanQuery = false
	part.CanTouch = false
	part.CastShadow = false
	part.Material = Enum.Material.Metal
	part.Color = Color3.fromRGB(90, 88, 94)
	part.Reflectance = 0.2
	part.Size = LINK_SIZE
	return part
end

local function takePart(): BasePart
	local part = table.remove(pool) or newLinkPart()
	part.Parent = folder
	return part
end

local function releaseVisual(v: Visual)
	for _, part in v.parts do
		part.Parent = nil
		table.insert(pool, part)
	end
	table.clear(v.parts)
end

local function resetPoints(v: Visual, a: Vector3, b: Vector3)
	for i = 0, SEGMENTS do
		local p = a:Lerp(b, i / SEGMENTS)
		v.points[i + 1] = p
		v.previous[i + 1] = p
	end
end

local function newVisual(a: Vector3, b: Vector3): Visual
	local v: Visual = { points = {}, previous = {}, parts = {} }
	resetPoints(v, a, b)
	for i = 1, SEGMENTS do
		v.parts[i] = takePart()
	end
	return v
end

local function step(v: Visual, a: Vector3, b: Vector3, dt: number)
	-- An end that jumped (respawn, teleport) would whip the rope across the map: start it fresh.
	if (v.points[1] - a).Magnitude > CHAIN_LENGTH or (v.points[SEGMENTS + 1] - b).Magnitude > CHAIN_LENGTH then
		resetPoints(v, a, b)
	end
	local h = math.min(dt, MAX_STEP)
	for i = 2, SEGMENTS do
		local p, prev = v.points[i], v.previous[i]
		v.previous[i] = p
		v.points[i] = p + (p - prev) * DRAG + GRAVITY * h * h
	end
	v.points[1], v.points[SEGMENTS + 1] = a, b
	-- Taut when the players are further apart than the chain; otherwise it sags.
	local segment = math.max((b - a).Magnitude, CHAIN_LENGTH) / SEGMENTS
	for _ = 1, ITERATIONS do
		for i = 1, SEGMENTS do
			local p, q = v.points[i], v.points[i + 1]
			local delta = q - p
			local d = delta.Magnitude
			if d > 0 then
				local correction = delta * ((d - segment) / d) * 0.5
				if i > 1 then
					v.points[i] = p + correction
				end
				if i < SEGMENTS then
					v.points[i + 1] = q - correction
				end
			end
		end
		v.points[1], v.points[SEGMENTS + 1] = a, b
	end
	for i = 1, SEGMENTS do
		local p, q = v.points[i], v.points[i + 1]
		local length = math.max((q - p).Magnitude, 0.05)
		local part = v.parts[i]
		part.Size = Vector3.new(LINK_SIZE.X, LINK_SIZE.Y, length + 0.2)
		-- Alternate links turn a quarter so the chain reads as interlocking.
		part.CFrame = CFrame.lookAt((p + q) / 2, q) * CFrame.Angles(0, 0, (i % 2) * math.pi / 2)
	end
end

local function render(dt: number)
	local seen: { [string]: boolean } = {}
	for _, player in Players:GetPlayers() do
		local rootA = rootOf(player)
		if rootA == nil then
			continue
		end
		for _, name in ChainLinks.Attributes do
			local partnerId = rootA:GetAttribute(name)
			if type(partnerId) ~= "number" or partnerId <= player.UserId then
				continue
			end
			local partner = Players:GetPlayerByUserId(partnerId)
			local rootB = if partner then rootOf(partner) else nil
			if rootB == nil then
				continue
			end
			local key = `{player.UserId}:{partnerId}`
			seen[key] = true
			local a = rootA.Position + HANG_OFFSET
			local b = rootB.Position + HANG_OFFSET
			local v = visuals[key]
			if v == nil then
				v = newVisual(a, b)
				visuals[key] = v
			end
			step(v, a, b, dt)
		end
	end
	for key, v in visuals do
		if not seen[key] then
			releaseVisual(v)
			visuals[key] = nil
		end
	end
end

-- Starts drawing chains. Call once from the climb client.
function ChainRenderer.start()
	assert(folder == nil, "ChainRenderer.start was called twice; call it once from the climb client")
	local created = Instance.new("Folder")
	created.Name = "ChainVisuals"
	created.Parent = Workspace
	folder = created
	RunService.PreRender:Connect(render)
end

return ChainRenderer
