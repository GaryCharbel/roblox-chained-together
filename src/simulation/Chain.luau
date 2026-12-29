--!strict
--[[
	ReplicatedStorage/Simulation/Chain (group module): the chain between players.

	Inside the simulation (Simulate): every linked pair of HumanoidRootParts gets the ChainSolver impulse,
	applied only to the roots this side predicts (on a client that is usually just its own player).

	Outside the simulation (Start, server only): pairing. Each root carries its partners' UserIds in the
	attributes listed in ChainLinks.Attributes (ChainLinkA/B/C), written by the server and replicated;
	the simulation and the visual renderer only read them.

	M1 pairing: everyone in the server is one party in join order, chained in the "line" formation.
	A solo player has no links.
]]

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local ChainLinks = require(ReplicatedStorage.Shared.Chain.ChainLinks)
local ChainSolver = require(ReplicatedStorage.Shared.Chain.ChainSolver)

local PARAMS = ChainSolver.DefaultParams
local FORMATION = "line"
local ATTRIBUTES = ChainLinks.Attributes

local group = {}

local function rootOf(player: Player): BasePart?
	local character = player.Character
	if character == nil then
		return nil
	end
	local root = character:FindFirstChild("HumanoidRootPart")
	return if root and root:IsA("BasePart") then root else nil
end

local function byUserId(a: Player, b: Player): boolean
	return a.UserId < b.UserId
end

----------------------------------------------------------------------
-- Simulation: runs on client and server, and again on every resimulation.
-- Reads only; writes nothing but impulses. Never yields.
----------------------------------------------------------------------
local function solvePair(rootA: BasePart, rootB: BasePart, deltaTime: number)
	local predictedA = RunService:GetPredictionStatus(rootA) ~= Enum.PredictionStatus.None
	local predictedB = RunService:GetPredictionStatus(rootB) ~= Enum.PredictionStatus.None
	if not predictedA and not predictedB then
		return
	end
	local massA, massB = rootA.AssemblyMass, rootB.AssemblyMass
	if not (massA > 0 and massB > 0) then
		return -- an assembly mid-rebuild: skip this step rather than error inside the simulation
	end
	local impulse = ChainSolver.impulse(
		rootA.Position,
		rootA.AssemblyLinearVelocity,
		massA,
		rootB.Position,
		rootB.AssemblyLinearVelocity,
		massB,
		PARAMS,
		deltaTime
	)
	if impulse == Vector3.zero then
		return
	end
	if predictedA then
		rootA:ApplyImpulse(impulse)
	end
	if predictedB then
		rootB:ApplyImpulse(-impulse)
	end
end

function group.Simulate(deltaTime: number)
	if deltaTime <= 0 then
		return
	end
	-- A fixed order (by UserId) so server and client apply impulses identically.
	local players = Players:GetPlayers()
	table.sort(players, byUserId)
	for _, player in players do
		local rootA = rootOf(player)
		if rootA == nil then
			continue
		end
		for _, name in ATTRIBUTES do
			local partnerId = rootA:GetAttribute(name)
			-- Each pair once: from the lower UserId (compared numerically; test players are negative).
			if type(partnerId) ~= "number" or partnerId <= player.UserId then
				continue
			end
			local partner = Players:GetPlayerByUserId(partnerId)
			local rootB = if partner then rootOf(partner) else nil
			if rootB then
				solvePair(rootA, rootB, deltaTime)
			end
		end
	end
end

----------------------------------------------------------------------
-- Server setup, OUTSIDE the simulation: who is chained to whom.
----------------------------------------------------------------------
local party: { Player } = {} -- join order

local function writeLinks(root: BasePart, partners: { number })
	for i, name in ATTRIBUTES do
		local value = partners[i] -- nil clears the attribute
		if root:GetAttribute(name) ~= value then
			root:SetAttribute(name, value)
		end
	end
end

local function relink()
	local members = {}
	for _, player in party do
		table.insert(members, player.UserId)
	end
	local links = ChainLinks.links(members, FORMATION)
	for _, player in party do
		local root = rootOf(player)
		if root then
			writeLinks(root, ChainLinks.partners(links, player.UserId))
		end
	end
end

local function join(player: Player)
	if table.find(party, player) then
		return
	end
	table.insert(party, player)
	player.CharacterAdded:Connect(function(character)
		-- Runs outside the simulation, so waiting for the root here is fine.
		if character:WaitForChild("HumanoidRootPart", 10) then
			relink()
		end
	end)
	relink()
end

local function leave(player: Player)
	local index = table.find(party, player)
	if index then
		table.remove(party, index)
		relink()
	end
end

function group.Start()
	local paramsProblem = ChainSolver.validate(PARAMS)
	assert(paramsProblem == nil, `Chain tuning is invalid: {paramsProblem}. Fix ChainSolver.DefaultParams.`)
	local formationProblem = ChainLinks.validate(FORMATION)
	assert(formationProblem == nil, `Chain formation is invalid: {formationProblem}. Fix FORMATION in Chain.`)
	if not RunService:IsServer() then
		return
	end
	Players.PlayerAdded:Connect(join)
	Players.PlayerRemoving:Connect(leave)
	for _, player in Players:GetPlayers() do -- players who joined before Start() ran
		join(player)
	end
end

return group
