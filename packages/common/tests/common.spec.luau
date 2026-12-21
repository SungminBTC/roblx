return function(t)
	local expect = t.expect
	local MathUtil = t.require("ReplicatedStorage", "Common", "MathUtil")
	local TimeFormat = t.require("ReplicatedStorage", "Common", "TimeFormat")

	t.test("wrapAngle keeps angles in [-pi, pi)", function()
		expect.near(MathUtil.wrapAngle(3 * math.pi / 2), -math.pi / 2)
		expect.near(MathUtil.wrapAngle(-3 * math.pi / 2), math.pi / 2)
		expect.near(MathUtil.wrapAngle(0.5), 0.5)
	end)

	t.test("approach never overshoots", function()
		expect.equal(MathUtil.approach(0, 10, 3), 3)
		expect.equal(MathUtil.approach(0, -10, 3), -3)
		expect.equal(MathUtil.approach(9, 10, 3), 10)
	end)

	t.test("clock formats and rounds race times", function()
		expect.equal(TimeFormat.clock(0), "0:00.00")
		expect.equal(TimeFormat.clock(75.256), "1:15.26")
		expect.equal(TimeFormat.clock(59.999), "1:00.00")
	end)

	t.test("clock shows a placeholder for missing times", function()
		expect.equal(TimeFormat.clock(nil), TimeFormat.EMPTY)
		expect.equal(TimeFormat.clock(math.huge), TimeFormat.EMPTY)
		expect.equal(TimeFormat.clock(0 / 0), TimeFormat.EMPTY)
	end)
end
