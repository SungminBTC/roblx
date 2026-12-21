--[[
	RobloxWorld
	An in-memory DataModel that can run a game's server and client scripts together.
	It covers instances, signals, attributes, remotes, the task scheduler and just
	enough physics to drive velocity-controlled karts. There are no collisions.

	Property names and value types are checked against CLASSES, so typos fail tests.
]]

local RobloxTypes = ...

local Vector3, CFrame, Vector2 = RobloxTypes.Vector3, RobloxTypes.CFrame, RobloxTypes.Vector2
local Enum, Color3, UDim, UDim2 = RobloxTypes.Enum, RobloxTypes.Color3, RobloxTypes.UDim, RobloxTypes.UDim2
local typeOf = RobloxTypes.typeOf

local ANY = {} -- property that may be nil or hold any value, such as an Instance

local WHITE = Color3.fromRGB(255, 255, 255)
local ORIGIN = CFrame.new(0, 0, 0)

-- [class] = { superclass, { property = default } }
local CLASSES = {
	Instance = { nil, { Name = "Instance" } },
	Folder = { "Instance", {} },
	Model = { "Instance", { PrimaryPart = ANY } },
	Attachment = { "Instance", { Position = Vector3.zero } },
	WeldConstraint = { "Instance", { Part0 = ANY, Part1 = ANY } },
	IntValue = { "Instance", { Value = 0 } },
	StringValue = { "Instance", { Value = "" } },
	LuaSourceContainer = { "Instance", { path = "", source = "" } },
	Script = { "LuaSourceContainer", {} },
	LocalScript = { "LuaSourceContainer", {} },
	ModuleScript = { "LuaSourceContainer", {} },
	Camera = {
		"Instance",
		{
			CFrame = ORIGIN,
			FieldOfView = 70,
			CameraType = Enum.CameraType.Custom,
			ViewportSize = Vector2.new(1280, 720),
		},
	},
	Humanoid = { "Instance", { Health = 100, Sit = false, SeatPart = ANY, WalkSpeed = 16 } },

	BasePart = {
		"Instance",
		{
			Anchored = false,
			CanCollide = true,
			CanTouch = true,
			CastShadow = true,
			Massless = false,
			Size = Vector3.new(4, 1, 2),
			CFrame = ORIGIN,
			Color = WHITE,
			Material = Enum.Material.Plastic,
			Transparency = 0,
			TopSurface = Enum.SurfaceType.Smooth,
			BottomSurface = Enum.SurfaceType.Smooth,
			CustomPhysicalProperties = ANY,
			AssemblyLinearVelocity = Vector3.zero,
			AssemblyAngularVelocity = Vector3.zero,
		},
	},
	Part = { "BasePart", { Shape = Enum.PartType.Block } },
	SpawnLocation = { "Part", { Neutral = false, Duration = 10 } },
	VehicleSeat = {
		"BasePart",
		{ MaxSpeed = 25, Torque = 10, TurnSpeed = 1, Occupant = ANY, HeadsUpDisplay = true },
	},

	ProximityPrompt = {
		"Instance",
		{
			ActionText = "Interact",
			ObjectText = "",
			HoldDuration = 0,
			MaxActivationDistance = 10,
			RequiresLineOfSight = true,
			KeyboardKeyCode = Enum.KeyCode.E,
			Enabled = true,
		},
	},
	BillboardGui = {
		"LayerCollector",
		{
			Size = UDim2.new(0, 200, 0, 50),
			StudsOffset = Vector3.zero,
			AlwaysOnTop = false,
			MaxDistance = ANY,
			Adornee = ANY,
		},
	},
	ParticleEmitter = {
		"Instance",
		{
			Enabled = ANY,
			Rate = ANY,
			Lifetime = ANY,
			Speed = ANY,
			SpreadAngle = ANY,
			Acceleration = ANY,
			Size = ANY,
			Transparency = ANY,
			Color = ANY,
			LightEmission = ANY,
			LightInfluence = ANY,
			EmissionDirection = ANY,
			Rotation = ANY,
			RotSpeed = ANY,
			Squash = ANY,
		},
	},
	Trail = {
		"Instance",
		{
			Enabled = ANY,
			Attachment0 = ANY,
			Attachment1 = ANY,
			Lifetime = ANY,
			MinLength = ANY,
			FaceCamera = ANY,
			Color = ANY,
			Transparency = ANY,
			WidthScale = ANY,
			LightEmission = ANY,
		},
	},
	PointLight = {
		"Instance",
		{ Brightness = 1, Range = 8, Color = WHITE, Enabled = true, Shadows = false },
	},

	LinearVelocity = {
		"Instance",
		{
			Attachment0 = ANY,
			VelocityConstraintMode = Enum.VelocityConstraintMode.Vector,
			RelativeTo = Enum.ActuatorRelativeTo.World,
			ForceLimitsEnabled = true,
			ReactionForceEnabled = false,
			VectorVelocity = Vector3.zero,
		},
	},
	AngularVelocity = {
		"Instance",
		{
			Attachment0 = ANY,
			RelativeTo = Enum.ActuatorRelativeTo.World,
			AngularVelocity = Vector3.zero,
			MaxTorque = 0,
			ReactionTorqueEnabled = false,
		},
	},

	LayerCollector = {
		"Instance",
		{ Enabled = true, ResetOnSpawn = true, ZIndexBehavior = Enum.ZIndexBehavior.Global },
	},
	ScreenGui = { "LayerCollector", { IgnoreGuiInset = false, DisplayOrder = 0 } },
	SurfaceGui = {
		"LayerCollector",
		{
			Face = Enum.NormalId.Front,
			SizingMode = Enum.SurfaceGuiSizingMode.FixedSize,
			CanvasSize = Vector2.new(800, 600),
			LightInfluence = 1,
			Brightness = 1,
		},
	},
	GuiObject = {
		"Instance",
		{
			AnchorPoint = Vector2.new(0, 0),
			Position = UDim2.new(0, 0, 0, 0),
			Size = UDim2.new(0, 0, 0, 0),
			BackgroundColor3 = WHITE,
			BackgroundTransparency = 0,
			BorderSizePixel = 1,
			Visible = true,
			Rotation = 0,
			ZIndex = 1,
		},
	},
	Frame = { "GuiObject", {} },
	TextLabel = {
		"GuiObject",
		{
			Text = "Label",
			Font = Enum.Font.SourceSans,
			TextSize = 14,
			TextScaled = false,
			TextColor3 = WHITE,
			TextTransparency = 0,
			TextStrokeColor3 = WHITE,
			TextStrokeTransparency = 1,
			TextXAlignment = Enum.TextXAlignment.Center,
			TextYAlignment = Enum.TextYAlignment.Center,
			TextWrapped = false,
		},
	},
	TextButton = { "TextLabel", { AutoButtonColor = true } },
	UICorner = { "Instance", { CornerRadius = UDim.new(0, 8) } },
	UIStroke = { "Instance", { Color = WHITE, Transparency = 0, Thickness = 1 } },

	Atmosphere = {
		"Instance",
		{ Density = 0, Offset = 0, Color = WHITE, Decay = WHITE, Glare = 0, Haze = 0 },
	},
	BloomEffect = { "Instance", { Intensity = 0, Size = 0, Threshold = 0 } },
	SunRaysEffect = { "Instance", { Intensity = 0, Spread = 0 } },
	ColorCorrectionEffect = {
		"Instance",
		{ Brightness = 0, Contrast = 0, Saturation = 0, TintColor = WHITE },
	},

	Player = { "Instance", { UserId = 0, DisplayName = "", Character = ANY } },
	PlayerGui = { "Instance", {} },
	RemoteEvent = { "Instance", {} },

	DataModel = { "Instance", {} },
	Workspace = { "Instance", { CurrentCamera = ANY, StreamingEnabled = true } },
	Players = { "Instance", { LocalPlayer = ANY } },
	ReplicatedStorage = { "Instance", {} },
	ServerScriptService = { "Instance", {} },
	StarterPlayer = { "Instance", {} },
	StarterPlayerScripts = { "Instance", {} },
	RunService = { "Instance", {} },
	LocalizationService = { "Instance", { RobloxLocaleId = "en-us" } },
	UserInputService = { "Instance", { TouchEnabled = false } },
	Lighting = {
		"Instance",
		{
			ClockTime = 14,
			GeographicLatitude = 0,
			Brightness = 1,
			Ambient = WHITE,
			OutdoorAmbient = WHITE,
			GlobalShadows = false,
			EnvironmentDiffuseScale = 0,
			EnvironmentSpecularScale = 0,
			ShadowSoftness = 0,
			ExposureCompensation = 0,
		},
	},
	Clouds = { "Instance", { Cover = 0, Density = 0, Color = WHITE, Enabled = false } },
	ServerStorage = { "Instance", {} },
	GuiService = { "Instance", {} },
	MarketplaceService = { "Instance", { ProcessReceipt = ANY } },
}

