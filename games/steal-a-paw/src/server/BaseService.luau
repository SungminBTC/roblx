--[[
	BaseService
	Authoritative state for the four player bases: ownership, display slots,
	pending coins, the collect pad, the laser shield lock, carrying animals and
	rebirths. Everything that changes a player's coins or slots goes through here.
]]

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Config = require(Shared:WaitForChild("Config"))
local Economy = require(Shared:WaitForChild("Economy"))
local Roster = require(Shared:WaitForChild("Roster"))
local Remotes = ReplicatedStorage:WaitForChild("Remotes")
local Effect = Remotes:WaitForChild("Effect")
local GlobalBanner = Remotes:WaitForChild("GlobalBanner")

local MonetizationService = require(script.Parent:WaitForChild("MonetizationService"))

local BaseService = {}

local bases = {} -- [index] = base state
local players = {} -- [userId] = player state
local highestRebirths = 0
local nextUid = 0
local animalsFolder = nil

local function now()
	return os.clock()
end

local function setAttr(state, key, value)
	if state.attrs[key] ~= value then
		state.attrs[key] = value
		state.player:SetAttribute(key, value)
	end
end

function BaseService.getBase(index)
	return bases[index]
end

function BaseService.getPlayerState(player)
	if not player then
		return nil
	end
	return players[player.UserId]
end

function BaseService.getBaseOfPlayer(player)
	local state = BaseService.getPlayerState(player)
	if not state or not state.baseIndex then
		return nil
	end
	return bases[state.baseIndex]
end

function BaseService.getRoot(player)
	local character = player and player.Character
	if not character then
		return nil
	end
	return character:FindFirstChild("HumanoidRootPart")
end

function BaseService.isLocked(base)
	return base ~= nil and base.lockedUntil > now()
end

function BaseService.isStunned(player)
	local state = BaseService.getPlayerState(player)
	return state ~= nil and now() < state.stunUntil
end

function BaseService.getHighestRebirths()
	return highestRebirths
end

function BaseService.serverLuckNow()
	return MonetizationService.serverLuck(highestRebirths, MonetizationService.anyOwner("DOUBLE_LUCK"), now())
end

function BaseService.newRecord(animal, model)
	nextUid += 1
	local record = {
		uid = nextUid,
		animalId = animal.id,
		tier = animal.tier,
		model = model,
		baseIndex = nil,
		slotIndex = nil,
		carrierUserId = nil,
		stolenFromBase = nil,
		stolenFromSlot = nil,
	}
	if model then
		model:SetAttribute("RecordUid", record.uid)
		model:SetAttribute("Slot", 0)
	end
	return record
end

-- Slot visuals ---------------------------------------------------------------

function BaseService.updateSlotVisual(base, slotIndex)
	local slot = base.parts.slots[slotIndex]
	local record = base.slots[slotIndex]
	local locked = BaseService.isLocked(base)
	slot.prompt.Enabled = record ~= nil and not locked
	if record then
		local animal = Roster.get(record.animalId)
		slot.prompt.ObjectText = animal and animal.name or ""
	else
		slot.prompt.ObjectText = ""
	end
end

function BaseService.updateLockVisual(base, locked)
	for _, wall in ipairs(base.parts.walls) do
		wall.Transparency = locked and 0.55 or 1
		wall.CanCollide = locked
	end
	for slotIndex = 1, Config.MAX_SLOTS do
		BaseService.updateSlotVisual(base, slotIndex)
	end
end

function BaseService.refreshSlotCovers(base)
	for slotIndex = 1, Config.MAX_SLOTS do
		local slot = base.parts.slots[slotIndex]
		local unlocked = slotIndex <= base.unlockedSlots
		slot.cover.Transparency = unlocked and 1 or 0.15
		slot.coverGui.Enabled = not unlocked
		slot.coverLabel.Text = "REBIRTH"
	end
end

-- Player state ---------------------------------------------------------------

