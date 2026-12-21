--[[
	KartBuilder
	Builds one kart per entry in TrackLayout.KARTS. Each kart is a single welded
	assembly driven by a LinearVelocity and an AngularVelocity on its chassis; the
	VehicleSeat's built-in drive and its "Speed" bar are switched off.

	Custom asset hook: if ServerStorage.CustomAssets has a Model named after the
	kart (Kart_Blue, Kart_Red), that model is used instead of the procedural body.
	It must contain a BasePart named "Chassis" and a VehicleSeat named "Seat".
	See docs/toolbox-swap-guide.md.
]]

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local ServerStorage = game:GetService("ServerStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Create = require(ReplicatedStorage:WaitForChild("Common"):WaitForChild("Create"))
local Layout = require(Shared:WaitForChild("TrackLayout"))
local Palette = require(script.Parent:WaitForChild("Palette"))
local PartFactory = require(script.Parent:WaitForChild("PartFactory"))

local COLORS = Palette.track
local REST_Y = Layout.KART_HEIGHT * 0.5 + 0.02

local KartBuilder = {}

local function findDescendant(root, name)
	for _, d in ipairs(root:GetDescendants()) do
		if d.Name == name then
			return d
		end
	end
	return nil
end

-- Offsets are from the chassis centre: front is -Z, up is +Y.
local function buildBody(model, grid, accent)
	local function add(name, size, x, y, z, color, material, shape, rotation)
		local cframe = grid * CFrame.new(x, y, z)
		if rotation then
			cframe = cframe * rotation
		end
		PartFactory.part(model, name, size, cframe, color, {
			material = material,
			shape = shape,
			anchored = false,
			massless = true,
		})
	end
	local neon, rubber, cylinder = Enum.Material.Neon, Enum.Material.Rubber, Enum.PartType.Cylinder
	local metal, dark = Enum.Material.Metal, Enum.Material.SmoothPlastic
	local HUB_ALONG_Z = CFrame.Angles(0, math.rad(90), 0)

	-- Front end: splitter, bumper, intake
	add("FrontSplitter", Vector3.new(5.5, 0.18, 1.3), 0, -0.58, -4.35, COLORS.darkPart, dark)
	add("FrontBumper", Vector3.new(4.4, 0.55, 1.0), 0, -0.35, -4.15, COLORS.darkPart, dark)
	add("FrontIntake", Vector3.new(2.3, 0.28, 0.22), 0, -0.12, -4.58, COLORS.white, dark)
	add("RearBumper", Vector3.new(4.6, 0.6, 0.9), 0, -0.3, 4.1, COLORS.darkPart, dark)
	add("RearDiffuser", Vector3.new(4.9, 0.5, 0.9), 0, -0.48, 4.02, COLORS.darkPart, dark)
	for i = -1, 1 do
		add(
			string.format("DiffuserFin%d", i + 2),
			Vector3.new(0.14, 0.42, 0.95),
			i * 1.2,
			-0.55,
			4.12,
			COLORS.black,
			dark
		)
	end

	-- Side pods with trim strips
	add("SidePodL", Vector3.new(0.5, 0.55, 5.0), -2.45, -0.2, 0, accent, dark)
	add("SidePodR", Vector3.new(0.5, 0.55, 5.0), 2.45, -0.2, 0, accent, dark)
	add("SideTrimL", Vector3.new(0.3, 0.2, 4.2), -2.72, -0.42, 0, COLORS.hub, dark)
	add("SideTrimR", Vector3.new(0.3, 0.2, 4.2), 2.72, -0.42, 0, COLORS.hub, dark)

	-- Wheels (cylinder axis along X), with hub caps on the outer faces
	add("WheelFL", Vector3.new(0.85, 2.3, 2.3), -2.55, 0.50, -2.55, COLORS.tire, rubber, cylinder)
	add("WheelFR", Vector3.new(0.85, 2.3, 2.3), 2.55, 0.50, -2.55, COLORS.tire, rubber, cylinder)
	add("WheelRL", Vector3.new(1.05, 2.7, 2.7), -2.65, 0.70, 2.55, COLORS.tire, rubber, cylinder)
	add("WheelRR", Vector3.new(1.05, 2.7, 2.7), 2.65, 0.70, 2.55, COLORS.tire, rubber, cylinder)
	add("HubFL", Vector3.new(0.12, 1.05, 1.05), -3.0, 0.50, -2.55, COLORS.rim, metal, cylinder)
	add("HubFR", Vector3.new(0.12, 1.05, 1.05), 3.0, 0.50, -2.55, COLORS.rim, metal, cylinder)
	add("HubRL", Vector3.new(0.12, 1.35, 1.35), -3.2, 0.70, 2.55, COLORS.rim, metal, cylinder)
	add("HubRR", Vector3.new(0.12, 1.35, 1.35), 3.2, 0.70, 2.55, COLORS.rim, metal, cylinder)

	-- Rear wing with end plates, twin exhausts and an antenna
	add("SpoilerStrutL", Vector3.new(0.35, 1.0, 0.35), -1.7, 1.15, 3.45, COLORS.darkPart, dark)
	add("SpoilerStrutR", Vector3.new(0.35, 1.0, 0.35), 1.7, 1.15, 3.45, COLORS.darkPart, dark)
	add("SpoilerWing", Vector3.new(5.4, 0.28, 1.3), 0, 1.75, 3.55, accent, dark)
	add("EndplateL", Vector3.new(0.18, 0.85, 1.5), -2.7, 1.62, 3.55, COLORS.blueKart, dark)
	add("EndplateR", Vector3.new(0.18, 0.85, 1.5), 2.7, 1.62, 3.55, COLORS.blueKart, dark)
	add("ExhaustL", Vector3.new(0.55, 0.6, 0.6), -0.85, 0.15, 4.42, COLORS.exhaust, metal, cylinder, HUB_ALONG_Z)
	add("ExhaustR", Vector3.new(0.55, 0.6, 0.6), 0.85, 0.15, 4.42, COLORS.exhaust, metal, cylinder, HUB_ALONG_Z)
	add("Antenna", Vector3.new(0.1, 1.2, 0.1), 1.1, 1.55, 3.2, COLORS.darkPart, dark)
	add("AntennaTip", Vector3.new(0.3, 0.3, 0.3), 1.1, 2.2, 3.2, COLORS.headlight, neon, Enum.PartType.Ball)

	-- Lights
	add("HeadlightL", Vector3.new(0.75, 0.45, 0.18), -1.5, -0.1, -4.03, COLORS.headlight, neon)
	add("HeadlightR", Vector3.new(0.75, 0.45, 0.18), 1.5, -0.1, -4.03, COLORS.headlight, neon)
	add("BrakeLight", Vector3.new(2.8, 0.22, 0.16), 0, 0.3, 4.04, COLORS.brakeLight, neon)
	add("TaillightL", Vector3.new(0.75, 0.4, 0.18), -1.5, -0.05, 4.03, COLORS.taillight, neon)
	add("TaillightR", Vector3.new(0.75, 0.4, 0.18), 1.5, -0.05, 4.03, COLORS.taillight, neon)

	-- Cockpit: seat back, steering column and wheel
	add("SeatBack", Vector3.new(2.6, 1.3, 0.4), 0, 1.7, 2.55, COLORS.seat, dark)
	add("SteeringColumn", Vector3.new(0.16, 0.16, 0.9), 0, 1.12, 0.15, COLORS.darkPart, metal)
	add("SteeringWheel", Vector3.new(0.16, 1.0, 1.0), 0, 1.36, 0.05, COLORS.seat, rubber, cylinder, HUB_ALONG_Z)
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
	seat.HeadsUpDisplay = false -- hides Roblox's built-in "Speed" gauge
	return seat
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

-- Particle emitters and skid trails. The client's Effects module switches them on
-- and recolours them from the local DriveModel state.
local function buildEffects(model, chassis)
	local function fireEmitter(parent, name, rate, lifetime, speed, size, color)
		return Create("ParticleEmitter", parent, {
			Name = name,
			Enabled = false,
			Rate = rate,
			Lifetime = lifetime,
			Speed = speed,
			SpreadAngle = Vector2.new(14, 14),
			Acceleration = Vector3.new(0, 1, 0),
			Size = size,
			Transparency = NumberSequence.new(0),
			Color = ColorSequence.new(color),
			LightEmission = 1,
			LightInfluence = 0,
			EmissionDirection = Enum.NormalId.Back,
		})
	end

	-- Exhaust flames at the mouth of each tail pipe
	for _, side in ipairs({ { name = "L", x = -0.85 }, { name = "R", x = 0.85 } }) do
		local mouth = Create("Attachment", chassis, {
			Name = "ExhaustAttachment" .. side.name,
			Position = Vector3.new(side.x, 0.15, 4.72),
		})
		fireEmitter(
			mouth,
			"ExhaustFlame",
			70,
			NumberRange.new(0.12, 0.28),
			NumberRange.new(14, 22),
			NumberSequence.new({
				NumberSequenceKeypoint.new(0, 0.7),
				NumberSequenceKeypoint.new(1, 0),
			}),
			Color3.fromRGB(255, 170, 60)
		)
	end

	-- Drift sparks and smoke from the rear wheel contact patches, plus a skid trail
	for _, wheelName in ipairs({ "WheelRL", "WheelRR" }) do
		local wheel = model:FindFirstChild(wheelName)
		if wheel then
			local contact = Create("Attachment", wheel, {
				Name = "DriftAttachment",
				Position = Vector3.new(0, -1.15, 1.0),
			})
			local sparks = fireEmitter(
				contact,
				"DriftSparks",
				50,
				NumberRange.new(0.22, 0.42),
				NumberRange.new(9, 16),
				NumberSequence.new({
					NumberSequenceKeypoint.new(0, 0.34),
					NumberSequenceKeypoint.new(1, 0),
				}),
				Color3.fromRGB(90, 170, 255)
			)
			sparks.SpreadAngle = Vector2.new(55, 55)
			sparks.Acceleration = Vector3.new(0, -42, 0)
			local smoke = fireEmitter(
				contact,
				"DriftSmoke",
				14,
				NumberRange.new(0.45, 0.85),
				NumberRange.new(2, 5),
				NumberSequence.new({
					NumberSequenceKeypoint.new(0, 0.8),
					NumberSequenceKeypoint.new(1, 2.4),
				}),
				Color3.fromRGB(235, 238, 244)
			)
			smoke.LightEmission = 0
			smoke.SpreadAngle = Vector2.new(30, 30)
			smoke.Acceleration = Vector3.new(0, 4, 0)
			smoke.Transparency = NumberSequence.new({
				NumberSequenceKeypoint.new(0, 0.35),
				NumberSequenceKeypoint.new(1, 1),
			})

			local skidA =
				Create("Attachment", wheel, { Name = "SkidAttachmentA", Position = Vector3.new(0, -1.3, -0.6) })
			local skidB =
				Create("Attachment", wheel, { Name = "SkidAttachmentB", Position = Vector3.new(0, -1.3, 0.6) })
			Create("Trail", wheel, {
				Name = "SkidTrail",
				Enabled = false,
				Attachment0 = skidA,
				Attachment1 = skidB,
				Lifetime = 0.5,
				MinLength = 0.1,
				FaceCamera = true,
				LightEmission = 0,
				Color = ColorSequence.new(Color3.fromRGB(26, 26, 32)),
				Transparency = NumberSequence.new({
					NumberSequenceKeypoint.new(0, 0.3),
					NumberSequenceKeypoint.new(1, 1),
				}),
				WidthScale = NumberSequence.new(1),
			})
		end
	end
end

local function configureSeat(seat)
	seat.MaxSpeed = 0
	seat.Torque = 0
	seat.TurnSpeed = 0
	seat.HeadsUpDisplay = false
end

-- Uses a Toolbox/custom Model when one is provided for this kart.
local function buildFromTemplate(parent, spec, template, grid)
	if findDescendant(template, "Chassis") == nil or findDescendant(template, "Seat") == nil then
		return false
	end
	local model = template:Clone()
	model.Name = spec.name
	local chassis = findDescendant(model, "Chassis")
	local seat = findDescendant(model, "Seat")
	if not (chassis and chassis:IsA("BasePart") and seat and seat:IsA("VehicleSeat")) then
		model:Destroy()
		return false
	end
	for _, d in ipairs(model:GetDescendants()) do
		if d:IsA("BasePart") then
			d.Anchored = false
			d.CanCollide = (d == chassis)
			d.Massless = (d ~= chassis)
		end
	end
	chassis.CustomPhysicalProperties = PhysicalProperties.new(0.7, 0.08, 0.0, 1, 0)
	configureSeat(seat)
	for _, d in ipairs(model:GetDescendants()) do
		if d:IsA("BasePart") and d ~= chassis and d ~= seat then
			Create("WeldConstraint", d, { Part0 = chassis, Part1 = d })
		end
	end
	if seat.Parent ~= chassis then
		Create("WeldConstraint", seat, { Part0 = chassis, Part1 = seat })
	end
	buildDrive(chassis)
	buildEffects(model, chassis)
	model.PrimaryPart = chassis
	-- Move the finished model to the grid slot, chassis centre facing +X
	model:PivotTo(grid)
	model.Parent = parent
	model:SetAttribute("UsedCustomAsset", true)
	return true
end

local function buildKart(parent, spec)
	local position = Vector3.new(spec.x, REST_Y, spec.z)
	local grid = CFrame.lookAt(position, position + Vector3.new(8, 0, 0))

	local customRoot = ServerStorage:FindFirstChild("CustomAssets")
	local template = customRoot and customRoot:FindFirstChild(spec.name)
	if template and template:IsA("Model") and buildFromTemplate(parent, spec, template, grid) then
		return
	end

	local model = Instance.new("Model")
	model.Name = spec.name
	local chassisSize = Vector3.new(4.8, Layout.KART_HEIGHT, 8.0)
	local chassis = PartFactory.part(model, "Chassis", chassisSize, grid, COLORS[spec.color], {
		anchored = false,
		collide = true,
	})
	-- Low friction: the constraints control all horizontal motion
	chassis.CustomPhysicalProperties = PhysicalProperties.new(0.7, 0.08, 0.0, 1, 0)

	local accent = COLORS.white
	buildBody(model, grid, accent)
	buildSeat(model, grid)
	for _, part in ipairs(model:GetChildren()) do
		if part:IsA("BasePart") and part ~= chassis then
			Create("WeldConstraint", part, { Part0 = chassis, Part1 = part })
		end
	end
	buildDrive(chassis)
	buildEffects(model, chassis)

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
