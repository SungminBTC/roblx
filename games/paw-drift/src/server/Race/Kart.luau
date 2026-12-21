--[[
	Kart
	Server-side wrapper around one kart model: who drives it, moving it, and seating
	characters. The driver's client owns the physics while racing.
]]

local Kart = {}
Kart.__index = Kart

-- Returns nil when the model is missing its Chassis or Seat.
function Kart.new(model)
	local chassis = model:FindFirstChild("Chassis")
	local seat = model:FindFirstChild("Seat")
	if not (chassis and chassis:IsA("BasePart") and seat and seat:IsA("VehicleSeat")) then
		return nil
	end
	-- Never show Roblox's built-in VehicleSeat speed bar next to our own HUD
	seat.HeadsUpDisplay = false
	return setmetatable({
		model = model,
		chassis = chassis,
		seat = seat,
		grid = chassis.CFrame,
		driver = nil,
	}, Kart)
end

-- SetNetworkOwner throws while an assembly is anchored or not in the world yet.
function Kart:_setNetworkOwner(player)
	pcall(function()
		self.chassis:SetNetworkOwner(player)
	end)
end

function Kart:setDriver(player)
	self.driver = player
	self.model:SetAttribute("DriverUserId", player and player.UserId or nil)
	self:_setNetworkOwner(player)
end

-- Takes ownership back for the move so the client cannot overwrite it.
function Kart:teleport(cframe)
	self:_setNetworkOwner(nil)
	self.model:PivotTo(cframe)
	self.chassis.AssemblyLinearVelocity = Vector3.zero
	self.chassis.AssemblyAngularVelocity = Vector3.zero
	if self.driver then
		self:_setNetworkOwner(self.driver)
	end
end

-- A seated character must not collide, or it would push the kart around.
local function disableCollisions(character)
	for _, part in ipairs(character:GetDescendants()) do
		if part:IsA("BasePart") then
			part.CanCollide = false
		end
	end
end

-- Seats the driver's character. Returns false when it is missing or dead.
function Kart:seatDriver()
	self.seat.HeadsUpDisplay = false
	local character = self.driver and self.driver.Character
	local humanoid = character and character:FindFirstChildOfClass("Humanoid")
	if not humanoid or humanoid.Health <= 0 then
		return false
	end
	if self.seat.Occupant ~= humanoid then
		character:PivotTo(self.seat.CFrame * CFrame.new(0, 2.5, 0))
		local root = character:FindFirstChild("HumanoidRootPart")
		if root and root:IsA("BasePart") then
			root.AssemblyLinearVelocity = Vector3.zero
			root.AssemblyAngularVelocity = Vector3.zero
		end
		pcall(function()
			self.seat:Sit(humanoid)
		end)
	end
	disableCollisions(character)
	return true
end

return Kart
