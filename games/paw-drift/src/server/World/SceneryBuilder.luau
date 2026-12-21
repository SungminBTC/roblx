--[[
	SceneryBuilder
	Fills the world outside the barriers: stylised trees, bushes and flower beds,
	a ring of distant hills, roofed grandstands with a bobbing crowd, trackside
	props (lamps, flag poles, tyre walls, checkpoint portals, barrier banners) and
	infield landmarks (pond fountain, pit tents, control tower).

	Everything here is anchored, non-colliding decoration placed outside the
	barrier corridor. If ServerStorage.CustomAssets contains a Model matching one of
	the asset names below, that model is cloned in place of the procedural parts:
	  Tree_Round, Tree_Blossom, Tree_Pine, Bush, Flower,
	  Grandstand_Main, Grandstand_Infield
	See docs/toolbox-swap-guide.md.
]]

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local ServerStorage = game:GetService("ServerStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Create = require(ReplicatedStorage:WaitForChild("Common"):WaitForChild("Create"))
local Layout = require(Shared:WaitForChild("TrackLayout"))
local Palette = require(script.Parent:WaitForChild("Palette"))
local PartFactory = require(script.Parent:WaitForChild("PartFactory"))

local S = Palette.scenery
local T = Palette.track
local M = Palette.mascot

local GROUND = Layout.GROUND_TOP
local BARRIER = Layout.ROAD_WIDTH * 0.5 + Layout.CURB_WIDTH + Layout.WALL_THICKNESS
local UPRIGHT = CFrame.Angles(0, 0, math.rad(90)) -- cylinder axis along Y
local SIDES = { -1, 1 }

local TREE_TARGET = 50
local BUSH_TARGET = 40
local FLOWER_TARGET = 22
local HILL_COUNT = 20

-- Keep-out zones for foliage: grandstands, pit area, pond, tower and spawn pad.
local RESERVED_BOXES = {
	{ x1 = -5, x2 = 57, z1 = -58, z2 = -32 },
	{ x1 = 4, x2 = 68, z1 = 30, z2 = 58 },
	{ x1 = -88, x2 = -26, z1 = 28, z2 = 62 },
}
local RESERVED_DISCS = {
	{ x = 0, z = 150, r = 29 },
	{ x = 72, z = 100, r = 13 },
	{ x = 0, z = 112, r = 12 },
}

local SceneryBuilder = {}

-- Deterministic RNG (Lehmer), so every server builds the same map.
local function makeRng(seed)
	local state = seed
	return function(min, max)
		state = (state * 16807) % 2147483647
		local t = state / 2147483647
		if min then
			if max then
				return min + (max - min) * t
			end
			return min * t
		end
		return t
	end
end

local function nearestDistance(points, x, z)
	local best = math.huge
	for _, p in ipairs(points) do
		local dx, dz = p.X - x, p.Z - z
		local d = dx * dx + dz * dz
		if d < best then
			best = d
		end
	end
	return math.sqrt(best)
end

local function hash01(seed)
	local v = math.sin(seed * 12.9898 + 78.233) * 43758.5453
	return v - math.floor(v)
end

-- Custom asset hooks ---------------------------------------------------------

local function customTemplate(name)
	local root = ServerStorage:FindFirstChild("CustomAssets")
	if root == nil then
		return nil
	end
	local template = root:FindFirstChild(name)
	if template and template:IsA("Model") then
		return template
	end
	return nil
end

local function scaleModel(model, factor)
	if factor == nil or factor == 1 then
		return
	end
	local pivot = model.PrimaryPart
	if pivot == nil then
		for _, d in ipairs(model:GetDescendants()) do
			if d:IsA("BasePart") then
				pivot = d
				break
			end
		end
	end
	if pivot == nil then
		return
	end
	local origin = pivot.Position
	for _, d in ipairs(model:GetDescendants()) do
		if d:IsA("BasePart") then
			local newPosition = origin + (d.Position - origin) * factor
			d.Size = d.Size * factor
			d.CFrame = CFrame.new(newPosition - d.Position) * d.CFrame
		end
	end
end

local function placeCustom(parent, template, name, cframe, factor)
	local clone = template:Clone()
	clone.Name = name
	for _, d in ipairs(clone:GetDescendants()) do
		if d:IsA("BasePart") then
			d.Anchored = true
			d.CanCollide = false
		end
	end
	if clone.PrimaryPart == nil then
		for _, d in ipairs(clone:GetDescendants()) do
			if d:IsA("BasePart") then
				clone.PrimaryPart = d
				break
			end
		end
	end
	scaleModel(clone, factor)
	if clone.PrimaryPart then
		clone:PivotTo(cframe)
	end
	clone.Parent = parent
	return clone
end

-- Placement bookkeeping ------------------------------------------------------

local function newContext(spline)
	local ctx = {
		spline = spline,
		points = spline.points,
		spots = {}, -- { x, z, r } already occupied
	}
	-- Mascots count as occupied spots so foliage never grows into them
	for _, spec in ipairs(Layout.MASCOTS) do
		local pos, tangent = spline:pointAt(spec.arc)
		local right = Vector3.new(-tangent.Z, 0, tangent.X)
		local p = pos + right * spec.lateral
		table.insert(ctx.spots, { x = p.X, z = p.Z, r = 2.7 * spec.scale + 1.4 })
	end
	return ctx
end

local function canPlace(ctx, x, z, r, minTrackClear)
	if x - r < -444 or x + r > 444 or z - r < -140 or z + r > 410 then
		return false
	end
	for _, box in ipairs(RESERVED_BOXES) do
		if x + r > box.x1 and x - r < box.x2 and z + r > box.z1 and z - r < box.z2 then
			return false
		end
	end
	for _, disc in ipairs(RESERVED_DISCS) do
		local dx, dz = x - disc.x, z - disc.z
		if dx * dx + dz * dz < (disc.r + r) * (disc.r + r) then
			return false
		end
	end
	if nearestDistance(ctx.points, x, z) - r < BARRIER + minTrackClear then
		return false
	end
	for _, spot in ipairs(ctx.spots) do
		local dx, dz = x - spot.x, z - spot.z
		local need = r + spot.r + 1.0
		if dx * dx + dz * dz < need * need then
			return false
		end
	end
	return true
end

local function occupy(ctx, x, z, r)
	table.insert(ctx.spots, { x = x, z = z, r = r })
end

-- Places a model whose parts were built around its own origin; `PivotLift` is
-- how far above the grass the primary part sits.
local function placeModel(model, parent, x, z)
	local lift = model:GetAttribute("PivotLift") or 0
	model:PivotTo(CFrame.new(x, GROUND + lift, z))
	model.Parent = parent
end

-- Foliage --------------------------------------------------------------------

local function canopyPart(model, name, size, cframe, color)
	return PartFactory.part(model, name, size, cframe, color, {
		material = Enum.Material.Grass,
		shape = Enum.PartType.Ball,
		touch = false,
	})
end

local function buildRoundTree(name, rng)
	local model = Instance.new("Model")
	model.Name = name
	local scale = 0.82 + rng() * 0.45
	local palette = { S.leaf, S.leafLight, S.leafDeep, S.leafMint }
	local leaf = palette[math.floor(rng() * #palette) + 1]
	local leaf2 = palette[math.floor(rng() * #palette) + 1]
	local trunk = PartFactory.part(
		model,
		"Trunk",
		Vector3.new(1.4, 6.0, 1.4) * scale,
		CFrame.new(0, 0, 0),
		rng() < 0.5 and S.trunk or S.trunkDark,
		{ material = Enum.Material.Wood, touch = false }
	)
	canopyPart(model, "CanopyLow", Vector3.new(5.4, 4.6, 5.4) * scale, CFrame.new(0, 3.4 * scale, 0), leaf)
	canopyPart(
		model,
		"CanopyHigh",
		Vector3.new(3.7, 3.3, 3.7) * scale,
		CFrame.new(0.9 * scale, 5.5 * scale, -0.4 * scale),
		leaf2
	)
	model.PrimaryPart = trunk
	model:SetAttribute("PivotLift", 3.0 * scale)
	model:SetAttribute("FoliageRadius", 4.2 * scale)
	return model
end

local function buildBlossomTree(name, rng)
	local model = Instance.new("Model")
	model.Name = name
	local scale = 0.85 + rng() * 0.42
	local trunk = PartFactory.part(
		model,
		"Trunk",
		Vector3.new(1.3, 5.6, 1.3) * scale,
		CFrame.new(0, 0, 0),
		S.trunkDark,
		{ material = Enum.Material.Wood, touch = false }
	)
	canopyPart(model, "CanopyLow", Vector3.new(5.2, 4.4, 5.2) * scale, CFrame.new(0, 3.2 * scale, 0), S.blossom)
	canopyPart(
		model,
		"CanopyHigh",
		Vector3.new(3.5, 3.1, 3.5) * scale,
		CFrame.new(-0.8 * scale, 5.2 * scale, 0.5 * scale),
		S.blossomPale
	)
	canopyPart(
		model,
		"CanopySide",
		Vector3.new(2.6, 2.5, 2.6) * scale,
		CFrame.new(1.8 * scale, 3.8 * scale, 0.8 * scale),
		S.blossom
	)
	model.PrimaryPart = trunk
	model:SetAttribute("PivotLift", 2.8 * scale)
	model:SetAttribute("FoliageRadius", 4.2 * scale)
	return model
end

local function buildPineTree(name, rng)
	local model = Instance.new("Model")
	model.Name = name
	local scale = 0.82 + rng() * 0.4
	local trunk = PartFactory.part(
		model,
		"Trunk",
		Vector3.new(1.2, 5.2, 1.2) * scale,
		CFrame.new(0, 0, 0),
		S.trunkDark,
		{ material = Enum.Material.Wood, touch = false }
	)
	canopyPart(model, "TierLow", Vector3.new(5.6, 3.2, 5.6) * scale, CFrame.new(0, 2.4 * scale, 0), S.pine)
	canopyPart(model, "TierMid", Vector3.new(4.2, 2.8, 4.2) * scale, CFrame.new(0, 4.6 * scale, 0), S.leafDeep)
	canopyPart(model, "TierTop", Vector3.new(2.7, 2.4, 2.7) * scale, CFrame.new(0, 6.6 * scale, 0), S.leaf)
	model.PrimaryPart = trunk
	model:SetAttribute("PivotLift", 2.6 * scale)
	model:SetAttribute("FoliageRadius", 4.3 * scale)
	return model
end

local function buildBush(name, rng)
	local model = Instance.new("Model")
	model.Name = name
	local scale = 0.8 + rng() * 0.55
	local color = rng() < 0.5 and S.bush or S.bushLight
	local main = canopyPart(model, "BushMain", Vector3.new(3.4, 2.5, 3.4) * scale, CFrame.new(0, 0, 0), color)
	if rng() < 0.55 then
		canopyPart(
			model,
			"BushSide",
			Vector3.new(2.2, 1.8, 2.2) * scale,
			CFrame.new(1.4 * scale, -0.2 * scale, 0.6 * scale),
			rng() < 0.5 and S.bushLight or S.leafMint
		)
	end
	model.PrimaryPart = main
	model:SetAttribute("PivotLift", 1.0 * scale)
	model:SetAttribute("FoliageRadius", 2.5 * scale)
	return model
end

local function buildFlowerBed(name, rng)
	local model = Instance.new("Model")
	model.Name = name
	local palette = { S.flowerPink, S.flowerGold, S.flowerSky, S.flowerWhite, S.flowerViolet }
	local primary = PartFactory.part(
		model,
		"Flower1",
		Vector3.new(0.95, 0.85, 0.95),
		CFrame.new(0, 0, 0),
		palette[math.floor(rng() * #palette) + 1],
		{ material = Enum.Material.Grass, shape = Enum.PartType.Ball, touch = false }
	)
	for i = 2, 3 do
		local angle = (i - 1) * 2.1 + rng() * 0.8
		local radius = 0.9 + rng() * 0.7
		PartFactory.part(
			model,
			"Flower" .. i,
			Vector3.new(0.95, 0.85, 0.95),
			CFrame.new(math.cos(angle) * radius, 0, math.sin(angle) * radius),
			palette[math.floor(rng() * #palette) + 1],
			{ material = Enum.Material.Grass, shape = Enum.PartType.Ball, touch = false }
		)
	end
	model.PrimaryPart = primary
	model:SetAttribute("PivotLift", 0.45)
	model:SetAttribute("FoliageRadius", 2.0)
	return model
end

local function buildFoliage(parent, ctx)
	local folder = PartFactory.folder(parent, "Foliage")
	local rng = makeRng(20261221)
	local counts = { Tree = 0, Bush = 0, Flower = 0, Custom = 0 }

	local function randomPosition(minClear)
		local arc = rng() * ctx.spline.length
		local side = rng() < 0.5 and -1 or 1
		local lateral = side * (BARRIER + minClear + rng() * 52)
		local pos, tangent = ctx.spline:pointAt(arc)
		local right = Vector3.new(-tangent.Z, 0, tangent.X)
		return pos + right * lateral
	end

	-- Trees: round, blossom and pine variants
	local treeNames = { "Tree_Round", "Tree_Blossom", "Tree_Pine" }
	local treeBuilders = { buildRoundTree, buildBlossomTree, buildPineTree }
	local treeKinds = { "Round", "Blossom", "Pine" }
	local attempts = 0
	while counts.Tree < TREE_TARGET and attempts < TREE_TARGET * 30 do
		attempts += 1
		local kind = math.floor(rng() * 3) + 1
		local p = randomPosition(12)
		if canPlace(ctx, p.X, p.Z, 4.4, 3.0) then
			local name = string.format("Tree_%03d", counts.Tree + 1)
			local template = customTemplate(treeNames[kind])
			local model
			if template then
				model = placeCustom(folder, template, name, CFrame.new(p.X, GROUND, p.Z), 1)
				counts.Custom += 1
			else
				model = treeBuilders[kind](name, rng)
				placeModel(model, folder, p.X, p.Z)
			end
			model:SetAttribute("FoliageKind", "Tree")
			model:SetAttribute("TreeVariant", treeKinds[kind])
			occupy(ctx, p.X, p.Z, 3.6)
			counts.Tree += 1
		end
	end

	-- Bushes
	attempts = 0
	while counts.Bush < BUSH_TARGET and attempts < BUSH_TARGET * 30 do
		attempts += 1
		local p = randomPosition(6)
		if canPlace(ctx, p.X, p.Z, 2.5, 1.5) then
			local name = string.format("Bush_%03d", counts.Bush + 1)
			local template = customTemplate("Bush")
			local model
			if template then
				model = placeCustom(folder, template, name, CFrame.new(p.X, GROUND, p.Z), 1)
				counts.Custom += 1
			else
				model = buildBush(name, rng)
				placeModel(model, folder, p.X, p.Z)
			end
			model:SetAttribute("FoliageKind", "Bush")
			occupy(ctx, p.X, p.Z, 2.0)
			counts.Bush += 1
		end
	end

	-- Flower beds
	attempts = 0
	while counts.Flower < FLOWER_TARGET and attempts < FLOWER_TARGET * 40 do
		attempts += 1
		local p = randomPosition(3.5)
		if canPlace(ctx, p.X, p.Z, 2.0, 0.8) then
			local name = string.format("FlowerBed_%03d", counts.Flower + 1)
			local template = customTemplate("Flower")
			local model
			if template then
				model = placeCustom(folder, template, name, CFrame.new(p.X, GROUND, p.Z), 1)
				counts.Custom += 1
			else
				model = buildFlowerBed(name, rng)
				placeModel(model, folder, p.X, p.Z)
			end
			model:SetAttribute("FoliageKind", "Flower")
			occupy(ctx, p.X, p.Z, 1.8)
			counts.Flower += 1
		end
	end

	folder:SetAttribute("TreeCount", counts.Tree)
	folder:SetAttribute("BushCount", counts.Bush)
	folder:SetAttribute("FlowerCount", counts.Flower)
	folder:SetAttribute("CustomAssetCount", counts.Custom)
	return folder, counts
end

-- Distant hills --------------------------------------------------------------

local function buildHills(parent, ctx)
	local folder = PartFactory.folder(parent, "Hills")
	local hills = 0
	local palette = { S.hillGreen, S.hillLight, S.hillPastel, S.hillFar }
	for i = 1, HILL_COUNT do
		local angle = (i - 1) / HILL_COUNT * math.pi * 2 + 0.13
		local x = math.cos(angle) * 500
		local z = 135 + math.sin(angle) * 330
		local near = nearestDistance(ctx.points, x, z)
		local width = 120 + hash01(i * 3.1) * 80
		-- Shrink any hill whose footprint would come too close to the track
		local maxWidth = (near - BARRIER - 30) * 2
		width = math.min(width, math.max(80, maxWidth))
		local height = 22 + hash01(i * 7.7) * 34
		local depth = width * (0.72 + hash01(i * 5.3) * 0.25)
		local sizeY = height * 2.3
		local centerY = GROUND + height - sizeY * 0.5
		local hill = PartFactory.part(
			folder,
			string.format("Hill_%02d", i),
			Vector3.new(width, sizeY, depth),
			CFrame.new(x, centerY, z),
			palette[(i % #palette) + 1],
			{ material = Enum.Material.Grass, shape = Enum.PartType.Ball, touch = false }
		)
		hill.CastShadow = false
		hills += 1
		if height > 38 and i % 3 == 0 then
			local cap = PartFactory.part(
				folder,
				string.format("HillSnow_%02d", i),
				Vector3.new(width * 0.54, sizeY * 0.54, depth * 0.54),
				CFrame.new(x, centerY + height * 0.48, z),
				S.snow,
				{ material = Enum.Material.Snow, shape = Enum.PartType.Ball, touch = false }
			)
			cap.CastShadow = false
		end
	end
	folder:SetAttribute("HillCount", hills)
	return folder, hills
end

-- Grandstands ----------------------------------------------------------------

local SPECTATOR_SPOTS = { -22.5, -13.5, -4.5, 4.5, 13.5, 22.5 }

local function buildGrandstand(parent, name, position, toward, length, accent)
	local template = customTemplate(name)
	if template then
		local clone = placeCustom(parent, template, name, CFrame.lookAt(position, position + toward), 1)
		clone:SetAttribute("Grandstand", true)
		return clone, 0
	end
	local model = Instance.new("Model")
	model.Name = name
	model:SetAttribute("Grandstand", true)
	local root = CFrame.lookAt(position, position + toward)
	local rng = makeRng(#name * 977 + math.floor(position.X * 10))

	local function add(partName, size, localCFrame, color, material)
		return PartFactory.part(model, partName, size, root * localCFrame, color, {
			material = material,
			touch = false,
		})
	end

	-- Three stepped seating tiers rising away from the track
	local tiers = 3
	for tier = 1, tiers do
		local tierColor = tier % 2 == 0 and S.concrete or S.standWhite
		add(
			string.format("Tier%d", tier),
			Vector3.new(length, 1.6, 3.4),
			CFrame.new(0, GROUND + (tier - 0.5) * 1.6, (tier - 0.5) * 3.4),
			tierColor,
			Enum.Material.Concrete
		)
	end
	add(
		"BackWall",
		Vector3.new(length + 2, 7.6, 1.0),
		CFrame.new(0, GROUND + 3.8, tiers * 3.4 + 0.8),
		S.concreteDark,
		Enum.Material.Concrete
	)
	for _, side in ipairs(SIDES) do
		add(
			"SideWall" .. (side < 0 and "L" or "R"),
			Vector3.new(1.0, 6.2, tiers * 3.4 + 1.2),
			CFrame.new(side * (length * 0.5 + 0.5), GROUND + 3.1, tiers * 1.7 + 0.4),
			accent,
			Enum.Material.SmoothPlastic
		)
	end
	-- Front fascia with a title board
	local fascia = add(
		"Fascia",
		Vector3.new(length + 2, 1.9, 0.6),
		CFrame.new(0, GROUND + 1.35, -1.8),
		accent,
		Enum.Material.SmoothPlastic
	)
	local surface = Create("SurfaceGui", fascia, {
		Name = "FasciaSign",
		Face = Enum.NormalId.Front,
		SizingMode = Enum.SurfaceGuiSizingMode.FixedSize,
		CanvasSize = Vector2.new(900, 70),
		LightInfluence = 0,
		Brightness = 1.1,
	})
	Create("TextLabel", surface, {
		Name = "FasciaText",
		Size = UDim2.fromScale(1, 1),
		BackgroundTransparency = 1,
		Font = Enum.Font.FredokaOne,
		TextScaled = true,
		TextColor3 = S.standWhite,
		Text = "PAW DRIFT!",
	})

	-- Roof with stripes and posts
	local roofY = GROUND + 9.4
	add(
		"Roof",
		Vector3.new(length + 5, 0.7, tiers * 3.4 + 4.2),
		CFrame.new(0, roofY, tiers * 1.7 + 0.6) * CFrame.Angles(math.rad(-4), 0, 0),
		S.roof,
		Enum.Material.SmoothPlastic
	)
	for i = -1, 1 do
		add(
			"RoofStripe" .. (i + 2),
			Vector3.new(3.2, 0.75, tiers * 3.4 + 4.3),
			CFrame.new(i * (length * 0.3), roofY + 0.02, tiers * 1.7 + 0.6) * CFrame.Angles(math.rad(-4), 0, 0),
			S.roofStripe,
			Enum.Material.SmoothPlastic
		)
	end
	for _, side in ipairs(SIDES) do
		for post = 0, 1 do
			add(
				string.format("RoofPost%d%s", post + 1, side < 0 and "L" or "R"),
				Vector3.new(0.55, 9.2, 0.55),
				CFrame.new(side * (length * 0.5 - 1.5), GROUND + 4.6, post == 0 and 0.2 or tiers * 3.4 + 0.6),
				S.concreteDark,
				Enum.Material.Metal
			)
		end
	end

	-- Spectators: a block body and a bobbing ball head per person
	local spectators = 0
	for tier = 1, tiers do
		local seatY = GROUND + tier * 1.6
		local seatZ = (tier - 0.5) * 3.4
		for _, offset in ipairs(SPECTATOR_SPOTS) do
			spectators += 1
			local x = offset + (rng() - 0.5) * 1.6
			local jitter = (rng() - 0.5) * 0.3
			local bodyColor = S.crowdBodies[math.floor(rng() * #S.crowdBodies) + 1]
			local headColor = S.crowdHeads[math.floor(rng() * #S.crowdHeads) + 1]
			PartFactory.part(
				model,
				string.format("SpectatorBody_%d_%d", tier, spectators),
				Vector3.new(1.6, 1.5, 1.0),
				root * CFrame.new(x, seatY + 0.75, seatZ + jitter),
				bodyColor,
				{ touch = false }
			)
			local head = PartFactory.part(
				model,
				string.format("SpectatorHead_%d_%d", tier, spectators),
				Vector3.new(0.95, 0.95, 0.95),
				root * CFrame.new(x, seatY + 1.9, seatZ + jitter),
				headColor,
				{ shape = Enum.PartType.Ball, touch = false }
			)
			head:SetAttribute("MascotMode", "bob")
			head:SetAttribute("MascotAmp", 0.9)
			head:SetAttribute("MascotSway", 0)
			head:SetAttribute("MascotFreq", 0.9 + rng() * 0.5)
			head:SetAttribute("MascotPhase", rng() * math.pi * 2)
		end
	end

	model.PrimaryPart = model:FindFirstChild("Tier1")
	return model, spectators
end

-- Trackside props ------------------------------------------------------------

local function facingTrack(spline, arc, lateral)
	local pos, tangent = spline:pointAt(arc)
	local right = Vector3.new(-tangent.Z, 0, tangent.X)
	local p = pos + right * lateral
	local toward = right * (lateral < 0 and 1 or -1)
	return p, tangent, toward
end

local function buildLamp(name, pos, toward)
	local model = Instance.new("Model")
	model.Name = name
	model:SetAttribute("PropKind", "Lamp")
	local root =
		CFrame.lookAt(Vector3.new(pos.X, GROUND, pos.Z), Vector3.new(pos.X + toward.X, GROUND, pos.Z + toward.Z))
	local pole = PartFactory.part(
		model,
		"LampPole",
		Vector3.new(0.7, 8.6, 0.7),
		root * CFrame.new(0, 4.3, 0),
		S.lampPole,
		{ material = Enum.Material.Metal, touch = false }
	)
	PartFactory.part(
		model,
		"LampArm",
		Vector3.new(0.45, 0.45, 2.0),
		root * CFrame.new(0, 8.35, -0.8),
		S.lampPole,
		{ material = Enum.Material.Metal, touch = false }
	)
	PartFactory.part(
		model,
		"LampBulb",
		Vector3.new(1.1, 1.1, 1.1),
		root * CFrame.new(0, 7.85, -1.8),
		S.bulb,
		{ material = Enum.Material.Neon, shape = Enum.PartType.Ball, touch = false }
	)
	model.PrimaryPart = pole
	return model
end

local FLAG_COLORS = { S.flowerPink, S.leafMint, S.flowerSky, S.flowerGold, S.standCoral }

local function buildFlagPole(name, pos, tangent, color)
	local model = Instance.new("Model")
	model.Name = name
	model:SetAttribute("PropKind", "Flag")
	local root =
		CFrame.lookAt(Vector3.new(pos.X, GROUND, pos.Z), Vector3.new(pos.X + tangent.X, GROUND, pos.Z + tangent.Z))
	local pole = PartFactory.part(
		model,
		"FlagPole",
		Vector3.new(0.38, 9.0, 0.38),
		root * CFrame.new(0, 4.5, 0),
		T.white,
		{ material = Enum.Material.Metal, touch = false }
	)
	PartFactory.part(
		model,
		"FlagCloth",
		Vector3.new(0.16, 1.5, 2.5),
		root * CFrame.new(0, 7.7, 1.35),
		color,
		{ touch = false }
	)
	PartFactory.part(
		model,
		"FlagTop",
		Vector3.new(0.72, 0.72, 0.72),
		root * CFrame.new(0, 9.25, 0),
		S.flowerGold,
		{ material = Enum.Material.Neon, shape = Enum.PartType.Ball, touch = false }
	)
	model.PrimaryPart = pole
	return model
end

local function buildTireStack(name, pos, tangent, accent)
	local model = Instance.new("Model")
	model.Name = name
	model:SetAttribute("PropKind", "TireWall")
	local root =
		CFrame.lookAt(Vector3.new(pos.X, GROUND, pos.Z), Vector3.new(pos.X + tangent.X, GROUND, pos.Z + tangent.Z))
	local positions = {
		{ x = -2.3, y = 0.42, color = T.tire },
		{ x = 0, y = 0.42, color = accent },
		{ x = 2.3, y = 0.42, color = T.tire },
		{ x = -1.15, y = 1.24, color = T.tire },
		{ x = 1.15, y = 1.24, color = accent },
	}
	local first = nil
	for i, spec in ipairs(positions) do
		local tire = PartFactory.part(
			model,
			"Tire" .. i,
			Vector3.new(0.84, 2.1, 2.1),
			root * CFrame.new(spec.x, spec.y, 0) * UPRIGHT,
			spec.color,
			{ material = Enum.Material.Rubber, shape = Enum.PartType.Cylinder, touch = false }
		)
		if first == nil then
			first = tire
		end
	end
	model.PrimaryPart = first
	return model
end

local BANNER_STYLES = {
	{ text = "PAW DRIFT!", color = S.standBlue, ink = S.standWhite },
	{ text = "TURBO!", color = S.standCoral, ink = S.standWhite },
	{ text = "BOOST!", color = S.standMint, ink = M.signNavy },
	{ text = "DRIFT!", color = S.standGold, ink = M.signNavy },
	{ text = "N2O!", color = S.standSky, ink = M.signNavy },
	{ text = "GO GO GO!", color = S.standPink, ink = M.signNavy },
	{ text = "PAW POWER!", color = S.standBlue, ink = S.standWhite },
	{ text = "TURBO!", color = S.standRed, ink = S.standWhite },
}

-- An original little paw print drawn with Frames (no external icons).
local function addPawIcon(surface, ink)
	local paw = Create("Frame", surface, {
		Name = "PawIcon",
		AnchorPoint = Vector2.new(0, 0.5),
		Position = UDim2.fromScale(0.03, 0.5),
		Size = UDim2.fromScale(0.13, 0.72),
		BackgroundTransparency = 1,
	})
	local function dot(name, x, y, w, h)
		local frame = Create("Frame", paw, {
			Name = name,
			AnchorPoint = Vector2.new(0.5, 0.5),
			Position = UDim2.fromScale(x, y),
			Size = UDim2.fromScale(w, h),
			BackgroundColor3 = ink,
			BorderSizePixel = 0,
		})
		Create("UICorner", frame, { CornerRadius = UDim.new(1, 0) })
		return frame
	end
	dot("Pad", 0.5, 0.66, 0.58, 0.5)
	dot("Toe1", 0.16, 0.34, 0.26, 0.34)
	dot("Toe2", 0.39, 0.18, 0.26, 0.36)
	dot("Toe3", 0.62, 0.18, 0.26, 0.36)
	dot("Toe4", 0.85, 0.34, 0.26, 0.34)
	return paw
end

local function addBoardSurface(board, face, text, ink, withPaw)
	local surface = Create("SurfaceGui", board, {
		Name = "Banner" .. face.Name,
		Face = face,
		SizingMode = Enum.SurfaceGuiSizingMode.FixedSize,
		CanvasSize = Vector2.new(600, 110),
		LightInfluence = 0,
		Brightness = 1.15,
	})
	if withPaw then
		addPawIcon(surface, ink)
	end
	Create("TextLabel", surface, {
		Name = "BannerText",
		Position = withPaw and UDim2.fromScale(0.17, 0) or UDim2.fromScale(0, 0),
		Size = withPaw and UDim2.fromScale(0.81, 1) or UDim2.fromScale(1, 1),
		BackgroundTransparency = 1,
		Font = Enum.Font.FredokaOne,
		TextScaled = true,
		TextColor3 = ink,
		TextStrokeColor3 = ink,
		TextStrokeTransparency = 0.85,
		Text = text,
	})
	return surface
end

local function buildBarrierBanner(name, pos, tangent, style, index)
	local model = Instance.new("Model")
	model.Name = name
	model:SetAttribute("AboveTrack", true)
	local board = PartFactory.part(
		model,
		"BannerBoard",
		Vector3.new(0.36, 1.8, 9.2),
		CFrame.lookAt(
			Vector3.new(pos.X, 3.6 + 0.95, pos.Z),
			Vector3.new(pos.X + tangent.X, 3.6 + 0.95, pos.Z + tangent.Z)
		),
		style.color,
		{ touch = false }
	)
	addBoardSurface(board, Enum.NormalId.Left, style.text, style.ink, index % 2 == 1)
	addBoardSurface(board, Enum.NormalId.Right, style.text, style.ink, index % 2 == 0)
	board:SetAttribute("AboveTrack", true)
	model.PrimaryPart = board
	return model
end

local function buildCheckpointPortal(name, spline, fraction, accent, index)
	local position, tangent = spline:pointAt(fraction * spline.length)
	local right = Vector3.new(-tangent.Z, 0, tangent.X)
	local model = Instance.new("Model")
	model.Name = name
	model:SetAttribute("PropKind", "CheckpointPortal")

	local pillarOffset = BARRIER + 1.7
	local pillarHeight = 7.2
	local first = nil
	for _, side in ipairs(SIDES) do
		local p = position + right * (side * pillarOffset)
		local pillar = PartFactory.part(
			model,
			"PortalPillar" .. (side < 0 and "L" or "R"),
			Vector3.new(1.2, pillarHeight, 1.2),
			CFrame.lookAt(
				Vector3.new(p.X, GROUND + pillarHeight * 0.5, p.Z),
				Vector3.new(p.X + tangent.X, GROUND + pillarHeight * 0.5, p.Z + tangent.Z)
			),
			accent,
			{ touch = false }
		)
		if first == nil then
			first = pillar
		end
		PartFactory.part(
			model,
			"PortalLight" .. (side < 0 and "L" or "R"),
			Vector3.new(1.0, 1.0, 1.0),
			CFrame.new(p.X, GROUND + pillarHeight + 0.3, p.Z),
			S.bulb,
			{ material = Enum.Material.Neon, shape = Enum.PartType.Ball, touch = false }
		)
	end
	local beam = PartFactory.part(
		model,
		"PortalBeam",
		Vector3.new(pillarOffset * 2 + 1.2, 1.4, 1.3),
		CFrame.lookAt(
			Vector3.new(position.X, GROUND + pillarHeight + 0.1, position.Z),
			Vector3.new(position.X + tangent.X, GROUND + pillarHeight + 0.1, position.Z + tangent.Z)
		),
		accent,
		{ touch = false }
	)
	beam:SetAttribute("AboveTrack", true)
	addBoardSurface(beam, Enum.NormalId.Back, string.format("CHECKPOINT %d", index), S.standWhite, true)
	addBoardSurface(beam, Enum.NormalId.Front, "PAW DRIFT!", S.standWhite, true)
	model.PrimaryPart = first
	return model
end

local function buildTrackside(parent, ctx)
	local folder = PartFactory.folder(parent, "Trackside")
	local spline = ctx.spline
	local counts = { Lamp = 0, Flag = 0, Tire = 0, Banner = 0, Portal = 0 }

	-- Lamps along both sides, avoiding mascots and other props
	local lampArcs = { -70, 60, 210, 330, 480, 620, 760, 900, 1050, 1200, 1420, 1560 }
	for i, arc in ipairs(lampArcs) do
		local side = (i % 2 == 0) and 1 or -1
		local pos, _, toward = facingTrack(spline, arc, side * (BARRIER + 3.4))
		if canPlace(ctx, pos.X, pos.Z, 1.2, 0.8) then
			local model = buildLamp(string.format("Lamp_%02d", i), pos, toward)
			model:SetAttribute("PropRadius", 1.2)
			model.Parent = folder
			occupy(ctx, pos.X, pos.Z, 1.2)
			counts.Lamp += 1
		end
	end

	-- Colour flag poles around the corners
	local flagArcs = { 400, 500, 575, 1010, 1110, 1275, 1400, 1520, 1690, 225 }
	for i, arc in ipairs(flagArcs) do
		local side = (i % 2 == 0) and 1 or -1
		local pos, tangent = facingTrack(spline, arc, side * (BARRIER + 4.8))
		if canPlace(ctx, pos.X, pos.Z, 1.3, 1.0) then
			local color = FLAG_COLORS[(i - 1) % #FLAG_COLORS + 1]
			local model = buildFlagPole(string.format("FlagPole_%02d", i), pos, tangent, color)
			model:SetAttribute("PropRadius", 1.3)
			model.Parent = folder
			occupy(ctx, pos.X, pos.Z, 1.3)
			counts.Flag += 1
		end
	end

	-- Tyre walls at the outside of corners
	local tireSpecs = {
		{ arc = 500, side = -1, accent = S.standRed },
		{ arc = 1140, side = -1, accent = S.standWhite },
		{ arc = 1370, side = -1, accent = S.standGold },
		{ arc = 1640, side = -1, accent = S.standRed },
		{ arc = 470, side = 1, accent = S.standWhite },
		{ arc = 1100, side = 1, accent = S.standGold },
		{ arc = 1350, side = 1, accent = S.standRed },
		{ arc = 1620, side = 1, accent = S.standWhite },
	}
	for i, spec in ipairs(tireSpecs) do
		local pos, tangent = facingTrack(spline, spec.arc, spec.side * (BARRIER + 4.8))
		if canPlace(ctx, pos.X, pos.Z, 3.6, 1.0) then
			local model = buildTireStack(string.format("TireWall_%02d", i), pos, tangent, spec.accent)
			model:SetAttribute("PropRadius", 3.6)
			model.Parent = folder
			occupy(ctx, pos.X, pos.Z, 3.6)
			counts.Tire += 1
		end
	end

	-- Banner boards mounted on top of the barrier
	local bannerArcs = { -95, -35, 45, 150, 300, 390, 525, 690, 830, 950, 1150, 1250, 1700, 165 }
	for i, arc in ipairs(bannerArcs) do
		local side = (i % 2 == 0) and 1 or -1
		local pos, tangent = facingTrack(spline, arc, side * (BARRIER - Layout.WALL_THICKNESS * 0.5))
		local style = BANNER_STYLES[(i - 1) % #BANNER_STYLES + 1]
		local model = buildBarrierBanner(string.format("Banner_%02d", i), pos, tangent, style, i)
		model.Parent = folder
		counts.Banner += 1
	end

	-- Small checkpoint portals over the four timing gates
	local gateAccents = { S.standMint, S.standSky, S.standCoral, S.standGold }
	for index = 2, #Layout.GATES do
		local gate = Layout.GATES[index]
		local accent = gateAccents[(index - 1) % #gateAccents + 1]
		local portal = buildCheckpointPortal(
			string.format("CheckpointPortal_%d", index - 1),
			spline,
			gate.fraction,
			accent,
			index - 1
		)
		portal.Parent = folder
		counts.Portal += 1
	end

	folder:SetAttribute("LampCount", counts.Lamp)
	folder:SetAttribute("FlagCount", counts.Flag)
	folder:SetAttribute("TireStackCount", counts.Tire)
	folder:SetAttribute("BannerCount", counts.Banner)
	folder:SetAttribute("CheckpointPortalCount", counts.Portal)
	return folder, counts
end

-- Infield landmarks ----------------------------------------------------------

local function buildPond(parent)
	local model = Instance.new("Model")
	model.Name = "PondFountain"
	model:SetAttribute("Landmark", "Pond")
	local cx, cz = 0, 150
	local water = PartFactory.part(
		model,
		"PondWater",
		Vector3.new(0.35, 40, 40),
		CFrame.new(cx, GROUND + 0.08, cz) * UPRIGHT,
		S.water,
		{ material = Enum.Material.Glass, shape = Enum.PartType.Cylinder, touch = false }
	)
	water.Transparency = 0.15
	local stones = 12
	for i = 0, stones - 1 do
		local angle = i / stones * math.pi * 2
		local dir = Vector3.new(math.cos(angle), 0, math.sin(angle))
		local tangent = Vector3.new(-math.sin(angle), 0, math.cos(angle))
		local p = Vector3.new(cx, GROUND + 0.32, cz) + dir * 20
		PartFactory.part(
			model,
			string.format("PondStone_%02d", i + 1),
			Vector3.new(1.8, 0.9, 4.8),
			CFrame.lookAt(p, p + tangent),
			i % 2 == 0 and S.stone or S.stoneDark,
			{ material = Enum.Material.Concrete, touch = false }
		)
	end
	PartFactory.part(
		model,
		"FountainBase",
		Vector3.new(1.1, 6.4, 6.4),
		CFrame.new(cx, GROUND + 0.65, cz) * UPRIGHT,
		S.stone,
		{
			shape = Enum.PartType.Cylinder,
			material = Enum.Material.Concrete,
			touch = false,
		}
	)
	PartFactory.part(
		model,
		"FountainColumn",
		Vector3.new(3.4, 1.7, 1.7),
		CFrame.new(cx, GROUND + 2.4, cz) * UPRIGHT,
		S.stoneDark,
		{
			shape = Enum.PartType.Cylinder,
			material = Enum.Material.Concrete,
			touch = false,
		}
	)
	PartFactory.part(
		model,
		"FountainBowl",
		Vector3.new(0.55, 7.4, 7.4),
		CFrame.new(cx, GROUND + 4.3, cz) * UPRIGHT,
		S.stone,
		{
			shape = Enum.PartType.Cylinder,
			material = Enum.Material.Concrete,
			touch = false,
		}
	)
	PartFactory.part(
		model,
		"FountainWater",
		Vector3.new(0.22, 6.4, 6.4),
		CFrame.new(cx, GROUND + 4.65, cz) * UPRIGHT,
		S.waterBright,
		{
			shape = Enum.PartType.Cylinder,
			material = Enum.Material.Neon,
			touch = false,
		}
	)
	PartFactory.part(
		model,
		"FountainJet",
		Vector3.new(2.6, 0.6, 0.6),
		CFrame.new(cx, GROUND + 6.0, cz),
		S.waterBright,
		{
			shape = Enum.PartType.Ball,
			material = Enum.Material.Neon,
			touch = false,
		}
	)
	PartFactory.part(
		model,
		"FountainTop",
		Vector3.new(1.0, 1.0, 1.0),
		CFrame.new(cx, GROUND + 7.5, cz),
		S.waterBright,
		{
			shape = Enum.PartType.Ball,
			material = Enum.Material.Neon,
			touch = false,
		}
	)
	model.PrimaryPart = water
	model.Parent = parent
	return model
end

local function buildPitTents(parent)
	local folder = PartFactory.folder(parent, "PitStop")
	local specs = {
		{ name = "PitTent_01", x = -42, z = 46, angle = 0.12 },
		{ name = "PitTent_02", x = -70, z = 48, angle = -0.08 },
	}
	for index, spec in ipairs(specs) do
		local model = Instance.new("Model")
		model.Name = spec.name
		model:SetAttribute("Landmark", "PitTent")
		local root = CFrame.new(spec.x, GROUND, spec.z) * CFrame.Angles(0, spec.angle, 0)
		local first = nil
		for _, sx in ipairs(SIDES) do
			for _, sz in ipairs(SIDES) do
				local pole = PartFactory.part(
					model,
					string.format("PitPole_%d_%d", sx + 1, sz + 1),
					Vector3.new(0.28, 4.4, 0.28),
					root * CFrame.new(sx * 3.5, 2.2, sz * 2.7),
					T.white,
					{ material = Enum.Material.Metal, touch = false }
				)
				if first == nil then
					first = pole
				end
			end
		end
		local c1 = index == 1 and S.tentRed or S.tentBlue
		PartFactory.part(
			model,
			"PitRoofFront",
			Vector3.new(8.2, 0.38, 3.0),
			root * CFrame.new(0, 4.55, -1.45),
			c1,
			{ touch = false }
		)
		PartFactory.part(
			model,
			"PitRoofBack",
			Vector3.new(8.2, 0.38, 3.0),
			root * CFrame.new(0, 4.55, 1.45),
			S.tentWhite,
			{ touch = false }
		)
		PartFactory.part(
			model,
			"PitTable",
			Vector3.new(3.0, 1.1, 1.3),
			root * CFrame.new(0, 0.55, 1.2),
			S.wood,
			{ material = Enum.Material.Wood, touch = false }
		)
		model.PrimaryPart = first
		model.Parent = folder
	end
	folder:SetAttribute("PitTentCount", #specs)
	return folder
end

local function buildControlTower()
	local model = Instance.new("Model")
	model.Name = "ControlTower"
	model:SetAttribute("Landmark", "ControlTower")
	local cx, cz = 72, 100
	local root = CFrame.lookAt(Vector3.new(cx, GROUND, cz), Vector3.new(30, GROUND, 30))
	local base = PartFactory.part(
		model,
		"TowerBase",
		Vector3.new(7.4, 9.2, 7.4),
		root * CFrame.new(0, 4.6, 0),
		S.concrete,
		{ material = Enum.Material.Concrete, touch = false }
	)
	PartFactory.part(
		model,
		"TowerDoor",
		Vector3.new(2.0, 3.2, 0.3),
		root * CFrame.new(0, 1.6, -3.75),
		S.concreteDark,
		{ touch = false }
	)
	local glass = PartFactory.part(
		model,
		"TowerGlass",
		Vector3.new(7.8, 2.3, 7.8),
		root * CFrame.new(0, 10.3, 0),
		S.glass,
		{ material = Enum.Material.Glass, touch = false }
	)
	glass.Transparency = 0.25
	local deck = PartFactory.part(
		model,
		"TowerDeck",
		Vector3.new(10.4, 0.9, 10.4),
		root * CFrame.new(0, 11.9, 0),
		S.standWhite,
		{ touch = false }
	)
	local surface = Create("SurfaceGui", deck, {
		Name = "TowerSign",
		Face = Enum.NormalId.Front,
		SizingMode = Enum.SurfaceGuiSizingMode.FixedSize,
		CanvasSize = Vector2.new(600, 60),
		LightInfluence = 0,
		Brightness = 1.1,
	})
	Create("TextLabel", surface, {
		Name = "TowerText",
		Size = UDim2.fromScale(1, 1),
		BackgroundTransparency = 1,
		Font = Enum.Font.FredokaOne,
		TextScaled = true,
		TextColor3 = M.signNavy,
		Text = "PAW DRIFT!",
	})
	PartFactory.part(
		model,
		"TowerRoof",
		Vector3.new(11.6, 1.0, 11.6),
		root * CFrame.new(0, 12.9, 0),
		S.roof,
		{ touch = false }
	)
	PartFactory.part(model, "TowerMast", Vector3.new(0.45, 4.6, 0.45), root * CFrame.new(0, 15.6, 0), S.lampPole, {
		material = Enum.Material.Metal,
		touch = false,
	})
	PartFactory.part(model, "TowerBeacon", Vector3.new(1.0, 1.0, 1.0), root * CFrame.new(0, 18.1, 0), S.beacon, {
		material = Enum.Material.Neon,
		shape = Enum.PartType.Ball,
		touch = false,
	})
	model.PrimaryPart = base
	return model
end

local function buildLandmarks(parent)
	local folder = PartFactory.folder(parent, "Landmarks")
	buildPond(folder)
	buildPitTents(folder)
	buildControlTower().Parent = folder
	folder:SetAttribute("LandmarkCount", 3)
	return folder
end

-- Public entry point ---------------------------------------------------------

-- Returns the Scenery folder. Deterministic, so every server builds the same map.
function SceneryBuilder.build(spline)
	local folder = Instance.new("Folder")
	folder.Name = "Scenery"

	local ctx = newContext(spline)
	local foliage, foliageCounts = buildFoliage(folder, ctx)
	local _, hillCount = buildHills(folder, ctx)

	local grandstands = PartFactory.folder(folder, "Grandstands")
	local standCount = 0
	local spectators = 0
	local mainStand, mainSpectators = buildGrandstand(
		grandstands,
		"Grandstand_Main",
		Vector3.new(25, GROUND, -36),
		Vector3.new(0, 0, 1),
		56,
		S.standBlue
	)
	mainStand.Parent = grandstands
	standCount += 1
	spectators += mainSpectators
	local infieldStand, infieldSpectators = buildGrandstand(
		grandstands,
		"Grandstand_Infield",
		Vector3.new(36, GROUND, 36),
		Vector3.new(0, 0, -1),
		56,
		S.standCoral
	)
	infieldStand.Parent = grandstands
	standCount += 1
	spectators += infieldSpectators
	grandstands:SetAttribute("GrandstandCount", standCount)
	grandstands:SetAttribute("SpectatorCount", spectators)

	local _, tracksideCounts = buildTrackside(folder, ctx)
	local landmarks = buildLandmarks(folder)

	folder:SetAttribute("TreeCount", foliageCounts.Tree)
	folder:SetAttribute("BushCount", foliageCounts.Bush)
	folder:SetAttribute("FlowerCount", foliageCounts.Flower)
	folder:SetAttribute("FoliageCount", foliageCounts.Tree + foliageCounts.Bush + foliageCounts.Flower)
	folder:SetAttribute("HillCount", hillCount)
	folder:SetAttribute("GrandstandCount", standCount)
	folder:SetAttribute("SpectatorCount", spectators)
	folder:SetAttribute("LampCount", tracksideCounts.Lamp)
	folder:SetAttribute("FlagCount", tracksideCounts.Flag)
	folder:SetAttribute("TireStackCount", tracksideCounts.Tire)
	folder:SetAttribute("BannerCount", tracksideCounts.Banner)
	folder:SetAttribute("CheckpointPortalCount", tracksideCounts.Portal)
	folder:SetAttribute("CustomAssetCount", foliageCounts.Custom)

	foliage.Parent = folder
	landmarks.Parent = folder

	return folder
end

return SceneryBuilder
