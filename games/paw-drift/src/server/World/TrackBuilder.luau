--[[
	TrackBuilder
	Builds the KartTrack model: ground, road, curbs, barriers, gates, boost pads,
	the start arch with its title sign, and the player spawn.
]]

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Create = require(ReplicatedStorage:WaitForChild("Common"):WaitForChild("Create"))
local Config = require(Shared:WaitForChild("Config"))
local Layout = require(Shared:WaitForChild("TrackLayout"))
local Palette = require(script.Parent:WaitForChild("Palette"))
local PartFactory = require(script.Parent:WaitForChild("PartFactory"))

local COLORS = Palette.track
local MASCOT = Palette.mascot
local SIDES = { -1, 1 }

local TrackBuilder = {}

local function sideName(side)
	return side < 0 and "L" or "R"
end

local function buildGround(track)
	local ground = Layout.GROUND
	PartFactory.part(
		track,
		"Ground",
		Vector3.new(ground.size[1], ground.size[2], ground.size[3]),
		CFrame.new(ground.position[1], ground.position[2], ground.position[3]),
		COLORS.grass,
		{ material = Enum.Material.Grass, collide = true }
	)
end

local function buildRoad(track, spline)
	local folder = PartFactory.folder(track, "Road")
	local count = #spline.points
	for i = 1, count do
		-- Alternate heights by 0.02 studs so overlapping slabs never z-fight
		local topY = (i % 2 == 0) and 0 or -0.02
		local cframe, length = spline:segment(i, i % count + 1, 0, topY, Layout.ROAD_THICKNESS)
		local size = Vector3.new(Layout.ROAD_WIDTH, Layout.ROAD_THICKNESS, length * 1.4)
		PartFactory.part(folder, string.format("Road_%03d", i), size, cframe, COLORS.road, {
			material = Enum.Material.Asphalt,
			collide = true,
		})
	end
end

local function buildCurbs(track, spline)
	local folder = PartFactory.folder(track, "Curbs")
	local count = #spline.points
	local offset = Layout.ROAD_WIDTH * 0.5 + Layout.CURB_WIDTH * 0.5
	local index = 0
	for from = 1, count, Layout.CURB_STEP do
		index += 1
		local to = (from - 1 + Layout.CURB_STEP) % count + 1
		local isRed = index % 2 == 0
		for _, side in ipairs(SIDES) do
			local cframe, length = spline:segment(from, to, side * offset, isRed and 0.17 or 0.14, 0.22)
			local size = Vector3.new(Layout.CURB_WIDTH, 0.22, length * 1.30)
			local color = isRed and COLORS.curbRed or COLORS.curbWhite
			PartFactory.part(folder, string.format("Curb_%03d_%s", index, sideName(side)), size, cframe, color, {
				touch = false,
			})
		end
	end
end

local function buildBarriers(track, spline)
	local folder = PartFactory.folder(track, "Barriers")
	local count = #spline.points
	local offset = Layout.ROAD_WIDTH * 0.5 + Layout.CURB_WIDTH + Layout.WALL_THICKNESS * 0.5
	for i = 1, count do
		for _, side in ipairs(SIDES) do
			local cframe, length =
				spline:segment(i, i % count + 1, side * offset, Layout.WALL_HEIGHT, Layout.WALL_HEIGHT)
			local size = Vector3.new(Layout.WALL_THICKNESS, Layout.WALL_HEIGHT, length * 1.45)
			PartFactory.part(folder, string.format("Wall_%03d_%s", i, sideName(side)), size, cframe, COLORS.wall, {
				collide = true,
				touch = false,
			})
		end
	end
end

-- Gates are invisible; the server reads their CFrame and attributes.
local function buildGates(track, spline)
	local folder = PartFactory.folder(track, "Checkpoints")
	for index, gate in ipairs(Layout.GATES) do
		local position, tangent = spline:pointAt(gate.fraction * spline.length)
		local center = position + Vector3.new(0, 5, 0)
		local size = Vector3.new(Layout.GATE_HALF_WIDTH * 2, 10, 1.5)
		local part = PartFactory.part(folder, gate.name, size, CFrame.lookAt(center, center + tangent), COLORS.white, {
			touch = false,
		})
		part.Transparency = 1
		part.CastShadow = false
		part:SetAttribute("GateIndex", index - 1)
		part:SetAttribute("HalfWidth", Layout.GATE_HALF_WIDTH)
	end
end

local function buildBoostPads(track, spline)
	local folder = PartFactory.folder(track, "BoostPads")
	local neon = { material = Enum.Material.Neon, touch = false }
	for padIndex, pad in ipairs(Layout.BOOST_PADS) do
		local position, tangent = spline:pointAt(pad.arc)
		local center = position + Vector3.new(0, 0.10, 0)
		local cframe = CFrame.lookAt(center, center + tangent)
		local part = PartFactory.part(folder, pad.name, Vector3.new(26, 0.2, 11), cframe, COLORS.pad, neon)
		part:SetAttribute("IsBoostPad", true)
		for stripe = -1, 1 do
			local name = string.format("%s_Stripe%d", pad.name, stripe + 2)
			local stripeCFrame = cframe * CFrame.new(0, 0.13, stripe * 3.2)
			local bar = PartFactory.part(folder, name, Vector3.new(20, 0.06, 1.1), stripeCFrame, COLORS.padStripe, neon)
			bar:SetAttribute("PadDeco", "stripe")
			bar:SetAttribute("PadDecoIndex", padIndex * 10 + stripe + 2)
		end
		-- Glowing chevrons that the client pulses in a flowing wave
		for arrow = 0, 2 do
			local z = -3.3 + arrow * 3.3
			for _, side in ipairs(SIDES) do
				local armName = string.format("%s_Arrow%d_%s", pad.name, arrow + 1, sideName(side))
				local armCFrame = cframe * CFrame.new(side * 1.35, 0.2, z) * CFrame.Angles(0, side * math.rad(38), 0)
				local arm =
					PartFactory.part(folder, armName, Vector3.new(3.6, 0.07, 0.42), armCFrame, COLORS.padChevron, neon)
				arm:SetAttribute("PadDeco", "chevron")
				arm:SetAttribute("PadDecoIndex", padIndex * 10 + arrow)
			end
		end
	end
