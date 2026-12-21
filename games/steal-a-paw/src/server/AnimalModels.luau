--[[
	AnimalModels
	Builds the original cat, bear and chihuahua figures of Steal a Paw! out of
	basic Roblox parts. Every figure stands on its feet at its PrimaryPart
	("Root") and faces -Z. Higher tiers add neon auras, lights, crowns and stars.
]]

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Roster = require(Shared:WaitForChild("Roster"))

local rgb = Color3.fromRGB
local BALL = Enum.PartType.Ball
local CYLINDER = Enum.PartType.Cylinder
local NEON = Enum.Material.Neon

local EYE = rgb(36, 40, 66)
local SHINE = rgb(255, 252, 236)
local PINK = rgb(255, 150, 180)
local GOLD = rgb(255, 214, 96)
local CYAN = rgb(120, 220, 255)
local LILAC = rgb(190, 150, 255)
local SUN = rgb(255, 230, 120)

local AURA_LEVEL = {
	COMMON = 0,
	RARE = 1,
	EPIC = 2,
	LEGENDARY = 3,
	MYTHIC = 4,
	SECRET = 5,
}

local AnimalModels = {}

local function at(x, y, z, rx, ry, rz)
	return CFrame.new(x, y, z) * CFrame.Angles(rx or 0, ry or 0, rz or 0)
end

local function newPart(model, name, size, cframe, color, options)
	options = options or {}
	local part = Instance.new("Part")
	part.Name = name
	part.Anchored = true
	part.CanCollide = false
	part.CanTouch = false
	part.CastShadow = options.castShadow ~= false
	part.Massless = true
	part.Size = size
	part.CFrame = cframe
	part.Color = color
	part.Material = options.material or Enum.Material.SmoothPlastic
	part.TopSurface = Enum.SurfaceType.Smooth
	part.BottomSurface = Enum.SurfaceType.Smooth
	if options.shape then
		part.Shape = options.shape
	end
	if options.transparency then
		part.Transparency = options.transparency
	end
	part.Parent = model
	return part
end

-- Two eyes with a highlight at the given height and spacing, facing -Z.
local function addEyes(model, width, height, depth, x, y, z)
	for _, side in ipairs({ -1, 1 }) do
		local sx = side * x
		newPart(model, "Eye", Vector3.new(width, height, depth), at(sx, y, z), EYE, { shape = BALL })
		newPart(
			model,
			"EyeShine",
			Vector3.new(width * 0.4, width * 0.4, width * 0.4),
			at(sx - 0.05, y + height * 0.22, z - depth * 0.4),
			SHINE,
			{ shape = BALL, castShadow = false }
		)
	end
end

local function buildCat(model, spec)
	local body, accent, belly = spec.body, spec.accent, spec.belly
	newPart(model, "Root", Vector3.new(0.2, 0.2, 0.2), at(0, 0.1, 0), body, { transparency = 1, castShadow = false })
	newPart(model, "Body", Vector3.new(1.5, 1.4, 1.3), at(0, 0.78, 0), body, { shape = BALL })
	newPart(model, "Belly", Vector3.new(0.95, 0.8, 0.8), at(0, 0.7, -0.3), belly, { shape = BALL })
	newPart(model, "Head", Vector3.new(1.75, 1.55, 1.55), at(0, 1.9, 0), body, { shape = BALL })
	newPart(model, "EarL", Vector3.new(0.5, 0.62, 0.34), at(-0.55, 2.68, 0.02, 0, 0, 0.32), body)
	newPart(model, "EarR", Vector3.new(0.5, 0.62, 0.34), at(0.55, 2.68, 0.02, 0, 0, -0.32), body)
	newPart(model, "EarInnerL", Vector3.new(0.26, 0.36, 0.36), at(-0.52, 2.63, -0.06, 0, 0, 0.32), accent)
	newPart(model, "EarInnerR", Vector3.new(0.26, 0.36, 0.36), at(0.52, 2.63, -0.06, 0, 0, -0.32), accent)
	addEyes(model, 0.28, 0.34, 0.2, 0.46, 1.98, -0.68)
	newPart(model, "Nose", Vector3.new(0.18, 0.14, 0.16), at(0, 1.78, -0.79), PINK, { shape = BALL })
	newPart(
		model,
		"CheekL",
		Vector3.new(0.26, 0.18, 0.2),
		at(-0.66, 1.76, -0.56),
		accent,
		{ shape = BALL, castShadow = false }
	)
	newPart(
		model,
		"CheekR",
		Vector3.new(0.26, 0.18, 0.2),
		at(0.66, 1.76, -0.56),
		accent,
		{ shape = BALL, castShadow = false }
	)
	newPart(model, "Tail", Vector3.new(0.34, 1.1, 0.34), at(0.32, 1.05, 0.72, 0.55, 0, -0.25), accent)
	newPart(model, "PawL", Vector3.new(0.44, 0.3, 0.5), at(-0.42, 0.28, -0.42), body, { shape = BALL })
	newPart(model, "PawR", Vector3.new(0.44, 0.3, 0.5), at(0.42, 0.28, -0.42), body, { shape = BALL })
