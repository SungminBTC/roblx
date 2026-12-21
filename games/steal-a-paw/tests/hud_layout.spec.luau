return function(t)
	local expect = t.expect
	local HudLayout = t.require("ReplicatedStorage", "Shared", "HudLayout")

	-- Phones, tablets, desktop and the narrow Studio viewport
	local SCREENS = {
		{ 1280, 720 },
		{ 1024, 768 },
		{ 700, 400 },
		{ 844, 390 },
		{ 568, 320 },
		{ 667, 375 },
		{ 932, 430 },
		{ 1180, 820 },
	}
	local INSETS = { 36, 58 }

	local function overlaps(a, b)
		return a.x < b.x + b.w and b.x < a.x + a.w and a.y < b.y + b.h and b.y < a.y + a.h
	end

	local function named(tag, rect)
		return { name = tag, x = rect.x, y = rect.y, w = rect.w, h = rect.h }
	end

	local function checkRects(rects, width, height, label)
		for i, a in ipairs(rects) do
			local inside = a.x >= 0 and a.y >= 0 and a.x + a.w <= width and a.y + a.h <= height
			expect.truthy(
				inside,
				string.format(
					"%s: %s is off screen at %dx%d (%d,%d %dx%d)",
					label,
					a.name,
					width,
					height,
					a.x,
					a.y,
					a.w,
					a.h
				)
			)
			for j = i + 1, #rects do
				expect.truthy(
					not overlaps(a, rects[j]),
					string.format("%s: %s overlaps %s at %dx%d", label, a.name, rects[j].name, width, height)
				)
			end
		end
	end

	t.test("scale is 1 on desktop and bounded on small screens", function()
		expect.equal(HudLayout.scale(1920, 1080), 1)
		expect.equal(HudLayout.scale(1280, 720), 1)
		expect.equal(HudLayout.scale(200, 100), 0.62)
		expect.equal(HudLayout.scale(0, 0), 1)
		expect.truthy(HudLayout.scale(568, 320) >= 0.62 and HudLayout.scale(568, 320) < 1)
	end)

	t.test("top inset falls back to the default when missing or invalid", function()
		expect.equal(HudLayout.topInset(nil), HudLayout.TOP_INSET)
		expect.equal(HudLayout.topInset(0 / 0), HudLayout.TOP_INSET)
		expect.equal(HudLayout.topInset(-4), HudLayout.TOP_INSET)
		expect.equal(HudLayout.topInset(500), HudLayout.TOP_INSET)
		expect.equal(HudLayout.topInset(58), 58)
	end)

	t.test("wallet contents stay inside the wallet without overlapping", function()
		for _, scale in ipairs({ 1, 0.79, 0.62 }) do
			local width = math.floor(HudLayout.WALLET_WIDTH * scale + 0.5)
			local height = math.floor(HudLayout.WALLET_HEIGHT * scale + 0.5)
			local items = HudLayout.walletContent(scale)
			local list = {}
			for key, rect in pairs(items) do
				table.insert(list, named(key, rect))
				expect.truthy(rect.x >= 0 and rect.y >= 0, key .. " starts inside the wallet")
				expect.truthy(rect.x + rect.w <= width - math.floor(14 * scale) + 2, key .. " keeps right padding")
				expect.truthy(rect.y + rect.h <= height - math.floor(6 * scale) + 2, key .. " keeps bottom padding")
			end
			for i, a in ipairs(list) do
				for j = i + 1, #list do
					expect.truthy(not overlaps(a, list[j]), a.name .. " overlaps " .. list[j].name)
				end
			end
		end
	end)

	t.test("shop rows stay inside the modal without overlapping", function()
		for _, scale in ipairs({ 1, HudLayout.scale(700, 400), 0.62 }) do
			local modalWidth = math.floor(HudLayout.SHOP_WIDTH * scale + 0.5)
			local modalHeight = math.floor(HudLayout.SHOP_HEIGHT * scale + 0.5)
			local content = HudLayout.shopContent(scale)
			local header = { named("title", content.title), named("close", content.close) }
			checkRects(header, modalWidth, modalHeight - 1, "shop header")
			expect.equal(#content.rows, HudLayout.SHOP_ROWS)
			expect.equal(HudLayout.SHOP_ROWS, 4)
			local previous
			for index, row in ipairs(content.rows) do
				local label = "row " .. index
				expect.truthy(row.row.x >= 0 and row.row.x + row.row.w <= modalWidth, label .. " width")
				expect.truthy(
					row.row.y + row.row.h <= modalHeight - math.floor(16 * scale) + 2,
					label .. " bottom padding"
				)
				if previous then
					expect.truthy(previous.y + previous.h <= row.row.y, label .. " follows the previous row")
				end
				previous = row.row
				local itemRects = {}
				for _, key in ipairs({ "name", "desc", "buy" }) do
					local rect = row[key]
					expect.truthy(rect.x >= 0 and rect.y >= 0, label .. " " .. key .. " starts inside the row")
					expect.truthy(rect.x + rect.w <= row.row.w, label .. " " .. key .. " stays inside the row width")
					expect.truthy(rect.y + rect.h <= row.row.h, label .. " " .. key .. " stays inside the row height")
					table.insert(itemRects, named(key, rect))
				end
				for i, a in ipairs(itemRects) do
					for j = i + 1, #itemRects do
						expect.truthy(
							not overlaps(a, itemRects[j]),
							label .. ": " .. a.name .. " overlaps " .. itemRects[j].name
						)
					end
				end
			end
		end
	end)

	for _, screen in ipairs(SCREENS) do
		local width, height = screen[1], screen[2]

		t.test(string.format("desktop HUD fits at %dx%d", width, height), function()
			local scale = HudLayout.scale(width, height)
			local layout = HudLayout.desktop(width, height, scale, 36)
			local rects = {
				named("Wallet", layout.wallet),
				named("Banner", layout.banner),
				named("Hint", layout.hint),
			}
			for name, rect in pairs(layout.buttons) do
				table.insert(rects, named(name, rect))
			end
			checkRects(rects, width, height, "desktop")
			expect.equal(layout.slap, nil)
			expect.truthy(layout.wallet.x == HudLayout.EDGE, "wallet hugs the left edge")
			expect.truthy(layout.hint.y + layout.hint.h == height - HudLayout.EDGE, "hint hugs the bottom edge")
		end)

		for _, inset in ipairs(INSETS) do
			t.test(string.format("touch HUD fits at %dx%d with inset %d", width, height, inset), function()
				local scale = HudLayout.scale(width, height)
				local layout = HudLayout.touch(width, height, scale, inset)
				local rects = {
					named("Wallet", layout.wallet),
					named("Banner", layout.banner),
					named("Slap", layout.slap),
				}
				for name, rect in pairs(layout.buttons) do
					table.insert(rects, named(name, rect))
				end
				checkRects(rects, width, height, "touch")
				expect.equal(layout.hint, nil)

				-- Top-edge items stay below the Roblox top bar icons
				expect.truthy(layout.wallet.y >= inset, "wallet under the top bar")
				expect.truthy(layout.banner.y >= inset, "banner under the top bar")
				for name, rect in pairs(layout.buttons) do
					expect.truthy(rect.y >= inset, name .. " under the top bar")
				end

				-- The banner sits below the whole top row
				local rowBottom = layout.wallet.y + layout.wallet.h
				for _, rect in pairs(layout.buttons) do
					rowBottom = math.max(rowBottom, rect.y + rect.h)
				end
				expect.truthy(layout.banner.y >= rowBottom, "banner below the wallet and buttons")

				-- SLAP hugs the bottom-right corner
				expect.equal(layout.slap.x + layout.slap.w, width - HudLayout.EDGE)
				expect.equal(layout.slap.y + layout.slap.h, height - HudLayout.EDGE)

				-- The Lock button is the right-most button
				expect.equal(layout.buttons.Lock.x + layout.buttons.Lock.w, width - HudLayout.EDGE)
				expect.truthy(layout.buttons.Rebirth.x < layout.buttons.Shop.x, "Rebirth left of Shop")
				expect.truthy(layout.buttons.Shop.x < layout.buttons.Lock.x, "Shop left of Lock")
			end)

			t.test(string.format("shop modal fits at %dx%d with inset %d", width, height, inset), function()
				local scale = HudLayout.scale(width, height)
				local shop = HudLayout.shop(width, height, scale, inset)
				local inside = shop.x >= 0
					and shop.y >= inset
					and shop.x + shop.w <= width
					and shop.y + shop.h <= height
				expect.truthy(inside, string.format("shop off screen: (%d,%d %dx%d)", shop.x, shop.y, shop.w, shop.h))
				local centred = math.abs((shop.x + shop.w * 0.5) - width * 0.5) <= 1
				expect.truthy(centred, "shop is centred")
			end)
		end
	end
end