-- stylua: ignore
local SIGNALS = {
	"Activated", "AncestryChanged", "ChildAdded", "DescendantAdded", "CharacterAdded", "CharacterRemoving", "Heartbeat",
	"InputBegan", "InputChanged", "InputEnded", "OnClientEvent", "OnServerEvent", "PlayerAdded",
	"PlayerRemoving", "RenderStepped", "Seated", "Triggered",
}
local IS_SIGNAL = {}
for _, name in ipairs(SIGNALS) do
	IS_SIGNAL[name] = true
end

-- stylua: ignore
local SERVICES = {
	"Workspace", "Players", "ReplicatedStorage", "ServerScriptService", "StarterPlayer", "RunService",
	"LocalizationService", "UserInputService", "Lighting", "ServerStorage", "GuiService", "MarketplaceService",
}

-- Resolves a class's inherited defaults once.
local resolved = {}
local function defaultsOf(className)
	if resolved[className] then
		return resolved[className]
	end
	local class = CLASSES[className]
	if class == nil then
		error("Class " .. tostring(className) .. " is not in the mock (tools/testing/RobloxWorld.luau)", 0)
	end
	local all = {}
	if class[1] then
		for key, value in pairs(defaultsOf(class[1])) do
			all[key] = value
		end
	end
	for key, value in pairs(class[2]) do
		all[key] = value
	end
	resolved[className] = all
	return all
