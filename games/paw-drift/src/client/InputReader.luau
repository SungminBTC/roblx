--[[
	InputReader
	Merges keyboard and touch into one input table for the DriveModel.
	`useN2O` and `reset` are true only on the frame the key or button goes down.
]]

local UserInputService = game:GetService("UserInputService")

local KEYS = {
	gas = { Enum.KeyCode.W, Enum.KeyCode.Up },
	brake = { Enum.KeyCode.S, Enum.KeyCode.Down },
	left = { Enum.KeyCode.A, Enum.KeyCode.Left },
	right = { Enum.KeyCode.D, Enum.KeyCode.Right },
	drift = { Enum.KeyCode.LeftShift, Enum.KeyCode.RightShift, Enum.KeyCode.Space },
	n2o = { Enum.KeyCode.E, Enum.KeyCode.LeftControl, Enum.KeyCode.RightControl },
	reset = { Enum.KeyCode.R },
}

local InputReader = {}
InputReader.__index = InputReader

function InputReader.new(touchControls)
	return setmetatable({ touch = touchControls, n2oHeld = false, resetHeld = false }, InputReader)
end

local function isDown(action)
	for _, key in ipairs(KEYS[action]) do
		if UserInputService:IsKeyDown(key) then
			return true
		end
	end
	return false
end

-- 1, 0 or -1 from a pair of opposing buttons.
local function axis(positive, negative)
	return (positive and 1 or 0) - (negative and 1 or 0)
end

function InputReader:read()
	local throttle = axis(isDown("gas"), isDown("brake"))
	local steer = axis(isDown("right"), isDown("left"))
	local drift = isDown("drift")
	local n2oHeld, resetHeld = isDown("n2o"), isDown("reset")
	local useN2O = n2oHeld and not self.n2oHeld
	local reset = resetHeld and not self.resetHeld
	self.n2oHeld, self.resetHeld = n2oHeld, resetHeld

	local touch = self.touch
	if touch.visible then
		steer = math.clamp(steer + axis(touch:isDown("SteerRight"), touch:isDown("SteerLeft")), -1, 1)
		if touch:isDown("Brake") then
			throttle = -1 -- the brake button overrides AUTO throttle
		elseif throttle == 0 and touch.autoGas then
			throttle = 1
		end
		drift = drift or touch:isDown("Drift")
		useN2O = touch:consumeTap("N2O") or useN2O
		reset = touch:consumeTap("Reset") or reset
	end

	return { throttle = throttle, steer = steer, drift = drift, useN2O = useN2O, reset = reset }
end

return InputReader
