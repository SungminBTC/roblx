--[[
	RaceService
	Server-side race rules: assigns karts, validates gates in order, keeps lap times
	and leaderstats, triggers boost pads and resets the grid once everyone finishes.

	RaceEvent messages to clients (kind, ...):
	  "Lap", lap, totalLaps                        to the racer
	  "LapCompleted", name, lap, totalLaps, time   to everyone
	  "Finish", name, totalTime                    to everyone
	  "Reset" / "RaceReset"                        to everyone
	  "NoKart"                                     to a player waiting for a kart
]]

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local Workspace = game:GetService("Workspace")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Create = require(ReplicatedStorage:WaitForChild("Common"):WaitForChild("Create"))
local TimeFormat = require(ReplicatedStorage:WaitForChild("Common"):WaitForChild("TimeFormat"))
local Config = require(Shared:WaitForChild("Config"))
local GateMath = require(Shared:WaitForChild("GateMath"))
local LapTracker = require(Shared:WaitForChild("LapTracker"))
local Kart = require(script.Parent:WaitForChild("Kart"))

local Remotes = ReplicatedStorage:WaitForChild("Remotes")
local BoostPadEvent = Remotes:WaitForChild("BoostPad")
local KartResetEvent = Remotes:WaitForChild("KartReset")
local RaceEvent = Remotes:WaitForChild("RaceEvent")
local ResetKartEvent = Remotes:WaitForChild("ResetKart")

local RESET_COOLDOWN = 1.0
local RESEAT_INTERVAL = 0.6
local CHECKPOINT_RESPAWN_OFFSET = 7 -- studs before the gate

local RaceService = {}

local gates = {} -- [gateIndex] = GateMath gate
local checkpointCount = 0
local pads = {}
local karts = {}
local racers = {} -- [Player] = racer state
local gridResetPending = false

local function readTrack(track)
	for _, part in ipairs(track:WaitForChild("Checkpoints"):GetChildren()) do
		local index = part:GetAttribute("GateIndex")
		gates[index] = GateMath.fromCFrame(part.CFrame, part:GetAttribute("HalfWidth"))
		checkpointCount = math.max(checkpointCount, index)
	end
	for _, part in ipairs(track:WaitForChild("BoostPads"):GetChildren()) do
		if part:GetAttribute("IsBoostPad") then
			table.insert(pads, { cframe = part.CFrame, halfX = part.Size.X * 0.5, halfZ = part.Size.Z * 0.5 })
		end
	end
end

local function readKarts(folder)
	for _, model in ipairs(folder:GetChildren()) do
		local kart = Kart.new(model)
		if kart then
			table.insert(karts, kart)
		end
	end
	table.sort(karts, function(a, b)
		return a.model.Name < b.model.Name
	end)
end

-- Racer state ----------------------------------------------------------------

-- The HUD reads race progress from these replicated attributes.
local function publishRaceStart(player)
	player:SetAttribute("Lap", 1)
	player:SetAttribute("LapStartTime", 0)
	player:SetAttribute("Finished", false)
	player:SetAttribute("FinalTime", 0)
end

local function addRacer(player)
	local stats = Create("Folder", nil, { Name = "leaderstats" })
	local racer = {
		kart = nil,
		progress = LapTracker.new(),
		laps = Create("IntValue", stats, { Name = "Laps", Value = 0 }),
		best = Create("StringValue", stats, { Name = "BestTime", Value = TimeFormat.EMPTY }),
		previousPosition = nil,
		padReadyAt = 0,
		resetReadyAt = 0,
		reseatAt = 0,
	}
	stats.Parent = player
	racers[player] = racer
	publishRaceStart(player)
	return racer
end

local function resetProgress(player, racer)
	LapTracker.reset(racer.progress)
	racer.previousPosition = nil
	racer.laps.Value = 0
	publishRaceStart(player)
end

-- Kart assignment ------------------------------------------------------------

local function claimKart(player, racer, kart)
	racer.kart = kart
	kart:setDriver(player)
end

local function assignKart(player)
	local racer = racers[player]
	if racer == nil or player.Character == nil then
		return
	end
	if racer.kart == nil then
		for _, kart in ipairs(karts) do
			if kart.driver == nil then
				claimKart(player, racer, kart)
				break
			end
		end
	end
	local kart = racer.kart
	if kart == nil then
		RaceEvent:FireClient(player, "NoKart")
		return
	end
	if not racer.progress.started then
		kart:teleport(kart.grid)
	end
	kart:seatDriver()
	racer.previousPosition = kart.chassis.Position
end

local function onCharacterAdded(player, character)
	character:WaitForChild("Humanoid")
	task.wait(0.15) -- let the character finish loading before seating it
	if player.Character == character then
		assignKart(player)
	end
end

-- Race flow ------------------------------------------------------------------

local function resetGrid()
	for player, racer in pairs(racers) do
		if racer.kart then
			racer.kart:teleport(racer.kart.grid)
			resetProgress(player, racer)
			KartResetEvent:FireClient(player, true)
		end
	end
	RaceEvent:FireAllClients("RaceReset")
end

local function checkEveryoneFinished()
	if gridResetPending then
		return
	end
	local started, finished = 0, 0
	for _, racer in pairs(racers) do
		if racer.kart and racer.progress.started then
			started += 1
			if racer.progress.finished then
				finished += 1
			end
		end
	end
	if started == 0 or finished < started then
		return
	end
	gridResetPending = true
	RaceEvent:FireAllClients("Reset")
	task.delay(Config.FINISH_RESET_DELAY, function()
		gridResetPending = false
		resetGrid()
	end)
