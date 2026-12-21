return function(t)
	local expect = t.expect
	local Config = t.require("ReplicatedStorage", "Shared", "Config")
	local Roster = t.require("ReplicatedStorage", "Shared", "Roster")
	local AnimalModels = t.require("ServerScriptService", "Server", "AnimalModels")
	local BeltService = t.require("ServerScriptService", "Server", "BeltService")
	local WorldBuilder = t.require("ServerScriptService", "Server", "WorldBuilder")

	local workspace = t.world.workspace
	local world = WorldBuilder.build()
	local root = workspace.StealAPawWorld
	local lighting = t.game:GetService("Lighting")

	local function countParts(folder, predicate)
		local count = 0
		for _, instance in ipairs(folder:GetDescendants()) do
			if instance:IsA("BasePart") and (predicate == nil or predicate(instance)) then
				count += 1
			end
		end
		return count
	end

	local function countNamed(folder, name)
		local count = 0
		for _, instance in ipairs(folder:GetDescendants()) do
			if instance.Name == name then
				count += 1
			end
		end
		return count
	end

	t.test("lighting is a bright pastel day with atmosphere, clouds and bloom", function()
		expect.truthy(lighting:FindFirstChildOfClass("Atmosphere"), "Atmosphere")
		expect.truthy(lighting:FindFirstChildOfClass("Clouds"), "Clouds")
		expect.truthy(lighting:FindFirstChildOfClass("BloomEffect"), "BloomEffect")
		expect.truthy(lighting:FindFirstChildOfClass("ColorCorrectionEffect"), "ColorCorrectionEffect")
		expect.equal(lighting:FindFirstChildOfClass("Clouds").Enabled, true)
		expect.truthy(lighting:FindFirstChildOfClass("BloomEffect").Intensity > 0, "bloom")
		expect.truthy(lighting.ClockTime >= 12 and lighting.ClockTime <= 16, "daylight")
		expect.truthy(lighting.Brightness >= 2, "bright sun")
		expect.equal(#lighting:GetChildren(), 4)
	end)

	t.test("four symmetric bases have slots, pads, kiosks and hidden laser walls", function()
		expect.equal(world.bases and #world.bases, 4)
		local centers = {}
		for index = 1, Config.BASE_COUNT do
			local folder = root:FindFirstChild("Base_" .. index)
			expect.truthy(folder, "Base_" .. index)
			local platform = folder:FindFirstChild("Platform")
			expect.truthy(platform, "platform")
			centers[index] = platform.Position
			expect.equal(platform.Anchored, true)
			expect.equal(platform.CanCollide, true)

			local pad = folder:FindFirstChild("CollectPad")
			expect.truthy(pad, "CollectPad")
			expect.truthy(pad:FindFirstChild("BankGui"), "collect pad label")
			expect.equal(pad.Shape, Enum.PartType.Cylinder)

			local kiosk = folder:FindFirstChild("LockKiosk")
			expect.truthy(kiosk and kiosk:FindFirstChild("LockPrompt"), "lock kiosk prompt")
			expect.equal(kiosk.LockPrompt.Enabled, true)

			expect.equal(folder.OwnerSign.OwnerGui.Label.Text, "OPEN BASE")

			for _, wallName in ipairs({ "WallFront", "WallBack", "WallLeft", "WallRight" }) do
				local wall = folder:FindFirstChild(wallName)
				expect.truthy(wall, wallName)
				expect.equal(wall.Transparency, 1, wallName .. " starts hidden")
				expect.equal(wall.CanCollide, false, wallName .. " starts open")
				expect.equal(wall.Material, Enum.Material.Neon)
			end

			for slotIndex = 1, Config.MAX_SLOTS do
				local pedestal = folder:FindFirstChild("SlotPedestal" .. slotIndex)
				expect.truthy(pedestal, "SlotPedestal" .. slotIndex)
				local prompt = pedestal:FindFirstChild("StealPrompt")
				expect.truthy(prompt, "StealPrompt")
				expect.equal(prompt.Enabled, false, "empty slots cannot be stolen")
				expect.equal(prompt.ActionText, "Steal")
				local cover = folder:FindFirstChild("SlotCover" .. slotIndex)
				expect.truthy(cover, "SlotCover" .. slotIndex)
				if slotIndex <= Config.BASE_SLOTS then
					expect.equal(cover.Transparency, 1, "starting slot is open")
					expect.equal(cover.CoverGui.Enabled, false)
				else
					expect.truthy(cover.Transparency < 1, "slot over the starting six is covered")
					expect.equal(cover.CoverGui.Enabled, true)
				end
			end
		end

		-- Bases sit at equal distance around the belt, opposite each other
		local radius = math.sqrt(centers[1].X ^ 2 + centers[1].Z ^ 2)
		for index = 1, 4 do
			expect.near(math.sqrt(centers[index].X ^ 2 + centers[index].Z ^ 2), radius, 0.01, "base radius")
			expect.near(centers[index].Y, 0.5, 0.01, "base height")
		end
		expect.near(centers[1].X + centers[3].X, 0, 0.01, "Base_1 and Base_3 face each other")
		expect.near(centers[1].Z + centers[3].Z, 0, 0.01)
		expect.near(centers[2].X + centers[4].X, 0, 0.01, "Base_2 and Base_4 face each other")
		expect.near(centers[2].Z + centers[4].Z, 0, 0.01)
	end)

	t.test("the belt loop is built and pointAt follows the rectangle", function()
		local belt = root.PawMarketBelt
		expect.truthy(belt, "PawMarketBelt")
		expect.equal(#belt.Items:GetChildren(), 0, "nothing has spawned before the server runs")
		expect.truthy(belt:FindFirstChild("DeckNorth") and belt:FindFirstChild("DeckSouth"))
		expect.truthy(belt:FindFirstChild("DeckEast") and belt:FindFirstChild("DeckWest"))
		expect.equal(belt.Items:GetChildren()[1], nil)

		local a, b = Config.BELT_HALF_X, Config.BELT_HALF_Z
		expect.equal(BeltService.perimeter(), 4 * (a + b))
		local start, direction = BeltService.pointAt(0)
		expect.near(start.X, -a, 1e-6)
		expect.near(start.Z, -b, 1e-6)
		expect.near(start.Y, Config.BELT_Y, 1e-6)
		expect.near(direction.X, 1, 1e-6)

		local eastCorner = BeltService.pointAt(2 * a / (4 * (a + b)))
		expect.near(eastCorner.X, a, 1e-6)
		expect.near(eastCorner.Z, -b, 1e-6)
		local southCorner = BeltService.pointAt(0.5)
		expect.near(southCorner.X, a, 1e-6)
		expect.near(southCorner.Z, b, 1e-6)

		for i = 0, 99 do
			local position = BeltService.pointAt(i / 100 + 0.377)
			local onX = math.abs(math.abs(position.X) - a) < 1e-6 and math.abs(position.Z) <= b + 1e-6
			local onZ = math.abs(math.abs(position.Z) - b) < 1e-6 and math.abs(position.X) <= a + 1e-6
			expect.truthy(onX or onZ, "left the loop at " .. i)
			expect.near(position.Y, Config.BELT_Y, 1e-6)
		end
		local wrapped = BeltService.pointAt(1.25)
		local base = BeltService.pointAt(0.25)
		expect.near((wrapped - base).Magnitude, 0, 1e-6, "progress wraps around the loop")
	end)

	t.test("scenery fills the map without blocking the belt, bases or plaza", function()
		local scenery = root.Scenery
		expect.truthy(scenery, "Scenery")
		local parts = countParts(scenery)
		expect.truthy(parts >= 300, "scenery is too sparse: " .. parts)
		expect.equal(countNamed(scenery, "TreeCanopy") >= 100, true, "trees")
		expect.equal(countNamed(scenery, "PastelHill"), 8)
		expect.equal(countNamed(scenery, "Cloud"), 30)
		expect.truthy(countNamed(scenery, "FlowerPetal") >= 40, "flower beds")
		expect.truthy(countNamed(scenery, "LampBulb") >= 4, "lamps")

		local ax = Config.BELT_HALF_X + Config.BELT_WIDTH * 0.5
		local az = Config.BELT_HALF_Z + Config.BELT_WIDTH * 0.5
		for _, part in ipairs(scenery:GetDescendants()) do
			if part:IsA("BasePart") and part.Position.Y < 12 then
				local x, z = part.Position.X, part.Position.Z
				expect.truthy(math.sqrt(x * x + z * z) >= 74, part.Name .. " is inside the plaza")
				local inBelt = math.abs(x) < ax + 0.5 and math.abs(z) < az + 0.5
				expect.truthy(not inBelt, part.Name .. " is on the belt")
				for _, baseCenter in ipairs(Config.BASE_POSITIONS) do
					local dx, dz = x - baseCenter.X, z - baseCenter.Z
					expect.truthy(dx * dx + dz * dz >= 19 ^ 2, part.Name .. " is inside a base")
				end
			end
		end
	end)

	t.test("the total part budget stays reasonable", function()
		local total = countParts(root)
		expect.truthy(total > 400, "world is too empty: " .. total)
		expect.truthy(total < 1500, "part budget exceeded: " .. total)
	end)

	t.test("animal models are original part builds with tier auras", function()
		local ringCount = 0
		for _, animal in ipairs(Roster.ANIMALS) do
			local model = AnimalModels.build(animal)
			expect.equal(model.Name, "Animal_" .. animal.id)
			expect.truthy(model.PrimaryPart, animal.id .. " needs a PrimaryPart")
			expect.equal(model.PrimaryPart.Name, "Root")
			expect.equal(model:GetAttribute("AnimalId"), animal.id)
			expect.equal(model:GetAttribute("Tier"), animal.tier)
			expect.truthy(model:FindFirstChild("Body"), "Body")
			expect.truthy(model:FindFirstChild("Head"), "Head")
			expect.truthy(model:FindFirstChild("EarL") and model:FindFirstChild("EarR"), "ears")
			expect.equal(countNamed(model, "Eye"), 2, "two eyes")
			expect.equal(countNamed(model, "EyeShine"), 2, "two eye shines")

			local tierIndex = Roster.tierIndex(animal.tier)
			local rings = countNamed(model, "AuraRing")
			ringCount = rings
			if tierIndex == 1 then
				expect.equal(rings, 0, "common animals have no aura")
				expect.equal(model:FindFirstChild("AuraLight"), nil)
			else
				expect.equal(rings, 1, animal.id .. " ring")
			end
			if tierIndex >= 3 then
				expect.truthy(model.Root:FindFirstChild("AuraLight"), animal.id .. " light")
			else
				expect.equal(model.Root:FindFirstChild("AuraLight"), nil)
			end
			if tierIndex >= 4 then
				expect.truthy(model:FindFirstChild("CrownBand"), animal.id .. " crown")
			end
			if tierIndex >= 5 then
				expect.truthy(
					model:FindFirstChild("AuraRingCyan") and model:FindFirstChild("AuraRingSun"),
					animal.id .. " rainbow rings"
				)
				expect.equal(countNamed(model, "Sparkle"), 5, animal.id .. " sparkles")
			end
			if tierIndex >= 6 then
				expect.truthy(model:FindFirstChild("GalaxyRing"), animal.id .. " galaxy ring")
				expect.equal(countNamed(model, "Star"), 7, animal.id .. " stars")
			end

			for _, part in ipairs(model:GetDescendants()) do
				if part:IsA("BasePart") then
					expect.equal(part.Anchored, true, part.Name .. " anchored")
					expect.equal(part.CanCollide, false, part.Name .. " collision")
					expect.equal(part.Massless, true, part.Name .. " massless")
				end
			end
			model:Destroy()
		end

		local bear = AnimalModels.buildRival("bear")
		expect.equal(bear.Name, "Animal_rival_bear")
		expect.equal(bear:GetAttribute("Kind"), "bear")
		bear:Destroy()
		local chihuahua = AnimalModels.buildRival("chihuahua")
		expect.equal(chihuahua:GetAttribute("Kind"), "chihuahua")
		chihuahua:Destroy()
	end)

	t.test("building twice replaces the map instead of duplicating it", function()
		local before = countParts(workspace)
		WorldBuilder.build()
		local after = countParts(workspace)
		expect.equal(after, before)
		expect.equal(#lighting:GetChildren(), 4)
		expect.equal(#workspace:GetChildren(), 2) -- camera + the world folder
	end)
end
