--[[
	BeltService
	The Paw Market belt: a rectangular conveyor loop that spawns an animal every
	few seconds, moves it around the loop and sells it to whoever uses its Buy
	prompt. The first spawn is always a Cream Cat so the first purchase happens
	within ten seconds of joining.
]]

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Common = ReplicatedStorage:WaitForChild("Common")
local Shared = ReplicatedStorage:WaitForChild("Shared")
local Create = require(Common:WaitForChild("Create"))
local Config = require(Shared:WaitForChild("Config"))
local Economy = require(Shared:WaitForChild("Economy"))
local Roster = require(Shared:WaitForChild("Roster"))
local Remotes = ReplicatedStorage:WaitForChild("Remotes")
local Effect = Remotes:WaitForChild("Effect")
local GlobalBanner = Remotes:WaitForChild("GlobalBanner")

local AnimalModels = require(script.Parent:WaitForChild("AnimalModels"))
local BaseService = require(script.Parent:WaitForChild("BaseService"))

local rgb = Color3.fromRGB

local BeltService = {}

local worldRef = nil
local items = {}
local spawnTimer = 0
local spawnCount = 0
local nextItemUid = 0
local perimeter = 4 * (Config.BELT_HALF_X + Config.BELT_HALF_Z)

--[[
	Position and direction of a belt item at `progress` (0..1 is one full lap).
	The loop runs around the rectangle (-a,-b)-(a,b), clockwise seen from above:
	north edge -> east edge -> south edge -> west edge.
]]
function BeltService.pointAt(progress)
	local a, b = Config.BELT_HALF_X, Config.BELT_HALF_Z
	local length = 4 * (a + b)
	local s = (progress % 1) * length
	local x, z, dx, dz
	local north = 2 * a
	local east = north + 2 * b
	local south = east + 2 * a
	if s < north then
		x, z, dx, dz = -a + s, -b, 1, 0
	elseif s < east then
		x, z, dx, dz = a, -b + (s - north), 0, 1
	elseif s < south then
		x, z, dx, dz = a - (s - east), b, -1, 0
	else
		x, z, dx, dz = -a, b - (s - south), 0, -1
	end
	return Vector3.new(x, Config.BELT_Y, z), Vector3.new(dx, 0, dz)
end

function BeltService.perimeter()
	return perimeter
end

function BeltService.getItems()
	return items
end

local function labelItem(model, animal)
	local tierInfo = Roster.TIER_INFO[animal.tier]
	local gui = Create("BillboardGui", model.PrimaryPart, {
		Name = "ItemGui",
		Size = UDim2.fromOffset(150, 48),
		StudsOffset = Vector3.new(0, 3.7, 0),
		AlwaysOnTop = false,
		MaxDistance = 80,
	})
	Create("TextLabel", gui, {
		Name = "NameLabel",
		Size = UDim2.new(1, 0, 0, 22),
		BackgroundTransparency = 1,
		Font = Enum.Font.FredokaOne,
		TextSize = 18,
		TextScaled = true,
		TextColor3 = rgb(255, 255, 255),
		TextStrokeColor3 = rgb(40, 30, 50),
		TextStrokeTransparency = 0.4,
		Text = animal.name,
	})
	Create("TextLabel", gui, {
		Name = "InfoLabel",
		Position = UDim2.fromOffset(0, 24),
		Size = UDim2.new(1, 0, 0, 22),
		BackgroundTransparency = 1,
		Font = Enum.Font.GothamBold,
		TextSize = 14,
		TextScaled = true,
		TextColor3 = tierInfo.text,
		TextStrokeColor3 = rgb(40, 30, 50),
		TextStrokeTransparency = 0.5,
		Text = string.format("%s  %dc  %s", tierInfo.label, animal.price, Economy.formatRate(animal.income)),
	})
end

function BeltService.removeItem(item)
	if item.prompt then
		item.prompt:Destroy()
		item.prompt = nil
	end
	if item.model then
		item.model:Destroy()
		item.model = nil
	end
	for index = #items, 1, -1 do
		if items[index] == item then
			table.remove(items, index)
		end
	end
	item.active = false