end

local function buildBear(model, spec)
	local body, accent, belly = spec.body, spec.accent, spec.belly
	newPart(model, "Root", Vector3.new(0.2, 0.2, 0.2), at(0, 0.1, 0), body, { transparency = 1, castShadow = false })
	newPart(model, "Body", Vector3.new(1.75, 1.55, 1.5), at(0, 0.85, 0), body, { shape = BALL })
	newPart(model, "Belly", Vector3.new(1.15, 0.95, 0.95), at(0, 0.76, -0.34), belly, { shape = BALL })
	newPart(model, "Head", Vector3.new(1.95, 1.75, 1.68), at(0, 2.05, 0), body, { shape = BALL })
	newPart(model, "EarL", Vector3.new(0.78, 0.78, 0.5), at(-0.74, 2.88, 0.06), body, { shape = BALL })
	newPart(model, "EarR", Vector3.new(0.78, 0.78, 0.5), at(0.74, 2.88, 0.06), body, { shape = BALL })
	newPart(model, "EarInnerL", Vector3.new(0.42, 0.42, 0.42), at(-0.74, 2.85, -0.12), accent, { shape = BALL })
	newPart(model, "EarInnerR", Vector3.new(0.42, 0.42, 0.42), at(0.74, 2.85, -0.12), accent, { shape = BALL })
	newPart(model, "Muzzle", Vector3.new(0.8, 0.58, 0.5), at(0, 1.85, -0.82), belly, { shape = BALL })
	newPart(model, "Nose", Vector3.new(0.24, 0.18, 0.2), at(0, 1.95, -1.06), EYE, { shape = BALL })
	addEyes(model, 0.27, 0.3, 0.2, 0.58, 2.16, -0.74)
	newPart(
		model,
		"CheekL",
		Vector3.new(0.28, 0.2, 0.2),
		at(-0.78, 1.95, -0.6),
		accent,
		{ shape = BALL, castShadow = false }
	)
	newPart(
		model,
		"CheekR",
		Vector3.new(0.28, 0.2, 0.2),
		at(0.78, 1.95, -0.6),
		accent,
		{ shape = BALL, castShadow = false }
	)
	newPart(model, "Tail", Vector3.new(0.42, 0.42, 0.42), at(0, 0.78, 0.8), body, { shape = BALL })
	newPart(model, "PawL", Vector3.new(0.52, 0.44, 0.56), at(-0.55, 0.32, -0.5), body, { shape = BALL })
	newPart(model, "PawR", Vector3.new(0.52, 0.44, 0.56), at(0.55, 0.32, -0.5), body, { shape = BALL })
end

local function buildChihuahua(model, spec)
	local body, accent, belly = spec.body, spec.accent, spec.belly
	newPart(model, "Root", Vector3.new(0.2, 0.2, 0.2), at(0, 0.1, 0), body, { transparency = 1, castShadow = false })
	newPart(model, "Body", Vector3.new(1.3, 1.2, 1.2), at(0, 0.66, 0.08), body, { shape = BALL })
	newPart(model, "Belly", Vector3.new(0.82, 0.72, 0.72), at(0, 0.62, -0.2), belly, { shape = BALL })
	newPart(model, "Head", Vector3.new(1.8, 1.65, 1.6), at(0, 1.78, -0.06), body, { shape = BALL })
	newPart(model, "EarL", Vector3.new(0.56, 1.2, 0.3), at(-0.82, 2.78, 0.02, 0, 0, 0.32), body)
	newPart(model, "EarR", Vector3.new(0.56, 1.2, 0.3), at(0.82, 2.78, 0.02, 0, 0, -0.32), body)
	newPart(model, "EarInnerL", Vector3.new(0.3, 0.72, 0.34), at(-0.78, 2.72, -0.08, 0, 0, 0.32), accent)
	newPart(model, "EarInnerR", Vector3.new(0.3, 0.72, 0.34), at(0.78, 2.72, -0.08, 0, 0, -0.32), accent)
	newPart(model, "Muzzle", Vector3.new(0.62, 0.46, 0.46), at(0, 1.56, -0.8), belly, { shape = BALL })
	newPart(model, "Nose", Vector3.new(0.2, 0.16, 0.18), at(0, 1.66, -1.0), PINK, { shape = BALL })
	addEyes(model, 0.36, 0.4, 0.22, 0.5, 1.9, -0.74)
	newPart(
		model,
		"CheekL",
		Vector3.new(0.26, 0.18, 0.2),
		at(-0.68, 1.66, -0.55),
		accent,
		{ shape = BALL, castShadow = false }
	)
	newPart(
		model,
		"CheekR",
		Vector3.new(0.26, 0.18, 0.2),
		at(0.68, 1.66, -0.55),
		accent,
		{ shape = BALL, castShadow = false }
	)
	newPart(model, "Tail", Vector3.new(0.26, 0.86, 0.26), at(0, 1.2, 0.7, 0.6, 0, 0), accent)
	newPart(model, "PawL", Vector3.new(0.36, 0.26, 0.42), at(-0.34, 0.22, -0.32), body, { shape = BALL })
	newPart(model, "PawR", Vector3.new(0.36, 0.26, 0.42), at(0.34, 0.22, -0.32), body, { shape = BALL })
