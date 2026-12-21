--[[
	KartController
	Connects the DriveModel to the kart the local player is sitting in. The server
	hands this client network ownership of the kart, so velocities set here replicate
	to everyone.

	`onAligned(theta)` is called whenever the kart changes or is teleported.
]]

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local MathUtil = require(ReplicatedStorage:WaitForChild("Common"):WaitForChild("MathUtil"))
local Config = require(Shared:WaitForChild("Config"))
local DriveModel = require(Shared:WaitForChild("DriveModel"))

local player = Players.LocalPlayer

local YAW_GAIN = 18 -- proportional correction towards the modelled heading
local YAW_CORRECTION_LIMIT = 12 -- rad/s
local YAW_RATE_LIMIT = 30 -- rad/s

local KartController = {}
KartController.__index = KartController

local function headingOf(chassis)
	local look = chassis.CFrame.LookVector
	return math.atan2(look.X, -look.Z)
end

local function seatedChassis()
	local character = player.Character
	local humanoid = character and character:FindFirstChildOfClass("Humanoid")
	local seat = humanoid and humanoid.SeatPart
	if not (seat and seat:IsA("VehicleSeat") and seat.Parent) then
		return nil, nil
	end
	local chassis = seat.Parent:FindFirstChild("Chassis")
	if
		chassis
		and chassis:IsA("BasePart")
		and chassis:FindFirstChild("LinearVelocity")
		and chassis:FindFirstChild("AngularVelocity")
	then
		return seat, chassis
	end
	return seat, nil
end

function KartController.new(onEvent, onAligned)
	local self = setmetatable({
		drive = nil, -- DriveModel state while driving
		chassis = nil,
		onEvent = onEvent,
		onAligned = onAligned,
	}, KartController)

	local function bindCharacter(character)
		local humanoid = character:WaitForChild("Humanoid")
		humanoid.Seated:Connect(function()
			self:refresh()
			task.defer(function()
				self:refresh() -- SeatPart can update just after the signal
			end)
		end)
		self:refresh()
	end
	player.CharacterAdded:Connect(bindCharacter)
	player.CharacterRemoving:Connect(function()
		self:_leave()
	end)
	if player.Character then
		task.spawn(bindCharacter, player.Character)
	end
	return self
end

function KartController:_leave()
	if self.chassis then
		self.linear.VectorVelocity = Vector3.zero
		self.angular.AngularVelocity = Vector3.zero
	end
	self.drive = nil
	self.chassis = nil
end

-- Starts or stops driving to match where the player is sitting.
function KartController:refresh()
	local seat, chassis = seatedChassis()
	-- Second line of defence against Roblox's built-in VehicleSeat speed bar
	if seat then
		seat.HeadsUpDisplay = false
	end
	if chassis == self.chassis then
		return
	end
	self:_leave()
	if chassis then
		local theta = headingOf(chassis)
		self.chassis = chassis
		self.linear = chassis:FindFirstChild("LinearVelocity")
		self.angular = chassis:FindFirstChild("AngularVelocity")
		self.drive = DriveModel.new(theta)
		self.onAligned(theta)
	end
end

-- Call after the server teleports the kart. `fullReset` also clears stored N2O.
function KartController:onTeleported(fullReset)
	if self.drive then
		local theta = headingOf(self.chassis)
		DriveModel.reset(self.drive, theta, fullReset)
		self.onAligned(theta)
	end
end

function KartController:boost(power, duration)
	if self.drive then
		DriveModel.applyBoost(self.drive, power, duration)
	end
end

function KartController:step(input, dt)
	local drive, chassis = self.drive, self.chassis
	local yawRate = DriveModel.step(drive, input, dt, Config, self.onEvent)

	-- Feed-forward plus correction keeps the body on the modelled heading without lag
	local yawError = MathUtil.wrapAngle(drive.theta - headingOf(chassis))
	local correction = math.clamp(yawError * YAW_GAIN, -YAW_CORRECTION_LIMIT, YAW_CORRECTION_LIMIT)
	local command = math.clamp(yawRate + correction, -YAW_RATE_LIMIT, YAW_RATE_LIMIT)
	self.angular.AngularVelocity = Vector3.new(0, -command, 0)

	-- Constant downforce replaces gravity, so karts never flip or take off
	local x, z = DriveModel.direction(drive)
	self.linear.VectorVelocity = Vector3.new(x * drive.speed, -Config.DOWNFORCE, z * drive.speed)

	local velocity = chassis.AssemblyLinearVelocity
	local event = DriveModel.absorbImpact(drive, velocity.X * x + velocity.Z * z, os.clock(), Config)
	if event then
		self.onEvent(event)
	end
end

return KartController
