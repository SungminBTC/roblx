--[[
	MathUtil
	Small numeric helpers shared by every game. Pure: no Roblox services.
]]

local MathUtil = {}

local TWO_PI = math.pi * 2

-- Wraps an angle in radians into [-pi, pi).
function MathUtil.wrapAngle(angle)
	return ((angle + math.pi) % TWO_PI) - math.pi
end

-- Moves `current` towards `target` by at most `maxDelta`, without overshooting.
function MathUtil.approach(current, target, maxDelta)
	local delta = target - current
	if delta > maxDelta then
		return current + maxDelta
	elseif delta < -maxDelta then
		return current - maxDelta
	end
	return target
end

-- Rounds half up to the nearest integer.
function MathUtil.round(value)
	return math.floor(value + 0.5)
end

return MathUtil
