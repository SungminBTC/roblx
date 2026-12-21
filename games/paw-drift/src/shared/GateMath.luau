--[[
	GateMath
	Geometry tests for checkpoints and boost pads. Working from positions instead of
	Touched events means fast karts can never tunnel through a gate.
]]

local GateMath = {}

-- Builds a gate from a part whose LookVector points along the racing direction.
function GateMath.fromCFrame(cframe, halfWidth)
	local look = cframe.LookVector
	local forward = Vector3.new(look.X, 0, look.Z)
	if forward.Magnitude > 1e-3 then
		forward = forward.Unit
	end
	return {
		position = cframe.Position,
		forward = forward,
		right = Vector3.new(-forward.Z, 0, forward.X),
		halfWidth = halfWidth,
	}
end

-- True when moving from `previous` to `current` crosses the gate forwards, inside its width.
function GateMath.crossed(gate, previous, current)
	local before = (previous - gate.position):Dot(gate.forward)
	local after = (current - gate.position):Dot(gate.forward)
	if before >= 0 or after < 0 then
		return false
	end
	local crossing = previous:Lerp(current, before / (before - after))
	return math.abs((crossing - gate.position):Dot(gate.right)) <= gate.halfWidth
end

-- True when `position` is above the pad's rectangle.
function GateMath.insidePad(pad, position)
	local offset = pad.cframe:PointToObjectSpace(position)
	return math.abs(offset.X) <= pad.halfX and math.abs(offset.Z) <= pad.halfZ
end

return GateMath
