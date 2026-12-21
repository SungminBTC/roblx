--[[
	TrackLayout
	Data that describes the circuit: centreline, road profile, gates, boost pads,
	starting grid and mascot placement. Distances are in studs. Arc values are
	measured along the centreline from the start line, in the racing direction.
]]

local TrackLayout = {}

TrackLayout.ROAD_WIDTH = 34
TrackLayout.ROAD_THICKNESS = 1.2
TrackLayout.CURB_WIDTH = 3.5
TrackLayout.CURB_STEP = 2 -- centreline samples per curb block
TrackLayout.WALL_THICKNESS = 2.0
TrackLayout.WALL_HEIGHT = 3.6
TrackLayout.SAMPLES_PER_SEGMENT = 16

-- Closed Catmull-Rom control points as { x, z }, in racing order.
-- stylua: ignore
TrackLayout.CONTROL_POINTS = {
	{ 240, 0 }, { 312, 26 }, { 348, 100 }, { 350, 170 }, { 322, 238 }, { 250, 270 },
	{ 180, 271 }, { 118, 242 }, { 48, 218 }, { -22, 221 }, { -88, 246 }, { -150, 269 },
	{ -250, 270 }, { -322, 238 }, { -350, 170 }, { -348, 100 }, { -312, 26 }, { -240, 0 },
	{ -80, 0 }, { 80, 0 },
}

-- Index in this list minus one is the gate index; gate 0 is the start/finish line.
TrackLayout.GATES = {
	{ name = "StartFinish", fraction = 0.0 },
	{ name = "Checkpoint1", fraction = 0.2489 },
	{ name = "Checkpoint2", fraction = 0.6015 },
	{ name = "Checkpoint3", fraction = 0.7511 },
	{ name = "Checkpoint4", fraction = 0.9037 },
}
TrackLayout.GATE_HALF_WIDTH = TrackLayout.ROAD_WIDTH * 0.5 + TrackLayout.CURB_WIDTH - 1.0

-- Negative arcs count back from the start line.
TrackLayout.BOOST_PADS = {
	{ name = "BoostPad1", arc = 95 },
	{ name = "BoostPad2", arc = -120 },
}

-- Karts line up behind the start line facing +X. One entry is one player slot, so keep
-- the experience's maximum player count equal to the number of karts.
TrackLayout.KART_HEIGHT = 1.3
TrackLayout.KARTS = {
	{ name = "Kart_Blue", color = "blueKart", x = -10, z = -7 },
	{ name = "Kart_Red", color = "redKart", x = -19, z = 7 },
}

TrackLayout.GROUND = { size = { 900, 2, 560 }, position = { 0, -1.5, 135 } }
TrackLayout.GROUND_TOP = -0.5

-- lateral: offset from the centreline; positive is the infield, negative the outside.
-- Mascot photo spots: outside the barrier on corners and straights, with one
-- infield spot before the start line. Keep lateral >= 32 for scaled pedestals.
TrackLayout.MASCOTS = {
	{ name = "Mascot_Cat_StartLeft", kind = "Cat", arc = -26, lateral = -32.5, scale = 1.34 },
	{ name = "Mascot_Bear_StartRight", kind = "Bear", arc = -14, lateral = 31, scale = 1.30 },
	{ name = "Mascot_Chihuahua_StartDuo", kind = "Chihuahua", arc = -38, lateral = -32.5, scale = 1.44 },
	{ name = "Mascot_Bear_BoostPad1", kind = "Bear", arc = 95, lateral = -32, scale = 1.24 },
	{ name = "Mascot_Cat_Sweeper1", kind = "Cat", arc = 355, lateral = -32.5, scale = 1.24 },
	{ name = "Mascot_Bear_Checkpoint1", kind = "Bear", arc = 446, lateral = -32, scale = 1.24 },
	{ name = "Mascot_Chihuahua_TopRightCurve", kind = "Chihuahua", arc = 532, lateral = -32.5, scale = 1.42 },
	{ name = "Mascot_Cat_Checkpoint2", kind = "Cat", arc = 1067, lateral = -32.5, scale = 1.26 },
	{ name = "Mascot_Bear_LeftCurve", kind = "Bear", arc = 1242, lateral = -32, scale = 1.24 },
	{ name = "Mascot_Chihuahua_Checkpoint3", kind = "Chihuahua", arc = 1336, lateral = -32.5, scale = 1.40 },
	{ name = "Mascot_Cat_Checkpoint4", kind = "Cat", arc = 1600, lateral = -32, scale = 1.26 },
	{ name = "Mascot_Chihuahua_BoostPad2", kind = "Chihuahua", arc = 1654, lateral = -32.5, scale = 1.44 },
}

return TrackLayout