end

local function onGateCrossed(player, racer, gateIndex)
	local now = Workspace:GetServerTimeNow()
	local progress = racer.progress
	local event = LapTracker.cross(progress, gateIndex, now, Config.TOTAL_LAPS, checkpointCount)
	if event == nil or event.kind == LapTracker.Event.Checkpoint then
		return
	end

	racer.laps.Value = progress.lapsDone
	if event.isBest then
		racer.best.Value = TimeFormat.clock(event.lapTime)
	end

	if event.kind == LapTracker.Event.Finish then
		player:SetAttribute("Finished", true)
		player:SetAttribute("FinalTime", event.totalTime)
		player:SetAttribute("Lap", Config.TOTAL_LAPS)
		RaceEvent:FireAllClients("Finish", player.DisplayName, event.totalTime)
		checkEveryoneFinished()
		return
	end

	local lap = progress.lapsDone + 1
	player:SetAttribute("Lap", lap)
	player:SetAttribute("LapStartTime", now)
	RaceEvent:FireClient(player, "Lap", lap, Config.TOTAL_LAPS)
	if event.kind == LapTracker.Event.Lap then
		RaceEvent:FireAllClients(
			"LapCompleted",
			player.DisplayName,
			progress.lapsDone,
			Config.TOTAL_LAPS,
			event.lapTime
		)
	end
end

local function updateRacer(player, racer, clock)
	local position = racer.kart.chassis.Position
	local previous = racer.previousPosition
	racer.previousPosition = position
	if previous == nil then
		return
	end

	local nextGate = racer.progress.nextGate
	if gates[nextGate] and GateMath.crossed(gates[nextGate], previous, position) then
		onGateCrossed(player, racer, nextGate)
	end

	if racer.progress.finished or clock < racer.padReadyAt then
		return
	end
	for _, pad in ipairs(pads) do
		if GateMath.insidePad(pad, position) then
			racer.padReadyAt = clock + Config.PAD_COOLDOWN
			BoostPadEvent:FireClient(player, Config.PAD_POWER, Config.PAD_TIME)
			break
		end
	end
end

local function updateKart(kart, clock)
	local occupant = kart.seat.Occupant
	local driver = kart.driver
	if driver == nil then
		-- Someone climbed into a free kart on their own
		local player = occupant and Players:GetPlayerFromCharacter(occupant.Parent)
		local racer = player and racers[player]
		if racer and racer.kart == nil then
			claimKart(player, racer, kart)
			racer.previousPosition = kart.chassis.Position
		end
		return
	end

	local racer = racers[driver]
	if occupant then
		updateRacer(driver, racer, clock)
	elseif clock >= racer.reseatAt then
		-- Put drivers back in after a jump or respawn
		racer.reseatAt = clock + RESEAT_INTERVAL
		local character = driver.Character
		local humanoid = character and character:FindFirstChildOfClass("Humanoid")
		if humanoid and not humanoid.Sit and kart:seatDriver() then
			racer.previousPosition = kart.chassis.Position
		end
	end
end

-- Player requests ------------------------------------------------------------

local function onResetRequested(player)
	local racer = racers[player]
	local clock = os.clock()
	if racer == nil or racer.kart == nil or clock < racer.resetReadyAt then
		return
	end
	racer.resetReadyAt = clock + RESET_COOLDOWN

	local kart = racer.kart
	local target = kart.grid
	local gate = racer.progress.started and gates[racer.progress.lastGate]
	if gate then
		local position = gate.position - gate.forward * CHECKPOINT_RESPAWN_OFFSET
		position = Vector3.new(position.X, kart.grid.Position.Y + 0.1, position.Z)
		target = CFrame.lookAt(position, position + gate.forward)
	end
	kart:teleport(target)
	racer.previousPosition = target.Position
	KartResetEvent:FireClient(player, false)
end

local function onPlayerAdded(player)
	if racers[player] then
		return
	end
	addRacer(player)
	player.CharacterAdded:Connect(function(character)
		onCharacterAdded(player, character)
	end)
	if player.Character then
		task.spawn(onCharacterAdded, player, player.Character)
	end
end

local function onPlayerRemoving(player)
	local racer = racers[player]
	racers[player] = nil
	if racer == nil or racer.kart == nil then
		return
	end
	racer.kart:setDriver(nil)
	racer.kart:teleport(racer.kart.grid)

	-- Hand the free kart to a player who was waiting for one
	for waiting, waitingRacer in pairs(racers) do
		if waitingRacer.kart == nil then
			assignKart(waiting)
			break
		end
	end
	checkEveryoneFinished()
end

function RaceService.start(track, kartFolder)
	readTrack(track)
	readKarts(kartFolder)

	ResetKartEvent.OnServerEvent:Connect(onResetRequested)
	Players.PlayerAdded:Connect(onPlayerAdded)
	Players.PlayerRemoving:Connect(onPlayerRemoving)
	for _, player in ipairs(Players:GetPlayers()) do
		onPlayerAdded(player)
	end

	RunService.Heartbeat:Connect(function()
		local clock = os.clock()
		for _, kart in ipairs(karts) do
			updateKart(kart, clock)
		end
	end)
end

return RaceService
