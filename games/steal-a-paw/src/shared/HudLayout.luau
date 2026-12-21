--[[
	HudLayout
	Responsive layout for the Steal a Paw! HUD, in pixels. Pure, so tests can
	check that nothing overlaps or runs off screen on small phones and narrow
	Studio viewports.

	Coordinates are full-screen pixels (the HUD ignores the GUI inset). Every
	top-edge element starts below `topInset`, which the client reads from
	GuiService:GetGuiInset(), so the Roblox menu and chat icons never cover the
	wallet, the buttons or the announcement banner.
]]

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local MathUtil = require(ReplicatedStorage:WaitForChild("Common"):WaitForChild("MathUtil"))

local round = MathUtil.round

local HudLayout = {}

HudLayout.TOP_INSET = 36 -- default Roblox top bar inset in pixels
HudLayout.TOP_MARGIN = 10 -- gap between the top bar and top-edge HUD items
HudLayout.EDGE = 14 -- gap between the screen edge and corner HUD items
HudLayout.ROW_GAP = 6 -- gap between the top row and the banner below it

HudLayout.WALLET_WIDTH = 268
HudLayout.WALLET_HEIGHT = 86
HudLayout.BUTTON_WIDTH = 92
HudLayout.BUTTON_HEIGHT = 36
HudLayout.BUTTON_GAP = 8
HudLayout.BANNER_WIDTH = 560
HudLayout.BANNER_HEIGHT = 32
HudLayout.HINT_HEIGHT = 22
HudLayout.SLAP_SIZE = 96
HudLayout.SLAP_MIN_SIZE = 62
HudLayout.SLAP_MAX_SIZE = 110
HudLayout.SHOP_WIDTH = 420
HudLayout.SHOP_HEIGHT = 300
HudLayout.SHOP_ROWS = 4

-- Design rectangles of the wallet contents, before scaling.
HudLayout.WALLET_ITEMS = {
	{ key = "title", x = 14, y = 5, w = 220, h = 13 },
	{ key = "coins", x = 14, y = 20, w = 142, h = 30 },
	{ key = "bank", x = 162, y = 24, w = 92, h = 12 },
	{ key = "rate", x = 14, y = 54, w = 118, h = 15 },
	{ key = "mult", x = 140, y = 54, w = 114, h = 15 },
	{ key = "progress", x = 14, y = 73, w = 240, h = 7 },
}

-- 1 on desktop and tablets, shrinking to 0.62 on small landscape phones.
function HudLayout.scale(width, height)
	if width <= 0 or height <= 0 then
		return 1
	end
	return math.clamp(math.min((width - 20) / 860, (height - 16) / 420), 0.62, 1)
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

-- Top-left coin panel, just below the Roblox top bar.
function HudLayout.wallet(_width, _height, scale, inset)
	local w = round(HudLayout.WALLET_WIDTH * scale)
	local h = round(HudLayout.WALLET_HEIGHT * scale)
	return rect(HudLayout.EDGE, HudLayout.topInset(inset) + HudLayout.TOP_MARGIN, w, h)
end

-- Top-right action buttons: Rebirth, Shop and Lock, right-aligned below the top bar.
function HudLayout.buttons(width, _height, scale, inset)
	local bw = round(HudLayout.BUTTON_WIDTH * scale)
	local bh = round(HudLayout.BUTTON_HEIGHT * scale)
	local gap = math.max(4, round(HudLayout.BUTTON_GAP * scale))
	local y = HudLayout.topInset(inset) + HudLayout.TOP_MARGIN
	local lockX = width - HudLayout.EDGE - bw
	local shopX = lockX - gap - bw
	local rebirthX = shopX - gap - bw
	return {
		Rebirth = rect(rebirthX, y, bw, bh),
		Shop = rect(shopX, y, bw, bh),
		Lock = rect(lockX, y, bw, bh),
	}
end

