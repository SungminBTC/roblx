return function(t)
	local expect = t.expect
	local Config = t.require("ReplicatedStorage", "Shared", "Config")
	local DriveModel = t.require("ReplicatedStorage", "Shared", "DriveModel")
	local Event = DriveModel.Event
	local DT = 1 / 60

	-- Steps the model with constant input and returns the events it emitted.
	local function run(state, seconds, input)
		local events = {}
		for _ = 1, math.floor(seconds / DT + 0.5) do
			DriveModel.step(
				state,
				{
					throttle = input.throttle or 0,
					steer = input.steer or 0,
					drift = input.drift == true,
					useN2O = input.useN2O == true,
				},
				DT,
				Config,
				function(event)
					table.insert(events, event)
				end
			)
		end
		return events
	end

	local function atFullSpeed()
		local state = DriveModel.new(0)
		run(state, 3, { throttle = 1 })
		return state
	end

	t.test("accelerates to top speed and no further", function()
		expect.near(atFullSpeed().speed, Config.MAX_SPEED)
	end)

	t.test("brakes to a stop, then reverses", function()
		local state = atFullSpeed()
		run(state, 4, { throttle = -1 })
		expect.near(state.speed, -Config.REVERSE_SPEED)
	end)

	t.test("coasts to a stop without throttle", function()
		local state = atFullSpeed()
		run(state, 4, {})
		expect.equal(state.speed, 0)
	end)

	t.test("cannot steer while stationary", function()
		local state = DriveModel.new(1)
		run(state, 1, { steer = 1 })
		expect.equal(state.theta, 1)
	end)

	t.test("drift needs both steering and speed", function()
		local slow = DriveModel.new(0)
		run(slow, DT, { drift = true, steer = 1 })
		expect.equal(slow.drifting, false)
		local straight = atFullSpeed()
		run(straight, DT, { throttle = 1, drift = true })
		expect.equal(straight.drifting, false)
	end)

	t.test("drift points the body into the turn, up to DRIFT_SLIP", function()
		local state = atFullSpeed()
		run(state, 1, { throttle = 1, drift = true, steer = 1 })
		expect.equal(state.drifting, true)
		expect.near(state.slip, Config.DRIFT_SLIP)
	end)

	t.test("releasing early gives no boost", function()
		local state = atFullSpeed()
		run(state, 0.4, { throttle = 1, drift = true, steer = 1 })
		expect.equal(#run(state, DT, { throttle = 1 }), 0)
		expect.equal(state.boostTimer, 0)
		expect.equal(state.n2o, 0)
	end)

	t.test("a short drift gives a blue mini-turbo and one N2O slot", function()
		local state = atFullSpeed()
		run(state, 1, { throttle = 1, drift = true, steer = 1 })
		local events = run(state, DT, { throttle = 1 })
		expect.equal(events[1], Event.BlueTurbo)
		expect.equal(state.n2o, Config.N2O_PER_DRIFT)
		run(state, 0.5, { throttle = 1 })
		expect.near(state.speed, Config.MAX_SPEED * Config.BOOST_POWER)
	end)

	t.test("a long drift gives an orange mini-turbo", function()
		local state = atFullSpeed()
		run(state, 2, { throttle = 1, drift = true, steer = -1 })
		expect.equal(run(state, DT, { throttle = 1 })[1], Event.OrangeTurbo)
	end)

	t.test("N2O slots are capped, and using one spends it", function()
		local state = atFullSpeed()
		for _ = 1, Config.N2O_MAX + 1 do
			run(state, 1, { throttle = 1, drift = true, steer = 1 })
			run(state, 2, { throttle = 1 })
		end
		expect.equal(state.n2o, Config.N2O_MAX)
		expect.equal(run(state, DT, { throttle = 1, useN2O = true })[1], Event.N2O)
		expect.equal(state.n2o, Config.N2O_MAX - 1)
	end)

	t.test("N2O does nothing when empty or after finishing", function()
		local empty = atFullSpeed()
		expect.equal(#run(empty, DT, { useN2O = true }), 0)
		empty.n2o = 1
		empty.finished = true
		expect.equal(#run(empty, DT, { useN2O = true }), 0)
		expect.equal(empty.n2o, 1)
	end)

	t.test("overlapping boosts keep the best power and time", function()
		local state = DriveModel.new(0)
		DriveModel.applyBoost(state, 1.5, 1)
		DriveModel.applyBoost(state, 1.2, 2)
		expect.equal(state.boostPower, 1.5)
		expect.equal(state.boostTimer, 2)
	end)

	t.test("hitting a wall drops the speed", function()
		local state = atFullSpeed()
		DriveModel.absorbImpact(state, 5, 10, Config)
		expect.equal(state.speed, 15)
	end)

	t.test("reset keeps N2O unless told to clear it", function()
		local state = atFullSpeed()
		state.n2o = 2
		DriveModel.reset(state, 1, false)
		expect.equal(state.speed, 0)
		expect.equal(state.theta, 1)
		expect.equal(state.n2o, 2)
		DriveModel.reset(state, 1, true)
		expect.equal(state.n2o, 0)
	end)
end
