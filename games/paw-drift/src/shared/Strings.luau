--[[
	Strings
	Player-facing text. English is the fallback for unsupported locales.
	To add a language, copy the `en` table and register it in LOCALES.
	tests/strings.spec.luau checks that every locale has the same keys.
]]

local Strings = {}

local LOCALES = {
	en = {
		hint = "W/S gas & brake   A/D steer   Hold Shift (or Space) = drift   E = N2O   R = reset",
		charging = "Charging...",
		blueTurbo = "Blue mini-turbo",
		orangeTurbo = "Orange mini-turbo!",
		blueTurboBanner = "Blue mini-turbo!",
		orangeTurboBanner = "Orange mini-turbo!",
		n2oBanner = "N2O!",
		boostPad = "Boost pad!",
		go = "GO!",
		lap = "LAP %d / %d",
		lapCompleted = "%s  lap %d/%d  %s",
		finished = "%s finished!  %s",
		everyoneFinished = "Everyone finished!  Returning to the grid",
		raceReset = "Cross the start line to start the timer",
		noKart = "All karts are taken. You'll get the next free one.",
	},
	ko = {
		hint = "W/S 가속·브레이크   A/D 조향   Shift(또는 Space) 홀드 = 드리프트   E = N2O   R = 리셋",
		charging = "충전 중...",
		blueTurbo = "블루 미니터보",
		orangeTurbo = "오렌지 미니터보!",
		blueTurboBanner = "블루 미니터보!",
		orangeTurboBanner = "오렌지 미니터보!",
		n2oBanner = "N2O!",
		boostPad = "부스트 패드!",
		go = "GO!",
		lap = "LAP %d / %d",
		lapCompleted = "%s  %d/%d랩 완료  %s",
		finished = "%s 완주!  %s",
		everyoneFinished = "전원 완주!  잠시 후 그리드로 복귀합니다",
		raceReset = "출발선을 넘으면 타이머가 시작됩니다",
		noKart = "빈 카트가 없습니다. 자리가 나면 바로 태워 드릴게요.",
	},
}

Strings.LOCALES = LOCALES

-- Accepts Roblox locale ids such as "ko-kr" or "en-us".
function Strings.forLocale(localeId)
	local language = string.match(string.lower(localeId or ""), "^%a+")
	return LOCALES[language or "en"] or LOCALES.en
end

return Strings
