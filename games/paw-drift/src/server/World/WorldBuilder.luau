--[[
	WorldBuilder
	Generates the whole map from code when the server starts, so a place file built
	from this repository is complete. Safe to run again: earlier output is replaced.
]]

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local ServerStorage = game:GetService("ServerStorage")
local Workspace = game:GetService("Workspace")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Config = require(Shared:WaitForChild("Config"))
local Layout = require(Shared:WaitForChild("TrackLayout"))
local TrackSpline = require(Shared:WaitForChild("TrackSpline"))
local KartBuilder = require(script.Parent:WaitForChild("KartBuilder"))
local LightingBuilder = require(script.Parent:WaitForChild("LightingBuilder"))
local MascotBuilder = require(script.Parent:WaitForChild("MascotBuilder"))
local SceneryBuilder = require(script.Parent:WaitForChild("SceneryBuilder"))
local TrackBuilder = require(script.Parent:WaitForChild("TrackBuilder"))

-- Includes the parts of Studio's Baseplate template, in case the code is synced into one.
local REPLACED = { "KartTrack", "Karts", "Mascots", "Scenery", "Baseplate", "SpawnLocation" }

local WorldBuilder = {}

-- Drop-in spot for Toolbox/custom models (see docs/toolbox-swap-guide.md).
local function ensureCustomAssets()
	if ServerStorage:FindFirstChild("CustomAssets") == nil then
		local folder = Instance.new("Folder")
		folder.Name = "CustomAssets"
		folder.Parent = ServerStorage
	end
end

-- Returns the track model and the folder of karts.
function WorldBuilder.build()
	ensureCustomAssets()
	for _, name in ipairs(REPLACED) do
		local existing = Workspace:FindFirstChild(name)
		if existing then
			existing:Destroy()
		end
	end

	local spline = TrackSpline.new(Layout.CONTROL_POINTS, Layout.SAMPLES_PER_SEGMENT)
	local track = TrackBuilder.build(spline)
	local karts = KartBuilder.build()
	track.Parent = Workspace
	karts.Parent = Workspace
	if Config.ENABLE_MASCOTS then
		MascotBuilder.build(spline).Parent = Workspace
	end
	if Config.ENABLE_SCENERY then
		SceneryBuilder.build(spline).Parent = Workspace
	end
	LightingBuilder.apply()
	return track, karts
end

return WorldBuilder
