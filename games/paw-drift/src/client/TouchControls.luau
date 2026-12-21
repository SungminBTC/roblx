--[[
	TouchControls
	On-screen buttons for phones and tablets, shown only while driving. Supports
	several fingers at once, and sliding a finger from one button to another.
	The default Roblox touch controls are hidden while these are visible.
]]

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local UserInputService = game:GetService("UserInputService")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Create = require(ReplicatedStorage:WaitForChild("Common"):WaitForChild("Create"))
local Config = require(Shared:WaitForChild("Config"))
local HudLayout = require(Shared:WaitForChild("HudLayout"))

local rgb = Color3.fromRGB
local HIT_PADDING = 6 -- extra pixels around each button that still count as a hit

local BUTTONS = {
	{ name = "SteerLeft", text = "<" },
	{ name = "SteerRight", text = ">" },
	{ name = "Drift", text = "DRIFT" },
	{ name = "N2O", text = "N2O" },
	{ name = "Brake", text = "BRK" },
	{ name = "Auto", text = "AUTO ON" },
	{ name = "Reset", text = "R" },
}

local function style(fill, fillTransparency, stroke, strokeTransparency)
	return { fill = fill, fillT = fillTransparency, stroke = stroke, strokeT = strokeTransparency }
end

local WHITE = rgb(255, 255, 255)
local STYLES = {
	default = style(rgb(14, 18, 30), 0.45, WHITE, 0.72),
	SteerLeft = style(rgb(92, 128, 196), 0.16, WHITE, 0.2),
	SteerRight = style(rgb(92, 128, 196), 0.16, WHITE, 0.2),
	Drift = style(rgb(255, 150, 55), 0.14, rgb(255, 210, 150), 0.15),
	Brake = style(rgb(220, 70, 70), 0.18, rgb(255, 180, 180), 0.2),
	Reset = style(rgb(205, 125, 60), 0.16, rgb(255, 215, 180), 0.2),
	Auto = style(rgb(70, 140, 190), 0.1, WHITE, 0.2),
	autoOn = style(rgb(28, 118, 176), 0.22, rgb(120, 220, 255), 0.25),
	N2O = style(rgb(130, 225, 255), 0.06, WHITE, 0.1),
	n2oReady = style(rgb(34, 165, 235), 0.15, rgb(180, 235, 255), 0.15),
	n2oEmpty = style(rgb(24, 30, 44), 0.5, rgb(92, 110, 140), 0.62),
}

local TouchControls = {}
TouchControls.__index = TouchControls

function TouchControls.new()
	local playerGui = Players.LocalPlayer:WaitForChild("PlayerGui")
	local self = setmetatable({
		visible = false,
		autoGas = Config.MOBILE_AUTO_GAS,
		playerGui = playerGui,
		buttons = {},
		pointers = {}, -- [InputObject] = button name, or false while off every button
		taps = {}, -- one-shot presses not yet consumed
		hiddenDefault = nil, -- Roblox TouchGui that we disabled
	}, TouchControls)

	self.gui = Create("ScreenGui", playerGui, {
		Name = "KartTouch",
		ResetOnSpawn = false,
		IgnoreGuiInset = true,
		Enabled = false,
		DisplayOrder = 5,
		ZIndexBehavior = Enum.ZIndexBehavior.Sibling,
	})
	for _, definition in ipairs(BUTTONS) do
		local button = Create("TextButton", self.gui, {
			Name = definition.name,
			BorderSizePixel = 0,
			AutoButtonColor = false,
			Text = definition.text,
			Font = Enum.Font.GothamBlack,
			TextSize = 20,
			TextColor3 = rgb(245, 248, 255),
			TextTransparency = 0.05,
		})
		Create("UICorner", button, { CornerRadius = UDim.new(0, 14) })
		self.buttons[definition.name] = {
			object = button,
			stroke = Create("UIStroke", button, { Thickness = 1.5 }),
			pointer = nil, -- the InputObject holding this button down
		}
	end

	UserInputService.InputBegan:Connect(function(input)
		self:_onBegan(input)
	end)
	UserInputService.InputChanged:Connect(function(input)
		self:_onChanged(input)
	end)
	UserInputService.InputEnded:Connect(function(input)
		self:_onEnded(input)
	end)
	return self
end

function TouchControls.isAvailable()
	return Config.FORCE_TOUCH_CONTROLS or UserInputService.TouchEnabled
end

function TouchControls:isDown(name)
	return self.buttons[name].pointer ~= nil
end

-- True once per press of a tap button ("N2O" or "Reset").
function TouchControls:consumeTap(name)
	local tapped = self.taps[name] == true
	self.taps[name] = nil
	return tapped
