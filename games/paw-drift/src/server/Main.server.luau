-- Server entry point: build the map, then run races on it.

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Config = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("Config"))
local WorldBuilder = require(script.Parent:WaitForChild("World"):WaitForChild("WorldBuilder"))
local RaceService = require(script.Parent:WaitForChild("Race"):WaitForChild("RaceService"))

local track, karts = WorldBuilder.build()
RaceService.start(track, karts)

print(string.format("[%s] Server ready with %d karts", Config.GAME_TITLE, #karts:GetChildren()))