-- Centred announcement banner, below the top row so it never covers the wallet or buttons.
function HudLayout.banner(width, _height, scale, inset)
	local top = HudLayout.topInset(inset) + HudLayout.TOP_MARGIN
	local rowHeight = math.max(round(HudLayout.WALLET_HEIGHT * scale), round(HudLayout.BUTTON_HEIGHT * scale))
	local w = math.min(round(HudLayout.BANNER_WIDTH * scale), width - 2 * HudLayout.EDGE)
	local h = round(HudLayout.BANNER_HEIGHT * scale)
	return rect((width - w) * 0.5, top + rowHeight + HudLayout.ROW_GAP, w, h)
end

-- Bottom-left keyboard hint strip (desktop only).
function HudLayout.hint(width, height, scale, _inset)
	local h = round(HudLayout.HINT_HEIGHT * scale)
	return rect(HudLayout.EDGE, height - HudLayout.EDGE - h, width - 2 * HudLayout.EDGE, h)
end

-- Bottom-right round SLAP button (touch devices only).
function HudLayout.slap(width, height, scale, _inset)
	local size = math.clamp(round(HudLayout.SLAP_SIZE * scale), HudLayout.SLAP_MIN_SIZE, HudLayout.SLAP_MAX_SIZE)
	return rect(width - HudLayout.EDGE - size, height - HudLayout.EDGE - size, size, size)
end

-- Layout without touch controls (desktop, tablet with a keyboard).
function HudLayout.desktop(width, height, scale, inset)
	return {
		wallet = HudLayout.wallet(width, height, scale, inset),
		buttons = HudLayout.buttons(width, height, scale, inset),
		banner = HudLayout.banner(width, height, scale, inset),
		hint = HudLayout.hint(width, height, scale, inset),
		slap = nil,
	}
end

-- Layout for touch devices: the SLAP button takes the bottom-right corner and
-- the keyboard hint is hidden.
function HudLayout.touch(width, height, scale, inset)
	return {
		wallet = HudLayout.wallet(width, height, scale, inset),
		buttons = HudLayout.buttons(width, height, scale, inset),
		banner = HudLayout.banner(width, height, scale, inset),
		hint = nil,
		slap = HudLayout.slap(width, height, scale, inset),
	}
end

-- Centred shop modal, kept inside the screen below the top bar.
function HudLayout.shop(width, height, scale, inset)
	local top = HudLayout.topInset(inset) + HudLayout.TOP_MARGIN
	local available = height - top - HudLayout.EDGE
	local w = math.min(round(HudLayout.SHOP_WIDTH * scale), width - 2 * HudLayout.EDGE)
	local h = math.min(round(HudLayout.SHOP_HEIGHT * scale), available)
	local x = (width - w) * 0.5
	local y = top + math.max(0, (available - h) * 0.5)
	return rect(x, y, w, h)
end

-- Scaled rectangles of every wallet child, keyed by name.
function HudLayout.walletContent(scale)
	local items = {}
	for _, item in ipairs(HudLayout.WALLET_ITEMS) do
		items[item.key] = rect(item.x * scale, item.y * scale, item.w * scale, item.h * scale)
	end
	return items
end

-- Scaled rectangles inside the shop modal. Row 1..SHOP_ROWS are top to bottom.
function HudLayout.shopContent(scale)
	local title = rect(16 * scale, 12 * scale, 280 * scale, 30 * scale)
	local close = rect(340 * scale, 12 * scale, 64 * scale, 28 * scale)
	local rows = {}
	for i = 1, HudLayout.SHOP_ROWS do
		local y = 52 + (i - 1) * 58
		rows[i] = {
			row = rect(16 * scale, y * scale, 388 * scale, 50 * scale),
			name = rect(10 * scale, 6 * scale, 250 * scale, 18 * scale),
			desc = rect(10 * scale, 25 * scale, 270 * scale, 19 * scale),
			buy = rect(300 * scale, 10 * scale, 80 * scale, 30 * scale),
		}
	end
	return { title = title, close = close, rows = rows }
end

return HudLayout
