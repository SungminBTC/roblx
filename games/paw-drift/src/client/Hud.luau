--[[
	Hud
	Title badge, race panel (lap, time, speed, drift gauge, N2O), key hints and banner.
	Reads race progress from the player attributes and leaderstats set by the server.
]]

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Workspace = game:GetService("Workspace")

local Common = ReplicatedStorage:WaitForChild("Common")
local Shared = ReplicatedStorage:WaitForChild("Shared")
local Create = require(Common:WaitForChild("Create"))
local MathUtil = require(Common:WaitForChild("MathUtil"))
local TimeFormat = require(Common:WaitForChild("TimeFormat"))
local Config = require(Shared:WaitForChild("Config"))
local HudLayout = require(Shared:WaitForChild("HudLayout"))

local rgb = Color3.fromRGB
local round = MathUtil.round
local player = Players.LocalPlayer

local WHITE = rgb(255, 255, 255)
local BANNER_FADE = 0.35 -- seconds
local BANNER_STROKE_TRANSPARENCY = 0.35

local GAUGE = {
	[0] = { fill = rgb(90, 130, 190), text = rgb(150, 170, 200) },
	[1] = { fill = rgb(60, 160, 255), text = rgb(110, 190, 255) },
	[2] = { fill = rgb(255, 140, 30), text = rgb(255, 172, 70) },
}
local SLOT_FULL = { fill = rgb(55, 190, 255), fillT = 0.05, stroke = rgb(210, 245, 255), strokeT = 0.1 }
local SLOT_EMPTY = { fill = rgb(26, 32, 48), fillT = 0.25, stroke = rgb(70, 90, 120), strokeT = 0.6 }

local Hud = {}
Hud.__index = Hud

local function label(parent, name, x, y, w, h, font, textSize, color, alignment, text)
	return Create("TextLabel", parent, {
		Name = name,
		Position = UDim2.fromOffset(x, y),
		Size = UDim2.fromOffset(w, h),
		BackgroundTransparency = 1,
		Font = font,
		TextSize = textSize,
		TextColor3 = color,
		TextXAlignment = alignment,
		Text = text,
	})
end

function Hud:_buildBadge()
	self.badge = Create("Frame", self.gui, {
		Name = "TitleBadge",
		Position = UDim2.fromOffset(14, 46),
		Size = UDim2.fromOffset(172, 36),
		BackgroundColor3 = rgb(12, 16, 30),
		BackgroundTransparency = 0.22,
		BorderSizePixel = 0,
	})
	Create("UICorner", self.badge, { CornerRadius = UDim.new(0, 12) })
	Create("UIStroke", self.badge, { Color = rgb(156, 232, 206), Transparency = 0.25, Thickness = 1.6 })
	local dot = Create("Frame", self.badge, {
		Name = "TitleDot",
		AnchorPoint = Vector2.new(0, 0.5),
		Position = UDim2.new(0, 12, 0.5, 0),
		Size = UDim2.fromOffset(9, 9),
		BackgroundColor3 = rgb(255, 178, 198),
		BorderSizePixel = 0,
	})
	Create("UICorner", dot, { CornerRadius = UDim.new(1, 0) })
	self.badgeLabel = Create("TextLabel", self.badge, {
		Name = "TitleLabel",
		Position = UDim2.fromOffset(28, 0),
		Size = UDim2.new(1, -36, 1, 0),
		BackgroundTransparency = 1,
		Font = Enum.Font.FredokaOne,
		TextSize = 22,
		TextColor3 = rgb(255, 246, 226),
		TextXAlignment = Enum.TextXAlignment.Left,
		Text = Config.GAME_TITLE,
	})
end

