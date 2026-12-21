--[[
	KartBuilder
	Builds one kart per entry in TrackLayout.KARTS. Each kart is a single welded
	assembly driven by a LinearVelocity and an AngularVelocity on its chassis; the
	VehicleSeat's built-in drive is disabled.
]]

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Create = require(ReplicatedStorage:WaitForChild("Common"):WaitForChild("Create"))
local Layout = require(Shared:WaitForChild("TrackLayout"))
local Palette = require(script.Parent:WaitForChild("Palette"))
local PartFactory = require(script.Parent:WaitForChild("PartFactory"))

local COLORS = Palette.track
local REST_Y = Layout.KART_HEIGHT * 0.5 + 0.02

local KartBuilder = {}

-- Offsets are from the chassis centre: front is -Z, up is +Y.
local function buildBody(model, grid, accent)
	local function add(name, size, x, y, z, color, material, shape)
		PartFactory.part(model, name, size, grid * CFrame.new(x, y, z), color, {
			material = material,
			shape = shape,
			anchored = false,
			massless = true,
		})
	end
	local neon, rubber, cylinder = Enum.Material.Neon, Enum.Material.Rubber, Enum.PartType.Cylinder

	add("FrontBumper", Vector3.new(4.4, 0.55, 1.0), 0, -0.35, -4.15, COLORS.darkPart)
	add("RearBumper", Vector3.new(4.6, 0.6, 0.9), 0, -0.3, 4.1, COLORS.darkPart)
	add("SidePodL", Vector3.new(0.5, 0.55, 5.0), -2.45, -0.2, 0, accent)
	add("SidePodR", Vector3.new(0.5, 0.55, 5.0), 2.45, -0.2, 0, accent)

	add("WheelFL", Vector3.new(0.85, 2.3, 2.3), -2.55, 0.50, -2.55, COLORS.tire, rubber, cylinder)
	add("WheelFR", Vector3.new(0.85, 2.3, 2.3), 2.55, 0.50, -2.55, COLORS.tire, rubber, cylinder)
	add("WheelRL", Vector3.new(1.05, 2.7, 2.7), -2.65, 0.70, 2.55, COLORS.tire, rubber, cylinder)
	add("WheelRR", Vector3.new(1.05, 2.7, 2.7), 2.65, 0.70, 2.55, COLORS.tire, rubber, cylinder)

	add("SpoilerStrutL", Vector3.new(0.35, 1.0, 0.35), -1.7, 1.15, 3.45, COLORS.darkPart)
	add("SpoilerStrutR", Vector3.new(0.35, 1.0, 0.35), 1.7, 1.15, 3.45, COLORS.darkPart)
	add("SpoilerWing", Vector3.new(5.4, 0.28, 1.3), 0, 1.75, 3.55, accent)

	add("HeadlightL", Vector3.new(0.75, 0.45, 0.18), -1.5, -0.1, -4.03, COLORS.headlight, neon)
	add("HeadlightR", Vector3.new(0.75, 0.45, 0.18), 1.5, -0.1, -4.03, COLORS.headlight, neon)
	add("TaillightL", Vector3.new(0.75, 0.4, 0.18), -1.5, -0.05, 4.03, COLORS.taillight, neon)
	add("TaillightR", Vector3.new(0.75, 0.4, 0.18), 1.5, -0.05, 4.03, COLORS.taillight, neon)

	add("SeatBack", Vector3.new(2.6, 1.3, 0.4), 0, 1.7, 2.55, COLORS.seat)
end

local function buildSeat(model, grid)
	local seatCFrame = grid * CFrame.new(0, 1.0, 1.0)
	local seat = PartFactory.part(model, "Seat", Vector3.new(2.6, 0.7, 2.8), seatCFrame, COLORS.seat, {
		className = "VehicleSeat",
		anchored = false,
		massless = true,
	})
	seat.MaxSpeed = 0
	seat.Torque = 0
	seat.TurnSpeed = 0
end

local function buildDrive(chassis)
	local attachment = Create("Attachment", chassis, { Name = "DriveAttachment" })
	Create("LinearVelocity", chassis, {
		Name = "LinearVelocity",
		Attachment0 = attachment,
		VelocityConstraintMode = Enum.VelocityConstraintMode.Vector,
		RelativeTo = Enum.ActuatorRelativeTo.World,
		ForceLimitsEnabled = false,
		ReactionForceEnabled = false,
		VectorVelocity = Vector3.zero,
	})
	Create("AngularVelocity", chassis, {
		Name = "AngularVelocity",
		Attachment0 = attachment,
		RelativeTo = Enum.ActuatorRelativeTo.World,
		AngularVelocity = Vector3.zero,
		MaxTorque = 300000,
		ReactionTorqueEnabled = false,
	})
end

local function buildKart(parent, spec)
	local position = Vector3.new(spec.x, REST_Y, spec.z)
	local grid = CFrame.lookAt(position, position + Vector3.new(8, 0, 0))

	local model = Instance.new("Model")
	model.Name = spec.name
	local chassisSize = Vector3.new(4.8, Layout.KART_HEIGHT, 8.0)
	local chassis = PartFactory.part(model, "Chassis", chassisSize, grid, COLORS[spec.color], {
		anchored = false,
		collide = true,
	})
	-- Low friction: the constraints control all horizontal motion
	chassis.CustomPhysicalProperties = PhysicalProperties.new(0.7, 0.08, 0.0, 1, 0)

	buildBody(model, grid, COLORS.white)
	buildSeat(model, grid)
	for _, part in ipairs(model:GetChildren()) do
		if part ~= chassis then
			Create("WeldConstraint", part, { Part0 = chassis, Part1 = part })
		end
	end
	buildDrive(chassis)

	model.PrimaryPart = chassis
	model.Parent = parent
end

function KartBuilder.build()
	local folder = Instance.new("Folder")
	folder.Name = "Karts"
	for _, spec in ipairs(Layout.KARTS) do
		buildKart(folder, spec)
	end
	return folder
end

return KartBuilder