end

function TouchControls:_hitTest(position)
	for _, definition in ipairs(BUTTONS) do
		local object = self.buttons[definition.name].object
		local corner, size = object.AbsolutePosition, object.AbsoluteSize
		if
			position.X >= corner.X - HIT_PADDING
			and position.X <= corner.X + size.X + HIT_PADDING
			and position.Y >= corner.Y - HIT_PADDING
			and position.Y <= corner.Y + size.Y + HIT_PADDING
		then
			return definition.name
		end
	end
	return nil
end

-- Moves `input` onto a button. Returns false when another finger already holds it.
function TouchControls:_press(name, input)
	if self.buttons[name].pointer then
		return false
	end
	self.buttons[name].pointer = input
	self.pointers[input] = name
	if name == "Auto" then
		self.autoGas = not self.autoGas
	elseif name == "N2O" or name == "Reset" then
		self.taps[name] = true
	end
	return true
end

function TouchControls:_release(input)
	local name = self.pointers[input]
	if name then
		self.buttons[name].pointer = nil
	end
end

function TouchControls:_onBegan(input)
	local kind = input.UserInputType
	if not self.visible or (kind ~= Enum.UserInputType.Touch and kind ~= Enum.UserInputType.MouseButton1) then
		return
	end
	local name = self:_hitTest(input.Position)
	if name and self.pointers[input] == nil then
		self:_press(name, input)
	end
end

-- A finger that started on a button keeps being tracked until it lifts, so it can
-- slide off to release and slide onto another button to press it.
function TouchControls:_onChanged(input)
	local current = self.pointers[input]
	if current == nil or input.UserInputType ~= Enum.UserInputType.Touch then
		return
	end
	local name = self:_hitTest(input.Position)
	if name == current then
		return
	end
	self:_release(input)
	if not (name and self:_press(name, input)) then
		self.pointers[input] = false
	end
end

function TouchControls:_onEnded(input)
	self:_release(input)
	self.pointers[input] = nil
end

function TouchControls:_hideDefaultControls()
	-- Roblox can recreate TouchGui after a respawn, so this runs every frame
	local touchGui = self.playerGui:FindFirstChild("TouchGui")
	if touchGui and touchGui.Enabled then
		touchGui.Enabled = false
		self.hiddenDefault = touchGui
	end
end

function TouchControls:_restoreDefaultControls()
	if self.hiddenDefault and self.hiddenDefault.Parent then
		self.hiddenDefault.Enabled = true
	end
	self.hiddenDefault = nil
end

function TouchControls:setVisible(visible)
	self.visible = visible
	self.gui.Enabled = visible
	if not visible then
		self.pointers = {}
		self.taps = {}
		for _, button in pairs(self.buttons) do
			button.pointer = nil
		end
		self:_restoreDefaultControls()
	end
end

-- Positions the buttons and returns where the HUD panel's right edge should go.
function TouchControls:layout(width, height, scale, topInset)
	local layout = HudLayout.touch(width, height, scale, topInset)
	for name, rect in pairs(layout.buttons) do
		local object = self.buttons[name].object
		object.Position = UDim2.fromOffset(rect.x, rect.y)
		object.Size = UDim2.fromOffset(rect.w, rect.h)
		object.TextSize = rect.textSize
	end
	return layout.panelRight
end

function TouchControls:_applyStyle(name, styleName)
	local button, chosen = self.buttons[name], STYLES[styleName]
	button.object.BackgroundColor3 = chosen.fill
	button.object.BackgroundTransparency = chosen.fillT
	button.stroke.Color = chosen.stroke
	button.stroke.Transparency = chosen.strokeT
end

function TouchControls:update(drive)
	if not self.visible then
		return
	end
	self:_hideDefaultControls()

	for _, name in ipairs({ "SteerLeft", "SteerRight", "Drift", "Brake", "Reset" }) do
		self:_applyStyle(name, self:isDown(name) and name or "default")
	end

	local hasN2O = drive.n2o > 0
	local n2oStyle = "n2oEmpty"
	if hasN2O then
		n2oStyle = self:isDown("N2O") and "N2O" or "n2oReady"
	end
	self:_applyStyle("N2O", n2oStyle)
	self.buttons.N2O.object.TextTransparency = hasN2O and 0 or 0.45

	local autoStyle = self.autoGas and "autoOn" or "default"
	self:_applyStyle("Auto", self:isDown("Auto") and "Auto" or autoStyle)
	self.buttons.Auto.object.Text = self.autoGas and "AUTO ON" or "AUTO OFF"
	self.buttons.Auto.object.TextTransparency = self.autoGas and 0 or 0.45
end

return TouchControls
