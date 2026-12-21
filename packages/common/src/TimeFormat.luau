--[[
	TimeFormat
	Formats race times. Pure: no Roblox services.
]]

local TimeFormat = {}

TimeFormat.EMPTY = "--:--.--"

-- Formats seconds as "m:ss.cc". Missing, NaN and infinite values become "--:--.--".
function TimeFormat.clock(seconds)
	if seconds == nil or seconds ~= seconds or seconds == math.huge then
		return TimeFormat.EMPTY
	end
	local hundredths = math.max(0, math.floor(seconds * 100 + 0.5))
	local minutes = math.floor(hundredths / 6000)
	hundredths -= minutes * 6000
	local wholeSeconds = math.floor(hundredths / 100)
	return string.format("%d:%02d.%02d", minutes, wholeSeconds, hundredths - wholeSeconds * 100)
end

return TimeFormat
