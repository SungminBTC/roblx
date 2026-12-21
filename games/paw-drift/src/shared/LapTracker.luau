--[[
	LapTracker
	Lap progress for one racer. Gate 0 is the start/finish line and gates 1..N are
	checkpoints. Only the next expected gate counts, so laps cannot be skipped.
	Pure: the server supplies the clock.
]]

local LapTracker = {}

LapTracker.Event = {
	Start = "Start",
	Checkpoint = "Checkpoint",
	Lap = "Lap",
	Finish = "Finish",
}

function LapTracker.new()
	local state = { bestLap = math.huge }
	LapTracker.reset(state)
	return state
end

-- Clears race progress. The session's best lap is kept.
function LapTracker.reset(state)
	state.nextGate = 0
	state.lastGate = nil
	state.started = false
	state.finished = false
	state.lapsDone = 0
	state.lapStart = 0
	state.raceStart = 0
end

--[[
	Records that the racer crossed `gate` at time `now`.
	Returns nil when the crossing does not count, otherwise an event table:
	  { kind = "Start" } | { kind = "Checkpoint", gate }
	  { kind = "Lap", lapTime, isBest } | { kind = "Finish", lapTime, isBest, totalTime }
]]
function LapTracker.cross(state, gate, now, totalLaps, checkpointCount)
	if state.finished or gate ~= state.nextGate then
		return nil
	end
	state.lastGate = gate

	if gate ~= 0 then
		state.nextGate = gate >= checkpointCount and 0 or gate + 1
		return { kind = LapTracker.Event.Checkpoint, gate = gate }
	end

	state.nextGate = checkpointCount > 0 and 1 or 0
	if not state.started then
		state.started = true
		state.lapsDone = 0
		state.lapStart = now
		state.raceStart = now
		return { kind = LapTracker.Event.Start }
	end

	local lapTime = math.max(0, now - state.lapStart)
	local isBest = lapTime < state.bestLap
	if isBest then
		state.bestLap = lapTime
	end
	state.lapsDone += 1
	state.lapStart = now
	if state.lapsDone >= totalLaps then
		state.finished = true
		return {
			kind = LapTracker.Event.Finish,
			lapTime = lapTime,
			isBest = isBest,
			totalTime = math.max(0, now - state.raceStart),
		}
	end
	return { kind = LapTracker.Event.Lap, lapTime = lapTime, isBest = isBest }
end

return LapTracker
