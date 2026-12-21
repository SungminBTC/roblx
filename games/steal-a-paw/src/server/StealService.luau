--[[
	StealService
	Stealing animals from other players' unlocked bases, and slapping thieves
	with the bat. A slap knocks the thief back, stuns them and sends whatever
	they stole from the slapper's base back to its original slot.
]]

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Config = require(Shared:WaitForChild("Config"))
local Remotes = ReplicatedStorage:WaitForChild("Remotes")
local Effect = Remotes:WaitForChild("Effect")

local BaseService = require(script.Parent:WaitForChild("BaseService"))
local RivalBotService = require(script.Parent:WaitForChild("RivalBotService"))

local StealService = {}

-- Called by a slot's Steal prompt.
function StealService.requestSteal(player, baseIndex, slotIndex)
	local state = BaseService.getPlayerState(player)
	if not state then
		return false, "noPlayer"
	end
	local t = os.clock()
	if t < state.stunUntil then
		return false, "stunned"
	end
	local base = BaseService.getBase(baseIndex)
	if not base or not base.owner then
		return false, "empty"
	end
	if base.owner == player then
		return false, "ownBase"
	end
	if BaseService.isLocked(base) then
		Effect:FireClient(player, "baseLocked")
		return false, "locked"
	end
	if not base.slots[slotIndex] then
		return false, "empty"
	end
	if #state.carried >= Config.CARRY_LIMIT then
		Effect:FireClient(player, "carryFull")
		return false, "carryFull"
	end
	if t < state.stealReadyAt then
		return false, "cooldown"
	end

	local record = BaseService.takeAnimal(baseIndex, slotIndex)
	if not record then
		return false, "empty"
	end
	local added, reason = BaseService.addCarried(player, record, baseIndex, slotIndex)
	if not added then
		BaseService.giveBack(baseIndex, record, slotIndex)
		return false, reason
	end
	state.stealReadyAt = t + Config.STEAL_COOLDOWN
	Effect:FireClient(player, "stealPicked", record.animalId)
	Effect:FireClient(base.owner, "stolen", player.DisplayName, record.animalId)
	return true
end

-- Slap whatever thief (a rival bot or a player carrying stolen goods) is in reach.
function StealService.slap(player)
	local state = BaseService.getPlayerState(player)
	if not state then
		return false, "noPlayer"
	end
	local t = os.clock()
	if t < state.stunUntil then
		return false, "stunned"
	end
	if t < state.slapReadyAt then
		return false, "cooldown"
	end
	state.slapReadyAt = t + Config.SLAP_COOLDOWN

	local root = BaseService.getRoot(player)
	if not root then
		return false, "noRoot"
	end
	local position = root.Position

	if RivalBotService.trySlap(player, position) then
		return true, "rival"
	end

	local ownBase = BaseService.getBaseOfPlayer(player)
	local hit = false
	if ownBase then
		for _, other in ipairs(Players:GetPlayers()) do
			if other ~= player then
				local otherState = BaseService.getPlayerState(other)
				local otherRoot = otherState and BaseService.getRoot(other) or nil
				if otherState and otherRoot then
					local delta = otherRoot.Position - position
					if delta.Magnitude <= Config.SLAP_RANGE then
						local returned = 0
						local index = 1
						while index <= #otherState.carried do
							local record = otherState.carried[index]
							if record.stolenFromBase == ownBase.index then
								table.remove(otherState.carried, index)
								local ok = BaseService.giveBack(ownBase.index, record, record.stolenFromSlot)
								if not ok then
									BaseService.addCarried(player, record)
								end
								Effect:FireClient(player, "slapHit", other.DisplayName, record.animalId)
								Effect:FireClient(other, "slapped", record.animalId)
								returned += 1
							else
								index += 1
							end
						end
						if returned > 0 then
							BaseService.stun(other, position)
							hit = true
						end
					end
				end
			end
		end
	end

	if not hit then
		Effect:FireClient(player, "slapWhiff")
	end
	return hit, hit and "thief" or "whiff"
end

function StealService.init(world)
	for baseIndex = 1, Config.BASE_COUNT do
		local baseParts = world.bases[baseIndex]
		for slotIndex = 1, Config.MAX_SLOTS do
			local prompt = baseParts.slots[slotIndex].prompt
			prompt.Triggered:Connect(function(player)
				StealService.requestSteal(player, baseIndex, slotIndex)
			end)
		end
	end
end

return StealService
