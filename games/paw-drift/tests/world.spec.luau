return function(t)
	local expect = t.expect
	local Config = t.require("ReplicatedStorage", "Shared", "Config")
	local Layout = t.require("ReplicatedStorage", "Shared", "TrackLayout")
	local TrackSpline = t.require("ReplicatedStorage", "Shared", "TrackSpline")
	local WorldBuilder = t.require("ServerScriptService", "Server", "World", "WorldBuilder")

	local workspace = t.world.workspace
	local track, karts = WorldBuilder.build()
	local mascots = workspace.Mascots
	local spline = TrackSpline.new(Layout.CONTROL_POINTS, Layout.SAMPLES_PER_SEGMENT)
	local barrier = Layout.ROAD_WIDTH * 0.5 + Layout.CURB_WIDTH + Layout.WALL_THICKNESS

	local function countParts(root)
		local count = 0
		for _, instance in ipairs(root:GetDescendants()) do
			if instance:IsA("BasePart") then
				count += 1
			end
		end
		return count
	end

	local function nearestDistance(x, z)
		local best = math.huge
		for _, p in ipairs(spline.points) do
			local dx, dz = p.X - x, p.Z - z
			local d = dx * dx + dz * dz
			if d < best then
				best = d
			end
		end
		return math.sqrt(best)
	end

	-- The eight corners of a part's bounding box, projected to the ground plane.
	local function footprintCorners(part)
		local cf, size = part.CFrame, part.Size
		local right, look, up = cf.RightVector, cf.LookVector, cf.UpVector
		local hx, hy, hz = size.X * 0.5, size.Y * 0.5, size.Z * 0.5
		local out = {}
		for _, sx in ipairs({ -1, 1 }) do
			for _, sy in ipairs({ -1, 1 }) do
				for _, sz in ipairs({ -1, 1 }) do
					local p = cf.Position + right * (sx * hx) + up * (sy * hy) + look * (sz * hz)
					table.insert(out, p)
				end
			end
		end
		return out
	end

	t.test("the start line is at the origin, heading +X", function()
		local position, tangent = spline:pointAt(0)
		expect.near(position.X, 0, 1e-6)
		expect.near(position.Z, 0, 0.1)
		expect.near(tangent.X, 1, 1e-3)
		expect.near(spline.length, 1774, 1)
		local wrapped = spline:pointAt(spline.length + 50)
		expect.near((wrapped - spline:pointAt(50)).Magnitude, 0, 1e-6)
	end)

	t.test("gates are numbered from 0 without gaps", function()
		local seen = {}
		for _, gate in ipairs(track.Checkpoints:GetChildren()) do
			seen[gate:GetAttribute("GateIndex")] = true
		end
		for index = 0, #Layout.GATES - 1 do
			expect.truthy(seen[index], "missing gate " .. index)
		end
	end)

	t.test("every kart can be driven", function()
		expect.equal(#karts:GetChildren(), #Layout.KARTS)
		for _, kart in ipairs(karts:GetChildren()) do
			expect.equal(kart.Chassis.Anchored, false)
			expect.equal(kart.Chassis.LinearVelocity.Attachment0, kart.Chassis.DriveAttachment)
			expect.equal(kart.Chassis.AngularVelocity.Attachment0, kart.Chassis.DriveAttachment)
			expect.equal(kart.Seat.MaxSpeed, 0)
			-- Roblox's own VehicleSeat "Speed 0" bar must stay off
			expect.equal(kart.Seat.HeadsUpDisplay, false, kart.Name .. " seat HUD")
			for _, part in ipairs(kart:GetChildren()) do
				if part:IsA("BasePart") and part ~= kart.Chassis then
					expect.equal(part.WeldConstraint.Part0, kart.Chassis, part.Name)
					expect.equal(part.WeldConstraint.Part1, part, part.Name)
					expect.equal(part.Massless, true, part.Name)
				end
			end
		end
	end)

	t.test("karts carry detailed bodies and driving effects", function()
		local kart = karts.Kart_Blue
		for _, name in ipairs({
			"FrontSplitter",
			"RearDiffuser",
			"ExhaustL",
			"ExhaustR",
			"EndplateL",
			"EndplateR",
			"SteeringWheel",
			"BrakeLight",
			"HubFL",
			"HubRR",
		}) do
			expect.truthy(kart:FindFirstChild(name) ~= nil, "missing kart part " .. name)
		end
		for _, name in ipairs({ "HeadlightL", "HeadlightR", "BrakeLight", "TaillightL", "TaillightR" }) do
			expect.equal(kart[name].Material, Enum.Material.Neon, name .. " should glow")
		end
		local emitters = { ExhaustFlame = 0, DriftSparks = 0, DriftSmoke = 0 }
		local trails = 0
		for _, d in ipairs(kart:GetDescendants()) do
			if d:IsA("ParticleEmitter") then
				emitters[d.Name] = (emitters[d.Name] or 0) + 1
				expect.equal(d.Enabled, false, d.Name .. " starts off")
			elseif d:IsA("Trail") then
				trails += 1
				expect.equal(d.Enabled, false, "trail starts off")
			end
		end
		expect.equal(emitters.ExhaustFlame, 2)
		expect.equal(emitters.DriftSparks, 2)
		expect.equal(emitters.DriftSmoke, 2)
		expect.equal(trails, 2)
	end)

	t.test("mascots stay outside the barriers and never collide", function()
		expect.equal(#mascots:GetChildren(), #Layout.MASCOTS)
		for _, mascot in ipairs(mascots:GetChildren()) do
			local feet = mascot.PrimaryPart.Position
			local nearest = nearestDistance(feet.X, feet.Z)
			expect.truthy(nearest - mascot:GetAttribute("PedestalRadius") > barrier + 3, mascot.Name .. " is too close")
			expect.truthy(mascot:FindFirstChild("PedestalRim") ~= nil, mascot.Name .. " has no rim")
			expect.truthy(mascot:FindFirstChild("MascotFlagPole") ~= nil, mascot.Name .. " has no flag")
			for _, part in ipairs(mascot:GetChildren()) do
				if part:IsA("BasePart") then
					expect.equal(part.CanCollide, false, part.Name)
					expect.equal(part.Anchored, true, part.Name)
				end
			end
		end
	end)

	t.test("the animation cap covers every animated part", function()
		local animated = 0
		for _, part in ipairs(mascots:GetDescendants()) do
			if part:GetAttribute("MascotMode") then
				animated += 1
			end
		end
		local crowd = 0
		for _, part in ipairs(workspace.Scenery:GetDescendants()) do
			if part:GetAttribute("MascotMode") then
				crowd += 1
			end
		end
		expect.truthy(animated > 0, "no animated mascot parts")
		expect.truthy(crowd > 0, "no animated crowd parts")
		expect.truthy(animated + crowd <= Config.MASCOT_ANIM_MAX_PARTS, (animated + crowd) .. " animated parts")
	end)

	t.test("the scenery is dense enough for the v1.4 look", function()
		local scenery = workspace.Scenery
		expect.truthy(scenery ~= nil, "Scenery folder missing")
		local foliage = scenery:GetAttribute("FoliageCount") or 0
		expect.truthy(foliage >= 80 and foliage <= 140, "foliage count " .. foliage)
		expect.truthy((scenery:GetAttribute("TreeCount") or 0) >= 40, "trees")
		expect.truthy((scenery:GetAttribute("BushCount") or 0) >= 30, "bushes")
		expect.truthy((scenery:GetAttribute("FlowerCount") or 0) >= 15, "flower beds")
		expect.truthy((scenery:GetAttribute("HillCount") or 0) >= 16, "hills")
		expect.equal(scenery:GetAttribute("GrandstandCount"), 2)
		expect.truthy((scenery:GetAttribute("SpectatorCount") or 0) >= 24, "spectators")
		expect.truthy((scenery:GetAttribute("LampCount") or 0) >= 10, "lamps")
		expect.truthy((scenery:GetAttribute("FlagCount") or 0) >= 8, "flag poles")
		expect.truthy((scenery:GetAttribute("TireStackCount") or 0) >= 6, "tyre walls")
		expect.truthy((scenery:GetAttribute("BannerCount") or 0) >= 10, "banners")
		expect.equal(scenery:GetAttribute("CheckpointPortalCount"), 4)
	end)

	t.test("scenery never collides and stays outside the barrier corridor", function()
		local checked = 0
		for _, part in ipairs(workspace.Scenery:GetDescendants()) do
			if part:IsA("BasePart") then
				checked += 1
				expect.equal(part.Anchored, true, part.Name .. " must be anchored")
				expect.equal(part.CanCollide, false, part.Name .. " must not collide")
				if part:GetAttribute("AboveTrack") ~= true then
					local closest = math.huge
					for _, corner in ipairs(footprintCorners(part)) do
						closest = math.min(closest, nearestDistance(corner.X, corner.Z))
					end
					expect.truthy(
						closest > barrier,
						string.format("%s is %.1f from the centreline", part.Name, closest)
					)
				end
			end
		end
		expect.truthy(checked > 400, "scenery parts " .. checked)
	end)

	t.test("landmarks, banners and boost pads are dressed", function()
		local scenery = workspace.Scenery
		local landmarks = scenery.Landmarks
		expect.truthy(landmarks:FindFirstChild("PondFountain") ~= nil, "pond missing")
		expect.truthy(landmarks.PondFountain:FindFirstChild("FountainTop") ~= nil, "fountain missing")
		expect.equal(landmarks:FindFirstChild("ControlTower") ~= nil, true, "control tower missing")
		expect.equal(landmarks.PitStop:GetAttribute("PitTentCount"), 2)
		expect.equal(#landmarks.PitStop:GetChildren(), 2)

		local banners = scenery.Trackside
		local slogans = {}
		for _, d in ipairs(banners:GetDescendants()) do
			if d:IsA("SurfaceGui") then
				for _, child in ipairs(d:GetChildren()) do
					if child:IsA("TextLabel") then
						slogans[child.Text] = true
					end
				end
			end
		end
		expect.truthy(slogans["PAW DRIFT!"], "PAW DRIFT! banner")
		expect.truthy(slogans["TURBO!"], "TURBO! banner")
		expect.truthy(slogans["BOOST!"], "BOOST! banner")
		expect.truthy(slogans["DRIFT!"], "DRIFT! banner")
		expect.truthy(slogans["CHECKPOINT 1"], "checkpoint portal sign")

		local chevrons, stripes = 0, 0
		for _, part in ipairs(track.BoostPads:GetChildren()) do
			local deco = part:GetAttribute("PadDeco")
			if deco == "chevron" then
				chevrons += 1
			elseif deco == "stripe" then
				stripes += 1
			end
		end
		expect.truthy(chevrons >= 12, "boost pad chevrons " .. chevrons)
		expect.truthy(stripes >= 6, "boost pad stripes " .. stripes)
	end)

	t.test("building twice replaces the map instead of duplicating it", function()
		local before = countParts(workspace)
		WorldBuilder.build()
		expect.equal(countParts(workspace), before)
		expect.truthy(before < 2500, "part budget exceeded: " .. before)
		expect.equal(#t.game:GetService("Lighting"):GetChildren(), 5)
	end)

	t.test("custom assets from the Toolbox replace the default models", function()
		local serverStorage = t.game:GetService("ServerStorage")
		local custom = serverStorage:FindFirstChild("CustomAssets")
		if custom == nil then
			custom = Instance.new("Folder")
			custom.Name = "CustomAssets"
			custom.Parent = serverStorage
		end
		expect.truthy(custom ~= nil, "the place exposes ServerStorage.CustomAssets")

		-- A ready-made kart body with the names the builder expects
		local kartTemplate = Instance.new("Model")
		kartTemplate.Name = "Kart_Blue"
		local chassis = Instance.new("Part")
		chassis.Name = "Chassis"
		chassis.Size = Vector3.new(5, 1.4, 8.4)
		chassis.CFrame = CFrame.new(-10, 0.7, -7)
		chassis.Parent = kartTemplate
		local seat = Instance.new("VehicleSeat")
		seat.Name = "Seat"
		seat.Size = Vector3.new(2.6, 0.7, 2.8)
		seat.CFrame = CFrame.new(-10, 1.6, -6)
		seat.Parent = kartTemplate
		local body = Instance.new("Part")
		body.Name = "CustomBody"
		body.Size = Vector3.new(4, 1, 6)
		body.CFrame = CFrame.new(-10, 1.2, -7)
		body.Parent = kartTemplate
		kartTemplate.PrimaryPart = chassis
		kartTemplate.Parent = custom

		-- A ready-made tree
		local treeTemplate = Instance.new("Model")
		treeTemplate.Name = "Tree_Round"
		local trunk = Instance.new("Part")
		trunk.Name = "Trunk"
		trunk.Size = Vector3.new(2, 8, 2)
		trunk.CFrame = CFrame.new(0, 4, 0)
		trunk.Parent = treeTemplate
		treeTemplate.PrimaryPart = trunk
		treeTemplate.Parent = custom

		WorldBuilder.build()
		local blue = workspace.Karts.Kart_Blue
		expect.equal(blue:GetAttribute("UsedCustomAsset"), true)
		expect.equal(blue.Seat.HeadsUpDisplay, false)
		expect.truthy(blue.Chassis:FindFirstChild("LinearVelocity") ~= nil, "custom chassis drives")
		expect.truthy(blue:FindFirstChild("CustomBody") ~= nil, "custom body kept")
		expect.truthy(blue:FindFirstChild("FrontSplitter") == nil, "default body replaced")
		expect.truthy(workspace.Scenery:GetAttribute("CustomAssetCount") >= 1, "custom tree used")

		-- Without the folder the procedural models come back
		custom:Destroy()
		WorldBuilder.build()
		expect.equal(workspace.Karts.Kart_Blue:GetAttribute("UsedCustomAsset"), nil)
		expect.truthy(workspace.Karts.Kart_Blue:FindFirstChild("FrontSplitter") ~= nil, "default body restored")
		expect.equal(workspace.Scenery:GetAttribute("CustomAssetCount"), 0)
	end)
end
