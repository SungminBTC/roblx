--[[
	Cat
	Cream cat with a mint belly, star hairpin, blue scarf and chubby striped tail.
	Coordinates are in mascot space: front is -Z, up is +Y, before scaling.
]]

local Palette = require(script.Parent.Parent:WaitForChild("Palette"))

local C = Palette.mascot
local Shape = Enum.PartType
local NEON = Enum.Material.Neon

return function(part)
	part("FootL", { 0.9, 0.65, 1.1 }, -0.62, 0.32, -0.5, C.cream, { shape = Shape.Ball })
	part("FootR", { 0.9, 0.65, 1.1 }, 0.62, 0.32, -0.5, C.cream, { shape = Shape.Ball })
	part("Body", { 2.35, 2.1, 2.0 }, 0, 1.35, 0.1, C.cream, { shape = Shape.Ball })
	part("BellyPatch", { 1.45, 1.45, 0.55 }, 0, 1.25, -0.85, C.mintPale, { shape = Shape.Ball })
	part("ArmL", { 0.72, 1.15, 0.72 }, -1.22, 1.35, -0.1, C.cream, { shape = Shape.Ball })
	part("ArmR", { 0.75, 1.3, 0.75 }, 1.32, 2.05, -0.12, C.cream, { shape = Shape.Ball, anim = "sway", phase = 0.5, sway = 0.8 })
	part("PawR", { 0.62, 0.62, 0.62 }, 1.62, 2.68, -0.12, C.mint, { shape = Shape.Ball, anim = "sway", phase = 0.5, sway = 0.8 })

	-- Chubby striped tail
	part("Tail1", { 0.95, 0.95, 0.95 }, 0.55, 1.05, 1.15, C.cream, { shape = Shape.Ball, anim = "sway", phase = 0.3, sway = 0.55 })
	part("Tail2", { 0.9, 0.9, 0.9 }, 0.95, 1.7, 1.4, C.mint, { shape = Shape.Ball, anim = "sway", phase = 0.3, sway = 0.55 })
	part("Tail3", { 0.85, 0.85, 0.85 }, 1.15, 2.35, 1.45, C.cream, { shape = Shape.Ball, anim = "sway", phase = 0.3, sway = 0.55 })
	part("TailTip", { 0.6, 0.6, 0.6 }, 1.08, 2.86, 1.35, C.mintPale, { shape = Shape.Ball, anim = "sway", phase = 0.3, sway = 0.55 })

	-- Scarf: neck wrap and hanging end
	part("ScarfBand", { 2.25, 0.62, 1.9 }, 0, 2.62, 0.05, C.sky)
	part("ScarfEnd", { 0.62, 1.15, 0.3 }, 0.72, 2.18, -0.95, C.mintPale, { rz = -10, anim = "sway", phase = 0.7, sway = 0.7 })
	part("ScarfFringe", { 0.62, 0.2, 0.32 }, 0.83, 1.62, -0.95, C.sky, { rz = -10, anim = "sway", phase = 0.7, sway = 0.7 })

	-- Head group: every part bobs in phase, so seams never open
	part("Head", { 2.6, 2.2, 2.3 }, 0, 3.95, 0.0, C.cream, { shape = Shape.Ball, anim = "bob" })
	part("EarL", { 0.95, 1.05, 0.55 }, -0.88, 5.12, 0.05, C.cream, { rz = 14, anim = "bob" })
	part("EarR", { 0.95, 1.05, 0.55 }, 0.88, 5.12, 0.05, C.cream, { rz = -14, anim = "bob" })
	part("EarInnerL", { 0.5, 0.62, 0.22 }, -0.86, 5.03, -0.22, C.pink, { rz = 14, anim = "bob" })
	part("EarInnerR", { 0.5, 0.62, 0.22 }, 0.86, 5.03, -0.22, C.pink, { rz = -14, anim = "bob" })

	-- Star hairpin: two bars crossed at 45 degrees
	part("StarPinA", { 0.75, 0.2, 0.16 }, -0.82, 4.58, -0.8, C.sky, { rz = 45, material = NEON, anim = "bob" })
	part("StarPinB", { 0.75, 0.2, 0.16 }, -0.82, 4.58, -0.8, C.sky, { rz = -45, material = NEON, anim = "bob" })

	-- Eyes: dark pupil, highlight and a small glint
	part("EyeL", { 0.5, 0.66, 0.32 }, -0.56, 4.02, -1.02, C.eye, { shape = Shape.Ball, anim = "bob" })
	part("EyeR", { 0.5, 0.66, 0.32 }, 0.56, 4.02, -1.02, C.eye, { shape = Shape.Ball, anim = "bob" })
	part("EyeShineL", { 0.2, 0.22, 0.12 }, -0.47, 4.16, -1.16, C.shine, { shape = Shape.Ball, material = NEON, anim = "bob" })
	part("EyeShineR", { 0.2, 0.22, 0.12 }, 0.65, 4.16, -1.16, C.shine, { shape = Shape.Ball, material = NEON, anim = "bob" })
	part("EyeGlintL", { 0.1, 0.1, 0.1 }, -0.63, 3.86, -1.16, C.skyPale, { shape = Shape.Ball, material = NEON, anim = "bob" })
	part("EyeGlintR", { 0.1, 0.1, 0.1 }, 0.49, 3.86, -1.16, C.skyPale, { shape = Shape.Ball, material = NEON, anim = "bob" })
	part("Nose", { 0.26, 0.2, 0.2 }, 0, 3.8, -1.17, C.pink, { shape = Shape.Ball, anim = "bob" })
	part("BlushL", { 0.42, 0.24, 0.12 }, -0.88, 3.72, -0.9, C.pink, { shape = Shape.Ball, anim = "bob" })
	part("BlushR", { 0.42, 0.24, 0.12 }, 0.88, 3.72, -0.9, C.pink, { shape = Shape.Ball, anim = "bob" })
end
