--[[
	TrackSpline
	Samples a closed Catmull-Rom curve and answers "where is the point S studs past
	the start line?". The start line is where the curve crosses x = 0 heading +X on
	the main straight (z close to 0).
]]

local TrackSpline = {}
TrackSpline.__index = TrackSpline

local function catmullRom(p0, p1, p2, p3, t)
	local t2 = t * t
	local t3 = t2 * t
	local function axis(i)
		return 0.5
			* (
				(2 * p1[i])
				+ (-p0[i] + p2[i]) * t
				+ (2 * p0[i] - 5 * p1[i] + 4 * p2[i] - p3[i]) * t2
				+ (-p0[i] + 3 * p1[i] - 3 * p2[i] + p3[i]) * t3
			)
	end
	return Vector3.new(axis(1), 0, axis(2))
end

local function findStartArc(points, cumulative)
	local count = #points
	for i = 1, count do
		local a = points[i]
		local b = points[i % count + 1]
		if a.X < 0 and b.X >= 0 and math.abs(a.Z) < 2 and math.abs(b.Z) < 2 then
			local t = -a.X / (b.X - a.X)
			return cumulative[i] + t * (cumulative[i + 1] - cumulative[i])
		end
	end
	error("TrackSpline: the centreline never crosses the start line")
end

function TrackSpline.new(controlPoints, samplesPerSegment)
	local count = #controlPoints
	local points = {}
	for i = 1, count do
		local p0 = controlPoints[(i - 2) % count + 1]
		local p1 = controlPoints[i]
		local p2 = controlPoints[i % count + 1]
		local p3 = controlPoints[(i + 1) % count + 1]
		for k = 0, samplesPerSegment - 1 do
			table.insert(points, catmullRom(p0, p1, p2, p3, k / samplesPerSegment))
		end
	end

	-- cumulative[i] is the arc length from sample 1 to sample i
	local cumulative = { 0 }
	for i = 1, #points do
		cumulative[i + 1] = cumulative[i] + (points[i % #points + 1] - points[i]).Magnitude
	end

	return setmetatable({
		points = points,
		length = cumulative[#points + 1],
		cumulative = cumulative,
		startArc = findStartArc(points, cumulative),
	}, TrackSpline)
end

-- Position and unit tangent `arc` studs past the start line. Wraps around the loop.
function TrackSpline:pointAt(arc)
	local points, cumulative = self.points, self.cumulative
	local target = (self.startArc + arc) % self.length

	local low, high = 1, #points
	while low < high do
		local middle = math.floor((low + high + 1) / 2)
		if cumulative[middle] <= target then
			low = middle
		else
			high = middle - 1
		end
	end

	local a = points[low]
	local b = points[low % #points + 1]
	local segment = cumulative[low + 1] - cumulative[low]
	return a:Lerp(b, (target - cumulative[low]) / segment), (b - a).Unit
end

-- CFrame and length of a straight block spanning samples `from` to `to`.
-- `across` offsets it sideways; `topY` is the height of its upper face.
function TrackSpline:segment(from, to, across, topY, height)
	local a, b = self.points[from], self.points[to]
	local chord = b - a
	local length = chord.Magnitude
	local tangent = chord / length
	local right = Vector3.new(-tangent.Z, 0, tangent.X)
	local center = (a + b) * 0.5 + right * across + Vector3.new(0, topY - height * 0.5, 0)
	return CFrame.lookAt(center, center + tangent), length
end

return TrackSpline
