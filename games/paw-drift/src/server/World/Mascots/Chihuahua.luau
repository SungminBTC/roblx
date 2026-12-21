--[[
	Chihuahua
	Tiny chihuahua with oversized ears, big eyes, a mint collar and a mini flag.
	Coordinates are in mascot space: front is -Z, up is +Y, before scaling.
]]

local Palette = require(script.Parent.Parent:WaitForChild("Palette"))

local C = Palette.mascot
local Shape = Enum.PartType
local NEON = Enum.Material.Neon

return function(part)
	part("FootL", { 0.62, 0.45, 0.75 }, -0.42, 0.23, -0.35, C.fawn, { shape = Shape.Ball })
	part("FootR", { 0.62, 0.45, 0.75 }, 0.42, 0.23, -0.35, C.fawn, { shape = Shape.Ball })
	part("Body", { 1.55, 1.45, 1.35 }, 0, 1.05, 0.05, C.fawn, { shape = Shape.Ball })
	part("ChestPatch", { 0.85, 0.85, 0.4 }, 0, 1.0, -0.55, C.cream, { shape = Shape.Ball })
	part("Collar", { 1.62, 0.34, 1.45 }, 0, 1.85, 0.03, C.mint)
	part("CollarTag", { 0.24, 0.24, 0.14 }, 0, 1.76, -0.73, C.gold, { shape = Shape.Ball, material = NEON })
	part("ArmL", { 0.5, 0.8, 0.5 }, -0.85, 1.1, -0.05, C.fawn, { shape = Shape.Ball })
	part("ArmR", { 0.5, 0.85, 0.5 }, 0.9, 1.5, -0.08, C.fawn, { rz = -20, shape = Shape.Ball, anim = "sway", phase = 0.5, sway = 0.8 })

	-- Mini checkered flag
	part("FlagPole", { 0.1, 1.5, 0.1 }, 1.22, 2.15, -0.1, C.caramelDark, { rz = -6, anim = "bob", phase = 1.1, amp = 1.6 })
	part("FlagCloth", { 0.85, 0.6, 0.08 }, 1.68, 2.68, -0.1, C.white, { anim = "bob", phase = 1.1, amp = 1.6 })
	part("FlagCheck1", { 0.42, 0.3, 0.1 }, 1.47, 2.83, -0.1, C.black, { anim = "bob", phase = 1.1, amp = 1.6 })
	part("FlagCheck2", { 0.42, 0.3, 0.1 }, 1.89, 2.53, -0.1, C.black, { anim = "bob", phase = 1.1, amp = 1.6 })
	part("Tail", { 0.22, 0.9, 0.22 }, 0, 1.38, 0.8, C.fawnDark, { rx = 15, anim = "sway", phase = 0.4, sway = 1.2 })

	-- Head group: round forehead and very large perky ears
	part("Head", { 2.15, 1.9, 1.95 }, 0, 2.95, 0, C.fawn, { shape = Shape.Ball, anim = "bob" })
	part("EarL", { 0.72, 1.85, 0.42 }, -0.62, 4.45, 0.08, C.fawn, { rz = 16, anim = "bob" })
	part("EarR", { 0.72, 1.85, 0.42 }, 0.62, 4.45, 0.08, C.fawn, { rz = -16, anim = "bob" })
	part("EarInnerL", { 0.4, 1.2, 0.2 }, -0.6, 4.42, -0.16, C.pink, { rz = 16, anim = "bob" })
	part("EarInnerR", { 0.4, 1.2, 0.2 }, 0.6, 4.42, -0.16, C.pink, { rz = -16, anim = "bob" })
	part("Muzzle", { 0.85, 0.62, 0.62 }, 0, 2.68, -0.95, C.cream, { shape = Shape.Ball, anim = "bob" })
	part("Nose", { 0.24, 0.19, 0.2 }, 0, 2.78, -1.24, C.black, { shape = Shape.Ball, anim = "bob" })
	part("EyeL", { 0.62, 0.74, 0.34 }, -0.52, 3.05, -0.88, C.eye, { shape = Shape.Ball, anim = "bob" })
	part("EyeR", { 0.62, 0.74, 0.34 }, 0.52, 3.05, -0.88, C.eye, { shape = Shape.Ball, anim = "bob" })
	part("EyeShineL", { 0.24, 0.26, 0.14 }, -0.42, 3.2, -1.03, C.shine, { shape = Shape.Ball, material = NEON, anim = "bob" })
	part("EyeShineR", { 0.24, 0.26, 0.14 }, 0.62, 3.2, -1.03, C.shine, { shape = Shape.Ball, material = NEON, anim = "bob" })
	part("EyeGlintL", { 0.12, 0.12, 0.1 }, -0.6, 2.92, -1.03, C.skyPale, { shape = Shape.Ball, material = NEON, anim = "bob" })
	part("EyeGlintR", { 0.12, 0.12, 0.1 }, 0.44, 2.92, -1.03, C.skyPale, { shape = Shape.Ball, material = NEON, anim = "bob" })
	part("BlushL", { 0.34, 0.2, 0.1 }, -0.78, 2.8, -0.7, C.pink, { shape = Shape.Ball, anim = "bob" })
	part("BlushR", { 0.34, 0.2, 0.1 }, 0.78, 2.8, -0.7, C.pink, { shape = Shape.Ball, anim = "bob" })
end
