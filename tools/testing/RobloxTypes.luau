--[[
	RobloxTypes
	Minimal stand-ins for the Roblox value types the games use. Only the members
	that game code relies on exist; add more here when a game needs them.
]]

local Types = {}

-- Vector2 ---------------------------------------------------------------------

local Vector2 = {}
Vector2.__index = Vector2
Vector2.__type = "Vector2"
function Vector2.new(x, y)
	return setmetatable({ X = x or 0, Y = y or 0 }, Vector2)
end
Types.Vector2 = Vector2

-- Vector3 ---------------------------------------------------------------------

local Vector3 = {}
Vector3.__type = "Vector3"

local function v3(x, y, z)
	return setmetatable({ X = x or 0, Y = y or 0, Z = z or 0 }, Vector3)
end

local methods = {}
function methods:Dot(o)
	return self.X * o.X + self.Y * o.Y + self.Z * o.Z
end
function methods:Cross(o)
	return v3(self.Y * o.Z - self.Z * o.Y, self.Z * o.X - self.X * o.Z, self.X * o.Y - self.Y * o.X)
end
function methods:Lerp(o, t)
	return self + (o - self) * t
end

Vector3.__index = function(self, key)
	if key == "Magnitude" then
		return math.sqrt(self.X * self.X + self.Y * self.Y + self.Z * self.Z)
	elseif key == "Unit" then
		return self / self.Magnitude
	end
	return methods[key] or error("Vector3 has no member " .. tostring(key), 2)
end
Vector3.__add = function(a, b)
	return v3(a.X + b.X, a.Y + b.Y, a.Z + b.Z)
end
Vector3.__sub = function(a, b)
	return v3(a.X - b.X, a.Y - b.Y, a.Z - b.Z)
end
Vector3.__unm = function(a)
	return v3(-a.X, -a.Y, -a.Z)
end
Vector3.__mul = function(a, b)
	if type(a) == "number" then
		return v3(a * b.X, a * b.Y, a * b.Z)
	elseif type(b) == "number" then
		return v3(a.X * b, a.Y * b, a.Z * b)
	end
	return v3(a.X * b.X, a.Y * b.Y, a.Z * b.Z)
end
Vector3.__div = function(a, b)
	return v3(a.X / b, a.Y / b, a.Z / b)
end
Vector3.__eq = function(a, b)
	return a.X == b.X and a.Y == b.Y and a.Z == b.Z
end
Types.Vector3 = { new = v3, zero = v3(0, 0, 0) }

-- CFrame ----------------------------------------------------------------------

local CFrame = {}
CFrame.__type = "CFrame"

-- Rotation is row-major; its columns are the right, up and back vectors.
local function cf(position, rotation)
	return setmetatable({ Position = position, rotation = rotation }, CFrame)
end

local function rotate(r, v)
	return v3(
		r[1] * v.X + r[2] * v.Y + r[3] * v.Z,
		r[4] * v.X + r[5] * v.Y + r[6] * v.Z,
		r[7] * v.X + r[8] * v.Y + r[9] * v.Z
	)
end

local function multiply(a, b)
	local out = {}
	for row = 0, 2 do
		for column = 1, 3 do
			out[row * 3 + column] = a[row * 3 + 1] * b[column]
				+ a[row * 3 + 2] * b[column + 3]
				+ a[row * 3 + 3] * b[column + 6]
		end
	end
	return out
end

local cframeMethods = {}
function cframeMethods:Inverse()
	local r = self.rotation
	local transposed = { r[1], r[4], r[7], r[2], r[5], r[8], r[3], r[6], r[9] }
	return cf(-rotate(transposed, self.Position), transposed)
end
function cframeMethods:PointToObjectSpace(point)
	return self:Inverse() * point
end
-- Removes accumulated rounding error, which would otherwise grow every frame.
function cframeMethods:Orthonormalize()
	local back = (-self.LookVector).Unit
	local right = self.UpVector:Cross(back).Unit
	local up = back:Cross(right)
	return cf(self.Position, { right.X, up.X, back.X, right.Y, up.Y, back.Y, right.Z, up.Z, back.Z })