end

local BUILDERS = {
	cat = buildCat,
	bear = buildBear,
	chihuahua = buildChihuahua,
}

local function flatRing(model, name, thickness, diameter, y, color, transparency)
	return newPart(
		model,
		name,
		Vector3.new(thickness, diameter, diameter),
		at(0, y, 0, 0, 0, math.pi * 0.5),
		color,
		{ shape = CYLINDER, material = NEON, transparency = transparency or 0.2, castShadow = false }
	)
end

local function addAura(model, spec)
	local level = AURA_LEVEL[spec.tier] or 0
	if level == 0 then
		return
	end
	local info = Roster.TIER_INFO[spec.tier]
	local color = info.color
	flatRing(model, "AuraRing", 0.14, 3.1, 0.08, color, 0.2)

	if level >= 2 then
		local light = Instance.new("PointLight")
		light.Name = "AuraLight"
		light.Color = color
		light.Brightness = 1.4
		light.Range = 9
		light.Enabled = true
		light.Parent = model.Root
	end

	if level >= 3 then
		flatRing(model, "CrownBand", 0.26, 1.15, 3.04, GOLD, 0)
		for i = -1, 1 do
			newPart(
				model,
				"CrownPoint",
				Vector3.new(0.24, 0.3, 0.24),
				at(i * 0.34, 3.28, 0),
				GOLD,
				{ shape = BALL, material = NEON, castShadow = false }
			)
		end
	end

	if level >= 4 then
		flatRing(model, "AuraRingCyan", 0.12, 3.45, 0.14, CYAN, 0.3)
		flatRing(model, "AuraRingSun", 0.12, 3.8, 0.2, SUN, 0.3)
		local palette = { CYAN, SUN, rgb(255, 150, 200), LILAC, rgb(160, 255, 190) }
		for i = 1, 5 do
			local angle = (i / 5) * math.pi * 2
			newPart(
				model,
				"Sparkle",
				Vector3.new(0.22, 0.22, 0.22),
				at(math.cos(angle) * 1.5, 1.9 + (i % 3) * 0.55, math.sin(angle) * 1.5),
				palette[i],
				{ shape = BALL, material = NEON, castShadow = false }
			)
		end
	end

	if level >= 5 then
		flatRing(model, "GalaxyRing", 0.16, 3.3, 0.1, rgb(110, 80, 220), 0.15)
		local palette = { CYAN, LILAC, rgb(255, 240, 180), rgb(255, 150, 220) }
		for i = 1, 7 do
			local angle = (i / 7) * math.pi * 2 + 0.3
			newPart(
				model,
				"Star",
				Vector3.new(0.3, 0.3, 0.3),
				at(math.cos(angle) * 1.7, 1.4 + (i % 4) * 0.6, math.sin(angle) * 1.7),
				palette[i % #palette + 1],
				{ shape = BALL, material = NEON, castShadow = false }
			)
		end
		local light = model.Root:FindFirstChild("AuraLight")
		if light then
			light.Brightness = 2.2
			light.Range = 12
			light.Color = rgb(140, 140, 255)
		end
	end
end

local function build(spec)
	local model = Instance.new("Model")
	model.Name = "Animal_" .. spec.id
	local builder = BUILDERS[spec.kind] or BUILDERS.cat
	builder(model, spec)
	addAura(model, spec)
	model.PrimaryPart = model:FindFirstChild("Root")
	model:SetAttribute("AnimalId", spec.id)
	model:SetAttribute("Tier", spec.tier)
	model:SetAttribute("Kind", spec.kind)
	return model
end

-- Builds a belt or display figure for a roster animal.
function AnimalModels.build(animal)
	return build(animal)
end

local RIVALS = {
	bear = {
		id = "rival_bear",
		name = "Mischief Bear",
		tier = "COMMON",
		kind = "bear",
		body = rgb(168, 128, 200),
		accent = rgb(255, 150, 120),
		belly = rgb(240, 225, 250),
		price = 0,
		income = 0,
	},
	chihuahua = {
		id = "rival_chihuahua",
		name = "Sneaky Chihuahua",
		tier = "COMMON",
		kind = "chihuahua",
		body = rgb(150, 170, 200),
		accent = rgb(255, 200, 120),
		belly = rgb(230, 240, 255),
		price = 0,
		income = 0,
	},
}

-- Builds one of the cute rival bots that visit unlocked bases in single-player.
function AnimalModels.buildRival(kind)
	return build(RIVALS[kind] or RIVALS.bear)
end

return AnimalModels
