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

	t.test("Roblox's VehicleSeat speed bar stays hidden on server and client", function()
		local s = session()
		for _, kart in ipairs(s.world.workspace.Karts:GetChildren()) do
			expect.equal(kart.Seat.HeadsUpDisplay, false, kart.Name)
		end
		-- Even if the property is flipped back, the client re-applies it when seated
		s.kart.Seat.HeadsUpDisplay = true
		local humanoid = s.player.Character:FindFirstChildOfClass("Humanoid")
		humanoid.Seated:Fire(true, s.kart.Seat)
		s.world:step(1 / 60)
		expect.equal(s.kart.Seat.HeadsUpDisplay, false)
	end)

	t.test("the HUD badge, panel and hint stay on screen at every size", function()
		local world = t.newWorld()
		world:startServer()
		local player = world:addPlayer("Mina", true)
		world:startClient()
		world:run(0.3)
		local sizes = {
			{ 1280, 720 },
			{ 1024, 768 },
			{ 844, 390 },
			{ 568, 320 },
			{ 700, 400 },
		}
		for _, size in ipairs(sizes) do
			local width, height = size[1], size[2]
			world.camera.ViewportSize = Vector2.new(width, height)
			world:run(0.05)
			local hudGui = player.PlayerGui.KartHud
			local badge = hudGui.TitleBadge
			local badgeX, badgeY = badge.AbsolutePosition.X, badge.AbsolutePosition.Y
			local badgeW, badgeH = badge.AbsoluteSize.X, badge.AbsoluteSize.Y
			expect.truthy(badgeX >= 0 and badgeX + badgeW <= width, "badge off screen at " .. width)
			expect.truthy(badgeY >= 36, "badge under the top bar at " .. width)
			expect.truthy(badgeY + badgeH <= height, "badge off screen at " .. height)
			expect.truthy(math.abs((badgeX + badgeW * 0.5) - width * 0.5) <= 1, "badge not centred")

			local panel = hudGui.Panel
			local px, py = panel.AbsolutePosition.X, panel.AbsolutePosition.Y
			local pw, ph = panel.AbsoluteSize.X, panel.AbsoluteSize.Y
			expect.truthy(px >= 0 and px + pw <= width, "panel clipped on the right at " .. width)
			expect.truthy(py >= 0 and py + ph <= height, "panel off screen at " .. height)
			expect.near(width - (px + pw), 16, 1, "panel right margin")
			for _, child in ipairs(panel:GetChildren()) do
				if child:IsA("GuiObject") then
					local cw = child.AbsolutePosition.X + child.AbsoluteSize.X
					expect.truthy(cw <= px + pw + 0.5, child.Name .. " spills out of the panel")
				end
			end

			local hint = hudGui.HintLabel
			expect.equal(hint.TextScaled, true)
			expect.equal(hint.TextXAlignment, Enum.TextXAlignment.Center)
			local hx, hw = hint.AbsolutePosition.X, hint.AbsoluteSize.X
			expect.truthy(hx >= 0 and hx + hw <= width, "hint clipped at " .. width)
			expect.truthy(hx + hw <= px, "hint runs under the panel at " .. width)
		end
	end)

	t.test("touch reset button sits below the top bar", function()
		local world = t.newWorld()
		local input = world.game:GetService("UserInputService")
		input.TouchEnabled = true
		world.camera.ViewportSize = Vector2.new(844, 390)
		world:startServer()
		local player = world:addPlayer("Mina", true)
		world:startClient()
		world:run(0.5)
		local reset = player.PlayerGui.KartTouch.Reset
		expect.truthy(reset.AbsolutePosition.Y >= 36, "reset button under the top bar")
		local panel = player.PlayerGui.KartHud.Panel
		expect.truthy(panel.AbsolutePosition.X + panel.AbsoluteSize.X <= 844 - 16, "panel overlaps the touch buttons")
	end)

	t.test("boosting turns on exhaust flames, speed lines and pulsing pads", function()
		local s = session()
		key(s.world, KEY.W, true)
		s.world:run(1.4)
		local remotes = s.world.game:GetService("ReplicatedStorage").Remotes
		remotes.BoostPad:FireClient(s.player, s.config.PAD_POWER, s.config.PAD_TIME)
		s.world:run(0.25)
		local flames = 0
		for _, d in ipairs(s.kart:GetDescendants()) do
			if d:IsA("ParticleEmitter") and d.Name == "ExhaustFlame" then
				flames += 1
				expect.equal(d.Enabled, true, "exhaust flame on while boosting")
			end
		end
		expect.equal(flames, 2)
		local lines = s.player.PlayerGui.SpeedLines
		expect.truthy(lines ~= nil, "speed lines missing")
		local visible = 0
		for _, line in ipairs(lines:GetChildren()) do
			if line.BackgroundTransparency < 0.95 then
				visible += 1
			end
		end
		expect.truthy(visible >= 1, "speed lines did not fade in during the boost")

		local pulsed = 0
		for _, part in ipairs(s.world.workspace.KartTrack.BoostPads:GetChildren()) do
			if part:GetAttribute("PadDeco") and part.Transparency < 0.6 then
				pulsed += 1
			end
		end
		expect.truthy(pulsed >= 1, "boost pad chevrons did not pulse")

		s.world:run(s.config.PAD_TIME + 0.4)
		key(s.world, KEY.W, false)
		for _, d in ipairs(s.kart:GetDescendants()) do
			if d:IsA("ParticleEmitter") and d.Name == "ExhaustFlame" then
				expect.equal(d.Enabled, false, "exhaust flame should stop after the boost")
			end
		end
	end)
end