function BaseService.sync(state)
	local base = state.baseIndex and bases[state.baseIndex] or nil
	local t = now()
	state.stats.Coins.Value = math.max(0, math.floor(state.coins))
	state.stats.Rebirths.Value = state.rebirths
	state.stats.Steals.Value = state.steals

	local lockRemaining = base and math.max(0, base.lockedUntil - t) or 0
	local cooldownRemaining = base and math.max(0, base.cooldownUntil - t) or 0
	local cost = Economy.rebirthCost(state.rebirths)

	setAttr(state, "BaseIndex", state.baseIndex or 0)
	setAttr(state, "Income", base and base.income or 0)
	setAttr(state, "Pending", base and math.floor(base.pending) or 0)
	setAttr(state, "Multiplier", Economy.multiplier(state.rebirths))
	setAttr(state, "Slots", base and base.unlockedSlots or 0)
	setAttr(state, "Carried", #state.carried)
	setAttr(state, "Stunned", t < state.stunUntil)
	setAttr(state, "Locked", lockRemaining > 0)
	setAttr(state, "LockRemaining", math.ceil(lockRemaining))
	setAttr(state, "LockCooldown", math.ceil(cooldownRemaining))
	setAttr(state, "RebirthCost", cost)
	setAttr(state, "CanRebirth", state.coins + 1e-6 >= cost)
end

function BaseService.onCharacterAdded(state, character)
	local root = BaseService.getRoot(state.player)
	if root and state.baseIndex then
		local base = bases[state.baseIndex]
		local spawnPosition = (base.parts.place * CFrame.new(Config.BASE_SPAWN_LOCAL)).Position
		root.CFrame = CFrame.new(spawnPosition)
	end
	local humanoid = character and character:FindFirstChildOfClass("Humanoid") or nil
	if humanoid then
		humanoid.WalkSpeed = MonetizationService.speedFor(state.player)
	end
end

function BaseService.onPlayerAdded(player)
	if players[player.UserId] then
		return players[player.UserId]
	end
	local state = {
		player = player,
		userId = player.UserId,
		baseIndex = nil,
		coins = Config.STARTING_COINS,
		rebirths = 0,
		steals = 0,
		carried = {},
		stunUntil = 0,
		slapReadyAt = 0,
		stealReadyAt = 0,
		attrs = {},
		stats = {},
	}
	players[player.UserId] = state

	local stats = Instance.new("Folder")
	stats.Name = "leaderstats"
	stats.Parent = player

	local function addValue(className, name, initial)
		local value = Instance.new(className)
		value.Name = name
		value.Value = initial
		value.Parent = stats
		return value
	end
	state.stats.Coins = addValue("IntValue", "Coins", math.floor(state.coins))
	state.stats.Rebirths = addValue("IntValue", "Rebirths", 0)
	state.stats.Steals = addValue("IntValue", "Steals", 0)

	for index = 1, Config.BASE_COUNT do
		local base = bases[index]
		if base.owner == nil then
			base.owner = player
			base.ownerUserId = player.UserId
			base.slots = {}
			base.pending = 0
			base.lockedUntil = 0
			base.cooldownUntil = 0
			base.unlockedSlots = Config.BASE_SLOTS
			base.income = 0
			base.lastPadText = ""
			base.parts.padLabel.Text = "BANK 0"
			state.baseIndex = index
			BaseService.refreshSlotCovers(base)
			BaseService.updateLockVisual(base, false)
			base.parts.ownerLabel.Text = string.format("%s's Base", player.DisplayName)
			break
		end
	end

	if state.baseIndex == nil then
		Effect:FireClient(player, "noBase")
	end

	MonetizationService.refresh(player)

	player.CharacterAdded:Connect(function(character)
		BaseService.onCharacterAdded(state, character)
	end)
	if player.Character then
		BaseService.onCharacterAdded(state, player.Character)
	end
	BaseService.sync(state)
	return state
end

function BaseService.onPlayerRemoving(player)
	local state = players[player.UserId]
	if not state then
		return
	end
	local base = state.baseIndex and bases[state.baseIndex] or nil
	if base and base.owner == player then
		for _, record in pairs(base.slots) do
			if record.model then
				record.model:Destroy()
			end
		end
		for _, record in ipairs(state.carried) do
			if record.model then
				record.model:Destroy()
			end
		end
		base.slots = {}
		base.owner = nil
		base.ownerUserId = nil
		base.pending = 0
		base.lockedUntil = 0
		base.cooldownUntil = 0
		base.unlockedSlots = Config.BASE_SLOTS
		base.income = 0
		base.lastPadText = ""
		base.parts.padLabel.Text = "BANK 0"
		base.parts.ownerLabel.Text = "OPEN BASE"
		BaseService.updateLockVisual(base, false)
		BaseService.refreshSlotCovers(base)
	end
	state.carried = {}
	players[player.UserId] = nil
	MonetizationService.forget(player)

	highestRebirths = 0
	for _, other in pairs(players) do
		if other.rebirths > highestRebirths then
			highestRebirths = other.rebirths
		end
	end
end

-- Coins ----------------------------------------------------------------------

function BaseService.trySpend(player, amount)
	local state = BaseService.getPlayerState(player)
	if not state or type(amount) ~= "number" or amount < 0 then
		return false
	end
	if state.coins + 1e-6 < amount then
		return false
	end
	state.coins = math.max(0, state.coins - amount)
	BaseService.sync(state)
	return true
end

function BaseService.grantCoins(player, amount)
	local state = BaseService.getPlayerState(player)
	if not state then
		return
	end
	state.coins += math.max(0, amount or 0)
	BaseService.sync(state)
end

-- Carrying and slots ---------------------------------------------------------

function BaseService.findFreeSlot(base)
	for slotIndex = 1, base.unlockedSlots do
		if base.slots[slotIndex] == nil then
			return slotIndex
		end
	end
	return nil
end

function BaseService.canCarry(player)
	local state = BaseService.getPlayerState(player)
	return state ~= nil and #state.carried < Config.CARRY_LIMIT
end

function BaseService.addCarried(player, record, stolenFromBase, stolenFromSlot)
	local state = BaseService.getPlayerState(player)
	if not state then
		return false, "noPlayer"
	end
	if #state.carried >= Config.CARRY_LIMIT then
		return false, "carryFull"
	end
	record.carrierUserId = player.UserId
	record.baseIndex = nil
	record.slotIndex = nil
	record.stolenFromBase = stolenFromBase
	record.stolenFromSlot = stolenFromSlot
	table.insert(state.carried, record)
	if record.model then
		if animalsFolder then
			record.model.Parent = animalsFolder
		end
		record.model:SetAttribute("Slot", 0)
		local root = BaseService.getRoot(player)
		if root then
			local origin = root.Position
			record.model:PivotTo(CFrame.new(origin.X, origin.Y + 3.2 + (#state.carried - 1) * 1.3, origin.Z))
		end
	end
	BaseService.sync(state)
	return true
end

function BaseService.takeAnimal(baseIndex, slotIndex)
	local base = bases[baseIndex]
	if not base then
		return nil
	end
	local record = base.slots[slotIndex]
	if not record then
		return nil
	end
	base.slots[slotIndex] = nil
	record.baseIndex = nil
	record.slotIndex = nil
	BaseService.updateSlotVisual(base, slotIndex)
	return record
end

-- Returns a stolen animal to a base: the preferred slot first, then any free slot.
function BaseService.giveBack(baseIndex, record, preferredSlot)
	local base = bases[baseIndex]
	if not base or not record then
		return false
	end
	local slotIndex = preferredSlot
	if not slotIndex or slotIndex < 1 or slotIndex > base.unlockedSlots or base.slots[slotIndex] ~= nil then
		slotIndex = BaseService.findFreeSlot(base)
	end
	if not slotIndex then
		return false
	end
	record.carrierUserId = nil
	record.baseIndex = baseIndex
	record.slotIndex = slotIndex
	record.stolenFromBase = nil
	record.stolenFromSlot = nil
	base.slots[slotIndex] = record
	record.model:PivotTo(base.parts.slots[slotIndex].standCFrame)
	record.model:SetAttribute("Slot", slotIndex)
	BaseService.updateSlotVisual(base, slotIndex)
	return true
end

-- Places carried animals as soon as their carrier is at their own base.
function BaseService.placeCarried(state)
	local base = state.baseIndex and bases[state.baseIndex] or nil
	if not base then
		return 0
	end
	local placed = 0
	local index = 1
	while index <= #state.carried do
		local record = state.carried[index]
		local slotIndex = BaseService.findFreeSlot(base)
		if not slotIndex then
			break
		end
		table.remove(state.carried, index)
		record.carrierUserId = nil
		record.baseIndex = base.index
		record.slotIndex = slotIndex
		base.slots[slotIndex] = record
		record.model:PivotTo(base.parts.slots[slotIndex].standCFrame)
		record.model:SetAttribute("Slot", slotIndex)
		BaseService.updateSlotVisual(base, slotIndex)
		local wasStolen = record.stolenFromBase ~= nil
		record.stolenFromBase = nil
		record.stolenFromSlot = nil
		if wasStolen then
			state.steals += 1
			Effect:FireClient(state.player, "stealSuccess", record.animalId)
		else
			Effect:FireClient(state.player, "placed", record.animalId)
		end
		placed += 1
	end
	BaseService.sync(state)
	return placed
end

-- Shield lock and rebirth ----------------------------------------------------

function BaseService.tryLock(player)
	local state = BaseService.getPlayerState(player)
	if not state then
		return false, "noPlayer"
	end
	if now() < state.stunUntil then
		return false, "stunned"
	end
	local base = BaseService.getBaseOfPlayer(player)
	if not base then
		return false, "noBase"
	end
	local t = now()
	if base.lockedUntil > t then
		Effect:FireClient(player, "alreadyLocked")
		return false, "alreadyLocked"
	end
	if base.cooldownUntil > t then
		Effect:FireClient(player, "lockCooldown", Economy.countdown(base.cooldownUntil - t))
		return false, "cooldown"
	end
	local duration = MonetizationService.lockDuration(player)
	base.lockedUntil = t + duration
	base.cooldownUntil = 0
	BaseService.updateLockVisual(base, true)
	Effect:FireClient(player, "locked", duration)
	BaseService.sync(state)
	return true
end

function BaseService.tryRebirth(player)
	local state = BaseService.getPlayerState(player)
	if not state then
		return false, "noPlayer"
	end
	if now() < state.stunUntil then
		return false, "stunned"
	end
	local cost = Economy.rebirthCost(state.rebirths)
	if state.coins + 1e-6 < cost then
		Effect:FireClient(player, "rebirthFail", cost)
		return false, "poor"
	end
	state.coins = math.max(0, state.coins - cost)
	state.rebirths += 1
	if state.rebirths > highestRebirths then
		highestRebirths = state.rebirths
	end
	local base = state.baseIndex and bases[state.baseIndex] or nil
	if base then
		local newSlots = Economy.slots(state.rebirths)
		if newSlots > base.unlockedSlots then
			base.unlockedSlots = newSlots
			BaseService.refreshSlotCovers(base)
		end
	end
	local multiplierText = Economy.formatMultiplier(state.rebirths)
	Effect:FireClient(player, "rebirthDone", multiplierText, base and base.unlockedSlots or 0)
	GlobalBanner:FireAllClients("rebirth", player.DisplayName, multiplierText)
	BaseService.sync(state)
	return true
end

function BaseService.stun(player, fromPosition)
	local state = BaseService.getPlayerState(player)
	if not state then
		return false
	end
	state.stunUntil = now() + Config.STUN_TIME
	local root = BaseService.getRoot(player)
	if root then
		local direction = root.Position - fromPosition
		direction = Vector3.new(direction.X, 0, direction.Z)
		if direction.Magnitude < 0.01 then
			direction = Vector3.new(0, 0, 1)
		else
			direction = direction.Unit
		end
		root.AssemblyLinearVelocity = direction * Config.KNOCKBACK_SPEED + Vector3.new(0, Config.KNOCKBACK_LIFT, 0)
	end
	Effect:FireClient(player, "stunned", Config.STUN_TIME)
	BaseService.sync(state)
	return true
end

-- Tick -----------------------------------------------------------------------

function BaseService.update(dt)
	local t = now()
	for index = 1, Config.BASE_COUNT do
		local base = bases[index]
		local owner = base.owner
		if owner then
			local state = players[owner.UserId]
			if state then
				if base.lockedUntil > 0 and t >= base.lockedUntil then
					base.lockedUntil = 0
					base.cooldownUntil = t + Config.LOCK_COOLDOWN
					BaseService.updateLockVisual(base, false)
				end
				if base.cooldownUntil > 0 and t >= base.cooldownUntil then
					base.cooldownUntil = 0
				end

				local ids = {}
				for slotIndex = 1, base.unlockedSlots do
					local record = base.slots[slotIndex]
					if record then
						table.insert(ids, record.animalId)
					end
				end
				base.income = Economy.incomePerSecond(ids, state.rebirths)
				base.pending = Economy.accrue(base.pending, base.income, dt)

				local root = BaseService.getRoot(owner)
				if root then
					local position = root.Position
					local basePosition = base.parts.position
					local dx, dz = position.X - basePosition.X, position.Z - basePosition.Z
					if dx * dx + dz * dz <= Config.BASE_PLACE_RADIUS * Config.BASE_PLACE_RADIUS then
						BaseService.placeCarried(state)
					end
					local padPosition = base.parts.padPosition
					local px, pz = position.X - padPosition.X, position.Z - padPosition.Z
					if px * px + pz * pz <= Config.PAD_RADIUS * Config.PAD_RADIUS and base.pending >= 1 then
						local amount = base.pending
						base.pending = 0
						state.coins += amount
						Effect:FireClient(owner, "collect", math.floor(amount + 0.5))
					end
				end

				local padText = "BANK " .. Economy.compact(math.floor(base.pending))
				if padText ~= base.lastPadText then
					base.lastPadText = padText
					base.parts.padLabel.Text = padText
				end

				BaseService.sync(state)
			end
		end
	end

	for _, state in pairs(players) do
		local root = BaseService.getRoot(state.player)
		if root and #state.carried > 0 then
			local origin = root.Position
			for carryIndex, record in ipairs(state.carried) do
				if record.model and record.model.Parent then
					record.model:PivotTo(CFrame.new(origin.X, origin.Y + 3.2 + (carryIndex - 1) * 1.3, origin.Z))
				end
			end
		end
	end
end

function BaseService.init(world)
	bases = {}
	players = {}
	highestRebirths = 0
	animalsFolder = world.animalsFolder
	for index = 1, Config.BASE_COUNT do
		local parts = world.bases[index]
		local base = {
			index = index,
			owner = nil,
			ownerUserId = nil,
			slots = {},
			pending = 0,
			lockedUntil = 0,
			cooldownUntil = 0,
			unlockedSlots = Config.BASE_SLOTS,
			income = 0,
			lastPadText = "",
			parts = parts,
		}
		bases[index] = base
		parts.kioskPrompt.Triggered:Connect(function(player)
			BaseService.tryLock(player)
		end)
		BaseService.refreshSlotCovers(base)
		BaseService.updateLockVisual(base, false)
	end
end

return BaseService
