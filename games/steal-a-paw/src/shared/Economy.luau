--[[
	Economy
	Pure coin, rebirth and number-formatting rules. Never touches Instances,
	so the whole economy can be tested without Studio.
]]

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Config = require(Shared:WaitForChild("Config"))
local Roster = require(Shared:WaitForChild("Roster"))

local Economy = {}

-- Income multiplier for a player who has rebirthed this many times.
function Economy.multiplier(rebirths)
	return 1 + Config.REBIRTH_MULTIPLIER_STEP * math.max(0, rebirths or 0)
end

-- Spawn luck from rebirths alone (before passes and Lucky Waves).
function Economy.luck(rebirths)
	return 1 + Config.REBIRTH_LUCK_STEP * math.max(0, rebirths or 0)
end

-- Display slots unlocked at this many rebirths.
function Economy.slots(rebirths)
	return math.min(Config.MAX_SLOTS, Config.BASE_SLOTS + math.max(0, rebirths or 0))
end

-- Coins needed for the next rebirth.
function Economy.rebirthCost(rebirths)
	return math.floor(Config.REBIRTH_BASE_COST * Config.REBIRTH_COST_GROWTH ^ math.max(0, rebirths or 0) + 0.5)
end

function Economy.canRebirth(coins, rebirths)
	return (coins or 0) >= Economy.rebirthCost(rebirths)
end

-- How far the player is towards the next rebirth (0..1).
function Economy.rebirthProgress(coins, rebirths)
	local cost = Economy.rebirthCost(rebirths)
	if cost <= 0 then
		return 1
	end
	return math.clamp((coins or 0) / cost, 0, 1)
end

--[[
	Coins per second from a list of animals (roster entries or ids) at a
	rebirth count. Unknown ids are ignored.
]]
function Economy.incomePerSecond(animals, rebirths)
	local base = 0
	for _, value in ipairs(animals or {}) do
		local animal = type(value) == "string" and Roster.get(value) or value
		if animal and animal.income then
			base += animal.income
		end
	end
	return base * Economy.multiplier(rebirths)
end

-- Joins pending coins with newly produced coins for one tick.
function Economy.accrue(pending, rate, dt)
	return (pending or 0) + math.max(0, rate or 0) * math.max(0, dt or 0)
end

-- Formats a coin amount with commas: 120000 -> "120,000".
function Economy.formatCoins(value)
	local whole = math.floor((value or 0) + 0.5)
	if whole < 0 then
		whole = 0
	end
	local text = string.format("%d", whole)
	while true do
		local replaced, count = string.gsub(text, "^(-?%d+)(%d%d%d)", "%1,%2")
		if count == 0 then
			break
		end
		text = replaced
	end
	return text
end

-- Short form for HUD labels: 999 -> "999", 1200 -> "1.2K", 120000 -> "120K".
local function round1(value)
	return math.floor(value * 10 + 0.5) / 10
end

function Economy.compact(value)
	local whole = math.max(0, math.floor((value or 0) + 0.5))
	if whole < 1000 then
		return string.format("%d", whole)
	end
	local suffixes = { "K", "M", "B", "T" }
	local scaled, unit = whole, 0
	while scaled >= 1000 and unit < #suffixes do
		scaled /= 1000
		unit += 1
	end
	if round1(scaled) >= 1000 and unit < #suffixes then
		scaled /= 1000
		unit += 1
	end
	local rounded = round1(scaled)
	local text
	if rounded >= 100 or rounded == math.floor(rounded) then
		text = string.format("%d", math.floor(rounded + 0.5))
	else
		text = string.format("%.1f", rounded)
	end
	return text .. suffixes[unit]
end

-- "+12/s" style rate label.
function Economy.formatRate(rate)
	return Economy.compact(rate) .. "/s"
end

-- "1.5" style multiplier label.
function Economy.formatMultiplier(rebirths)
	return string.format("%.1f", Economy.multiplier(rebirths))
end

-- Whole seconds left on a countdown, clamped at zero.
function Economy.countdown(seconds)
	return math.max(0, math.ceil(seconds or 0))
end

return Economy
