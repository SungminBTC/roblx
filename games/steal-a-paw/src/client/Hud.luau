--[[
	Hud
	The whole Steal a Paw! interface: coin wallet, Rebirth / Shop / Lock
	buttons, announcement banner, keyboard hint, touch SLAP button and the shop
	modal. Geometry comes from HudLayout, so nothing overlaps the Roblox top bar
	or runs off a small phone screen.
]]

local GuiService = game:GetService("GuiService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Common = ReplicatedStorage:WaitForChild("Common")
local Shared = ReplicatedStorage:WaitForChild("Shared")
local Create = require(Common:WaitForChild("Create"))
local MathUtil = require(Common:WaitForChild("MathUtil"))
local Config = require(Shared:WaitForChild("Config"))
local Economy = require(Shared:WaitForChild("Economy"))
local HudLayout = require(Shared:WaitForChild("HudLayout"))

local rgb = Color3.fromRGB
local round = MathUtil.round
local player = Players.LocalPlayer

local PANEL = rgb(42, 32, 58)
local PANEL_STROKE = rgb(255, 206, 230)
local WHITE = rgb(255, 255, 255)
local GOLD = rgb(255, 234, 140)
local PINK = rgb(255, 170, 196)
local MINT = rgb(170, 240, 200)
local SKY = rgb(190, 220, 255)
local ORANGE = rgb(255, 186, 110)

local Hud = {}
Hud.__index = Hud

local function readTopInset()
	local ok, topLeft = pcall(function()
		return GuiService:GetGuiInset()
	end)
	if ok and topLeft and type(topLeft.Y) == "number" then
		return HudLayout.topInset(topLeft.Y)
	end
	return HudLayout.TOP_INSET
end

local function setRect(object, rect)
	object.AnchorPoint = Vector2.new(0, 0)
	object.Position = UDim2.fromOffset(rect.x, rect.y)
	object.Size = UDim2.fromOffset(rect.w, rect.h)
end

local function label(parent, name, item, font, textSize, color, alignment, text)
	return Create("TextLabel", parent, {
		Name = name,
		Position = UDim2.fromOffset(item.x, item.y),
		Size = UDim2.fromOffset(item.w, item.h),
		BackgroundTransparency = 1,
		Font = font,
		TextSize = textSize,
		TextColor3 = color,
		TextXAlignment = alignment,
		Text = text or "",
	})
end

local function makeButton(parent, name, text, fill, stroke, circle)
	local button = Create("TextButton", parent, {
		Name = name,
		BackgroundColor3 = fill,
		BackgroundTransparency = 0.1,
		BorderSizePixel = 0,
		AutoButtonColor = true,
		Font = Enum.Font.GothamBlack,
		TextScaled = true,
		TextColor3 = WHITE,
		TextStrokeColor3 = rgb(40, 30, 50),
		TextStrokeTransparency = 0.4,
		Text = text,
	})
	Create("UICorner", button, { CornerRadius = circle and UDim.new(1, 0) or UDim.new(0, 12) })
	Create("UIStroke", button, { Color = stroke, Transparency = 0.25, Thickness = 1.5 })
	return button
end

function Hud.new(strings)
	local self = setmetatable({
		strings = strings,
		bannerUntil = 0,
		bannerDuration = 1.6,
		currentScale = nil,
		topInset = readTopInset(),
		viewport = Vector2.new(1280, 720),
		touch = false,
		shopOpen = false,
		buttons = {},
		shopRows = {},
		shopButtons = {},
	}, Hud)

	self.gui = Create("ScreenGui", player:WaitForChild("PlayerGui"), {
		Name = "StealAHud",
		ResetOnSpawn = false,
		IgnoreGuiInset = true,
		DisplayOrder = 2,
		ZIndexBehavior = Enum.ZIndexBehavior.Sibling,
	})

	self:_buildWallet()
	self:_buildButtons()
	self:_buildBanner()
	self:_buildHint()
	self:_buildSlap()
	self:_buildShop()
	self:applyLayout(1280, 720)
	return self
end

function Hud:_buildWallet()
	local items = HudLayout.walletContent(1)
	self.wallet = Create("Frame", self.gui, {
		Name = "Wallet",
		BackgroundColor3 = PANEL,
		BackgroundTransparency = 0.16,
		BorderSizePixel = 0,
	})
	Create("UICorner", self.wallet, { CornerRadius = UDim.new(0, 14) })
	Create("UIStroke", self.wallet, { Color = PANEL_STROKE, Transparency = 0.45, Thickness = 1.4 })

	local left, right = Enum.TextXAlignment.Left, Enum.TextXAlignment.Right
	local fredoka, bold = Enum.Font.FredokaOne, Enum.Font.GothamBold
	self.titleLabel =
		label(self.wallet, "TitleLabel", items.title, fredoka, 15, rgb(255, 214, 232), left, self.strings.title)
	self.coinsLabel = label(self.wallet, "CoinsLabel", items.coins, fredoka, 30, GOLD, left, "0")
	self.bankLabel = label(self.wallet, "BankLabel", items.bank, bold, 12, ORANGE, right, "BANK 0")
	self.rateLabel = label(self.wallet, "RateLabel", items.rate, bold, 15, MINT, left, "+0/s")
	self.multLabel = label(self.wallet, "MultLabel", items.mult, bold, 15, SKY, right, "x1.0")

	self.progressBg = Create("Frame", self.wallet, {
		Name = "ProgressBg",
		Position = UDim2.fromOffset(items.progress.x, items.progress.y),
		Size = UDim2.fromOffset(items.progress.w, items.progress.h),
		BackgroundColor3 = rgb(28, 22, 40),
		BorderSizePixel = 0,
	})
	Create("UICorner", self.progressBg, { CornerRadius = UDim.new(0, 4) })
	self.progressFill = Create("Frame", self.progressBg, {
		Name = "Fill",
		Size = UDim2.fromScale(0, 1),
		BackgroundColor3 = PINK,
		BorderSizePixel = 0,
	})
	Create("UICorner", self.progressFill, { CornerRadius = UDim.new(0, 4) })

	self.walletItems = {
		title = self.titleLabel,
		coins = self.coinsLabel,
		bank = self.bankLabel,
		rate = self.rateLabel,
		mult = self.multLabel,
		progress = self.progressBg,
	}
	self.walletTexts = {
		{ object = self.titleLabel, size = 15 },
		{ object = self.coinsLabel, size = 30 },
		{ object = self.bankLabel, size = 12 },
		{ object = self.rateLabel, size = 15 },
		{ object = self.multLabel, size = 15 },
	}
end

function Hud:_buildButtons()
	self.rebirthButton =
		makeButton(self.gui, "RebirthButton", self.strings.rebirth, rgb(255, 168, 76), rgb(255, 236, 190))
	self.shopButton = makeButton(self.gui, "ShopButton", self.strings.shop, rgb(230, 120, 180), rgb(255, 220, 240))
	self.lockButton = makeButton(self.gui, "LockButton", self.strings.lock, rgb(80, 170, 230), rgb(210, 240, 255))
	self.buttons = {
		Rebirth = self.rebirthButton,
		Shop = self.shopButton,
		Lock = self.lockButton,
	}
end

function Hud:_buildBanner()
	self.banner = Create("TextLabel", self.gui, {
		Name = "Banner",
		BackgroundColor3 = PANEL,
		BackgroundTransparency = 0.2,
		BorderSizePixel = 0,
		Font = Enum.Font.FredokaOne,
		TextScaled = true,
		TextColor3 = WHITE,
		TextStrokeColor3 = rgb(40, 30, 50),
		TextStrokeTransparency = 0.5,
		Text = "",
		Visible = false,
	})
	Create("UICorner", self.banner, { CornerRadius = UDim.new(0, 10) })
	Create("UIStroke", self.banner, { Color = PANEL_STROKE, Transparency = 0.5, Thickness = 1.2 })
end

function Hud:_buildHint()
	self.hintLabel = Create("TextLabel", self.gui, {
		Name = "HintLabel",
		BackgroundTransparency = 1,
		Font = Enum.Font.GothamBold,
		TextSize = 13,
		TextScaled = true,
		TextColor3 = rgb(255, 250, 252),
		TextTransparency = 0.15,
		TextStrokeColor3 = rgb(40, 30, 50),
		TextStrokeTransparency = 0.4,
		Text = self.strings.hint,
	})
end

function Hud:_buildSlap()
	self.slapButton =
		makeButton(self.gui, "SlapButton", self.strings.slap, rgb(255, 110, 120), rgb(255, 224, 224), true)
	self.slapButton.Visible = false
end

function Hud:_buildShop()
	self.shopPanel = Create("Frame", self.gui, {
		Name = "ShopPanel",
		BackgroundColor3 = rgb(46, 34, 64),
		BackgroundTransparency = 0.06,
		BorderSizePixel = 0,
		Visible = false,
		ZIndex = 5,
	})
	Create("UICorner", self.shopPanel, { CornerRadius = UDim.new(0, 16) })
	Create("UIStroke", self.shopPanel, { Color = PANEL_STROKE, Transparency = 0.3, Thickness = 1.6 })

	local content = HudLayout.shopContent(1)
	self.shopTitle = label(
		self.shopPanel,
		"ShopTitle",
		content.title,
		Enum.Font.FredokaOne,
		26,
		rgb(255, 232, 180),
		Enum.TextXAlignment.Left,
		self.strings.shopTitle
	)
	self.shopClose = makeButton(self.shopPanel, "ShopClose", self.strings.close, rgb(150, 120, 180), rgb(230, 220, 240))
	self.shopClose.Position = UDim2.fromOffset(content.close.x, content.close.y)
	self.shopClose.Size = UDim2.fromOffset(content.close.w, content.close.h)

	self.shopItems = {
		{
			key = "DOUBLE_LUCK",
			kind = "pass",
			nameKey = "passDoubleLuck",
			descKey = "passDoubleLuckDesc",
			ownedKey = "PassDoubleLuck",
		},
		{
			key = "SPEED_BOOST",
			kind = "pass",
			nameKey = "passSpeedBoost",
			descKey = "passSpeedBoostDesc",
			ownedKey = "PassSpeedBoost",
		},
		{
			key = "MEGA_LOCK",
			kind = "pass",
			nameKey = "passMegaLock",
			descKey = "passMegaLockDesc",
			ownedKey = "PassMegaLock",
		},
		{
			key = "SERVER_LUCKY_WAVE",
			kind = "product",
			nameKey = "productLuckyWave",
			descKey = "productLuckyWaveDesc",
		},
	}

	for index, item in ipairs(self.shopItems) do
		local rowContent = content.rows[index]
		local row = Create("Frame", self.shopPanel, {
			Name = "Row_" .. item.key,
			BackgroundColor3 = rgb(64, 48, 88),
			BackgroundTransparency = 0.15,
			BorderSizePixel = 0,
			Position = UDim2.fromOffset(rowContent.row.x, rowContent.row.y),
			Size = UDim2.fromOffset(rowContent.row.w, rowContent.row.h),
		})
		Create("UICorner", row, { CornerRadius = UDim.new(0, 10) })
		local nameLabel = Create("TextLabel", row, {
			Name = "Name",
			Position = UDim2.fromOffset(rowContent.name.x, rowContent.name.y),
			Size = UDim2.fromOffset(rowContent.name.w, rowContent.name.h),
			BackgroundTransparency = 1,
			Font = Enum.Font.GothamBold,
			TextSize = 16,
			TextColor3 = WHITE,
			TextXAlignment = Enum.TextXAlignment.Left,
			Text = self.strings[item.nameKey],
		})
		local descLabel = Create("TextLabel", row, {
			Name = "Desc",
			Position = UDim2.fromOffset(rowContent.desc.x, rowContent.desc.y),
			Size = UDim2.fromOffset(rowContent.desc.w, rowContent.desc.h),
			BackgroundTransparency = 1,
			Font = Enum.Font.Gotham,
			TextSize = 12,
			TextColor3 = rgb(206, 196, 226),
			TextXAlignment = Enum.TextXAlignment.Left,
			Text = self.strings[item.descKey],
		})
		local buyButton = makeButton(row, "BuyButton", self.strings.soon, rgb(110, 100, 130), rgb(210, 200, 230))
		buyButton.Position = UDim2.fromOffset(rowContent.buy.x, rowContent.buy.y)
		buyButton.Size = UDim2.fromOffset(rowContent.buy.w, rowContent.buy.h)

		self.shopRows[item.key] = { row = row, name = nameLabel, desc = descLabel, buy = buyButton }
		self.shopButtons[item.key] = buyButton
	end
end

-- Applies the responsive layout for a viewport size.
function Hud:applyLayout(width, height)
	if not width or not height or width <= 0 or height <= 0 then
		return
	end
	self.viewport = Vector2.new(width, height)
	local scale = HudLayout.scale(width, height)
	self.currentScale = scale
	local inset = self.topInset
	local layout
	if self.touch then
		layout = HudLayout.touch(width, height, scale, inset)
	else
		layout = HudLayout.desktop(width, height, scale, inset)
	end

	setRect(self.wallet, layout.wallet)
	local walletContent = HudLayout.walletContent(scale)
	for key, object in pairs(self.walletItems) do
		local item = walletContent[key]
		if item then
			setRect(object, item)
		end
	end
	for _, entry in ipairs(self.walletTexts) do
		entry.object.TextSize = math.max(9, round(entry.size * scale))
	end

	for name, rect in pairs(layout.buttons) do
		local button = self.buttons[name]
		if button then
			setRect(button, rect)
		end
	end

	setRect(self.banner, layout.banner)

	if layout.hint then
		setRect(self.hintLabel, layout.hint)
		self.hintLabel.Visible = true
	else
		self.hintLabel.Visible = false
	end

	if layout.slap then
		setRect(self.slapButton, layout.slap)
		self.slapButton.Visible = true
	else
		self.slapButton.Visible = false
	end

	local shopRect = HudLayout.shop(width, height, scale, inset)
	setRect(self.shopPanel, shopRect)
	local shopContent = HudLayout.shopContent(scale)
	setRect(self.shopTitle, shopContent.title)
	setRect(self.shopClose, shopContent.close)
	self.shopTitle.TextSize = math.max(12, round(26 * scale))
	for index, item in ipairs(self.shopItems) do
		local row = self.shopRows[item.key]
		local rowContent = shopContent.rows[index]
		setRect(row.row, rowContent.row)
		setRect(row.name, rowContent.name)
		setRect(row.desc, rowContent.desc)
		setRect(row.buy, rowContent.buy)
		row.name.TextSize = math.max(9, round(16 * scale))
		row.desc.TextSize = math.max(8, round(12 * scale))
	end
end

function Hud:setTouchMode(enabled)
	if self.touch == enabled then
		return
	end
	self.touch = enabled
	self:applyLayout(self.viewport.X, self.viewport.Y)
end

function Hud:setShopOpen(open)
	self.shopOpen = open
	self.shopPanel.Visible = open
end

function Hud:toggleShop()
	self:setShopOpen(not self.shopOpen)
end

function Hud:showBanner(text, color, duration)
	self.banner.Text = text
	self.banner.TextColor3 = color or WHITE
	self.banner.Visible = true
	self.banner.TextTransparency = 0
	self.banner.BackgroundTransparency = 0.2
	self.bannerDuration = duration or 1.6
	self.bannerUntil = os.clock() + self.bannerDuration
end

function Hud:_updateBanner()
	local remaining = self.bannerUntil - os.clock()
	if remaining <= 0 then
		if self.banner.Visible then
			self.banner.Visible = false
		end
		return
	end
	local fade = math.min(1, remaining / 0.35)
	self.banner.TextTransparency = 1 - fade
	self.banner.BackgroundTransparency = 1 - fade * 0.8
end

function Hud:_updateShop()
	for _, item in ipairs(self.shopItems) do
		local row = self.shopRows[item.key]
		local owned = item.ownedKey ~= nil and player:GetAttribute(item.ownedKey) == true
		local configured
		if item.kind == "pass" then
			local pass = Config.GAMEPASSES[item.key]
			configured = pass ~= nil and pass.id > 0
		else
			local product = Config.DEV_PRODUCTS[item.key]
			configured = product ~= nil and product.id > 0
		end
		local text, color
		if owned then
			text = self.strings.owned
			color = rgb(120, 200, 150)
		elseif configured then
			text = self.strings.buy
			color = rgb(240, 120, 170)
		else
			text = self.strings.soon
			color = rgb(110, 100, 130)
		end
		if row.buy.Text ~= text then
			row.buy.Text = text
		end
		row.buy.BackgroundColor3 = color
	end
end

function Hud:update(_dt)
	self:_updateBanner()

	local stats = player:FindFirstChild("leaderstats")
	local coinsValue = stats and stats:FindFirstChild("Coins") or nil
	local rebirthsValue = stats and stats:FindFirstChild("Rebirths") or nil
	local coins = coinsValue and coinsValue.Value or 0
	local rebirths = rebirthsValue and rebirthsValue.Value or 0

	local income = player:GetAttribute("Income") or 0
	local pending = player:GetAttribute("Pending") or 0
	local multiplier = player:GetAttribute("Multiplier") or Economy.multiplier(rebirths)
	local canRebirth = player:GetAttribute("CanRebirth") == true
	local locked = player:GetAttribute("Locked") == true
	local lockRemaining = player:GetAttribute("LockRemaining") or 0
	local lockCooldown = player:GetAttribute("LockCooldown") or 0
	local stunned = player:GetAttribute("Stunned") == true

	self.coinsLabel.Text = Economy.formatCoins(coins)
	self.bankLabel.Text = string.format(self.strings.bank, Economy.compact(pending))
	self.rateLabel.Text = string.format(self.strings.perSecond, Economy.formatRate(income))
	self.multLabel.Text = string.format(self.strings.multiplier, string.format("%.1f", multiplier))

	local progress = Economy.rebirthProgress(coins, rebirths)
	self.progressFill.Size = UDim2.fromScale(progress, 1)
	self.progressFill.BackgroundColor3 = canRebirth and GOLD or PINK

	self.rebirthButton.Text = canRebirth and self.strings.rebirthReady or self.strings.rebirth
	self.rebirthButton.BackgroundColor3 = canRebirth and rgb(255, 196, 70) or rgb(150, 116, 96)

	if locked then
		self.lockButton.Text = string.format(self.strings.lockedLabel, lockRemaining)
		self.lockButton.BackgroundColor3 = rgb(70, 190, 220)
	elseif lockCooldown > 0 then
		self.lockButton.Text = string.format(self.strings.cooldownLabel, lockCooldown)
		self.lockButton.BackgroundColor3 = rgb(110, 110, 140)
	else
		self.lockButton.Text = self.strings.lock
		self.lockButton.BackgroundColor3 = rgb(80, 170, 230)
	end

	if stunned then
		self.slapButton.Text = self.strings.stunned
		self.slapButton.BackgroundColor3 = rgb(120, 110, 140)
	else
		self.slapButton.Text = self.strings.slap
		self.slapButton.BackgroundColor3 = rgb(255, 110, 120)
	end

	if self.shopOpen then
		self:_updateShop()
	end
end

return Hud
