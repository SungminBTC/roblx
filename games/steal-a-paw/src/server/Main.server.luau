-- Server entry point: build the world, start the services and route actions.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Config = require(Shared:WaitForChild("Config"))
local Remotes = ReplicatedStorage:WaitForChild("Remotes")
local ActionEvent = Remotes:WaitForChild("Action")

local Server = script.Parent
local WorldBuilder = require(Server:WaitForChild("WorldBuilder"))
local BaseService = require(Server:WaitForChild("BaseService"))
local BeltService = require(Server:WaitForChild("BeltService"))
local StealService = require(Server:WaitForChild("StealService"))
local RivalBotService = require(Server:WaitForChild("RivalBotService"))
local MonetizationService = require(Server:WaitForChild("MonetizationService"))

local world = WorldBuilder.build()
MonetizationService.init(world)
BaseService.init(world)
BeltService.init(world)
StealService.init(world)
RivalBotService.init(world)

Players.PlayerAdded:Connect(function(player)
	BaseService.onPlayerAdded(player)
end)
for _, player in ipairs(Players:GetPlayers()) do
	BaseService.onPlayerAdded(player)
end
Players.PlayerRemoving:Connect(function(player)
	BaseService.onPlayerRemoving(player)
end)

ActionEvent.OnServerEvent:Connect(function(player, action)
	if action == "slap" then
		StealService.slap(player)
	elseif action == "lock" then
		BaseService.tryLock(player)
	elseif action == "rebirth" then
		BaseService.tryRebirth(player)
	end
end)

local MAX_STEP = 0.25 -- keeps the tally stable through a server hitch
RunService.Heartbeat:Connect(function(dt)
	dt = math.min(math.max(dt, 0), MAX_STEP)
	BaseService.update(dt)
	BeltService.update(dt)
	RivalBotService.update(dt)
end)

print(string.format("[%s] Server ready with %d bases", Config.GAME_TITLE, Config.BASE_COUNT))
