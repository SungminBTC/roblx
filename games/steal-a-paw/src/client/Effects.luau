--[[
	Effects
	Client-side juice: sky fireworks for legendary spawns and rebirths, and
	coin popups above the local player's head when the collect pad banks coins.
	Everything here is local and temporary, so it never needs cleanup on the server.
]]

local Players = game:GetService("Players")
local Workspace = game:GetService("Workspace")

local rgb = Color3.fromRGB

local Effects = {}
Effects.__index = Effects

local POPUP_LIFE = 1.1

function Effects.new()
	local self = setmetatable({ bursts = {}, popups = {} }, Effects)
	self.folder = Instance.new("Folder")
	self.folder.Name = "StealAPawEffects"
	self.folder.Parent = Workspace
	return self
end

-- Launches several particle bursts high above the plaza.
function Effects:fireworks(colors, count)
	count = count or 4
	for i = 1, count do
		local angle = (i / count) * math.pi * 2 + math.random() * 0.6
		local radius = 6 + math.random() * 14
		local position = Vector3.new(math.cos(angle) * radius, 38 + math.random() * 14, math.sin(angle) * radius)
		local color = colors[(i - 1) % #colors + 1]

		local part = Instance.new("Part")
		part.Name = "Firework"
		part.Anchored = true
		part.CanCollide = false
		part.CanTouch = false
		part.CastShadow = false
		part.Transparency = 1
		part.Size = Vector3.new(1, 1, 1)
		part.CFrame = CFrame.new(position)
		part.Parent = self.folder

		local emitter = Instance.new("ParticleEmitter")
		emitter.Name = "Burst"
		emitter.Rate = 60
		emitter.Lifetime = NumberRange.new(0.6, 1.1)
		emitter.Speed = NumberRange.new(18, 34)
		emitter.SpreadAngle = Vector2.new(180, 180)
		emitter.Size = NumberSequence.new({
			NumberSequenceKeypoint.new(0, 1.8),
			NumberSequenceKeypoint.new(1, 0),
		})
		emitter.Transparency = NumberSequence.new({
			NumberSequenceKeypoint.new(0, 0),
			NumberSequenceKeypoint.new(0.7, 0.2),
			NumberSequenceKeypoint.new(1, 1),
		})
		emitter.Color = ColorSequence.new(color)
		emitter.LightEmission = 1
		emitter.Acceleration = Vector3.new(0, -14, 0)
		emitter.Enabled = true
		emitter.Parent = part

		table.insert(self.bursts, { part = part, emitter = emitter, untilTime = os.clock() + 1.4 })
	end
end

-- A small "+120" that floats up and fades above the player.
function Effects:coinPopup(amount)
	local player = Players.LocalPlayer
	local character = player and player.Character
	local root = character and character:FindFirstChild("HumanoidRootPart")
	if not root then
		return
	end
	local gui = Instance.new("BillboardGui")
	gui.Name = "CoinPopup"
	gui.Size = UDim2.fromOffset(150, 40)
	gui.StudsOffset = Vector3.new(0, 3.2, 0)
	gui.AlwaysOnTop = true
	gui.Parent = root

	local label = Instance.new("TextLabel")
	label.Name = "Label"
	label.Size = UDim2.fromScale(1, 1)
	label.BackgroundTransparency = 1
	label.Font = Enum.Font.FredokaOne
	label.TextScaled = true
	label.TextColor3 = rgb(255, 226, 120)
	label.TextStrokeColor3 = rgb(60, 40, 0)
	label.TextStrokeTransparency = 0.3
	label.Text = "+" .. tostring(amount)
	label.Parent = gui

	table.insert(self.popups, { gui = gui, untilTime = os.clock() + POPUP_LIFE })
end

function Effects:update(_dt)
	local t = os.clock()
	for index = #self.bursts, 1, -1 do
		local burst = self.bursts[index]
		if t >= burst.untilTime then
			burst.emitter.Enabled = false
			burst.part:Destroy()
			table.remove(self.bursts, index)
		end
	end
	for index = #self.popups, 1, -1 do
		local popup = self.popups[index]
		local remaining = popup.untilTime - t
		if remaining <= 0 then
			popup.gui:Destroy()
			table.remove(self.popups, index)
		else
			local progress = 1 - remaining / POPUP_LIFE
			popup.gui.StudsOffset = Vector3.new(0, 3.2 + progress * 2.5, 0)
			local label = popup.gui:FindFirstChild("Label")
			if label then
				label.TextTransparency = math.clamp(progress * 1.2, 0, 1)
				label.TextStrokeTransparency = math.clamp(0.3 + progress, 0, 1)
			end
		end
	end
end

return Effects