end

CFrame.__index = function(self, key)
	local r = self.rotation
	if key == "LookVector" then
		return v3(-r[3], -r[6], -r[9])
	elseif key == "RightVector" then
		return v3(r[1], r[4], r[7])
	elseif key == "UpVector" then
		return v3(r[2], r[5], r[8])
	end
	return cframeMethods[key] or error("CFrame has no member " .. tostring(key), 2)
end
CFrame.__mul = function(a, b)
	if getmetatable(b) == CFrame then
		return cf(a.Position + rotate(a.rotation, b.Position), multiply(a.rotation, b.rotation))
	end
	return a.Position + rotate(a.rotation, b)
end
CFrame.__add = function(a, offset)
	return cf(a.Position + offset, a.rotation)
end

local IDENTITY = { 1, 0, 0, 0, 1, 0, 0, 0, 1 }
Types.CFrame = {
	new = function(x, y, z)
		if type(x) == "number" or x == nil then
			return cf(v3(x, y, z), IDENTITY)
		end
		return cf(x, IDENTITY)
	end,
	lookAt = function(from, to)
		local look = (to - from).Unit
		local right = look:Cross(v3(0, 1, 0)).Unit
		local up = right:Cross(look)
		return cf(from, { right.X, up.X, -look.X, right.Y, up.Y, -look.Y, right.Z, up.Z, -look.Z })
	end,
	Angles = function(x, y, z)
		local cx, sx, cy, sy, cz, sz = math.cos(x), math.sin(x), math.cos(y), math.sin(y), math.cos(z), math.sin(z)
		local rx = { 1, 0, 0, 0, cx, -sx, 0, sx, cx }
		local ry = { cy, 0, sy, 0, 1, 0, -sy, 0, cy }
		local rz = { cz, -sz, 0, sz, cz, 0, 0, 0, 1 }
		return cf(v3(0, 0, 0), multiply(multiply(rx, ry), rz))
	end,
}

-- UI and appearance -----------------------------------------------------------

local UDim = { __type = "UDim" }
UDim.__index = UDim
function UDim.new(scale, offset)
	return setmetatable({ Scale = scale or 0, Offset = offset or 0 }, UDim)
end
Types.UDim = UDim

local UDim2 = { __type = "UDim2" }
UDim2.__index = UDim2
function UDim2.new(xScale, xOffset, yScale, yOffset)
	return setmetatable({ X = UDim.new(xScale, xOffset), Y = UDim.new(yScale, yOffset) }, UDim2)
end
function UDim2.fromScale(x, y)
	return UDim2.new(x, 0, y, 0)
end
function UDim2.fromOffset(x, y)
	return UDim2.new(0, x, 0, y)
end
Types.UDim2 = UDim2

local Color3 = { __type = "Color3" }
Color3.__index = Color3
Color3.__eq = function(a, b)
	return a.R == b.R and a.G == b.G and a.B == b.B
end
function Color3.fromRGB(r, g, b)
	return setmetatable({ R = r / 255, G = g / 255, B = b / 255 }, Color3)
end
Types.Color3 = Color3

local PhysicalProperties = { __type = "PhysicalProperties" }
PhysicalProperties.__index = PhysicalProperties
function PhysicalProperties.new(density, friction, elasticity)
	return setmetatable({ Density = density, Friction = friction, Elasticity = elasticity }, PhysicalProperties)
end
Types.PhysicalProperties = PhysicalProperties

-- Particle and trail value types ----------------------------------------------

local NumberRange = { __type = "NumberRange" }
NumberRange.__index = NumberRange
function NumberRange.new(min, max)
	return setmetatable({ Min = min, Max = max or min }, NumberRange)
end
Types.NumberRange = NumberRange