end

local function buildTitleSurface(board, name, face)
	local surface = Create("SurfaceGui", board, {
		Name = name,
		Face = face,
		SizingMode = Enum.SurfaceGuiSizingMode.FixedSize,
		CanvasSize = Vector2.new(600, 100),
		LightInfluence = 0,
		Brightness = 1.15,
	})
	Create("TextLabel", surface, {
		Name = "TitleText",
		Position = UDim2.new(0.09, 0, 0, -2),
		Size = UDim2.new(0.82, 0, 1, -8),
		BackgroundTransparency = 1,
		Font = Enum.Font.FredokaOne,
		TextScaled = true,
		TextColor3 = MASCOT.signCream,
		TextStrokeColor3 = MASCOT.signCoral,
		TextStrokeTransparency = 0.4,
		Text = Config.GAME_TITLE,
	})
	for _, side in ipairs(SIDES) do
		local dot = Create("Frame", surface, {
			Name = "AccentDot" .. sideName(side),
			AnchorPoint = Vector2.new(0.5, 0.5),
			Position = UDim2.fromScale(side < 0 and 0.05 or 0.95, 0.5),
			Size = UDim2.fromOffset(22, 22),
			BackgroundColor3 = side < 0 and MASCOT.mint or MASCOT.pink,
			BorderSizePixel = 0,
		})
		Create("UICorner", dot, { CornerRadius = UDim.new(1, 0) })
	end
end

local function buildStartArch(track, spline)
	local folder = PartFactory.folder(track, "Decor")
	local position, tangent = spline:pointAt(0)
	local arch = CFrame.lookAt(position, position + tangent)
	local right = Vector3.new(-tangent.Z, 0, tangent.X)
	local pillarOffset = Layout.ROAD_WIDTH * 0.5 + Layout.CURB_WIDTH + Layout.WALL_THICKNESS * 0.5

	for _, side in ipairs(SIDES) do
		local base = position + right * (side * pillarOffset) + Vector3.new(0, 8.5, 0)
		local cframe = CFrame.lookAt(base, base + tangent)
		PartFactory.part(folder, "StartPillar" .. sideName(side), Vector3.new(3, 17, 3), cframe, COLORS.wallAccent, {
			collide = true,
		})
	end
	PartFactory.part(folder, "StartBeam", Vector3.new(50, 2.4, 3.4), arch * CFrame.new(0, 16.9, 0), COLORS.archBeam)
	for i = 1, 16 do
		local color = (i % 2 == 0) and COLORS.white or COLORS.black
		local cframe = arch * CFrame.new(-24 + (i - 0.5) * 3.0, 16.9, 0)
		PartFactory.part(folder, string.format("StartChecker%02d", i), Vector3.new(2.9, 1.5, 3.8), cframe, color, {
			touch = false,
		})
	end

	-- Title sign above the checkered banner, readable from both directions
	for _, side in ipairs(SIDES) do
		local cframe = arch * CFrame.new(side * 10, 18.4, 0)
		PartFactory.part(
			folder,
			"TitleSignPost" .. sideName(side),
			Vector3.new(1.2, 1.1, 1.2),
			cframe,
			COLORS.wallAccent
		)
	end
	local signCFrame = arch * CFrame.new(0, 21.9, 0)
	PartFactory.part(folder, "TitleSignFrame", Vector3.new(31.6, 6.6, 0.5), signCFrame, MASCOT.cream, { touch = false })
	local board = PartFactory.part(folder, "TitleSignBoard", Vector3.new(29.6, 4.8, 0.8), signCFrame, MASCOT.signNavy, {
		touch = false,
	})
	buildTitleSurface(board, "TitleSurfaceIncoming", Enum.NormalId.Back)
	buildTitleSurface(board, "TitleSurfaceOutgoing", Enum.NormalId.Front)
end

-- Players appear in the infield for a moment before the race service seats them.
local function buildSpawn(track)
	local spawnPad = PartFactory.part(
		track,
		"KartPitSpawn",
		Vector3.new(14, 0.6, 14),
		CFrame.new(0, -0.2, 112),
		COLORS.spawnPad,
		{ className = "SpawnLocation" }
	)
	spawnPad.Transparency = 0.3
	spawnPad.Neutral = true
	spawnPad.Duration = 0
end

function TrackBuilder.build(spline)
	local track = Instance.new("Model")
	track.Name = "KartTrack"
	buildGround(track)
	buildRoad(track, spline)
	buildCurbs(track, spline)
	buildBarriers(track, spline)
	buildGates(track, spline)
	buildBoostPads(track, spline)
	buildStartArch(track, spline)
	buildSpawn(track)
	return track
end

return TrackBuilder