end

-- Spawns the next animal at the start of the belt. Returns the new item.
function BeltService.spawnItem()
	if #items >= Config.BELT_MAX_ITEMS then
		return nil
	end
	local animal
	if spawnCount == 0 then
		animal = Roster.get(Config.BELT_FIRST_ANIMAL)
	else
		animal = Roster.roll(math.random(), BaseService.serverLuckNow())
	end
	spawnCount += 1
	nextItemUid += 1

	local model = AnimalModels.build(animal)
	model.Parent = worldRef.belt.itemsFolder
	labelItem(model, animal)

	local prompt = Create("ProximityPrompt", model.PrimaryPart, {
		Name = "BuyPrompt",
		ActionText = string.format("Buy %dc", animal.price),
		ObjectText = animal.name,
		HoldDuration = 0.25,
		MaxActivationDistance = Config.BELT_PROMPT_DISTANCE,
		RequiresLineOfSight = false,
		KeyboardKeyCode = Enum.KeyCode.E,
		Enabled = true,
	})

	local item = {
		uid = nextItemUid,
		animalId = animal.id,
		tier = animal.tier,
		progress = 0,
		model = model,
		prompt = prompt,
		active = true,
	}
	prompt.Triggered:Connect(function(player)
		BeltService.buy(player, item)
	end)
	table.insert(items, item)

	local position, direction = BeltService.pointAt(0)
	model:PivotTo(CFrame.lookAt(position, position + direction))

	if Roster.isLegendaryOrAbove(animal) then
		local kind = Roster.isSecret(animal) and "secretSpawn" or "legendSpawn"
		GlobalBanner:FireAllClients(kind, animal.id)
	end
	return item
end

function BeltService.buy(player, item)
	if not item.active then
		return false, "inactive"
	end
	local state = BaseService.getPlayerState(player)
	if not state then
		return false, "noPlayer"
	end
	if BaseService.isStunned(player) then
		return false, "stunned"
	end
	local animal = Roster.get(item.animalId)
	if not animal then
		return false, "unknown"
	end
	if not BaseService.canCarry(player) then
		Effect:FireClient(player, "carryFull")
		return false, "carryFull"
	end
	if not BaseService.trySpend(player, animal.price) then
		Effect:FireClient(player, "notEnough", animal.id)
		return false, "poor"
	end

	item.active = false
	if item.prompt then
		item.prompt:Destroy()
		item.prompt = nil
	end
	for index = #items, 1, -1 do
		if items[index] == item then
			table.remove(items, index)
		end
	end
	local model = item.model
	item.model = nil

	local record = BaseService.newRecord(animal, model)
	BaseService.addCarried(player, record)
	Effect:FireClient(player, "bought", animal.id)

	if Roster.isLegendaryOrAbove(animal) then
		GlobalBanner:FireAllClients("legendBought", player.DisplayName, animal.id)
	end
	return true
end

function BeltService.update(dt)
	spawnTimer -= dt
	while spawnTimer <= 0 do
		if #items >= Config.BELT_MAX_ITEMS then
			spawnTimer = 0.5
			break
		end
		BeltService.spawnItem()
		spawnTimer += Config.BELT_SPACING
	end

	local step = Config.BELT_SPEED * dt / perimeter
	for index = #items, 1, -1 do
		local item = items[index]
		item.progress += step
		if item.progress >= Config.BELT_LIFETIME_LOOPS then
			BeltService.removeItem(item)
		else
			local position, direction = BeltService.pointAt(item.progress)
			item.model:PivotTo(CFrame.lookAt(position, position + direction))
		end
	end
end

function BeltService.init(world)
	worldRef = world
	items = {}
	spawnTimer = Config.BELT_FIRST_DELAY
	spawnCount = 0
	nextItemUid = 0
	perimeter = 4 * (Config.BELT_HALF_X + Config.BELT_HALF_Z)
end

return BeltService
