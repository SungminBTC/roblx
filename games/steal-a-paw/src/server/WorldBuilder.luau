--[[
	WorldBuilder
	Generates the whole Steal a Paw! world from code when the server starts:
	pastel lighting, the Paw Market belt loop, four symmetric player bases and
	plenty of cute scenery. The map is data in the repository, not a hand-made
	place file, so changes are reviewable in a diff and tested in CI.
]]

local Lighting = game:GetService("Lighting")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Workspace = game:GetService("Workspace")

local Create = require(ReplicatedStorage:WaitForChild("Common"):WaitForChild("Create"))
local Shared = ReplicatedStorage:WaitForChild("Shared")
local Config = require(Shared:WaitForChild("Config"))

local rgb = Color3.fromRGB
local BALL = Enum.PartType.Ball
local CYLINDER = Enum.PartType.Cylinder
local NEON = Enum.Material.Neon
local SMOOTH = Enum.Material.SmoothPlastic

local PLAZA_RADIUS = 76
local SLOT_COLUMNS = 5
local SLOT_SPACING = 4.8
local SLOT_FRONT_Z = -5.2
local SLOT_BACK_Z = -0.2
local PEDESTAL_TOP = 1.8

-- Slot index -> grid cell. Six default slots make a front row of five plus one
-- in the back centre; rebirths fill the back row symmetrically outwards.
local SLOT_CELLS = {
	{ row = 1, col = 1 },
	{ row = 1, col = 2 },
	{ row = 1, col = 3 },
	{ row = 1, col = 4 },
	{ row = 1, col = 5 },
	{ row = 2, col = 3 },
	{ row = 2, col = 2 },
	{ row = 2, col = 4 },
	{ row = 2, col = 1 },
	{ row = 2, col = 5 },
}

local BASE_COLORS = {
	{
		platform = rgb(255, 206, 222),
		accent = rgb(255, 140, 180),
		pedestal = rgb(255, 240, 246),
		cover = rgb(176, 170, 196),
	},
	{
		platform = rgb(186, 238, 218),
		accent = rgb(110, 218, 190),
		pedestal = rgb(236, 252, 246),
		cover = rgb(170, 186, 192),
	},
	{
		platform = rgb(190, 226, 255),
		accent = rgb(120, 180, 255),
		pedestal = rgb(238, 246, 255),
		cover = rgb(168, 174, 200),
	},
	{
		platform = rgb(255, 238, 178),
		accent = rgb(255, 200, 80),
		pedestal = rgb(255, 250, 232),
		cover = rgb(186, 178, 170),
	},
}

local TREE_STYLES = {
	rgb(255, 186, 212),
	rgb(160, 232, 200),
	rgb(150, 220, 140),
	rgb(255, 232, 150),
}

local FLOWER_COLORS = {
	rgb(255, 150, 190),
	rgb(255, 228, 110),
	rgb(196, 160, 255),
	rgb(255, 255, 255),
	rgb(140, 206, 255),
}

local FENCE_COLOR = rgb(250, 246, 240)
local TRUNK_COLOR = rgb(190, 150, 120)
local HILL_COLORS = {
	rgb(186, 236, 214),
	rgb(214, 200, 255),
	rgb(255, 208, 224),
	rgb(255, 244, 214),
	rgb(190, 226, 255),
}

local WorldBuilder = {}

-- Part helpers ---------------------------------------------------------------

local function part(parent, name, size, cframe, color, options)
	options = options or {}
	local object = Instance.new("Part")
	object.Name = name
	object.Anchored = true
	object.CanCollide = options.collide == true
	object.CanTouch = false
	object.CastShadow = options.castShadow ~= false
	object.Massless = true
	object.Size = size
	object.CFrame = cframe
	object.Color = color
	object.Material = options.material or SMOOTH
	object.TopSurface = Enum.SurfaceType.Smooth
	object.BottomSurface = Enum.SurfaceType.Smooth
	if options.shape then
		object.Shape = options.shape
	end
	if options.transparency then
		object.Transparency = options.transparency
	end
	object.Parent = parent
	return object
end

local function flatDisc(parent, name, diameter, y, color, options)
	options = options or {}
	options.shape = CYLINDER
	return part(
		parent,
		name,
		Vector3.new(options.thickness or 0.4, diameter, diameter),
		CFrame.new(0, y, 0) * CFrame.Angles(0, 0, math.pi * 0.5),
		color,
		options
	)