end

local RobloxWorld = {}
RobloxWorld.__index = RobloxWorld

-- host: { load = function(source, name, env) -> function }
function RobloxWorld.new(host, globals)
	local world = setmetatable({
		host = host,
		time = 0,
		sleeping = {},
		sent = {}, -- every remote message: { remote, target, args }
		modules = {},
		keys = {}, -- [KeyCode] = true while held
		output = {},
		monetization = { passPrompts = {}, productPrompts = {}, owned = {} },
		guiInset = Vector2.new(0, 36),
	}, RobloxWorld)

	-- Scheduler ----------------------------------------------------------------

	local function resume(thread, ...)
		local ok, message = coroutine.resume(thread, ...)
		if not ok then
			error(message, 0)
		end
	end
	local function spawn(callback, ...)
		local thread = coroutine.create(callback)
		resume(thread, ...)
		return thread
	end
	local function sleep(delay, thread, args)
		table.insert(world.sleeping, { at = world.time + delay, thread = thread, args = args or {} })
	end
	local task = {
		spawn = spawn,
		defer = function(callback, ...)
			sleep(0, coroutine.create(callback), { ... })
		end,
		delay = function(delay, callback, ...)
			sleep(delay, coroutine.create(callback), { ... })
		end,
		wait = function(delay)
			sleep(delay or 0, coroutine.running())
			coroutine.yield()
			return delay or 0
		end,
	}
	world.resume = resume

	-- Signals -----------------------------------------------------------------

	local function newSignal()
		local signal = { handlers = {} }
		function signal:Connect(callback)
			local connection = { Connected = true }
			function connection:Disconnect()
				self.Connected = false
			end
			table.insert(self.handlers, { callback = callback, connection = connection })
			return connection
		end
		function signal:Fire(...)
			local snapshot = {}
			for i, handler in ipairs(self.handlers) do
				snapshot[i] = handler
			end
			for _, handler in ipairs(snapshot) do
				if handler.connection.Connected then
					spawn(handler.callback, ...)
				end
			end
		end
		return signal
	end

	-- Instances ---------------------------------------------------------------

	local InstanceMeta = { __type = "Instance" }
	local methods = {}
	local data = setmetatable({}, { __mode = "k" }) -- private state per instance

	local function isA(className, target)
		while className do
			if className == target then
				return true
			end
			className = CLASSES[className][1]
		end
		return false
	end

	local function newInstance(className)
		local self = setmetatable({}, InstanceMeta)
		data[self] = {
			className = className,
			defaults = defaultsOf(className),
			values = { Name = className },
			attributes = {},
			children = {},
			signals = {},
		}
		return self
	end

	local function signalOf(self, name)
		local signals = data[self].signals
		if signals[name] == nil then
			signals[name] = newSignal()
		end
		return signals[name]
	end

	local function setParent(self, parent)
		local state = data[self]
		if state.destroyed and parent then
			error("The Parent property of a destroyed instance is locked", 3)
		end
		local previous = state.parent
		if previous == parent then
			return
		end
		if previous then
			local siblings = data[previous].children
			for i, child in ipairs(siblings) do
				if child == self then
					table.remove(siblings, i)
					break
				end
			end
		end
		state.parent = parent
		if parent then
			table.insert(data[parent].children, self)
			signalOf(parent, "ChildAdded"):Fire(self)
			local ancestor = parent
			while ancestor do
				if data[ancestor].signals.DescendantAdded then
					data[ancestor].signals.DescendantAdded:Fire(self)
				end
				ancestor = data[ancestor].parent
			end
		end
	end

	-- Absolute rectangle of a GuiObject inside a full-screen ScreenGui.
	local function absolute(self)
		if not isA(data[self].className, "GuiObject") then
			local viewport = world.camera.ViewportSize
			return 0, 0, viewport.X, viewport.Y
		end
		local x, y, w, h = absolute(self.Parent)
		local position, size, anchor = self.Position, self.Size, self.AnchorPoint
		local width = size.X.Scale * w + size.X.Offset
		local height = size.Y.Scale * h + size.Y.Offset
		return x + position.X.Scale * w + position.X.Offset - anchor.X * width,
			y + position.Y.Scale * h + position.Y.Offset - anchor.Y * height,
			width,
			height
	end

	InstanceMeta.__index = function(self, key)
		local state = data[self]
		if methods[key] then
			return methods[key]
		elseif key == "Parent" then
			return state.parent
		elseif key == "ClassName" then
			return state.className
		elseif IS_SIGNAL[key] then
			return signalOf(self, key)
		elseif key == "Position" and isA(state.className, "BasePart") then
			return self.CFrame.Position
		elseif key == "AbsolutePosition" then
			local x, y = absolute(self)
			return Vector2.new(x, y)
		elseif key == "AbsoluteSize" then
			local _, _, w, h = absolute(self)
			return Vector2.new(w, h)
		end
		if state.values[key] ~= nil then
			return state.values[key]
		end
		local default = state.defaults[key]
		if default == ANY then
			return nil
		elseif default ~= nil then
			return default
		end
		for _, child in ipairs(state.children) do
			if child.Name == key then
				return child
			end
		end
		error(string.format("%s is not a valid member of %s", tostring(key), state.className), 2)
	end

	InstanceMeta.__newindex = function(self, key, value)
		if key == "Parent" then
			setParent(self, value)
			return
		end
		local state = data[self]
		local default = state.defaults[key]
		if default == nil then
			error(string.format("%s is not a valid property of %s", tostring(key), state.className), 2)
		elseif default ~= ANY and typeOf(value) ~= typeOf(default) then
			local detail = string.format("%s, got %s", typeOf(default), typeOf(value))
			error(string.format("%s.%s expects %s", state.className, key, detail), 2)
		end
		state.values[key] = value
	end
	InstanceMeta.__tostring = function(self)
		return self.Name
	end

	function methods:IsA(className)
		return isA(data[self].className, className)
	end
	function methods:GetChildren()
		local copy = {}
		for i, child in ipairs(data[self].children) do
			copy[i] = child
		end
		return copy
	end
	function methods:GetDescendants()
		local out = {}
		local function visit(instance)
			for _, child in ipairs(data[instance].children) do
				table.insert(out, child)
				visit(child)
			end
		end
		visit(self)
		return out
	end
	function methods:FindFirstChild(name)
		for _, child in ipairs(data[self].children) do
			if child.Name == name then
				return child
			end
		end
		return nil
	end
	function methods:FindFirstChildOfClass(className)
		for _, child in ipairs(data[self].children) do
			if data[child].className == className then
				return child
			end
		end
		return nil
	end
	function methods:WaitForChild(name)
		return self:FindFirstChild(name)
			or error(string.format("Infinite yield: %s has no child %s", self.Name, tostring(name)), 2)
	end
	function methods:SetAttribute(name, value)
		data[self].attributes[name] = value
	end
	function methods:GetAttribute(name)
		return data[self].attributes[name]
	end
	function methods:Destroy()
		for _, child in ipairs(self:GetChildren()) do
			child:Destroy()
		end
		setParent(self, nil)
		data[self].destroyed = true
	end
	function methods:Clone()
		local state = data[self]
		local copy = newInstance(state.className)
		for key, value in pairs(state.values) do
			data[copy].values[key] = value
		end
		for key, value in pairs(state.attributes) do
			data[copy].attributes[key] = value
		end
		for _, child in ipairs(state.children) do
			local childCopy = child:Clone()
			childCopy.Parent = copy
		end
		return copy
	end

	-- Models and parts
	function methods:PivotTo(cframe)
		local pivot = self.PrimaryPart
		local delta = cframe * pivot.CFrame:Inverse()
		for _, part in ipairs(self:GetDescendants()) do
			if part:IsA("BasePart") then
				part.CFrame = (delta * part.CFrame):Orthonormalize()
			end
		end
	end
	function methods:SetNetworkOwner(player)
		self:SetAttribute("MockNetworkOwner", player)
	end
	function methods:Sit(humanoid)
		self.Occupant = humanoid
		humanoid.SeatPart = self
		humanoid.Sit = true
		signalOf(humanoid, "Seated"):Fire(true, self)
	end

	-- Remotes
	local function record(remote, target, args)
		table.insert(world.sent, { remote = remote.Name, target = target, args = args })
	end
	function methods:FireServer(...)
		record(self, "server", { ... })
		signalOf(self, "OnServerEvent"):Fire(world.players.LocalPlayer, ...)
	end
	function methods:FireClient(player, ...)
		record(self, player, { ... })
		if player == world.players.LocalPlayer then
			signalOf(self, "OnClientEvent"):Fire(...)
		end
	end
	function methods:FireAllClients(...)
		record(self, "all", { ... })
		signalOf(self, "OnClientEvent"):Fire(...)
	end

	-- Services
	function methods:GetService(name)
		return self:WaitForChild(name)
	end
	function methods:GetServerTimeNow()
		return 1700000000 + world.time
	end
	function methods:GetPlayers()
		local out = {}
		for _, child in ipairs(self:GetChildren()) do
			if child:IsA("Player") then
				table.insert(out, child)
			end
		end
		return out
	end
	function methods:GetPlayerFromCharacter(character)
		for _, player in ipairs(self:GetPlayers()) do
			if player.Character == character then
				return player
			end
		end
		return nil
	end
	function methods:IsKeyDown(key)
		return world.keys[key] == true
	end
	function methods:GetGuiInset()
		return world.guiInset, Vector2.new(0, 0)
	end
	function methods:PromptGamePassPurchase(player, id)
		table.insert(world.monetization.passPrompts, { player = player, id = id })
	end
	function methods:PromptProductPurchase(player, id)
		table.insert(world.monetization.productPrompts, { player = player, id = id })
	end
	function methods:UserOwnsGamePassAsync(_userId, id)
		return world.monetization.owned[tostring(id)] == true
	end

	-- DataModel ---------------------------------------------------------------

	local game = newInstance("DataModel")
	for _, name in ipairs(SERVICES) do
		newInstance(name).Parent = game
	end
	newInstance("StarterPlayerScripts").Parent = game:GetService("StarterPlayer")
	world.game = game
	world.workspace = game:GetService("Workspace")
	world.players = game:GetService("Players")
	world.camera = newInstance("Camera")
	world.camera.Parent = world.workspace
	world.workspace.CurrentCamera = world.camera

	-- Script environment --------------------------------------------------------

	local base = {}
	for key, value in pairs(globals) do
		base[key] = value
	end
	base.game = game
	base.workspace = world.workspace
	base.task = task
	base.os = {
		clock = function()
			return world.time
		end,
	}
	base.print = function(...)
		table.insert(world.output, table.concat({ ... }, " "))
	end
	base.Instance = { new = newInstance }
	for _, name in ipairs({
		"Vector2",
		"Vector3",
		"CFrame",
		"UDim",
		"UDim2",
		"Color3",
		"PhysicalProperties",
		"NumberRange",
		"NumberSequence",
		"NumberSequenceKeypoint",
		"ColorSequence",
		"ColorSequenceKeypoint",
		"Enum",
	}) do
		base[name] = RobloxTypes[name]
	end
	base.require = function(module)
		return world:require(module)
	end
	world.base = base
	return world