function Hud:_buildPanel()
	local left, right = Enum.TextXAlignment.Left, Enum.TextXAlignment.Right
	local regular, bold, black = Enum.Font.Gotham, Enum.Font.GothamBold, Enum.Font.GothamBlack

	local panel = Create("Frame", self.gui, {
		Name = "Panel",
		AnchorPoint = Vector2.new(1, 1),
		Position = UDim2.new(1, -HudLayout.PANEL_MARGIN, 1, -HudLayout.PANEL_MARGIN),
		Size = UDim2.fromOffset(HudLayout.PANEL_WIDTH, HudLayout.PANEL_HEIGHT),
		BackgroundColor3 = rgb(10, 12, 20),
		BackgroundTransparency = 0.18,
		BorderSizePixel = 0,
		Visible = false,
	})
	self.panel = panel
	Create("UICorner", panel, { CornerRadius = UDim.new(0, 14) })
	Create("UIStroke", panel, { Color = WHITE, Transparency = 0.85, Thickness = 1 })

	self.lapLabel = label(panel, "LapLabel", 14, 8, 150, 24, bold, 19, WHITE, left, "")
	self.timerLabel = label(panel, "TimerLabel", 140, 8, 138, 24, bold, 19, WHITE, right, "0:00.00")
	self.bestLabel = label(panel, "BestLabel", 140, 30, 138, 14, regular, 12, rgb(165, 178, 205), right, "")
	self.speedLabel = label(panel, "SpeedValue", 14, 32, 140, 54, black, 46, WHITE, left, "0")
	label(panel, "SpeedUnit", 106, 64, 44, 18, regular, 13, rgb(160, 172, 200), left, "km/h")
	self.n2oTitle = label(panel, "N2OTitle", 176, 40, 102, 16, bold, 12, rgb(140, 215, 255), right, "N2O  [E]")
	label(panel, "DriftTitle", 14, 90, 120, 16, bold, 12, rgb(165, 185, 220), left, "DRIFT")
	self.driftLabel = label(panel, "DriftTierLabel", 134, 90, 144, 16, bold, 12, GAUGE[0].text, right, "")

	self.slots = {}
	for i = 1, Config.N2O_MAX do
		local frame = Create("Frame", panel, {
			Name = string.format("N2OSlot%d", i),
			Position = UDim2.fromOffset(176 + (i - 1) * 52, 60),
			Size = UDim2.fromOffset(46, 26),
			BorderSizePixel = 0,
		})
		Create("UICorner", frame, { CornerRadius = UDim.new(0, 6) })
		self.slots[i] = { frame = frame, stroke = Create("UIStroke", frame, { Thickness = 1.5 }) }
	end

	local gauge = Create("Frame", panel, {
		Name = "DriftBg",
		Position = UDim2.fromOffset(14, 110),
		Size = UDim2.fromOffset(264, 14),
		BackgroundColor3 = rgb(26, 30, 44),
		BorderSizePixel = 0,
	})
	Create("UICorner", gauge, { CornerRadius = UDim.new(0, 7) })
	self.driftFill = Create("Frame", gauge, {
		Name = "DriftFill",
		Size = UDim2.new(0, 0, 1, 0),
		BorderSizePixel = 0,
		Visible = false,
	})
	Create("UICorner", self.driftFill, { CornerRadius = UDim.new(0, 7) })

	-- Remember the design-size geometry so the panel can be rescaled
	self.scalable = {}
	for _, child in ipairs(panel:GetChildren()) do
		if child:IsA("GuiObject") then
			table.insert(self.scalable, {
				object = child,
				position = child.Position,
				size = child.Size,
				textSize = child:IsA("TextLabel") and child.TextSize or nil,
			})
		end
	end
end

function Hud:_buildOverlay()
	self.hintLabel = Create("TextLabel", self.gui, {
		Name = "HintLabel",
		AnchorPoint = Vector2.new(0, 1),
		Position = UDim2.new(0, 16, 1, -14),
		Size = UDim2.fromOffset(620, 20),
		BackgroundTransparency = 1,
		Font = Enum.Font.Gotham,
		TextSize = 13,
		TextColor3 = rgb(235, 238, 248),
		TextTransparency = 0.35,
		TextStrokeColor3 = rgb(0, 0, 0),
		TextStrokeTransparency = 0.65,
		TextXAlignment = Enum.TextXAlignment.Left,
		Text = self.strings.hint,
	})
	self.banner = Create("TextLabel", self.gui, {
		Name = "Banner",
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.new(0.5, 0, 0.26, 0),
		Size = UDim2.fromOffset(780, 64),
		BackgroundTransparency = 1,
		Font = Enum.Font.GothamBlack,
		TextSize = 36,
		TextColor3 = WHITE,
		TextStrokeColor3 = rgb(0, 0, 0),
		TextStrokeTransparency = 1,
		TextTransparency = 1,
		Text = "",
	})
end

function Hud.new(strings)
	local self = setmetatable({ strings = strings, bannerUntil = 0, currentScale = 1 }, Hud)
	self.gui = Create("ScreenGui", player:WaitForChild("PlayerGui"), {
		Name = "KartHud",
		ResetOnSpawn = false,
		IgnoreGuiInset = true,
		ZIndexBehavior = Enum.ZIndexBehavior.Sibling,
	})
	self:_buildBadge()
	self:_buildPanel()
	self:_buildOverlay()
	return self
end

function Hud:showBanner(text, color, duration)
	self.banner.Text = text
	self.banner.TextColor3 = color
	self.banner.TextTransparency = 0
	self.banner.TextStrokeTransparency = BANNER_STROKE_TRANSPARENCY
	self.bannerUntil = os.clock() + duration
end