end

local function billboard(parent, name, size, offset, text, textColor, textSize, font)
	local gui = Create("BillboardGui", parent, {
		Name = name,
		Size = UDim2.fromOffset(size[1], size[2]),
		StudsOffset = offset or Vector3.new(0, 0, 0),
		AlwaysOnTop = false,
		MaxDistance = 90,
	})
	local label = Create("TextLabel", gui, {
		Name = "Label",
		Size = UDim2.fromScale(1, 1),
		BackgroundTransparency = 1,
		Font = font or Enum.Font.FredokaOne,
		TextSize = textSize or 22,
		TextColor3 = textColor or rgb(255, 255, 255),
		TextStrokeColor3 = rgb(40, 30, 50),
		TextStrokeTransparency = 0.45,
		TextScaled = true,
		Text = text or "",
	})
	return gui, label
end

-- Seeded random so the scenery is identical every time the world is built.
local function newRandom(seed)
	local state = seed
	return function()
		state = (state * 16807) % 2147483647
		return (state - 1) / 2147483646
	end
end

local function isClear(x, z, margin)
	if x * x + z * z < (PLAZA_RADIUS + margin) ^ 2 then
		return false
	end
	local ax = Config.BELT_HALF_X + Config.BELT_WIDTH * 0.5 + margin
	local az = Config.BELT_HALF_Z + Config.BELT_WIDTH * 0.5 + margin
	if math.abs(x) < ax and math.abs(z) < az then
		return false
	end
	for _, position in ipairs(Config.BASE_POSITIONS) do
		local dx, dz = x - position.X, z - position.Z
		if dx * dx + dz * dz < (20 + margin) ^ 2 then
			return false
		end
	end
	return true
end

-- Lighting -------------------------------------------------------------------

local LIGHTING_CLASSES = { "Atmosphere", "Clouds", "BloomEffect", "ColorCorrectionEffect", "SunRaysEffect" }

local function applyLighting()
	for _, className in ipairs(LIGHTING_CLASSES) do
		local existing = Lighting:FindFirstChildOfClass(className)
		while existing do
			existing:Destroy()
			existing = Lighting:FindFirstChildOfClass(className)
		end
	end

	Lighting.ClockTime = 14.0
	Lighting.GeographicLatitude = 35
	Lighting.Brightness = 2.5
	Lighting.Ambient = rgb(126, 132, 156)
	Lighting.OutdoorAmbient = rgb(168, 178, 200)
	Lighting.GlobalShadows = true
	Lighting.EnvironmentDiffuseScale = 0.6
	Lighting.EnvironmentSpecularScale = 0.7
	Lighting.ShadowSoftness = 0.3

	Create("Atmosphere", Lighting, {
		Density = 0.22,
		Offset = 0.15,
		Color = rgb(240, 246, 255),
		Decay = rgb(160, 190, 230),
		Glare = 0.2,
		Haze = 1.6,
	})
	Create("Clouds", Lighting, {
		Cover = 0.55,
		Density = 0.4,
		Color = rgb(255, 250, 252),
		Enabled = true,
	})
	Create("BloomEffect", Lighting, { Intensity = 0.45, Size = 24, Threshold = 1.05 })
	Create("ColorCorrectionEffect", Lighting, {
		Brightness = 0.03,
		Contrast = 0.04,
		Saturation = 0.15,
		TintColor = rgb(255, 248, 244),
	})
end

-- Ground and belt ------------------------------------------------------------

local function buildGround(root)
	local ground = part(root, "Ground", Vector3.new(260, 1, 220), CFrame.new(0, -0.5, 0), rgb(158, 224, 160), {
		collide = true,
	})
	flatDisc(root, "PlazaRim", 156, -0.1, rgb(255, 186, 210), { thickness = 0.5, castShadow = false })
	flatDisc(root, "Plaza", 152, -0.05, rgb(255, 243, 224), { thickness = 0.4, castShadow = false })
	return ground
end

