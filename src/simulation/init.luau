--!strict
-- ReplicatedStorage/Simulation (ModuleScript)
-- The ONE entry point for all Server Authority gameplay. Started by its Client and Server child Scripts.
-- Mechanics do NOT go here: they go in the group modules listed in GROUPS.
-- Based on Roblox's Server Authority simulation template; changes: the GROUPS list, a 60 Hz step,
-- and a typed local for the new InputContext.

local Players = game:GetService("Players")
local RunService = game:GetService("RunService")

local CONTEXT_NAME = "GameplayContext"

-- Every group module, in the order they run each step. To add a group, add one require line.
local GROUPS: { any } = {
	-- Groups are added here as mechanics arrive (Chain, PlayerMovement, ...).
}

local module = {}

----------------------------------------------------------------------
-- Input: one shared InputContext per player, holding every group's actions.
-- Runs on the server, OUTSIDE the simulation.
----------------------------------------------------------------------
local function ensureInputContext(player: Player)
	local context = player:FindFirstChild(CONTEXT_NAME)
	local isNew = context == nil
	if context == nil then
		local created = Instance.new("InputContext")
		created.Name = CONTEXT_NAME
		context = created
	end
	assert(context ~= nil, "GameplayContext was not created")
	for _, group in GROUPS do
		for _, spec in group.Actions or {} do
			if context:FindFirstChild(spec.Name) == nil then
				local action = Instance.new("InputAction")
				action.Name = spec.Name
				action.Type = spec.Type
				for _, key in spec.Keys do
					local binding = Instance.new("InputBinding")
					binding.KeyCode = key
					binding.Parent = action
				end
				action.Parent = context
			end
		end
	end
	if isNew then
		context.Parent = player
	end
end

local function checkActionNames()
	local seen = {}
	for _, group in GROUPS do
		for _, spec in group.Actions or {} do
			assert(not seen[spec.Name], "Two groups declare the action " .. spec.Name .. ": names must be unique")
			assert(spec.Name ~= "JumpAction", "JumpAction is a built-in action name: pick another")
			seen[spec.Name] = true
		end
	end
end

----------------------------------------------------------------------
-- Simulation: runs on client and server, and again on every resimulation.
----------------------------------------------------------------------
function module.Simulate(deltaTime: number)
	for _, player in Players:GetPlayers() do -- every player, not only LocalPlayer
		local character = player.Character
		if character == nil then
			continue
		end
		local root = character:FindFirstChild("HumanoidRootPart") :: BasePart?
		local humanoid = character:FindFirstChildOfClass("Humanoid")
		local context = player:FindFirstChild(CONTEXT_NAME) :: InputContext?
		if root == nil or humanoid == nil or context == nil then
			continue -- not ready yet: skip, never wait
		end
		-- On the client, skip characters that are not predicted (usually other players).
		if RunService:GetPredictionStatus(root) == Enum.PredictionStatus.None then
			continue
		end
		for _, group in GROUPS do
			if group.SimulatePlayer then
				group.SimulatePlayer(player, humanoid, root, context, deltaTime)
			end
		end
	end
	for _, group in GROUPS do
		if group.Simulate then
			group.Simulate(deltaTime)
		end
	end
end

----------------------------------------------------------------------
-- Start: runs once on each side. NOT part of the simulation, so it has no restrictions.
----------------------------------------------------------------------
function module.Start()
	checkActionNames()
	for _, group in GROUPS do
		if group.Start then
			group.Start()
		end
	end
	if RunService:IsServer() then
		Players.PlayerAdded:Connect(ensureInputContext)
		for _, player in Players:GetPlayers() do -- players who joined before Start() ran
			ensureInputContext(player)
		end
	end
	-- 60 Hz: the chain is a fast mechanic and is steadier with smaller steps (measured in the chain spike).
	RunService:BindToSimulation(module.Simulate, Enum.StepFrequency.Hz60)
end

return module
