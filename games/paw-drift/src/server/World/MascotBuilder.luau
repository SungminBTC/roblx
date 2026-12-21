--[[
	MascotBuilder
	Places the original mascots on pedestals outside the barriers, facing the track.
	Each pedestal gets a coloured rim and a small flag so the photo spots pop from
	the kart. Parts tagged with a MascotMode attribute are animated by the client:
	  "bob"  moves up and down
	  "sway" tilts from side to side
	Mascots never collide, so they cannot affect racing.
]]

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Layout = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("TrackLayout"))
local Palette = require(script.Parent:WaitForChild("Palette"))
local PartFactory = require(script.Parent:WaitForChild("PartFactory"))

local Mascots = script.Parent:WaitForChild("Mascots")
local MASCOT = Palette.mascot

-- Heights ignore scale so that every pedestal rests exactly on the grass.
local PEDESTAL_HEIGHT = 0.60
local PEDESTAL_DIAMETER = 5.4
local PEDESTAL_TOP_HEIGHT = 0.25
local PEDESTAL_TOP_DIAMETER = 4.4
local PEDESTAL_RIM_FACTOR = 1.12
local FEET_Y = Layout.GROUND_TOP + PEDESTAL_HEIGHT + PEDESTAL_TOP_HEIGHT
local UPRIGHT = CFrame.Angles(0, 0, math.rad(90)) -- cylinders lie along X by default

-- To add a mascot kind: create a module in Mascots/ and register it here.
local KINDS = {
	Cat = {
		build = require(Mascots:WaitForChild("Cat")),
		base = MASCOT.pedCat,
		top = MASCOT.mint,
		rim = MASCOT.mint,
		flag = MASCOT.pink,
	},
	Bear = {
		build = require(Mascots:WaitForChild("Bear")),
		base = MASCOT.pedBear,
		top = MASCOT.coral,
		rim = MASCOT.coral,
		flag = MASCOT.gold,
	},
	Chihuahua = {
		build = require(Mascots:WaitForChild("Chihuahua")),
		base = MASCOT.pedChi,
		top = MASCOT.sky,
		rim = MASCOT.sky,
		flag = MASCOT.mint,
	},
}

local MascotBuilder = {}

local function buildPedestal(model, root, scale, kind)
	local cylinder = { shape = Enum.PartType.Cylinder, touch = false }
	local diameter = PEDESTAL_DIAMETER * scale
	local topDiameter = PEDESTAL_TOP_DIAMETER * scale
	local base = PartFactory.part(
		model,
		"Pedestal",
		Vector3.new(PEDESTAL_HEIGHT, diameter, diameter),
		root * CFrame.new(0, -(PEDESTAL_TOP_HEIGHT + PEDESTAL_HEIGHT * 0.5), 0) * UPRIGHT,
		kind.base,
		cylinder
	)
	PartFactory.part(
		model,
		"PedestalTop",
		Vector3.new(PEDESTAL_TOP_HEIGHT, topDiameter, topDiameter),
		root * CFrame.new(0, -PEDESTAL_TOP_HEIGHT * 0.5, 0) * UPRIGHT,
		kind.top,
		cylinder
	)
	-- Bright rim ring around the bottom of the pedestal
	PartFactory.part(
		model,
		"PedestalRim",
		Vector3.new(0.16, diameter * PEDESTAL_RIM_FACTOR, diameter * PEDESTAL_RIM_FACTOR),
		root * CFrame.new(0, (Layout.GROUND_TOP + 0.08) - FEET_Y, 0) * UPRIGHT,
		kind.rim,
		{ shape = Enum.PartType.Cylinder, material = Enum.Material.Neon, touch = false }
	)
	return base
end

-- Small flag planted beside the pedestal. It sits along the track direction (local X)
-- so it never reaches closer to the road than the pedestal does.
local function buildFlag(model, root, scale, kind)
	local radius = PEDESTAL_DIAMETER * 0.5 * scale
	local poleX = radius + 0.55 * scale
	local poleHeight = 3.4 * scale
	local groundOffset = Layout.GROUND_TOP - FEET_Y
	PartFactory.part(
		model,
		"MascotFlagPole",
		Vector3.new(0.24, poleHeight, 0.24),
		root * CFrame.new(poleX, groundOffset + poleHeight * 0.5, 0),
		MASCOT.white,
		{ material = Enum.Material.Metal, touch = false }
	)
	PartFactory.part(
		model,
		"MascotFlagCloth",
		Vector3.new(0.14, 0.9 * scale, 1.5 * scale),
		root * CFrame.new(poleX, groundOffset + poleHeight - 0.55 * scale, 0.8 * scale),
		kind.flag,
		{ touch = false }
	)
	PartFactory.part(
		model,
		"MascotFlagTop",
		Vector3.new(0.5 * scale, 0.5 * scale, 0.5 * scale),
		root * CFrame.new(poleX, groundOffset + poleHeight + 0.2 * scale, 0),
		MASCOT.gold,
		{ material = Enum.Material.Neon, shape = Enum.PartType.Ball, touch = false }
	)
end

local function buildMascot(parent, spec, spline, index)
	local kind = KINDS[spec.kind]
	assert(kind, "Unknown mascot kind: " .. tostring(spec.kind))
	local scale = spec.scale
	local phase = index * 1.7 -- offsets the animation so mascots do not move in unison

	local center, tangent = spline:pointAt(spec.arc)
	local right = Vector3.new(-tangent.Z, 0, tangent.X)
	local feet = center + right * spec.lateral + Vector3.new(0, FEET_Y, 0)
	local root = CFrame.lookAt(feet, Vector3.new(center.X, feet.Y, center.Z))

	local model = Instance.new("Model")
	model.Name = spec.name
	model:SetAttribute("MascotKind", spec.kind)
	model:SetAttribute("MascotScale", scale)
	model:SetAttribute("PedestalRadius", PEDESTAL_DIAMETER * 0.5 * scale * PEDESTAL_RIM_FACTOR)
	model.PrimaryPart = buildPedestal(model, root, scale, kind)
	buildFlag(model, root, scale, kind)

	kind.build(function(name, size, x, y, z, color, options)
		options = options or {}
		local offset = CFrame.new(x * scale, y * scale, z * scale)
			* CFrame.Angles(math.rad(options.rx or 0), 0, 0)
			* CFrame.Angles(0, math.rad(options.ry or 0), 0)
			* CFrame.Angles(0, 0, math.rad(options.rz or 0))
		local part = PartFactory.part(
			model,
			name,
			Vector3.new(size[1] * scale, size[2] * scale, size[3] * scale),
			root * offset,
			color,
			{ material = options.material, shape = options.shape, touch = false }
		)
		if options.anim then
			part:SetAttribute("MascotMode", options.anim)
			part:SetAttribute("MascotAmp", options.amp or 1)
			part:SetAttribute("MascotSway", options.sway or 1)
			part:SetAttribute("MascotFreq", 1)
			part:SetAttribute("MascotPhase", phase + (options.phase or 0))
		end
	end)

	model.Parent = parent
end

function MascotBuilder.build(spline)
	local folder = Instance.new("Folder")
	folder.Name = "Mascots"
	for index, spec in ipairs(Layout.MASCOTS) do
		buildMascot(folder, spec, spline, index)
	end
	return folder
end

return MascotBuilder