local function buildBelt(root)
	local folder = Instance.new("Folder")
	folder.Name = "PawMarketBelt"
	folder.Parent = root

	local a, b, w = Config.BELT_HALF_X, Config.BELT_HALF_Z, Config.BELT_WIDTH
	local deckY = Config.BELT_Y - 0.25
	local deckColor = rgb(255, 218, 178)
	local deck = {
		part(
			folder,
			"DeckNorth",
			Vector3.new(2 * a + w, 0.5, w),
			CFrame.new(0, deckY, -b),
			deckColor,
			{ collide = true }
		),
		part(
			folder,
			"DeckSouth",
			Vector3.new(2 * a + w, 0.5, w),
			CFrame.new(0, deckY, b),
			deckColor,
			{ collide = true }
		),
		part(
			folder,
			"DeckEast",
			Vector3.new(w, 0.5, 2 * b - w),
			CFrame.new(a, deckY, 0),
			deckColor,
			{ collide = true }
		),
		part(
			folder,
			"DeckWest",
			Vector3.new(w, 0.5, 2 * b - w),
			CFrame.new(-a, deckY, 0),
			deckColor,
			{ collide = true }
		),
	}

	-- Neon edge stripes just outside the deck make the loop easy to read from afar.
	local stripeY = Config.BELT_Y - 0.1
	local stripeColor = rgb(255, 150, 190)
	part(
		folder,
		"StripeNorth",
		Vector3.new(2 * a + w + 0.6, 0.12, 0.3),
		CFrame.new(0, stripeY, -b - w * 0.5 - 0.2),
		stripeColor,
		{
			material = NEON,
			transparency = 0.15,
			castShadow = false,
		}
	)
	part(
		folder,
		"StripeSouth",
		Vector3.new(2 * a + w + 0.6, 0.12, 0.3),
		CFrame.new(0, stripeY, b + w * 0.5 + 0.2),
		stripeColor,
		{
			material = NEON,
			transparency = 0.15,
			castShadow = false,
		}
	)
	part(
		folder,
		"StripeEast",
		Vector3.new(0.3, 0.12, 2 * b + w + 0.6),
		CFrame.new(a + w * 0.5 + 0.2, stripeY, 0),
		stripeColor,
		{
			material = NEON,
			transparency = 0.15,
			castShadow = false,
		}
	)
	part(
		folder,
		"StripeWest",
		Vector3.new(0.3, 0.12, 2 * b + w + 0.6),
		CFrame.new(-a - w * 0.5 - 0.2, stripeY, 0),
		stripeColor,
		{
			material = NEON,
			transparency = 0.15,
			castShadow = false,
		}
	)

	-- Corner posts with glowing toppers.
	for _, corner in ipairs({ { -1, -1 }, { 1, -1 }, { 1, 1 }, { -1, 1 } }) do
		local cx, cz = corner[1] * a, corner[2] * b
		part(
			folder,
			"CornerPost",
			Vector3.new(2.4, 0.6, 0.6),
			CFrame.new(cx, 1.3, cz) * CFrame.Angles(0, 0, math.pi * 0.5),
			rgb(255, 236, 210),
			{ shape = CYLINDER, collide = true }
		)
		part(folder, "CornerLight", Vector3.new(0.9, 0.9, 0.9), CFrame.new(cx, 2.9, cz), rgb(255, 190, 150), {
			shape = BALL,
			material = NEON,
			castShadow = false,
		})
	end

	-- Centre island: round mint pad, a giant paw sculpture and the market sign.
	local island = Instance.new("Folder")
	island.Name = "Island"
	island.Parent = folder
	flatDisc(island, "IslandPad", 13, 0.25, rgb(176, 236, 206), { thickness = 0.5 })
	part(island, "PawPad", Vector3.new(3.2, 1.1, 3.2), CFrame.new(0, 1.05, 0), rgb(255, 170, 200), { shape = BALL })
	for _, toe in ipairs({ { -1.25, -1.4 }, { -0.42, -2.0 }, { 0.42, -2.0 }, { 1.25, -1.4 } }) do
		part(
			island,
			"PawToe",
			Vector3.new(1.05, 1.05, 1.05),
			CFrame.new(toe[1], 1.55, toe[2] + 0.6),
			rgb(255, 170, 200),
			{ shape = BALL }
		)
	end
	part(
		island,
		"SignPostL",
		Vector3.new(0.5, 5.4, 0.5),
		CFrame.new(-4.6, 3.0, 0),
		rgb(190, 150, 120),
		{ collide = true }
	)
	part(
		island,
		"SignPostR",
		Vector3.new(0.5, 5.4, 0.5),
		CFrame.new(4.6, 3.0, 0),
		rgb(190, 150, 120),
		{ collide = true }
	)
	local board = part(island, "MarketSign", Vector3.new(11.4, 2.6, 0.5), CFrame.new(0, 6.2, 0), rgb(255, 246, 226), {})
	local signGui =
		billboard(board, "MarketSignGui", { 420, 96 }, Vector3.new(0, 0, 0), "PAW MARKET", rgb(255, 150, 100), 52)
	signGui.MaxDistance = 200

	local itemsFolder = Instance.new("Folder")
	itemsFolder.Name = "Items"
	itemsFolder.Parent = folder

	return {
		folder = folder,
		itemsFolder = itemsFolder,
		decks = deck,
		signBoard = board,
	}