-- Applies the responsive scale for a viewport and returns it.
function Hud:setViewport(width, height)
	self.badge.Position = UDim2.fromOffset(14, HudLayout.badgeTop(height))
	local scale = HudLayout.scale(width, height)
	if scale == self.currentScale then
		return scale
	end
	self.currentScale = scale

	local function scaled(w, h)
		return UDim2.fromOffset(round(w * scale), round(h * scale))
	end
	self.panel.Size = scaled(HudLayout.PANEL_WIDTH, HudLayout.PANEL_HEIGHT)
	for _, item in ipairs(self.scalable) do
		item.object.Position = scaled(item.position.X.Offset, item.position.Y.Offset)
		item.object.Size = scaled(item.size.X.Offset, item.size.Y.Offset)
		if item.textSize then
			item.object.TextSize = math.max(9, round(item.textSize * scale))
		end
	end
	self.banner.Size = scaled(780, 64)
	self.banner.TextSize = math.max(18, round(36 * scale))
	self.badge.Size = scaled(172, 36)
	self.badgeLabel.TextSize = math.max(12, round(22 * scale))
	return scale
end

-- `panelRight` is the x coordinate of the panel's right edge, or nil for the corner.
function Hud:setPanelRight(panelRight, viewportWidth)
	local offset = panelRight and round(panelRight - viewportWidth) or -HudLayout.PANEL_MARGIN
	self.panel.Position = UDim2.new(1, offset, 1, -HudLayout.PANEL_MARGIN)
end

function Hud:setKeyboardHints(visible)
	self.hintLabel.Visible = visible
end

function Hud:setTouchMode(enabled)
	self.n2oTitle.Text = enabled and "N2O" or "N2O  [E]"
end

function Hud:_updateBanner()
	local remaining = self.bannerUntil - os.clock()
	if remaining >= BANNER_FADE then
		return
	end
	local alpha = math.max(0, remaining / BANNER_FADE)
	self.banner.TextTransparency = 1 - alpha
	self.banner.TextStrokeTransparency = 1 - alpha * (1 - BANNER_STROKE_TRANSPARENCY)
end

function Hud:_updateDrift(drive)
	local charge = math.clamp(drive.driftCharge / Config.DRIFT_CHARGE_ORANGE, 0, 1)
	local style = GAUGE[drive.driftTier]
	self.driftFill.Size = UDim2.new(charge, 0, 1, 0)
	self.driftFill.Visible = charge > 0.004
	self.driftFill.BackgroundColor3 = style.fill
	self.driftLabel.TextColor3 = style.text
	if drive.driftTier == 2 then
		self.driftLabel.Text = self.strings.orangeTurbo
	elseif drive.driftTier == 1 then
		self.driftLabel.Text = self.strings.blueTurbo
	else
		self.driftLabel.Text = drive.drifting and self.strings.charging or ""
	end

	for i, slot in ipairs(self.slots) do
		local style2 = i <= drive.n2o and SLOT_FULL or SLOT_EMPTY
		slot.frame.BackgroundColor3 = style2.fill
		slot.frame.BackgroundTransparency = style2.fillT
		slot.stroke.Color = style2.stroke
		slot.stroke.Transparency = style2.strokeT
	end
end

function Hud:_updateRace(finished)
	local lap = math.clamp(player:GetAttribute("Lap") or 1, 1, Config.TOTAL_LAPS)
	self.lapLabel.Text = string.format("LAP %d/%d", lap, Config.TOTAL_LAPS)

	local elapsed = 0
	local lapStart = player:GetAttribute("LapStartTime") or 0
	if finished then
		elapsed = player:GetAttribute("FinalTime") or 0
	elseif lapStart > 0 then
		elapsed = math.max(0, Workspace:GetServerTimeNow() - lapStart)
	end
	self.timerLabel.Text = TimeFormat.clock(elapsed)
	self.timerLabel.TextColor3 = finished and rgb(255, 220, 90) or WHITE

	local stats = player:FindFirstChild("leaderstats")
	local best = stats and stats:FindFirstChild("BestTime")
	self.bestLabel.Text = "BEST " .. (best and best.Value or TimeFormat.EMPTY)
end

-- `drive` is the DriveModel state, or nil when the player is not in a kart.
function Hud:update(drive, chassis)
	self:_updateBanner()
	self.panel.Visible = drive ~= nil
	if drive == nil then
		return
	end
	local velocity = chassis.AssemblyLinearVelocity
	local speed = math.sqrt(velocity.X * velocity.X + velocity.Z * velocity.Z)
	self.speedLabel.Text = string.format("%d", round(speed * Config.STUDS_TO_KMH))
	self:_updateDrift(drive)
	self:_updateRace(drive.finished)
end

return Hud
