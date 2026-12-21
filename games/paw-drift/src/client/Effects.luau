--[[
	Effects
	Driving juice for the local kart: drift sparks (blue tier 1 -> orange tier 2),
	drift smoke, skid trails, exhaust flames while boosting, a subtle edge
	speed-line overlay and the pulsing boost-pad chevrons.

	The emitters and trails are built by KartBuilder; this module only switches
	them on and recolours them from the DriveModel state.
]]

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Workspace = game:GetService("Workspace")

local Common = ReplicatedStorage:WaitForChild("Common")
local Shared = ReplicatedStorage:WaitForChild("Shared")
local Create = require(Common:WaitForChild("Create"))
local Config = require(Shared:WaitForChild("Config"))

local rgb = Color3.fromRGB

local Effects = {}
Effects.__index = Effects

local function findChild(root, name, className)
	if root == nil then
		return nil
	end
	for _, child in ipairs(root:GetChildren()) do
		if child.Name == name and (className == nil or child:IsA(className)) then
			return child
		end
	end
	return nil
end

local function findModel(model, name)
	if model == nil then
		return nil
	end
	for _, d in ipairs(model:GetDescendants()) do
		if d.Name == name and d:IsA("BasePart") then
			return d
		end
	end
	return nil
end

function Effects.new()
	local self = setmetatable({
		chassis = nil,
		exhaust = {},
		sparks = {},
		smoke = {},
		trails = {},
		padParts = nil,
		time = 0,
		lineAlpha = 0,
		lines = {},
	}, Effects)
	if Config.SPEED_LINES_ENABLED then
		self:_buildSpeedLines()
	end
	return self
end

-- Thin diagonal streaks that fade in near the screen edges during a boost.
function Effects:_buildSpeedLines()
	local gui = Create("ScreenGui", Players.LocalPlayer:WaitForChild("PlayerGui"), {
		Name = "SpeedLines",
		ResetOnSpawn = false,
		IgnoreGuiInset = true,
		ZIndexBehavior = Enum.ZIndexBehavior.Sibling,
	})
	self.linesGui = gui
	for i = 1, 10 do
		local side = i <= 5 and 0 or 1
		local row = (i - 1) % 5
		local line = Create("Frame", gui, {
			Name = "Line" .. i,
			AnchorPoint = Vector2.new(0.5, 0.5),
			Position = UDim2.fromScale(side, 0.2 + row * 0.15),
			Size = UDim2.new(0.11, 0, 0, 3),
			BackgroundColor3 = rgb(255, 255, 255),
			BackgroundTransparency = 1,
			BorderSizePixel = 0,
			Rotation = side == 0 and -14 or 14,
		})
		table.insert(self.lines, line)
	end
end

function Effects:_fadeLines(intensity, dt)
	self.lineAlpha += (intensity - self.lineAlpha) * (1 - math.exp(-8 * dt))
	for _, line in ipairs(self.lines) do
		line.BackgroundTransparency = 1 - self.lineAlpha * 0.5
	end
end

function Effects:bind(chassis)
	self.chassis = chassis
	self.exhaust, self.sparks, self.smoke, self.trails = {}, {}, {}, {}
	if chassis == nil then
		return
	end
	local model = chassis.Parent

	for _, side in ipairs({ "L", "R" }) do
		local mouth = findChild(chassis, "ExhaustAttachment" .. side, "Attachment")
		local flame = mouth and findChild(mouth, "ExhaustFlame", "ParticleEmitter")
		if flame then
			table.insert(self.exhaust, flame)
		end
	end

	for _, wheelName in ipairs({ "WheelRL", "WheelRR" }) do
		local wheel = findModel(model, wheelName)
		if wheel then
			local contact = findChild(wheel, "DriftAttachment", "Attachment")
			local sparks = contact and findChild(contact, "DriftSparks", "ParticleEmitter")
			local smoke = contact and findChild(contact, "DriftSmoke", "ParticleEmitter")
			local trail = findChild(wheel, "SkidTrail", "Trail")
			if sparks then
				table.insert(self.sparks, sparks)
			end
			if smoke then
				table.insert(self.smoke, smoke)
			end
			if trail then
				table.insert(self.trails, trail)
			end
		end
	end
end

-- Finds the decorative boost-pad parts once the map has arrived.
function Effects:_pulsePads()
	if self.padParts == nil then
		local track = Workspace:FindFirstChild("KartTrack")
		local pads = track and track:FindFirstChild("BoostPads")
		if pads == nil then
			return
		end
		self.padParts = {}
		for _, part in ipairs(pads:GetChildren()) do
			if part:IsA("BasePart") and part:GetAttribute("PadDeco") then
				table.insert(self.padParts, part)
			end
		end
	end
	for _, part in ipairs(self.padParts) do
		local index = part:GetAttribute("PadDecoIndex") or 0
		local wave = 0.5 + 0.5 * math.sin(self.time * Config.PAD_PULSE_SPEED - index * 1.25)
		part.Transparency = 0.55 - 0.5 * wave
	end
end

-- `drive` is the DriveModel state, or nil when not in a kart.
function Effects:update(drive, chassis, input, dt)
	self.time += dt
	self:_pulsePads()
	if not Config.EFFECTS_ENABLED then
		return
	end
	if self.chassis ~= chassis then
		self:bind(chassis)
	end
	if drive == nil or chassis == nil then
		self:_fadeLines(0, dt)
		return
	end

	local drifting = drive.drifting
	local speed = math.abs(drive.speed)
	local boosting = drive.boostTimer > 0

	-- Drift sparks: blue until the first charge tier, orange at tier 2
	local sparkColor = drive.driftTier >= 2 and Config.DRIFT_SPARK_COLOR_ORANGE or Config.DRIFT_SPARK_COLOR_BLUE
	local sparkRate = 0
	if drifting then
		sparkRate = drive.driftTier > 0 and 64 or 30
	end
	for _, sparks in ipairs(self.sparks) do
		sparks.Enabled = sparkRate > 0
		sparks.Rate = sparkRate
		sparks.Color = ColorSequence.new(sparkColor)
	end

	local smokeRate = drifting and 14 or 0
	for _, smoke in ipairs(self.smoke) do
		smoke.Enabled = smokeRate > 0
		smoke.Rate = smokeRate
	end

	local skidOn = speed > 10 and (drifting or boosting)
	for _, trail in ipairs(self.trails) do
		trail.Enabled = skidOn
	end

	-- Exhaust flames: orange for mini-turbos, mint for boost pads, cyan for N2O
	local flameColor = Config.EXHAUST_COLOR_TURBO
	if boosting then
		if drive.boostPower >= 1.5 then
			flameColor = Config.EXHAUST_COLOR_N2O
		elseif drive.boostPower >= 1.4 then
			flameColor = Config.EXHAUST_COLOR_PAD
		end
	end
	for _, flame in ipairs(self.exhaust) do
		flame.Enabled = boosting
		flame.Rate = boosting and 85 or 0
		flame.Color = ColorSequence.new(flameColor)
	end

	local intensity = 0
	if boosting and speed > 30 then
		intensity = math.clamp((drive.boostPower - 1) * 2.4, 0, 1)
	end
	self:_fadeLines(intensity, dt)

	local throttle = input and input.throttle or 0
	if throttle < 0 and speed > 2 then
		-- Braking: slightly widen the speed lines as a visual cue
		self.lineAlpha = math.max(self.lineAlpha, 0.12)
	end
end

return Effects