end

-- Bases ----------------------------------------------------------------------

local function slotLocalPosition(slotIndex)
	local cell = SLOT_CELLS[slotIndex]
	local x = -SLOT_SPACING * (SLOT_COLUMNS - 1) * 0.5 + (cell.col - 1) * SLOT_SPACING
	local z = cell.row == 1 and SLOT_FRONT_Z or SLOT_BACK_Z
	return x, z
end

local function buildBase(root, index)
	local position = Config.BASE_POSITIONS[index]
	local face = CFrame.lookAt(position, Vector3.new(0, 0, 0))
	local colors = BASE_COLORS[index]

	local folder = Instance.new("Folder")
	folder.Name = "Base_" .. index
	folder.Parent = root

	local platform = part(
		folder,
		"Platform",
		Vector3.new(Config.BASE_WIDTH, 1, Config.BASE_DEPTH),
		face * CFrame.new(0, 0.5, 0),
		colors.platform,
		{ collide = true }
	)
	part(
		folder,
		"FrontTrim",
		Vector3.new(Config.BASE_WIDTH, 0.2, 0.7),
		face * CFrame.new(0, 1.05, -Config.BASE_DEPTH * 0.5),
		colors.accent,
		{ material = NEON, castShadow = false }
	)

	-- Collect pad, where the owner banks pending coins just by stepping on it.
	local pad = part(
		folder,
		"CollectPad",
		Vector3.new(0.3, 8, 8),
		face * CFrame.new(0, 1.15, 7) * CFrame.Angles(0, 0, math.pi * 0.5),
		rgb(255, 214, 96),
		{ shape = CYLINDER, material = NEON, transparency = 0.1, castShadow = false }
	)
	local padGui, padLabel =
		billboard(pad, "BankGui", { 140, 32 }, Vector3.new(0, 2.8, 0), "BANK 0", rgb(255, 244, 200), 24)
	padGui.MaxDistance = 70

	-- Lock kiosk with its own prompt.
	local kiosk =
		part(folder, "LockKiosk", Vector3.new(2.2, 1.8, 2.2), face * CFrame.new(10.5, 1.9, 8.5), colors.accent, {
			collide = true,
		})
	part(folder, "LockShield", Vector3.new(1.0, 1.0, 1.0), face * CFrame.new(10.5, 3.05, 8.5), rgb(180, 240, 255), {
		shape = BALL,
		material = NEON,
		castShadow = false,
	})
	local kioskPrompt = Create("ProximityPrompt", kiosk, {
		Name = "LockPrompt",
		ActionText = "Lock Base",
		ObjectText = "",
		HoldDuration = 0,
		MaxActivationDistance = 8,
		RequiresLineOfSight = false,
		KeyboardKeyCode = Enum.KeyCode.E,
		Enabled = true,
	})

	-- Laser shield walls, hidden until the owner locks the base.
	local wallColor = colors.accent
	local walls = {
		part(
			folder,
			"WallFront",
			Vector3.new(Config.BASE_WIDTH, 9, 0.4),
			face * CFrame.new(0, 5.5, -Config.BASE_DEPTH * 0.5),
			wallColor,
			{ material = NEON, transparency = 1, castShadow = false }
		),
		part(
			folder,
			"WallBack",
			Vector3.new(Config.BASE_WIDTH, 9, 0.4),
			face * CFrame.new(0, 5.5, Config.BASE_DEPTH * 0.5),
			wallColor,
			{ material = NEON, transparency = 1, castShadow = false }
		),
		part(
			folder,
			"WallLeft",
			Vector3.new(0.4, 9, Config.BASE_DEPTH),
			face * CFrame.new(-Config.BASE_WIDTH * 0.5, 5.5, 0),
			wallColor,
			{ material = NEON, transparency = 1, castShadow = false }
		),
		part(
			folder,
			"WallRight",
			Vector3.new(0.4, 9, Config.BASE_DEPTH),
			face * CFrame.new(Config.BASE_WIDTH * 0.5, 5.5, 0),
			wallColor,
			{ material = NEON, transparency = 1, castShadow = false }
		),
	}

	-- Owner sign at the back of the base.
	part(
		folder,
		"SignPost",
		Vector3.new(0.5, 6, 0.5),
		face * CFrame.new(0, 4, 10.3),
		rgb(150, 130, 170),
		{ collide = true }
	)
	local signBoard =
		part(folder, "OwnerSign", Vector3.new(12, 2.2, 0.4), face * CFrame.new(0, 7.6, 10.3), rgb(255, 250, 244), {})
	local ownerGui, ownerLabel =
		billboard(signBoard, "OwnerGui", { 300, 66 }, Vector3.new(0, 0, 0), "OPEN BASE", colors.accent, 34)
	ownerGui.MaxDistance = 80
	ownerLabel.TextStrokeColor3 = rgb(255, 255, 255)
	ownerLabel.TextStrokeTransparency = 0.2

	local slots = {}
	for slotIndex = 1, Config.MAX_SLOTS do
		local lx, lz = slotLocalPosition(slotIndex)
		local pedestal = part(
			folder,
			"SlotPedestal" .. slotIndex,
			Vector3.new(3.6, 0.8, 3.6),
			face * CFrame.new(lx, 1.4, lz),
			colors.pedestal,
			{}
		)
		part(
			folder,
			"SlotTrim" .. slotIndex,
			Vector3.new(3.9, 0.12, 3.9),
			face * CFrame.new(lx, 1.84, lz),
			colors.accent,
			{ material = NEON, transparency = 0.25, castShadow = false }
		)
		local unlockedAtStart = slotIndex <= Config.BASE_SLOTS
		local cover = part(
			folder,
			"SlotCover" .. slotIndex,
			Vector3.new(3.7, 0.28, 3.7),
			face * CFrame.new(lx, 2.0, lz),
			colors.cover,
			{ transparency = unlockedAtStart and 1 or 0.15, castShadow = false }
		)
		local coverGui, coverLabel =
			billboard(cover, "CoverGui", { 110, 26 }, Vector3.new(0, 0.5, 0), "REBIRTH", rgb(255, 255, 255), 18)
		coverGui.Enabled = not unlockedAtStart

		local prompt = Create("ProximityPrompt", pedestal, {
			Name = "StealPrompt",
			ActionText = "Steal",
			ObjectText = "",
			HoldDuration = 0.35,
			MaxActivationDistance = 9,
			RequiresLineOfSight = false,
			KeyboardKeyCode = Enum.KeyCode.E,
			Enabled = false,
		})

		local standCFrame = face * CFrame.new(lx, PEDESTAL_TOP, lz) * CFrame.Angles(0, math.pi, 0)
		slots[slotIndex] = {
			pedestal = pedestal,
			cover = cover,
			coverGui = coverGui,
			coverLabel = coverLabel,
			prompt = prompt,
			standCFrame = standCFrame,
			worldPosition = standCFrame.Position,
		}
	end

	return {
		index = index,
		position = Vector3.new(position.X, Config.BASE_PLATFORM_TOP, position.Z),
		place = face,
		colors = colors,
		folder = folder,
		platform = platform,
		padPart = pad,
		padLabel = padLabel,
		padPosition = (face * CFrame.new(0, 1.15, 7)).Position,
		kioskPrompt = kioskPrompt,
		ownerLabel = ownerLabel,
		walls = walls,
		slots = slots,
	}
