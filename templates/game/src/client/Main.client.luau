-- Client entry point: input, UI and camera start here.

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Config = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("Config"))

print(string.format("[%s] Client ready", Config.GAME_TITLE))