end

function RobloxWorld:_load(container)
	local env = {}
	for key, value in pairs(self.base) do
		env[key] = value
	end
	env.script = container
	return self.host.load(container.source, container.path, env)
end

function RobloxWorld:require(module)
	if self.modules[module] == nil then
		self.modules[module] = { value = self:_load(module)() }
		assert(self.modules[module].value ~= nil, module.path .. " did not return a value")
	end
	return self.modules[module].value
end

-- Runs every Script (or LocalScript) under `root`.
function RobloxWorld:runScripts(root, className)
	for _, instance in ipairs(root:GetDescendants()) do
		if instance.ClassName == className then
			self.resume(coroutine.create(self:_load(instance)))
		end
	end
end

function RobloxWorld:startServer()
	self:runScripts(self.game:GetService("ServerScriptService"), "Script")
end

function RobloxWorld:startClient()
	self:runScripts(self.game:GetService("StarterPlayer"), "LocalScript")
end

-- Adds a player with a character. The first `isLocal` player owns the client scripts.
function RobloxWorld:addPlayer(name, isLocal)
	local new = self.base.Instance.new
	local player = new("Player")
	player.Name = name
	player.DisplayName = name
	-- User ids are never reused, even after a player leaves.
	self.userIdCounter = (self.userIdCounter or 0) + 1
	player.UserId = self.userIdCounter
	new("PlayerGui").Parent = player

	local character = new("Model")
	character.Name = name
	local root = new("Part")
	root.Name = "HumanoidRootPart"
	root.Parent = character
	new("Humanoid").Parent = character
	character.PrimaryPart = root

	if isLocal then
		self.players.LocalPlayer = player
	end
	player.Parent = self.players
	self.players.PlayerAdded:Fire(player)
	character.Parent = self.workspace
	player.Character = character
	player.CharacterAdded:Fire(character)
	return player
