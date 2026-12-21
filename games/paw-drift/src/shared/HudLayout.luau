--[[
	HudLayout
	Responsive layout for the HUD badge, race panel, key hint and touch buttons,
	in pixels. Pure, so tests can check that nothing overlaps or runs off screen.

	Coordinates are full-screen pixels (the HUD ignores the GUI inset). The Roblox
	top bar is avoided by keeping top-edge elements below `topInset`, which the
	client reads from GuiService:GetGuiInset(). `HudLayout.TOP_INSET` is the
	fallback used when no inset is given (tests and headless runs).
]]

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local MathUtil = require(ReplicatedStorage:WaitForChild("Common"):WaitForChild("MathUtil"))

local round = MathUtil.round

local HudLayout = {}

HudLayout.PANEL_WIDTH = 292
HudLayout.PANEL_HEIGHT = 140
HudLayout.PANEL_MARGIN = 16
HudLayout.TOP_INSET = 36 -- default Roblox top bar inset in pixels
HudLayout.TOP_MARGIN = 10 -- gap between the top bar and top-edge HUD items
HudLayout.BADGE_WIDTH = 172
HudLayout.BADGE_HEIGHT = 36
HudLayout.HINT_HEIGHT = 22
HudLayout.HINT_MARGIN = 18
HudLayout.HINT_BOTTOM = 12

local EDGE = 14
local GAP = 8
local STEER_GAP = 10

-- Panel contents in design pixels (before scaling). Everything stays inside the
-- 292 x 140 panel with a 14 px right padding.
HudLayout.PANEL_ITEMS = {
	{ key = "lap", x = 14, y = 5, w = 120, h = 22 },
	{ key = "timer", x = 134, y = 5, w = 144, h = 22 },
	{ key = "best", x = 134, y = 27, w = 144, h = 12 },
	{ key = "speed", x = 14, y = 30, w = 112, h = 52 },
	{ key = "speedUnit", x = 128, y = 62, w = 44, h = 18 },
	{ key = "n2oTitle", x = 178, y = 39, w = 100, h = 14 },
	{ key = "driftTitle", x = 14, y = 86, w = 60, h = 14 },
	{ key = "driftTier", x = 80, y = 86, w = 198, h = 14 },
	{ key = "gauge", x = 14, y = 108, w = 264, h = 14 },
}

HudLayout.SLOT = { x = 178, y = 54, w = 46, h = 26, step = 52 }

-- 1 on desktop and tablets, shrinking to 0.62 on small landscape phones.
function HudLayout.scale(width, height)
	if width <= 0 or height <= 0 then
		return 1
	end
	return math.clamp(math.min((width - 20) / 860, (height - 16) / 392), 0.62, 1)
end

-- Sanitises a top bar inset read from GuiService, falling back to the default.
function HudLayout.topInset(inset)
	if type(inset) ~= "number" or inset ~= inset or inset < 0 or inset > 200 then
		return HudLayout.TOP_INSET
	end
	return inset
end

local function rect(x, y, w, h)
	return { x = round(x), y = round(y), w = round(w), h = round(h) }
end

-- The title badge sits top-centre, below the Roblox top bar, so the menu and
-- chat icons in the corners can never cover it.
function HudLayout.badge(width, _height, scale, inset)
	local w = round(HudLayout.BADGE_WIDTH * scale)
	local h = round(HudLayout.BADGE_HEIGHT * scale)
	return rect((width - w) * 0.5, HudLayout.topInset(inset) + HudLayout.TOP_MARGIN, w, h)
end

-- Design rectangle of one stored N2O slot.
function HudLayout.slot(index)
	local slot = HudLayout.SLOT
	return { x = slot.x + (index - 1) * slot.step, y = slot.y, w = slot.w, h = slot.h }
end

-- Scaled rectangles of every panel child, keyed by name (slot1, slot2, ...).
function HudLayout.panelContent(scale, slotCount)
	local items = {}
	for _, item in ipairs(HudLayout.PANEL_ITEMS) do
		items[item.key] = rect(item.x * scale, item.y * scale, item.w * scale, item.h * scale)
	end
	for i = 1, slotCount or 2 do
		local s = HudLayout.slot(i)
		items["slot" .. i] = rect(s.x * scale, s.y * scale, s.w * scale, s.h * scale)
	end
	return items
end

--[[
	Layout without touch controls (desktop, tablet with a keyboard).
	The panel is anchored bottom-right and the hint strip is centred in the space
	to its left, so neither can cover the other.
]]
function HudLayout.desktop(width, height, scale, inset)
	local panelWidth = round(HudLayout.PANEL_WIDTH * scale)
	local panelHeight = round(HudLayout.PANEL_HEIGHT * scale)
	local panelRight = width - HudLayout.PANEL_MARGIN
	local panel = rect(panelRight - panelWidth, height - HudLayout.PANEL_MARGIN - panelHeight, panelWidth, panelHeight)

	local hintHeight = round(HudLayout.HINT_HEIGHT * scale)
	local hintLeft = HudLayout.HINT_MARGIN
	local hintRight = panel.x - 12
	local hint = nil
	if hintRight - hintLeft >= 60 then
		hint = rect(hintLeft, height - HudLayout.HINT_BOTTOM - hintHeight, hintRight - hintLeft, hintHeight)
	end

	return {
		buttons = {},
		panel = panel,
		panelRight = panelRight,
		badge = HudLayout.badge(width, height, scale, inset),
		hint = hint,
	}
end

--[[
	Touch layout for a landscape viewport. The panel sits left of the button
	cluster so it never covers a button, and the keyboard hint is hidden.
]]
function HudLayout.touch(width, height, scale, inset)
	local top = HudLayout.topInset(inset)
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
	local clusterTop = height - EDGE - cluster
	place("Drift", left + button + GAP, clusterTop, button, button, math.max(14, math.floor(button * 0.25)))
	place(
		"N2O",
		left + button + GAP,
		clusterTop + button + GAP,
		button,
		button,
		math.max(15, math.floor(button * 0.28))
	)
	place("Brake", left, clusterTop + button + GAP, button, button, math.max(14, math.floor(button * 0.25)))
	place(
		"Auto",
		left,
		clusterTop + (button - autoHeight),
		button,
		autoHeight,
		math.max(11, math.floor(autoHeight * 0.44))
	)

	-- Top right: reset, below the Roblox top bar icons
	place(
		"Reset",
		width - EDGE - reset,
		top + HudLayout.TOP_MARGIN,
		reset,
		reset,
		math.max(16, math.floor(reset * 0.42))
	)

	-- The HUD panel sits left of the button cluster but never covers the steering buttons
	local panelWidth = round(HudLayout.PANEL_WIDTH * scale)
	local panelHeight = round(HudLayout.PANEL_HEIGHT * scale)
	local steerRight = EDGE + steer + STEER_GAP + steer
	local panelRight = math.min(width - HudLayout.PANEL_MARGIN, width - (EDGE + cluster + 10))
	if panelRight - panelWidth < steerRight + 8 then
		panelRight = math.min(width - HudLayout.PANEL_MARGIN, steerRight + 8 + panelWidth)
	end
	local panel = rect(panelRight - panelWidth, height - HudLayout.PANEL_MARGIN - panelHeight, panelWidth, panelHeight)

	return {
		buttons = buttons,
		panel = panel,
		panelRight = panelRight,
		badge = HudLayout.badge(width, height, scale, inset),
		hint = nil,
	}
end

return HudLayout
