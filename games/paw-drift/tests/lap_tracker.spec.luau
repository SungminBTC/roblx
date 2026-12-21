return function(t)
	local expect = t.expect
	local LapTracker = t.require("ReplicatedStorage", "Shared", "LapTracker")
	local Event = LapTracker.Event
	local LAPS, CHECKPOINTS = 2, 4

	local function cross(state, gate, now)
		return LapTracker.cross(state, gate, now, LAPS, CHECKPOINTS)
	end

	-- Drives one lap ending at time `finish` and returns the final event.
	local function lap(state, finish)
		for gate = 1, CHECKPOINTS do
			cross(state, gate, finish - 1)
		end
		return cross(state, 0, finish)
	end

	t.test("the first line crossing starts the timer", function()
		local state = LapTracker.new()
		expect.equal(cross(state, 0, 10).kind, Event.Start)
		expect.equal(state.lapStart, 10)
	end)

	t.test("gates out of order are ignored", function()
		local state = LapTracker.new()
		expect.equal(cross(state, 1, 1), nil)
		cross(state, 0, 10)
		expect.equal(cross(state, 0, 11), nil, "skipping every checkpoint")
		expect.equal(cross(state, 3, 12), nil, "skipping checkpoints 1 and 2")
		expect.equal(state.lapsDone, 0)
	end)

	t.test("completes laps, then finishes with the total time", function()
		local state = LapTracker.new()
		cross(state, 0, 10)
		local first = lap(state, 40)
		expect.equal(first.kind, Event.Lap)
		expect.equal(first.lapTime, 30)
		local second = lap(state, 75)
		expect.equal(second.kind, Event.Finish)
		expect.equal(second.lapTime, 35)
		expect.equal(second.totalTime, 65)
		expect.equal(cross(state, 1, 80), nil, "crossing after the finish")
	end)

	t.test("the best lap survives a race reset", function()
		local state = LapTracker.new()
		cross(state, 0, 0)
		expect.equal(lap(state, 30).isBest, true)
		LapTracker.reset(state)
		cross(state, 0, 100)
		expect.equal(lap(state, 140).isBest, false)
		expect.equal(state.bestLap, 30)
	end)
end
