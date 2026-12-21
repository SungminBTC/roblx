-- ChaseCamera: follows the direction of travel and widens the view during boosts.

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Workspace = game:GetService("Workspace")

local MathUtil = require(ReplicatedStorage:WaitForChild("Common"):WaitForChild("MathUtil"))
local Config = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("Config"))

local LOOK_AHEAD = 12 -- studs
local BOOST_FOV_GAIN = 34 -- degrees per unit of boost power above 1
local FOV_RATE = 9

local ChaseCamera = {}
ChaseCamera.__index = ChaseCamera

function ChaseCamera.new()
	return setmetatable({ yaw = 0, fov = Config.BASE_FOV }, ChaseCamera)
end

function ChaseCamera:snap(theta)
	self.yaw = theta
end

-- Returns control to the default Roblox camera.
function ChaseCamera:release()
	local camera = Workspace.CurrentCamera
	if camera and camera.CameraType == Enum.CameraType.Scriptable then
		camera.CameraType = Enum.CameraType.Custom
		camera.FieldOfView = Config.BASE_FOV
	end
	self.fov = Config.BASE_FOV
end

function ChaseCamera:update(drive, chassis, dt)
	local camera = Workspace.CurrentCamera
	if camera == nil then
		return
	end
	camera.CameraType = Enum.CameraType.Scriptable

	self.yaw += MathUtil.wrapAngle(drive.travelTheta - self.yaw) * (1 - math.exp(-Config.CAMERA_YAW_RATE * dt))
	local forward = Vector3.new(math.sin(self.yaw), 0, -math.cos(self.yaw))
	local position = chassis.Position
	camera.CFrame = CFrame.lookAt(
		position - forward * Config.CAMERA_DISTANCE + Vector3.new(0, Config.CAMERA_HEIGHT, 0),
		position + forward * LOOK_AHEAD + Vector3.new(0, Config.CAMERA_LOOK_HEIGHT, 0)
	)

	local targetFov = Config.BASE_FOV
	if drive.boostTimer > 0 then
		targetFov += (drive.boostPower - 1) * BOOST_FOV_GAIN
	end
	self.fov += (targetFov - self.fov) * (1 - math.exp(-FOV_RATE * dt))
	camera.FieldOfView = self.fov
end

return ChaseCamera
