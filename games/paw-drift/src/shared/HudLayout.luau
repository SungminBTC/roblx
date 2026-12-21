--[[
	HudLayout
	Responsive layout for the HUD panel and touch buttons, in pixels.
	Pure, so tests can check that nothing overlaps on small phones.
]]

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local MathUtil = require(ReplicatedStorage:WaitForChild("Common"):WaitForChild("MathUtil"))

local round = MathUtil.round

local HudLayout = {}

HudLayout.PANEL_WIDTH = 292
HudLayout.PANEL_HEIGHT = 140
HudLayout.PANEL_MARGIN = 16

local EDGE = 14
local GAP = 8
local STEER_GAP = 10

-- 1 on desktop and tablets, shrinking to 0.62 on small landscape phones.
function HudLayout.scale(width, height)
	if width <= 0 or height <= 0 then
		return 1
	end
	return math.clamp(math.min((width - 20) / 860, (height - 16) / 392), 0.62, 1)
end

-- Top offset of the title badge, just below the Roblox top bar.
function HudLayout.badgeTop(height)
	return height < 360 and 34 or 46
end

--[[
	Touch layout for a landscape viewport.
	Returns { buttons = { [name] = { x, y, w, h, textSize } }, panelRight }, where
	panelRight is the x coordinate of the HUD panel's right edge.
]]
function HudLayout.touch(width, height, scale)
	local button = math.clamp(round(height * 0.2), 54, 88)
	local steer = math.clamp(round(button * 1.12), 60, 98)
	local cluster = button * 2 + GAP
	local autoHeight = round(button * 0.56)
	local reset = math.clamp(round(button * 0.78), 44, 64)

	local buttons = {}
	local function place(name, x, y, w, h, textSize)
		buttons[name] = { x = round(x), y = round(y), w = w, h = h, textSize = textSize }
	end

	-- Bottom left: steering
	local steerText = math.max(22, round(steer * 0.46))
	place("SteerLeft", EDGE, height - EDGE - steer, steer, steer, steerText)
	place("SteerRight", EDGE + steer + STEER_GAP, height - EDGE - steer, steer, steer, steerText)

	-- Bottom right: DRIFT above N2O, with AUTO above BRK to their left
	local left = width - EDGE - cluster
	local top = height - EDGE - cluster
	place("Drift", left + button + GAP, top, button, button, math.max(14, math.floor(button * 0.25)))
	place("N2O", left + button + GAP, top + button + GAP, button, button, math.max(15, math.floor(button * 0.28)))
	place("Brake", left, top + button + GAP, button, button, math.max(14, math.floor(button * 0.25)))
	place("Auto", left, top + (button - autoHeight), button, autoHeight, math.max(11, math.floor(autoHeight * 0.44)))

	-- Top right: reset, below the Roblox top bar icons
	local resetTop = height < 360 and 40 or 46
	place("Reset", width - EDGE - reset, resetTop, reset, reset, math.max(16, math.floor(reset * 0.42)))

	-- The HUD panel sits left of the button cluster but never covers the steering buttons
	local panelWidth = HudLayout.PANEL_WIDTH * scale
	local steerRight = EDGE + steer + STEER_GAP + steer
	local panelRight = width - (EDGE + cluster + 10)
	if panelRight - panelWidth < steerRight + 8 then
		panelRight = steerRight + 8 + panelWidth
	end

	return { buttons = buttons, panelRight = panelRight }
end

return HudLayout
