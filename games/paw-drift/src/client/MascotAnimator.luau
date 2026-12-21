--[[
	MascotAnimator
	Client-only idle animation for parts tagged with MascotMode: mascot heads, tails
	and flags plus the grandstand crowd. Distant parts are skipped and the work per
	frame is capped.
]]

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Workspace = game:GetService("Workspace")

local Config = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("Config"))

local MascotAnimator = {}
MascotAnimator.__index = MascotAnimator

function MascotAnimator.new()
	local self = setmetatable({ entries = {}, time = 0 }, MascotAnimator)
	if Config.ENABLE_MASCOTS then
		-- The server generates the map at startup, so parts may still be arriving
		local function track(root)
			if root.Name ~= "Mascots" and root.Name ~= "Scenery" then
				return
			end
			root.DescendantAdded:Connect(function(part)
				self:_add(part)
			end)
			for _, part in ipairs(root:GetDescendants()) do
				self:_add(part)
			end
		end
		Workspace.ChildAdded:Connect(track)
		for _, name in ipairs({ "Mascots", "Scenery" }) do
			local existing = Workspace:FindFirstChild(name)
			if existing then
				track(existing)
			end
		end
	end
	return self
end

function MascotAnimator:_add(part)
	local mode = part:IsA("BasePart") and part:GetAttribute("MascotMode")
	if not mode then
		return
	end
	table.insert(self.entries, {
		part = part,
		base = part.CFrame,
		mode = mode,
		phase = part:GetAttribute("MascotPhase") or 0,
		amp = part:GetAttribute("MascotAmp") or 1,
		freq = part:GetAttribute("MascotFreq") or 1,
		sway = part:GetAttribute("MascotSway") or 1,
	})
end

function MascotAnimator:update(dt)
	self.time += dt
	local camera = Workspace.CurrentCamera
	if camera == nil then
		return
	end
	local cameraPosition = camera.CFrame.Position
	local swayAngle = math.rad(Config.MASCOT_SWAY_DEGREES)
	local updated = 0
	for _, entry in ipairs(self.entries) do
		if updated >= Config.MASCOT_ANIM_MAX_PARTS then
			break
		end
		if (entry.base.Position - cameraPosition).Magnitude <= Config.MASCOT_ANIM_RANGE then
			local wave = math.sin(self.time * Config.MASCOT_BOUNCE_SPEED * entry.freq + entry.phase)
			if entry.mode == "bob" and Config.MASCOT_BOUNCE_ENABLED then
				entry.part.CFrame = entry.base * CFrame.new(0, wave * Config.MASCOT_BOUNCE_HEIGHT * entry.amp, 0)
			elseif entry.mode == "sway" and Config.MASCOT_SWAY_ENABLED then
				entry.part.CFrame = entry.base * CFrame.Angles(0, 0, wave * swayAngle * entry.sway)
			end
			updated += 1
		end
	end
end

return MascotAnimator