end

function RobloxWorld:removePlayer(player)
	local humanoid = player.Character:FindFirstChildOfClass("Humanoid")
	if humanoid.SeatPart then
		humanoid.SeatPart.Occupant = nil
	end
	self.players.PlayerRemoving:Fire(player)
	player.Character:Destroy()
	player.Parent = nil
end

-- Moves occupied karts exactly as their velocity constraints command.
function RobloxWorld:_stepKarts(dt)
	local karts = self.workspace:FindFirstChild("Karts")
	for _, model in ipairs(karts and karts:GetChildren() or {}) do
		if model.Seat.Occupant then
			local chassis = model.Chassis
			local velocity = chassis.LinearVelocity.VectorVelocity
			velocity = Vector3.new(velocity.X, 0, velocity.Z)
			chassis.AssemblyLinearVelocity = velocity
			local yaw = CFrame.Angles(0, chassis.AngularVelocity.AngularVelocity.Y * dt, 0)
			local position = chassis.Position + velocity * dt
			model:PivotTo(CFrame.new(position) * yaw * (CFrame.new(-chassis.Position) * chassis.CFrame))
		end
	end
end

function RobloxWorld:step(dt)
	local runService = self.game:GetService("RunService")
	runService.RenderStepped:Fire(dt)
	self:_stepKarts(dt)
	self.time += dt
	local due, later = {}, {}
	for _, entry in ipairs(self.sleeping) do
		table.insert(entry.at <= self.time and due or later, entry)
	end
	self.sleeping = later
	for _, entry in ipairs(due) do
		self.resume(entry.thread, table.unpack(entry.args))
	end
	runService.Heartbeat:Fire(dt)
end

function RobloxWorld:run(seconds, dt)
	dt = dt or 1 / 60
	for _ = 1, math.ceil(seconds / dt) do
		self:step(dt)
	end
end

-- Messages sent on a remote so far, optionally only those whose first argument is `kind`.
function RobloxWorld:messages(remote, kind)
	local out = {}
	for _, message in ipairs(self.sent) do
		if message.remote == remote and (kind == nil or message.args[1] == kind) then
			table.insert(out, message)
		end
	end
	return out
end

return RobloxWorld
