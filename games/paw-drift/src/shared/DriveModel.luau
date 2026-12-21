--[[
	DriveModel
	Arcade kart handling as a pure simulation: speed, steering, drift, mini-turbo
	and boosts. It never touches Instances, so it can be unit tested. The client's
	KartController feeds it input and applies its output to physics constraints.

	Angles are in radians. theta = 0 faces -Z and grows clockwise seen from above.
]]

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local MathUtil = require(ReplicatedStorage:WaitForChild("Common"):WaitForChild("MathUtil"))

local DriveModel = {}

DriveModel.Event = {
	BlueTurbo = "BlueTurbo",
	OrangeTurbo = "OrangeTurbo",
	N2O = "N2O",
}

function DriveModel.new(theta)
	return {
		speed = 0,
		theta = theta, -- body heading
		travelTheta = theta, -- direction of travel (heading minus slip)
		slip = 0,
		drifting = false,
		driftDir = 0, -- +1 right, -1 left
		driftCharge = 0,
		driftTier = 0, -- 0 none, 1 blue, 2 orange
		boostTimer = 0,
		boostPower = 1,
		n2o = 0,
		wallHitAt = 0,
		finished = false,
	}
end

-- Stops the kart and points it at `theta`. Stored N2O survives unless `clearN2O`.
function DriveModel.reset(state, theta, clearN2O)
	state.speed = 0
	state.theta = theta
	state.travelTheta = theta
	state.slip = 0
	state.drifting = false
	state.driftDir = 0
	state.driftCharge = 0
	state.driftTier = 0
	state.boostTimer = 0
	state.boostPower = 1
	state.wallHitAt = 0
	if clearN2O then
		state.n2o = 0
	end
end

-- Overlapping boosts keep the stronger power and the longer remaining time.
function DriveModel.applyBoost(state, power, duration)
	if state.boostTimer <= 0 or power > state.boostPower then
		state.boostPower = power
	end
	state.boostTimer = math.max(state.boostTimer, duration)
end

-- Ends a drift and pays out the mini-turbo. Returns an Event name or nil.
function DriveModel.endDrift(state, config)
	if not state.drifting then
		return nil
	end
	local tier = state.driftTier
	state.drifting = false
	state.driftDir = 0
	state.driftCharge = 0
	state.driftTier = 0
	if tier == 0 then
		return nil
	end
	state.n2o = math.min(config.N2O_MAX, state.n2o + config.N2O_PER_DRIFT)
	if tier >= 2 then
		DriveModel.applyBoost(state, config.BOOST_POWER, config.MINI_TURBO_ORANGE_TIME)
		return DriveModel.Event.OrangeTurbo
	end
	DriveModel.applyBoost(state, config.BOOST_POWER, config.MINI_TURBO_BLUE_TIME)
	return DriveModel.Event.BlueTurbo
end

local function stepSpeed(state, throttle, dt, config)
	state.boostTimer = math.max(0, state.boostTimer - dt)
	if state.boostTimer <= 0 then
		state.boostPower = 1
	end
	local boosting = state.boostTimer > 0
	local speedCap = config.MAX_SPEED * (state.drifting and config.DRIFT_SPEED_KEEP or 1)
	if boosting then
		speedCap = math.max(speedCap, config.MAX_SPEED * state.boostPower)
	end

	local event = nil
	if throttle > 0 then
		if state.speed < 0 then
			state.speed = math.min(0, state.speed + config.BRAKE * dt)
		elseif state.speed < speedCap then
			local accel = boosting and config.BOOST_ACCEL or config.ACCEL
			state.speed = math.min(speedCap, state.speed + accel * dt)
		end
	elseif throttle < 0 then
		if state.speed > 0 then
			state.speed = math.max(0, state.speed - config.BRAKE * dt)
			event = DriveModel.endDrift(state, config)
		else
			state.speed = math.max(-config.REVERSE_SPEED, state.speed - config.ACCEL * dt)
		end
	elseif state.speed > 0 and not boosting then
		state.speed = math.max(0, state.speed - config.COAST_DECEL * dt)
	elseif state.speed < 0 then
		state.speed = math.min(0, state.speed + config.COAST_DECEL * dt)
	end

	if state.speed > speedCap then
		state.speed = math.max(speedCap, state.speed - config.OVERSPEED_DECEL * dt)
	end
	return event
