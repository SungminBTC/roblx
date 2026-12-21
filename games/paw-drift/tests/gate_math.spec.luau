return function(t)
	local expect = t.expect
	local GateMath = t.require("ReplicatedStorage", "Shared", "GateMath")
	local gate = GateMath.fromCFrame(CFrame.lookAt(Vector3.new(0, 5, 0), Vector3.new(1, 5, 0)), 10)

	local function crossed(x1, z1, x2, z2)
		return GateMath.crossed(gate, Vector3.new(x1, 0, z1), Vector3.new(x2, 0, z2))
	end

	t.test("counts forward crossings at any speed", function()
		expect.equal(crossed(-1, 0, 1, 0), true)
		expect.equal(crossed(-500, 0, 500, 0), true)
	end)

	t.test("ignores reversing, stopping short and passing outside", function()
		expect.equal(crossed(1, 0, -1, 0), false)
		expect.equal(crossed(-3, 0, -1, 0), false)
		expect.equal(crossed(-1, 11, 1, 11), false)
	end)

	t.test("checks the width at the crossing point", function()
		expect.equal(crossed(-1, 0, 1, 18), true)
		expect.equal(crossed(-1, 0, 1, 22), false)
	end)

	t.test("insidePad ignores height", function()
		local pad = { cframe = CFrame.new(0, 0, 0), halfX = 2, halfZ = 1 }
		expect.equal(GateMath.insidePad(pad, Vector3.new(1.9, 5, 0.9)), true)
		expect.equal(GateMath.insidePad(pad, Vector3.new(0, 0, 1.1)), false)
	end)
end
