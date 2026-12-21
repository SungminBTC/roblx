--[[
	RivalBotService
	A cute rival bot (a Mischief Bear or a Sneaky Chihuahua) sneaks up to an
	unlocked base every so often, even when only one player is in the server.
	Locking the base before it arrives, or slapping it, scares it off and pays
	a coin bonus. A rival that gets away with an animal takes it for good.
]]

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Common = ReplicatedStorage:WaitForChild("Common")
local Shared = ReplicatedStorage:WaitForChild("Shared")
local Create = require(Common:WaitForChild("Create"))
local Config = require(Shared:WaitForChild("Config"))
local Remotes = ReplicatedStorage:WaitForChild("Remotes")
local Effect = Remotes:WaitForChild("Effect")

local AnimalModels = require(script.Parent:WaitForChild("AnimalModels"))
local BaseService = require(script.Parent:WaitForChild("BaseService"))

local rgb = Color3.fromRGB
local GROUND_Y = 0.2

local RivalBotService = {}

local worldRef = nil
local bot = nil
local nextSpawnAt = 0
local botCounter = 0

local function towardCenter(base)
	local center = base.parts.position
	local direction = Vector3.new(-center.X, 0, -center.Z)
	if direction.Magnitude < 0.01 then
		return Vector3.new(0, 0, -1)
	end
	return direction.Unit
end

local function sneakPoint(base, offset)
	local direction = towardCenter(base)
	local center = base.parts.position
	return Vector3.new(center.X + direction.X * offset, GROUND_Y, center.Z + direction.Z * offset)
end

local function addWarning(model)
	local gui = Create("BillboardGui", model.PrimaryPart, {
		Name = "RivalGui",
		Size = UDim2.fromOffset(64, 64),
		StudsOffset = Vector3.new(0, 4.1, 0),
		AlwaysOnTop = true,
	})
	Create("TextLabel", gui, {
		Name = "Mark",
		Size = UDim2.fromScale(1, 1),
		BackgroundTransparency = 1,
		Font = Enum.Font.GothamBlack,
		TextSize = 52,
		TextScaled = true,
		TextColor3 = rgb(255, 90, 110),
		TextStrokeColor3 = rgb(255, 255, 255),
		TextStrokeTransparency = 0.1,
		Text = "!",
	})
end

local function despawn()
	if bot and bot.model then
		bot.model:Destroy()
	end
	if bot then
		bot.model = nil
	end
	bot = nil
end

local function candidateBases()
	local list = {}
	for index = 1, Config.BASE_COUNT do
		local base = BaseService.getBase(index)
		if base and base.owner and not BaseService.isLocked(base) then
			local hasAnimal = false
			for slotIndex = 1, base.unlockedSlots do
				if base.slots[slotIndex] then
					hasAnimal = true
					break
				end
			end
			if hasAnimal then
				table.insert(list, base)
			end
		end
	end
	return list
end

local function blockBot(target, byLock)
	if target.record then
		local ok = BaseService.giveBack(target.baseIndex, target.record, nil)
		if not ok then
			BaseService.addCarried(target.owner, target.record)
		end
		target.record = nil
	end
	local bonus = Config.RIVAL_BLOCK_BONUS
	BaseService.grantCoins(target.owner, bonus)
	if byLock then
		Effect:FireClient(target.owner, "rivalBlockedLock", bonus)
	else
		Effect:FireClient(target.owner, "rivalBlocked", bonus)
	end
	despawn()
end

local function arrive(target, t)
	local base = BaseService.getBase(target.baseIndex)
	if not base or base.owner ~= target.owner then
		despawn()
		return
	end
	if BaseService.isLocked(base) then
		blockBot(target, true)
		return
	end
	local picked = nil
	for slotIndex = 1, base.unlockedSlots do
		if base.slots[slotIndex] then
			picked = slotIndex
			break
		end
	end
	if not picked then
		despawn()
		return
	end
	local record = BaseService.takeAnimal(target.baseIndex, picked)
	if not record then
		despawn()
		return
	end
	target.record = record
	target.state = "flee"
	target.elapsed = 0
	target.fleeStart = target.targetPos
	target.fleeEnd = target.startPos - target.dir * 10
	target.fleeUntil = t + Config.RIVAL_FLEE_TIME
	Effect:FireClient(target.owner, "rivalStole", target.kind, record.animalId)
