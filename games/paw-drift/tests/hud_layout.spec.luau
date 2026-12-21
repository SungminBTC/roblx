return function(t)
	local expect = t.expect
	local HudLayout = t.require("ReplicatedStorage", "Shared", "HudLayout")

	-- Landscape sizes from an iPhone SE up to a tablet
	local SCREENS = { { 568, 320 }, { 667, 375 }, { 844, 390 }, { 932, 430 }, { 1180, 820 } }

	local function overlaps(a, b)
		return a.x < b.x + b.w and b.x < a.x + a.w and a.y < b.y + b.h and b.y < a.y + a.h
	end

	t.test("scale is 1 on desktop and bounded on small screens", function()
		expect.equal(HudLayout.scale(1920, 1080), 1)
		expect.equal(HudLayout.scale(200, 100), 0.62)
		expect.equal(HudLayout.scale(0, 0), 1)
	end)

	for _, screen in ipairs(SCREENS) do
		local width, height = screen[1], screen[2]
		t.test(string.format("nothing overlaps at %dx%d", width, height), function()
			local scale = HudLayout.scale(width, height)
			local layout = HudLayout.touch(width, height, scale)
			local rects = {}
			for name, rect in pairs(layout.buttons) do
				table.insert(rects, { name = name, x = rect.x, y = rect.y, w = rect.w, h = rect.h })
			end
			local panelWidth, panelHeight = HudLayout.PANEL_WIDTH * scale, HudLayout.PANEL_HEIGHT * scale
			table.insert(rects, {
				name = "Panel",
				x = layout.panelRight - panelWidth,
				y = height - HudLayout.PANEL_MARGIN - panelHeight,
				w = panelWidth,
				h = panelHeight,
			})
			table.insert(
				rects,
				{ name = "Badge", x = 14, y = HudLayout.badgeTop(height), w = 172 * scale, h = 36 * scale }
			)

			for i, a in ipairs(rects) do
				local inside = a.x >= 0 and a.y >= 0 and a.x + a.w <= width and a.y + a.h <= height
				expect.truthy(inside, a.name .. " is off screen")
				for j = i + 1, #rects do
					expect.truthy(not overlaps(a, rects[j]), a.name .. " overlaps " .. rects[j].name)
				end
			end
		end)
	end
end
