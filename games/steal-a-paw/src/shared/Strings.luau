--[[
	Strings
	Player-facing text. English is the fallback for unsupported locales.
	To add a language, copy the `en` table and register it in LOCALES.
	tests/strings.spec.luau checks that every locale has the same keys and placeholders.
]]

local Strings = {}

local LOCALES = {
	en = {
		title = "Steal a Paw!",
		bank = "BANK %s",
		perSecond = "+%s",
		multiplier = "x%s",
		rebirth = "REBIRTH",
		rebirthReady = "REBIRTH!",
		shop = "SHOP",
		lock = "LOCK",
		lockedLabel = "LOCKED %ds",
		cooldownLabel = "READY %ds",
		slap = "SLAP",
		stunned = "STUNNED",
		hint = "[F] Slap thief   Walk up to prompts: Buy / Steal   Stand on your pad: Collect",
		shopTitle = "Paw Shop",
		close = "CLOSE",
		soon = "SOON",
		soonMessage = "Coming soon!",
		owned = "OWNED",
		buy = "BUY",
		passDoubleLuck = "Double Luck",
		passDoubleLuckDesc = "Server spawn luck x1.5 while you play",
		passSpeedBoost = "Speedy Paws",
		passSpeedBoostDesc = "Run faster to catch thieves",
		passMegaLock = "Mega Lock",
		passMegaLockDesc = "Base shield lasts 120 seconds",
		productLuckyWave = "Lucky Wave",
		productLuckyWaveDesc = "For 60 seconds every spawn is much luckier",
		legendSpawn = "%s appeared on the belt!",
		secretSpawn = "SECRET! %s appeared on the belt!",
		legendBought = "%s caught a %s!",
		rebirthGlobal = "%s rebirthed! Income x%s",
		luckyWave = "%s started a Lucky Wave!",
		bought = "Bought %s!",
		notEnough = "Not enough coins for %s",
		carryFull = "Your hands are full!",
		placed = "%s joined your base!",
		collect = "+%s coins!",
		noBase = "All four bases are taken",
		locked = "Shield up for %ds!",
		lockCooldown = "Shield recharges in %ds",
		alreadyLocked = "Shield is already up",
		baseLocked = "That base is shielded!",
		stolen = "%s stole your %s!",
		stealPicked = "Stole %s! Run to your base!",
		stealSuccess = "You got away with %s!",
		slapHit = "SLAP! %s's %s is back!",
		slapped = "SLAPPED! You dropped %s",
		slapWhiff = "SLAP!",
		rivalIncoming = "Rival %s is sneaking to your base!",
		rivalBlocked = "Rival blocked! +%s coins",
		rivalBlockedLock = "Shield held! Rival blocked +%s coins",
		rivalStole = "Rival %s grabbed your %s - slap them!",
		rivalLost = "The rival escaped with %s",
		rebirthFail = "Need %s coins to rebirth",
		rebirthDone = "Rebirthed! Income x%s, %d slots",
		rivalBear = "Mischief Bear",
		rivalChihuahua = "Sneaky Chihuahua",
	},
	ko = {
		title = "Steal a Paw!",
		bank = "금고 %s",
		perSecond = "+%s",
		multiplier = "x%s",
		rebirth = "환생",
		rebirthReady = "환생!",
		shop = "상점",
		lock = "잠금",
		lockedLabel = "잠금 %d초",
		cooldownLabel = "준비 %d초",
		slap = "때리기",
		stunned = "기절",
		hint = "[F] 도둑 때리기   프롬프트에서 구매·훔치기   내 패드 밟아 수거",
		shopTitle = "포우 상점",
		close = "닫기",
		soon = "준비중",
		soonMessage = "곧 열려요!",
		owned = "보유중",
		buy = "구매",
		passDoubleLuck = "더블 럭",
		passDoubleLuckDesc = "접속 중인 동안 서버 생성 행운 x1.5",
		passSpeedBoost = "빠른 발바닥",
		passSpeedBoostDesc = "도둑을 더 빨리 쫓는 이동 속도",
		passMegaLock = "메가 실드",
		passMegaLockDesc = "기지 잠금이 120초 동안 유지",
		productLuckyWave = "럭키 웨이브",
		productLuckyWaveDesc = "60초 동안 모든 생성 동물의 등급이 크게 상승",
		legendSpawn = "%s이(가) 벨트에 등장했어요!",
		secretSpawn = "SECRET! %s이(가) 벨트에 등장했어요!",
		legendBought = "%s이(가) %s을(를) 잡았어요!",
		rebirthGlobal = "%s 환생! 수익 x%s",
		luckyWave = "%s이(가) 럭키 웨이브를 열었어요!",
		bought = "%s 구매 완료!",
		notEnough = "%s 살 코인이 부족해요",
		carryFull = "손이 가득 찼어요!",
		placed = "%s이(가) 기지에 배치됐어요!",
		collect = "+%s 코인!",
		noBase = "네 기지가 모두 사용 중이에요",
		locked = "실드 작동! %d초 동안 보호",
		lockCooldown = "실드 재충전까지 %d초",
		alreadyLocked = "실드가 이미 켜져 있어요",
		baseLocked = "그 기지는 실드로 보호 중이에요!",
		stolen = "%s이(가) 내 %s을(를) 훔쳤어요!",
		stealPicked = "%s 훔쳤어요! 내 기지로 달려가요!",
		stealSuccess = "%s 획득 성공!",
		slapHit = "딱! %s의 %s이(가) 돌아왔어요!",
		slapped = "딱! %s을(를) 떨어뜨렸어요",
		slapWhiff = "딱!",
		rivalIncoming = "라이벌 %s이(가) 내 기지로 다가와요!",
		rivalBlocked = "라이벌 막아냄! +%s 코인",
		rivalBlockedLock = "실드가 막아냈어요! +%s 코인",
		rivalStole = "라이벌 %s이(가) 내 %s을(를) 채갔어요 - 때려요!",
		rivalLost = "라이벌이 %s을(를) 가지고 도망쳤어요",
		rebirthFail = "환생에는 %s 코인이 필요해요",
		rebirthDone = "환생 완료! 수익 x%s, 슬롯 %d칸",
		rivalBear = "장난꾸러기 곰",
		rivalChihuahua = "살금 치와와",
	},
}

Strings.LOCALES = LOCALES

-- Language code for a Roblox locale id such as "ko-kr" or "en-us".
function Strings.language(localeId)
	local language = string.match(string.lower(localeId or ""), "^%a+")
	if language and LOCALES[language] then
		return language
	end
	return "en"
end

function Strings.forLocale(localeId)
	return LOCALES[Strings.language(localeId)]
end

return Strings
