-- Client entry point: wires input, driving, HUD, camera, effects and mascots together.

local LocalizationService = game:GetService("LocalizationService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local Workspace = game:GetService("Workspace")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local TimeFormat = require(ReplicatedStorage:WaitForChild("Common"):WaitForChild("TimeFormat"))
local DriveModel = require(Shared:WaitForChild("DriveModel"))
local Strings = require(Shared:WaitForChild("Strings"))
local ChaseCamera = require(script.Parent:WaitForChild("ChaseCamera"))
local Effects = require(script.Parent:WaitForChild("Effects"))
local Hud = require(script.Parent:WaitForChild("Hud"))
local InputReader = require(script.Parent:WaitForChild("InputReader"))
local KartController = require(script.Parent:WaitForChild("KartController"))
local MascotAnimator = require(script.Parent:WaitForChild("MascotAnimator"))
local TouchControls = require(script.Parent:WaitForChild("TouchControls"))

local Remotes = ReplicatedStorage:WaitForChild("Remotes")
local BoostPadEvent = Remotes:WaitForChild("BoostPad")
local KartResetEvent = Remotes:WaitForChild("KartReset")
local RaceEvent = Remotes:WaitForChild("RaceEvent")
local ResetKartEvent = Remotes:WaitForChild("ResetKart")

local player = Players.LocalPlayer
local rgb = Color3.fromRGB
local MAX_STEP = 1 / 20 -- keeps handling stable through frame drops

local strings = Strings.forLocale(LocalizationService.RobloxLocaleId)
local hud = Hud.new(strings)
local touch = TouchControls.new()
local input = InputReader.new(touch)
local camera = ChaseCamera.new()
local effects = Effects.new()
local mascots = MascotAnimator.new()

-- Banners --------------------------------------------------------------------

local driveBanners = {
	[DriveModel.Event.BlueTurbo] = { strings.blueTurboBanner, rgb(95, 180, 255), 0.65 },
	[DriveModel.Event.OrangeTurbo] = { strings.orangeTurboBanner, rgb(255, 165, 60), 0.75 },
	[DriveModel.Event.N2O] = { strings.n2oBanner, rgb(90, 225, 255), 0.65 },
}

local raceBanners = {
	Lap = function(lap, totalLaps)
		if lap == 1 then
			return strings.go, rgb(120, 255, 170), 1.0
		end
		return string.format(strings.lap, lap, totalLaps), rgb(255, 255, 255), 0.9
	end,
	LapCompleted = function(name, lap, totalLaps, lapTime)
		local text = string.format(strings.lapCompleted, name, lap, totalLaps, TimeFormat.clock(lapTime))
		return text, rgb(225, 228, 240), 1.2
	end,
	Finish = function(name, totalTime)
		return string.format(strings.finished, name, TimeFormat.clock(totalTime)), rgb(255, 220, 90), 2.2
	end,
	Reset = function()
		return strings.everyoneFinished, rgb(255, 180, 90), 2.2
	end,
	RaceReset = function()
		return strings.raceReset, rgb(200, 222, 255), 1.6
	end,
	NoKart = function()
		return strings.noKart, rgb(255, 205, 130), 1.6
	end,
}

local kart = KartController.new(function(event)
	local banner = driveBanners[event]
	hud:showBanner(banner[1], banner[2], banner[3])
end, function(theta)
	camera:snap(theta)
end)

-- Server messages ------------------------------------------------------------

BoostPadEvent.OnClientEvent:Connect(function(power, duration)
	if kart.drive then
		kart:boost(power, duration)
		hud:showBanner(strings.boostPad, rgb(110, 255, 200), 0.55)
	end
end)

KartResetEvent.OnClientEvent:Connect(function(fullReset)
	kart:onTeleported(fullReset)
end)

RaceEvent.OnClientEvent:Connect(function(kind, ...)
	local banner = raceBanners[kind]
	if banner then
		hud:showBanner(banner(...))
	end
end)

-- Frame loop -----------------------------------------------------------------

local lastWidth, lastHeight = 0, 0

-- Re-runs the layout when the screen size changes or the touch buttons appear.
local function updateLayout(driving)
	local showTouch = driving and TouchControls.isAvailable()
	local toggled = showTouch ~= touch.visible
	if toggled then
		touch:setVisible(showTouch)
		hud:setTouchMode(showTouch)
	end
	hud:setKeyboardHints(not TouchControls.isAvailable())

	local viewport = Workspace.CurrentCamera and Workspace.CurrentCamera.ViewportSize
	if viewport == nil or viewport.X <= 0 or viewport.Y <= 0 then
		return
	end
	if toggled or viewport.X ~= lastWidth or viewport.Y ~= lastHeight then
		lastWidth, lastHeight = viewport.X, viewport.Y
		local scale = hud:setViewport(viewport.X, viewport.Y)
		local panelRight = showTouch and touch:layout(viewport.X, viewport.Y, scale, hud.topInset) or nil
		hud:setPanelRight(panelRight, viewport.X)
	end
end

RunService.RenderStepped:Connect(function(dt)
	dt = math.min(dt, MAX_STEP)
	local frameInput = nil
	if kart.drive then
		frameInput = input:read()
		if frameInput.reset then
			ResetKartEvent:FireServer()
		end
		kart.drive.finished = player:GetAttribute("Finished") == true
		kart:step(frameInput, dt)
	end

	local drive = kart.drive
	updateLayout(drive ~= nil)
	hud:update(drive, kart.chassis)
	effects:update(drive, kart.chassis, frameInput, dt)
	if drive then
		touch:update(drive)
		camera:update(drive, kart.chassis, dt)
	else
		camera:release()
	end
	mascots:update(dt)
end)
