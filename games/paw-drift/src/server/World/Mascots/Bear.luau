--[[
	Bear
	Honey-brown bear with a coral check muffler, racing goggles and a checkered flag.
	Coordinates are in mascot space: front is -Z, up is +Y, before scaling.
]]

local Palette = require(script.Parent.Parent:WaitForChild("Palette"))

local C = Palette.mascot
local Shape = Enum.PartType
local NEON = Enum.Material.Neon

return function(part)
	part("FootL", { 1.0, 0.7, 1.15 }, -0.68, 0.35, -0.5, C.caramel, { shape = Shape.Ball })
	part("FootR", { 1.0, 0.7, 1.15 }, 0.68, 0.35, -0.5, C.caramel, { shape = Shape.Ball })
	part("Body", { 2.5, 2.25, 2.15 }, 0, 1.45, 0.1, C.honey, { shape = Shape.Ball })
	part("BellyPatch", { 1.5, 1.5, 0.55 }, 0, 1.35, -0.92, C.cream, { shape = Shape.Ball })
	part("ArmL", { 0.8, 1.2, 0.8 }, -1.32, 1.45, -0.1, C.honey, { shape = Shape.Ball })
	part("ArmR", { 0.8, 1.25, 0.8 }, 1.48, 1.95, -0.15, C.honey, { rz = -18, shape = Shape.Ball, anim = "sway", phase = 0.5, sway = 0.7 })

	-- Mini checkered flag
	part("FlagPole", { 0.14, 2.3, 0.14 }, 1.95, 2.75, -0.2, C.caramelDark, { rz = -6, anim = "bob", phase = 1.1, amp = 1.5 })
	part("FlagCloth", { 1.2, 0.85, 0.1 }, 2.56, 3.45, -0.2, C.white, { anim = "bob", phase = 1.1, amp = 1.5 })
	part("FlagCheck1", { 0.56, 0.38, 0.14 }, 2.26, 3.66, -0.2, C.black, { anim = "bob", phase = 1.1, amp = 1.5 })
	part("FlagCheck2", { 0.56, 0.38, 0.14 }, 2.86, 3.24, -0.2, C.black, { anim = "bob", phase = 1.1, amp = 1.5 })

	-- Coral check muffler: neck wrap, checks and hanging end
	part("Muffler", { 2.35, 0.66, 2.0 }, 0, 2.72, 0.05, C.coral)
	part("MufflerCheck1", { 0.55, 0.5, 0.14 }, -0.5, 2.72, -0.99, C.cream)
	part("MufflerCheck2", { 0.55, 0.5, 0.14 }, 0.45, 2.72, -0.99, C.cream)
	part("MufflerEnd", { 0.8, 1.2, 0.28 }, 0.65, 2.15, -1.0, C.cream, { anim = "sway", phase = 0.7, sway = 0.7 })
	part("MufflerEndCheck1", { 0.36, 0.36, 0.14 }, 0.65, 2.42, -1.16, C.coral, { anim = "sway", phase = 0.7, sway = 0.7 })
	part("MufflerEndCheck2", { 0.36, 0.36, 0.14 }, 0.65, 1.98, -1.16, C.coral, { anim = "sway", phase = 0.7, sway = 0.7 })

	-- Head group: round face, round ears and racing goggles
	part("Head", { 2.85, 2.45, 2.45 }, 0, 4.15, 0, C.honey, { shape = Shape.Ball, anim = "bob" })
	part("EarL", { 0.5, 1.25, 1.25 }, -1.02, 5.3, 0.05, C.caramel, { ry = 90, shape = Shape.Cylinder, anim = "bob" })
	part("EarR", { 0.5, 1.25, 1.25 }, 1.02, 5.3, 0.05, C.caramel, { ry = 90, shape = Shape.Cylinder, anim = "bob" })
	part("EarInnerL", { 0.24, 0.72, 0.72 }, -1.02, 5.26, -0.24, C.cream, { ry = 90, shape = Shape.Cylinder, anim = "bob" })
	part("EarInnerR", { 0.24, 0.72, 0.72 }, 1.02, 5.26, -0.24, C.cream, { ry = 90, shape = Shape.Cylinder, anim = "bob" })
	part("GoggleStrap", { 2.45, 0.4, 0.35 }, 0, 4.98, -0.93, C.caramelDark, { anim = "bob" })
	part("GoggleFrameL", { 0.28, 0.95, 0.95 }, -0.55, 4.98, -1.08, C.caramelDark, { ry = 90, shape = Shape.Cylinder, anim = "bob" })
	part("GoggleFrameR", { 0.28, 0.95, 0.95 }, 0.55, 4.98, -1.08, C.caramelDark, { ry = 90, shape = Shape.Cylinder, anim = "bob" })
	part("GoggleLensL", { 0.18, 0.7, 0.7 }, -0.55, 4.98, -1.18, C.skyPale, { ry = 90, shape = Shape.Cylinder, material = NEON, anim = "bob" })
	part("GoggleLensR", { 0.18, 0.7, 0.7 }, 0.55, 4.98, -1.18, C.skyPale, { ry = 90, shape = Shape.Cylinder, material = NEON, anim = "bob" })
	part("GoggleGlintL", { 0.16, 0.16, 0.08 }, -0.68, 5.12, -1.28, C.shine, { shape = Shape.Ball, material = NEON, anim = "bob" })
	part("GoggleGlintR", { 0.16, 0.16, 0.08 }, 0.42, 5.12, -1.28, C.shine, { shape = Shape.Ball, material = NEON, anim = "bob" })
	part("EyeL", { 0.42, 0.52, 0.3 }, -0.6, 4.2, -1.08, C.eye, { shape = Shape.Ball, anim = "bob" })
	part("EyeR", { 0.42, 0.52, 0.3 }, 0.6, 4.2, -1.08, C.eye, { shape = Shape.Ball, anim = "bob" })
	part("EyeShineL", { 0.17, 0.19, 0.12 }, -0.52, 4.31, -1.2, C.shine, { shape = Shape.Ball, material = NEON, anim = "bob" })
	part("EyeShineR", { 0.17, 0.19, 0.12 }, 0.68, 4.31, -1.2, C.shine, { shape = Shape.Ball, material = NEON, anim = "bob" })
	part("EyeGlintL", { 0.09, 0.09, 0.09 }, -0.66, 4.1, -1.2, C.skyPale, { shape = Shape.Ball, material = NEON, anim = "bob" })
	part("EyeGlintR", { 0.09, 0.09, 0.09 }, 0.54, 4.1, -1.2, C.skyPale, { shape = Shape.Ball, material = NEON, anim = "bob" })
	part("Muzzle", { 1.25, 0.95, 0.8 }, 0, 3.72, -1.02, C.cream, { shape = Shape.Ball, anim = "bob" })
	part("Nose", { 0.42, 0.3, 0.3 }, 0, 3.95, -1.42, C.caramelDark, { shape = Shape.Ball, anim = "bob" })
	part("BlushL", { 0.42, 0.24, 0.12 }, -0.95, 3.85, -0.95, C.coralPale, { shape = Shape.Ball, anim = "bob" })
	part("BlushR", { 0.42, 0.24, 0.12 }, 0.95, 3.85, -0.95, C.coralPale, { shape = Shape.Ball, anim = "bob" })
	part("Tail", { 0.7, 0.7, 0.7 }, 0, 1.1, 1.28, C.honey, { shape = Shape.Ball, anim = "sway", phase = 0.4 })
end
