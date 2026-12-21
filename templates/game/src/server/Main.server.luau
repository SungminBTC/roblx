-- Server entry point. Build the map from code so that deployed places are complete.

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Workspace = game:GetService("Workspace")

local Create = require(ReplicatedStorage:WaitForChild("Common"):WaitForChild("Create"))
local Config = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("Config"))

Create("SpawnLocation", Workspace, {
	Name = "Spawn",
	Anchored = true,
	Size = Vector3.new(100, 1, 100),
	Material = Enum.Material.Grass,
	Color = Color3.fromRGB(86, 150, 82),
})

print(string.format("[%s] Server ready", Config.GAME_TITLE))
