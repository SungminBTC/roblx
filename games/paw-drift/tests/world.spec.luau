return function(t)
	local expect = t.expect
	local Layout = t.require("ReplicatedStorage", "Shared", "TrackLayout")
	local TrackSpline = t.require("ReplicatedStorage", "Shared", "TrackSpline")
	local WorldBuilder = t.require("ServerScriptService", "Server", "World", "WorldBuilder")

	local workspace = t.world.workspace
	local track, karts = WorldBuilder.build()
	local mascots = workspace.Mascots

	local function countParts(root)
		local count = 0
		for _, instance in ipairs(root:GetDescendants()) do
			if instance:IsA("BasePart") then
				count += 1
			end
		end
		return count
	end

	t.test("the start line is at the origin, heading +X", function()
		local spline = TrackSpline.new(Layout.CONTROL_POINTS, Layout.SAMPLES_PER_SEGMENT)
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
			for _, part in ipairs(kart:GetChildren()) do
				if part ~= kart.Chassis then
					expect.equal(part.WeldConstraint.Part0, kart.Chassis, part.Name)
					expect.equal(part.Massless, true, part.Name)
				end
			end
		end
	end)

	t.test("mascots stay outside the barriers and never collide", function()
		local spline = TrackSpline.new(Layout.CONTROL_POINTS, Layout.SAMPLES_PER_SEGMENT)
		local barrier = Layout.ROAD_WIDTH * 0.5 + Layout.CURB_WIDTH + Layout.WALL_THICKNESS
		expect.equal(#mascots:GetChildren(), #Layout.MASCOTS)
		for _, mascot in ipairs(mascots:GetChildren()) do
			local feet = mascot.PrimaryPart.Position
			local nearest = math.huge
			for _, point in ipairs(spline.points) do
				local x, z = point.X - feet.X, point.Z - feet.Z
				nearest = math.min(nearest, math.sqrt(x * x + z * z))
			end
			expect.truthy(nearest - mascot:GetAttribute("PedestalRadius") > barrier + 3, mascot.Name .. " is too close")
			for _, part in ipairs(mascot:GetChildren()) do
				expect.equal(part.CanCollide, false, part.Name)
				expect.equal(part.Anchored, true, part.Name)
			end
		end
	end)

	t.test("the animation cap covers every animated part", function()
		local Config = t.require("ReplicatedStorage", "Shared", "Config")
		local animated = 0
		for _, part in ipairs(mascots:GetDescendants()) do
			if part:GetAttribute("MascotMode") then
				animated += 1
			end
		end
		expect.truthy(animated > 0 and animated <= Config.MASCOT_ANIM_MAX_PARTS, animated .. " animated parts")
	end)

	t.test("building twice replaces the map instead of duplicating it", function()
		local before = countParts(workspace)
		WorldBuilder.build()
		expect.equal(countParts(workspace), before)
		expect.truthy(before < 2500, "part budget exceeded: " .. before)
		expect.equal(#t.game:GetService("Lighting"):GetChildren(), 4)
	end)
end