end

local function spawnBot(base)
	local kind = math.random() < 0.5 and "bear" or "chihuahua"
	local model = AnimalModels.buildRival(kind)
	model.Parent = worldRef.rivalsFolder
	addWarning(model)
	botCounter += 1
	model:SetAttribute("RivalId", botCounter)

	local startPos = sneakPoint(base, Config.RIVAL_SPAWN_OFFSET)
	local targetPos = sneakPoint(base, Config.RIVAL_TARGET_OFFSET)
	local travel = targetPos - startPos
	local facing = travel.Magnitude > 0.01 and travel.Unit or Vector3.new(0, 0, 1)
	model:PivotTo(CFrame.lookAt(startPos, startPos + facing))

	bot = {
		kind = kind,
		baseIndex = base.index,
		owner = base.owner,
		ownerUserId = base.owner.UserId,
		model = model,
		state = "approach",
		elapsed = 0,
		duration = Config.RIVAL_APPROACH_TIME,
		startPos = startPos,
		targetPos = targetPos,
		dir = facing,
		record = nil,
		fleeUntil = 0,
	}
	Effect:FireClient(base.owner, "rivalIncoming", kind)
	return bot
end

local function updateBot(dt, t)
	local target = bot
	if target.state == "approach" then
		target.elapsed += dt
		local alpha = math.clamp(target.elapsed / target.duration, 0, 1)
		local position = target.startPos:Lerp(target.targetPos, alpha)
		local hop = math.abs(math.sin(alpha * math.pi * 6)) * 0.45
		local point = Vector3.new(position.X, position.Y + hop, position.Z)
		target.model:PivotTo(CFrame.lookAt(point, point + target.dir))
		if alpha >= 1 then
			arrive(target, t)
		end
	elseif target.state == "flee" then
		target.elapsed += dt
		local alpha = math.clamp(target.elapsed / Config.RIVAL_FLEE_TIME, 0, 1)
		local position = target.fleeStart:Lerp(target.fleeEnd, alpha)
		local hop = math.abs(math.sin(alpha * math.pi * 10)) * 0.5
		local point = Vector3.new(position.X, position.Y + hop, position.Z)
		target.model:PivotTo(CFrame.lookAt(point, point - target.dir))
		if target.record and target.record.model then
			target.record.model:PivotTo(CFrame.new(point.X, point.Y + 3.3, point.Z))
		end
		if t >= target.fleeUntil then
			if target.record then
				if target.record.model then
					target.record.model:Destroy()
				end
				Effect:FireClient(target.owner, "rivalLost", target.record.animalId)
			end
			despawn()
		end
	end
end

-- The owner of the targeted base slaps the rival. Returns true when blocked.
function RivalBotService.trySlap(owner, position)
	local target = bot
	if not target or target.owner ~= owner or not target.model then
		return false
	end
	local botPosition = target.model.PrimaryPart.Position
	if (botPosition - position).Magnitude > Config.SLAP_RANGE then
		return false
	end
	blockBot(target, false)
	return true
end

function RivalBotService.getActiveBot()
	return bot
end

function RivalBotService.update(dt)
	local t = os.clock()
	if bot == nil and t >= nextSpawnAt then
		local list = candidateBases()
		if #list == 0 then
			nextSpawnAt = t + Config.RIVAL_RETRY
			return
		end
		local base = list[math.random(1, #list)]
		spawnBot(base)
		nextSpawnAt = t + Config.RIVAL_INTERVAL
	end
	if bot then
		updateBot(dt, t)
	end
end

function RivalBotService.init(world)
	worldRef = world
	bot = nil
	botCounter = 0
	nextSpawnAt = os.clock() + Config.RIVAL_FIRST_DELAY
end

return RivalBotService
