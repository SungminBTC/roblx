--[[
	End-to-end tests: the real server and client scripts run together while a simple
	autopilot holds keys to follow the centreline.
]]

return function(t)
	local expect = t.expect
	local KEY = Enum.KeyCode

	local function session()
		local world = t.newWorld()
		world:startServer()
		local player = world:addPlayer("Mina", true)
		world:startClient()
		world:run(0.5)
		local storage = world.game:GetService("ReplicatedStorage")
		local layout = world:require(storage.Shared.TrackLayout)
		local spline = world:require(storage.Shared.TrackSpline).new(layout.CONTROL_POINTS, layout.SAMPLES_PER_SEGMENT)
		return {
			world = world,
			player = player,
			config = world:require(storage.Shared.Config),
			spline = spline,
			kart = world.workspace.Karts.Kart_Blue,
		}
	end

	local function key(world, code, held)
		world.keys[code] = held or nil
	end

	-- Steers towards a point ahead on the centreline, lifting off the gas in corners.
	local function autopilot(s, maxSeconds, isDone)
		local points, nearest = s.spline.points, 1
		local world, chassis = s.world, s.kart.Chassis
		local limit = world.time + maxSeconds
		while world.time < limit and not isDone() do
			local position = chassis.Position
			local best = math.huge
			for i = 1, #points do
				local distance = (points[i] - Vector3.new(position.X, 0, position.Z)).Magnitude
				if distance < best then
					best, nearest = distance, i
				end
			end
			expect.truthy(best < 17, "the autopilot left the road")
			local target = points[(nearest + 4) % #points + 1]
			local side = chassis.CFrame:PointToObjectSpace(Vector3.new(target.X, position.Y, target.Z)).X
			key(world, KEY.D, side > 0.6)
			key(world, KEY.A, side < -0.6)
			key(world, KEY.W, math.abs(side) < 3 or chassis.AssemblyLinearVelocity.Magnitude < 45)
			world:step(1 / 60)
		end
		for _, code in ipairs({ KEY.W, KEY.A, KEY.D }) do
			key(world, code, false)
		end
		expect.truthy(isDone(), "the autopilot ran out of time")
	end

	t.test("a joining player is seated in the first kart", function()
		local s = session()
		expect.equal(s.kart.Seat.Occupant, s.player.Character.Humanoid)
		expect.equal(s.kart:GetAttribute("DriverUserId"), s.player.UserId)
		expect.equal(s.kart.Chassis:GetAttribute("MockNetworkOwner"), s.player)
		expect.equal(s.player.leaderstats.BestTime.Value, "--:--.--")
		expect.equal(s.player.PlayerGui.KartHud.Panel.Visible, true)
	end)

	t.test("a full race runs from the grid to the finish and back", function()
		local s = session()
		local world, player = s.world, s.player
		autopilot(s, 240, function()
			return player:GetAttribute("Finished") == true
		end)

		expect.equal(player.leaderstats.Laps.Value, s.config.TOTAL_LAPS)
		expect.truthy(player.leaderstats.BestTime.Value ~= "--:--.--", "no best time")
		expect.truthy(player:GetAttribute("FinalTime") > 60, "finished implausibly fast")
		expect.equal(#world:messages("RaceEvent", "Finish"), 1)
		expect.equal(#world:messages("RaceEvent", "LapCompleted"), s.config.TOTAL_LAPS - 1)
		expect.truthy(#world:messages("BoostPad") >= s.config.TOTAL_LAPS, "boost pads did not trigger")

		local best = player.leaderstats.BestTime.Value
		world:run(s.config.FINISH_RESET_DELAY + 0.5)
		expect.equal(#world:messages("RaceEvent", "RaceReset"), 1)
		expect.equal(player:GetAttribute("Finished"), false)
		expect.equal(player.leaderstats.Laps.Value, 0)
		expect.equal(player.leaderstats.BestTime.Value, best)
		expect.near(s.kart.Chassis.Position.X, -10, 0.5)
	end)

	t.test("R returns the kart to the last gate", function()
		local s = session()
		autopilot(s, 30, function()
			return s.kart.Chassis.Position.X > 60
		end)
		key(s.world, KEY.R, true)
		s.world:run(0.1)
		expect.equal(#s.world:messages("ResetKart"), 1, "requests while the key is held")
		expect.near(s.kart.Chassis.Position.X, -7, 0.5)
		expect.equal(s.player:GetAttribute("Lap"), 1)
	end)

	t.test("a third player waits, then takes the first free kart", function()
		local s = session()
		local second = s.world:addPlayer("Jun")
		s.world:run(0.5)
		local third = s.world:addPlayer("Ari")
		s.world:run(0.5)
		local red = s.world.workspace.Karts.Kart_Red
		expect.equal(red.Seat.Occupant, second.Character.Humanoid)
		expect.equal(#s.world:messages("RaceEvent", "NoKart"), 1)
		s.world:removePlayer(second)
		s.world:run(1)
		expect.equal(red.Seat.Occupant, third.Character.Humanoid)
		expect.equal(red:GetAttribute("DriverUserId"), third.UserId)
	end)

	t.test("touch buttons appear, drive the kart and support sliding", function()
		local world = t.newWorld()
		local input = world.game:GetService("UserInputService")
		input.TouchEnabled = true
		world.camera.ViewportSize = Vector2.new(844, 390)
		world:startServer()
		local player = world:addPlayer("Mina", true)
		world:startClient()
		world:run(1)
		local touchGui = player.PlayerGui.KartTouch
		expect.equal(touchGui.Enabled, true)
		local chassis = world.workspace.Karts.Kart_Blue.Chassis
		expect.truthy(chassis.AssemblyLinearVelocity.X > 20, "AUTO throttle did not accelerate")

		local function center(button)
			local corner, size = button.AbsolutePosition, button.AbsoluteSize
			return Vector2.new(corner.X + size.X / 2, corner.Y + size.Y / 2)
		end
		local finger = { UserInputType = Enum.UserInputType.Touch, Position = center(touchGui.SteerRight) }
		input.InputBegan:Fire(finger)
		world:run(0.3)
		local afterRight = chassis.CFrame.LookVector.Z
		expect.truthy(afterRight > 0.05, "steering right should turn towards +Z")
		finger.Position = center(touchGui.SteerLeft)
		input.InputChanged:Fire(finger)
		world:run(0.3)
		expect.truthy(chassis.CFrame.LookVector.Z < afterRight, "sliding to < should steer left")
		input.InputEnded:Fire(finger)

		local brake = { UserInputType = Enum.UserInputType.Touch, Position = center(touchGui.Brake) }
		input.InputBegan:Fire(brake)
		world:run(1.5)
		expect.truthy(chassis.AssemblyLinearVelocity.X < 0, "BRK should override AUTO and then reverse")
	end)

	t.test("mascots are animated on the client", function()
		local s = session()
		local head = s.world.workspace.Mascots.Mascot_Cat_StartLeft.Head
		local before = head.Position.Y
		s.world:run(0.4)
		expect.truthy(math.abs(head.Position.Y - before) > 0.01, "the head did not move")
	end)

	t.test("Korean players see Korean text", function()
		local world = t.newWorld()
		world.game:GetService("LocalizationService").RobloxLocaleId = "ko-kr"
		world:startServer()
		local player = world:addPlayer("Mina", true)
		world:startClient()
		expect.truthy(string.find(player.PlayerGui.KartHud.HintLabel.Text, "드리프트", 1, true))
	end)
end