end

-- Scenery --------------------------------------------------------------------

local function addTree(parent, x, z, rng)
	local leaf = TREE_STYLES[math.floor(rng() * #TREE_STYLES) + 1]
	local trunkHeight = 3.6 + rng() * 1.6
	part(
		parent,
		"TreeTrunk",
		Vector3.new(trunkHeight, 1.1, 1.1),
		CFrame.new(x, trunkHeight * 0.5, z) * CFrame.Angles(0, 0, math.pi * 0.5),
		TRUNK_COLOR,
		{ shape = CYLINDER, collide = true }
	)
	local size = 5.4 + rng() * 1.4
	part(
		parent,
		"TreeCanopy",
		Vector3.new(size, size, size),
		CFrame.new(x, trunkHeight + 1.8, z),
		leaf,
		{ shape = BALL }
	)
	part(
		parent,
		"TreeCanopy",
		Vector3.new(size * 0.68, size * 0.68, size * 0.68),
		CFrame.new(x + 1.5, trunkHeight + 2.6, z + 0.6),
		leaf,
		{ shape = BALL }
	)
	part(
		parent,
		"TreeCanopy",
		Vector3.new(size * 0.58, size * 0.58, size * 0.58),
		CFrame.new(x - 1.4, trunkHeight + 2.2, z - 0.8),
		leaf,
		{ shape = BALL }
	)
end

local function addBush(parent, x, z, rng)
	local color = rng() < 0.5 and rgb(150, 214, 140) or rgb(160, 232, 200)
	part(parent, "Bush", Vector3.new(2.6, 2.2, 2.6), CFrame.new(x, 1.0, z), color, { shape = BALL })
	part(parent, "Bush", Vector3.new(1.9, 1.7, 1.9), CFrame.new(x + 1.1, 0.8, z + 0.5), color, { shape = BALL })
end

local function addFlowerBed(parent, x, z, rng)
	part(
		parent,
		"FlowerPatch",
		Vector3.new(0.2, 7, 7),
		CFrame.new(x, 0.08, z) * CFrame.Angles(0, 0, math.pi * 0.5),
		rgb(190, 236, 180),
		{ shape = CYLINDER, castShadow = false }
	)
	for i = 1, 4 do
		local angle = (i / 4) * math.pi * 2 + rng() * 0.8
		local radius = 1.2 + rng() * 1.4
		local fx, fz = x + math.cos(angle) * radius, z + math.sin(angle) * radius
		local stemHeight = 0.6 + rng() * 0.4
		part(
			parent,
			"FlowerStem",
			Vector3.new(0.14, stemHeight, 0.14),
			CFrame.new(fx, 0.2 + stemHeight * 0.5, fz),
			rgb(110, 180, 110),
			{
				castShadow = false,
			}
		)
		local color = FLOWER_COLORS[math.floor(rng() * #FLOWER_COLORS) + 1]
		part(parent, "FlowerPetal", Vector3.new(0.6, 0.6, 0.6), CFrame.new(fx, 0.3 + stemHeight, fz), color, {
			shape = BALL,
			castShadow = false,
		})
	end
end

local function addLamp(parent, x, z)
	part(
		parent,
		"LampPole",
		Vector3.new(0.35, 6.5, 0.35),
		CFrame.new(x, 3.4, z),
		rgb(120, 110, 150),
		{ collide = true }
	)
	local bulb = part(parent, "LampBulb", Vector3.new(1.1, 1.1, 1.1), CFrame.new(x, 6.9, z), rgb(255, 244, 200), {
		shape = BALL,
		material = NEON,
		castShadow = false,
	})
	Create(
		"PointLight",
		bulb,
		{ Color = rgb(255, 236, 190), Brightness = 1.2, Range = 14, Enabled = true, Shadows = false }
	)
end

local function addFence(parent)
	local halfX, halfZ = 120, 100
	part(
		parent,
		"FenceRail",
		Vector3.new(halfX * 2, 0.3, 0.3),
		CFrame.new(0, 1.2, -halfZ),
		FENCE_COLOR,
		{ collide = true }
	)
	part(
		parent,
		"FenceRail",
		Vector3.new(halfX * 2, 0.3, 0.3),
		CFrame.new(0, 1.2, halfZ),
		FENCE_COLOR,
		{ collide = true }
	)
	part(
		parent,
		"FenceRail",
		Vector3.new(0.3, 0.3, halfZ * 2),
		CFrame.new(-halfX, 1.2, 0),
		FENCE_COLOR,
		{ collide = true }
	)
	part(
		parent,
		"FenceRail",
		Vector3.new(0.3, 0.3, halfZ * 2),
		CFrame.new(halfX, 1.2, 0),
		FENCE_COLOR,
		{ collide = true }
	)
	local posts = {
		{ -halfX, -halfZ },
		{ halfX, -halfZ },
		{ halfX, halfZ },
		{ -halfX, halfZ },
		{ -halfX, 0 },
		{ halfX, 0 },
		{ 0, -halfZ },
		{ 0, halfZ },
	}
	for _, post in ipairs(posts) do
		part(
			parent,
			"FencePost",
			Vector3.new(0.7, 1.8, 0.7),
			CFrame.new(post[1], 0.9, post[2]),
			FENCE_COLOR,
			{ collide = true }
		)
	end
end

local function addHills(parent, rng)
	for i = 1, 8 do
		local angle = (i / 8) * math.pi * 2 + 0.2
		local radius = 136 + rng() * 28
		local x, z = math.cos(angle) * radius, math.sin(angle) * radius
		local width = 40 + rng() * 16
		local height = 14 + rng() * 8
		part(
			parent,
			"PastelHill",
			Vector3.new(width, height, width),
			CFrame.new(x, -1, z),
			HILL_COLORS[i % #HILL_COLORS + 1],
			{ shape = BALL, castShadow = false }
		)
	end
end

local function addClouds(parent, rng)
	for i = 1, 10 do
		local angle = (i / 10) * math.pi * 2 + rng() * 0.5
		local radius = 95 + rng() * 55
		local x, z = math.cos(angle) * radius, math.sin(angle) * radius
		local y = 58 + rng() * 20
		part(parent, "Cloud", Vector3.new(18, 9, 12), CFrame.new(x, y, z), rgb(255, 255, 255), {
			shape = BALL,
			castShadow = false,
		})
		part(parent, "Cloud", Vector3.new(13, 7, 10), CFrame.new(x + 8, y + 1.5, z + 2), rgb(255, 255, 255), {
			shape = BALL,
			castShadow = false,
		})
		part(parent, "Cloud", Vector3.new(10, 6, 9), CFrame.new(x - 8, y + 0.5, z - 2), rgb(255, 255, 255), {
			shape = BALL,
			castShadow = false,
		})
	end
end

local function buildScenery(root)
	local scenery = Instance.new("Folder")
	scenery.Name = "Scenery"
	scenery.Parent = root
	local rng = newRandom(20261221)
	local counts = { trees = 0, bushes = 0, beds = 0, lamps = 0 }

	local function scatter(count, margin, build)
		local placed, attempts = 0, 0
		while placed < count and attempts < count * 40 do
			attempts += 1
			local x = (rng() * 2 - 1) * 116
			local z = (rng() * 2 - 1) * 96
			if isClear(x, z, margin) then
				build(scenery, x, z, rng)
				placed += 1
			end
		end
		return placed
	end

	counts.trees = scatter(42, 3, addTree)
	counts.bushes = scatter(26, 1, addBush)
	counts.beds = scatter(14, 1, addFlowerBed)

	for i = 1, 8 do
		local angle = (i / 8) * math.pi * 2 + math.pi / 8
		local x, z = math.cos(angle) * 86, math.sin(angle) * 86
		if isClear(x, z, 2) then
			addLamp(scenery, x, z)
			counts.lamps += 1
		end
	end

	addFence(scenery)
	addHills(scenery, rng)
	addClouds(scenery, rng)
	return scenery, counts
end

-- Entry point ----------------------------------------------------------------

function WorldBuilder.build()
	local existing = Workspace:FindFirstChild("StealAPawWorld")
	if existing then
		existing:Destroy()
	end
	applyLighting()

	local root = Instance.new("Folder")
	root.Name = "StealAPawWorld"
	root.Parent = Workspace

	buildGround(root)
	local belt = buildBelt(root)

	local bases = {}
	for index = 1, Config.BASE_COUNT do
		bases[index] = buildBase(root, index)
	end

	local animalsFolder = Instance.new("Folder")
	animalsFolder.Name = "Animals"
	animalsFolder.Parent = root
	local rivalsFolder = Instance.new("Folder")
	rivalsFolder.Name = "Rivals"
	rivalsFolder.Parent = root

	buildScenery(root)

	return {
		root = root,
		belt = belt,
		bases = bases,
		animalsFolder = animalsFolder,
		rivalsFolder = rivalsFolder,
	}
end

-- Exposed for tests and the HUD: where a belt item sits at a loop fraction.
function WorldBuilder.slotPosition(baseIndex, slotIndex)
	local base = Config.BASE_POSITIONS[baseIndex]
	local face = CFrame.lookAt(base, Vector3.new(0, 0, 0))
	local lx, lz = slotLocalPosition(slotIndex)
	return (face * CFrame.new(lx, PEDESTAL_TOP, lz) * CFrame.Angles(0, math.pi, 0)).Position
end

return WorldBuilder