end

local function stepHeading(state, steer, dt, config)
	local speedAbs = math.abs(state.speed)
	local authority = math.sqrt(
		math.clamp((speedAbs - config.MIN_TURN_SPEED) / (config.FULL_TURN_SPEED - config.MIN_TURN_SPEED), 0, 1)
	)

	if state.drifting then
		-- into: +1 steers into the drift (tighter), 0 neutral, -1 steers out (wider)
		local into = math.clamp(steer * state.driftDir, -1, 1)
		local turnFactor = config.DRIFT_STEER_BASE + config.DRIFT_STEER_GAIN * into
		state.theta += state.driftDir * config.DRIFT_TURN_RATE * turnFactor * authority * dt

		local slipShare = config.DRIFT_SLIP_NEUTRAL + (1 - config.DRIFT_SLIP_NEUTRAL) * math.max(0, into)
		local slipTarget = state.driftDir * config.DRIFT_SLIP * slipShare
		state.slip = MathUtil.approach(state.slip, slipTarget, config.DRIFT_SLIP_RATE * dt)

		local steerShare = 0.55 + 0.45 * math.abs(steer)
		local speedShare = math.clamp(speedAbs / config.MAX_SPEED, 0.45, 1)
		state.driftCharge += config.DRIFT_CHARGE_RATE * steerShare * speedShare * dt
		if state.driftCharge >= config.DRIFT_CHARGE_ORANGE then
			state.driftTier = 2
		elseif state.driftCharge >= config.DRIFT_CHARGE_BLUE then
			state.driftTier = 1
		end
	else
		local steerSign = state.speed >= 0 and 1 or -1
		state.theta += steer * steerSign * config.TURN_RATE * authority * dt
		state.slip = MathUtil.approach(state.slip, 0, config.GRIP_SLIP_RECOVER * dt)
	end

	state.theta = MathUtil.wrapAngle(state.theta)
	state.travelTheta = MathUtil.wrapAngle(state.theta - state.slip)
end

--[[
	Advances the simulation by `dt` seconds.
	input: { throttle = -1..1, steer = -1..1, drift = boolean, useN2O = boolean }
	`emit(eventName)` is called for every boost triggered during the step.
	Returns the commanded yaw rate (rad/s).
]]
function DriveModel.step(state, input, dt, config, emit)
	local function report(event)
		if event ~= nil then
			emit(event)
		end
	end

	if input.useN2O and state.n2o > 0 and not state.finished then
		state.n2o -= 1
		DriveModel.applyBoost(state, config.N2O_POWER, config.N2O_TIME)
		report(DriveModel.Event.N2O)
	end

	if not state.drifting then
		if input.drift and input.steer ~= 0 and state.speed >= config.DRIFT_MIN_SPEED then
			state.drifting = true
			state.driftDir = input.steer
			state.driftCharge = 0
			state.driftTier = 0
		end
	elseif not input.drift or state.speed < config.DRIFT_MIN_SPEED * 0.55 then
		report(DriveModel.endDrift(state, config))
	end

	report(stepSpeed(state, input.throttle, dt, config))

	local thetaBefore = state.theta
	stepHeading(state, input.steer, dt, config)
	return MathUtil.wrapAngle(state.theta - thetaBefore) / math.max(dt, 1e-4)
end

-- Unit direction of travel as x, z components.
function DriveModel.direction(state)
	return math.sin(state.travelTheta), -math.cos(state.travelTheta)
end

-- When a wall holds the kart well below its intended speed, drop to the real speed.
-- Returns an Event name when the impact ends a charged drift.
function DriveModel.absorbImpact(state, actualSpeed, now, config)
	if state.speed > 14 and actualSpeed < state.speed * 0.55 and now - state.wallHitAt > 0.25 then
		state.wallHitAt = now
		state.speed = math.max(0, actualSpeed + 10)
		return DriveModel.endDrift(state, config)
	end
	return nil
end

return DriveModel
