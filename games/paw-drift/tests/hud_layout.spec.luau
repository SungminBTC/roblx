return function(t)
	local expect = t.expect
	local Config = t.require("ReplicatedStorage", "Shared", "Config")
	local HudLayout = t.require("ReplicatedStorage", "Shared", "HudLayout")

	-- Phones, tablets, desktop and the narrow Studio viewport
	local SCREENS = {
		{ 1280, 720 },
		{ 1024, 768 },
		{ 844, 390 },
		{ 568, 320 },
		{ 700, 400 },
		{ 667, 375 },
		{ 932, 430 },
		{ 1180, 820 },
	}
	local INSETS = { 36, 58 }

	local function overlaps(a, b)
		return a.x < b.x + b.w and b.x < a.x + a.w and a.y < b.y + b.h and b.y < a.y + a.h
	end

	local function checkRects(rects, width, height, label)
		for i, a in ipairs(rects) do
			local inside = a.x >= 0 and a.y >= 0 and a.x + a.w <= width and a.y + a.h <= height
			expect.truthy(inside, string.format("%s: %s is off screen at %dx%d", label, a.name, width, height))
			for j = i + 1, #rects do
				expect.truthy(
					not overlaps(a, rects[j]),
					string.format("%s: %s overlaps %s", label, a.name, rects[j].name)
				)
			end
		end
	end

	local function named(tag, rect)
		return { name = tag, x = rect.x, y = rect.y, w = rect.w, h = rect.h }
	end

	t.test("scale is 1 on desktop and bounded on small screens", function()
		expect.equal(HudLayout.scale(1920, 1080), 1)
		expect.equal(HudLayout.scale(200, 100), 0.62)
		expect.equal(HudLayout.scale(0, 0), 1)
	end)

	t.test("top inset falls back to the default when missing or invalid", function()
		expect.equal(HudLayout.topInset(nil), HudLayout.TOP_INSET)
		expect.equal(HudLayout.topInset(0 / 0), HudLayout.TOP_INSET)
		expect.equal(HudLayout.topInset(-4), HudLayout.TOP_INSET)
		expect.equal(HudLayout.topInset(58), 58)
	end)

	t.test("the badge is centred below the top bar and clear of the corner icons", function()
		for _, inset in ipairs(INSETS) do
			for _, screen in ipairs(SCREENS) do
				local width, height = screen[1], screen[2]
				local scale = HudLayout.scale(width, height)
				local badge = HudLayout.badge(width, height, scale, inset)
				expect.truthy(badge.y >= inset, "badge under the top bar")
				expect.truthy(math.abs((badge.x + badge.w * 0.5) - width * 0.5) <= 1, "badge centred")
				expect.truthy(badge.x >= 0 and badge.x + badge.w <= width, "badge on screen")
				expect.truthy(badge.y + badge.h <= height, "badge on screen")
			end
		end
	end)

	t.test("panel contents stay inside the panel without overlapping", function()
		local scale = 1
		local items = HudLayout.panelContent(scale, Config.N2O_MAX)
		local list = {}
		for name, rect in pairs(items) do
			table.insert(list, named(name, rect))
			expect.truthy(rect.x >= 0 and rect.y >= 0, name .. " starts inside the panel")
			expect.truthy(rect.x + rect.w <= HudLayout.PANEL_WIDTH, name .. " stays inside the panel width")
			expect.truthy(rect.y + rect.h <= HudLayout.PANEL_HEIGHT, name .. " stays inside the panel height")
			-- Keep a right padding so text never touches the panel edge
			expect.truthy(rect.x + rect.w <= HudLayout.PANEL_WIDTH - 14, name .. " keeps right padding")
		end
		for i, a in ipairs(list) do
			for j = i + 1, #list do
				expect.truthy(not overlaps(a, list[j]), a.name .. " overlaps " .. list[j].name)
			end
		end
	end)

	for _, screen in ipairs(SCREENS) do
		local width, height = screen[1], screen[2]

		t.test(string.format("desktop HUD fits at %dx%d", width, height), function()
			local scale = HudLayout.scale(width, height)
			local layout = HudLayout.desktop(width, height, scale, 36)
			local rects = {
				named("Panel", layout.panel),
				named("Badge", layout.badge),
			}
			expect.truthy(layout.hint ~= nil, "hint strip missing")
			table.insert(rects, named("Hint", layout.hint))
			checkRects(rects, width, height, "desktop")

			-- Panel is anchored to the bottom-right corner with a 16 px margin
			expect.equal(layout.panel.x + layout.panel.w, width - HudLayout.PANEL_MARGIN)
			expect.equal(layout.panel.y + layout.panel.h, height - HudLayout.PANEL_MARGIN)
			expect.truthy(layout.badge.y >= 36, "badge below the top bar")
			expect.truthy(layout.hint.x >= HudLayout.HINT_MARGIN, "hint keeps a left margin")
			expect.truthy(layout.hint.x + layout.hint.w <= width - HudLayout.HINT_MARGIN, "hint keeps a right margin")
		end)

		for _, inset in ipairs(INSETS) do
			t.test(string.format("touch HUD fits at %dx%d with inset %d", width, height, inset), function()
				local scale = HudLayout.scale(width, height)
				local layout = HudLayout.touch(width, height, scale, inset)
				local rects = { named("Panel", layout.panel), named("Badge", layout.badge) }
				for name, rect in pairs(layout.buttons) do
					table.insert(rects, named(name, rect))
					expect.truthy(rect.y >= inset or name ~= "Reset", name .. " under the top bar")
				end
				checkRects(rects, width, height, "touch")
				expect.truthy(layout.badge.y >= inset, "badge below the top bar")
				expect.truthy(layout.panel.x + layout.panel.w == layout.panelRight, "panelRight matches the panel")
				expect.truthy(
					layout.panel.x + layout.panel.w <= width - HudLayout.PANEL_MARGIN,
					"panel keeps right margin"
				)
				expect.equal(layout.hint, nil)
			end)
		end
	end
end