local NumberSequenceKeypoint = { __type = "NumberSequenceKeypoint" }
NumberSequenceKeypoint.__index = NumberSequenceKeypoint
function NumberSequenceKeypoint.new(time, value, envelope)
	return setmetatable({ Time = time, Value = value, Envelope = envelope or 0 }, NumberSequenceKeypoint)
end
Types.NumberSequenceKeypoint = NumberSequenceKeypoint

local NumberSequence = { __type = "NumberSequence" }
NumberSequence.__index = NumberSequence
function NumberSequence.new(first, second)
	local keypoints
	if type(first) == "table" then
		keypoints = first
	elseif second == nil then
		keypoints = { NumberSequenceKeypoint.new(0, first), NumberSequenceKeypoint.new(1, first) }
	else
		keypoints = { NumberSequenceKeypoint.new(0, first), NumberSequenceKeypoint.new(1, second) }
	end
	return setmetatable({ Keypoints = keypoints }, NumberSequence)
end
Types.NumberSequence = NumberSequence

local ColorSequenceKeypoint = { __type = "ColorSequenceKeypoint" }
ColorSequenceKeypoint.__index = ColorSequenceKeypoint
function ColorSequenceKeypoint.new(time, value)
	return setmetatable({ Time = time, Value = value }, ColorSequenceKeypoint)
end
Types.ColorSequenceKeypoint = ColorSequenceKeypoint

local ColorSequence = { __type = "ColorSequence" }
ColorSequence.__index = ColorSequence
function ColorSequence.new(first, second)
	local keypoints
	if type(first) == "table" then
		keypoints = first
	else
		keypoints = { ColorSequenceKeypoint.new(0, first), ColorSequenceKeypoint.new(1, second or first) }
	end
	return setmetatable({ Keypoints = keypoints }, ColorSequence)
end
Types.ColorSequence = ColorSequence

-- Enum ------------------------------------------------------------------------

-- Listing items explicitly makes a misspelt enum fail a test instead of a live server.
local ENUM_ITEMS = {
	ActuatorRelativeTo = "Attachment0 Attachment1 World",
	CameraType = "Custom Fixed Scriptable",
	Font = "Gotham GothamBold GothamBlack FredokaOne SourceSans",
	KeyCode = "W A S D E F R Up Down Left Right LeftShift RightShift Space LeftControl RightControl",
	Material = "Plastic SmoothPlastic Neon Rubber Grass Asphalt Wood Metal Glass Concrete Snow Sand Fabric",
	NormalId = "Front Back Left Right Top Bottom",
	PartType = "Ball Block Cylinder Wedge",
	ProductPurchaseDecision = "PurchaseGranted PurchaseDenied NotProcessedYet",
	SurfaceGuiSizingMode = "FixedSize PixelsPerStud",
	SurfaceType = "Smooth Studs",
	TextXAlignment = "Left Center Right",
	TextYAlignment = "Top Center Bottom",
	UserInputType = "Touch MouseButton1 MouseButton2 MouseMovement Keyboard",
	VelocityConstraintMode = "Line Plane Vector",
	ZIndexBehavior = "Global Sibling",
}

Types.Enum = setmetatable({}, {
	__index = function(_, name)
		error("Enum." .. tostring(name) .. " is not in the mock (tools/testing/RobloxTypes.luau)", 2)
	end,
})
for enumName, items in pairs(ENUM_ITEMS) do
	local enum = setmetatable({}, {
		__index = function(_, item)
			error(string.format("Enum.%s.%s is not in the mock", enumName, tostring(item)), 2)
		end,
	})
	for item in string.gmatch(items, "%S+") do
		rawset(enum, item, setmetatable({ Name = item }, { __type = "Enum." .. enumName }))
	end
	rawset(Types.Enum, enumName, enum)
end

-- Like Roblox's typeof, for the mock types. Enum items report "Enum.<Name>".
function Types.typeOf(value)
	local metatable = getmetatable(value)
	if type(metatable) == "table" and metatable.__type then
		return metatable.__type
	end
	return type(value)
end

return Types
