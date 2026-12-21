--[[
	Roster
	The original animal figures of Steal a Paw!, their tiers, prices and incomes.
	Every figure is built from basic parts (see server/AnimalModels.luau), so
	nothing here depends on third-party characters or names.
	Pure: no Roblox services.
]]

local Roster = {}

-- Tier order from most common to rarest.
Roster.TIERS = { "COMMON", "RARE", "EPIC", "LEGENDARY", "MYTHIC", "SECRET" }

--[[
	Per-tier display data and spawn weights.
	  weight  base share of belt spawns (the six weights add up to 100)
	  color   main tier colour (labels, auras)
	  text    readable text colour on dark panels
	]]
Roster.TIER_INFO = {
	COMMON = {
		index = 1,
		label = "COMMON",
		weight = 58,
		color = Color3.fromRGB(214, 206, 190),
		text = Color3.fromRGB(236, 230, 218),
	},
	RARE = {
		index = 2,
		label = "RARE",
		weight = 26,
		color = Color3.fromRGB(120, 198, 255),
		text = Color3.fromRGB(158, 216, 255),
	},
	EPIC = {
		index = 3,
		label = "EPIC",
		weight = 11,
		color = Color3.fromRGB(190, 130, 255),
		text = Color3.fromRGB(214, 172, 255),
	},
	LEGENDARY = {
		index = 4,
		label = "LEGENDARY",
		weight = 3.8,
		color = Color3.fromRGB(255, 208, 72),
		text = Color3.fromRGB(255, 224, 120),
	},
	MYTHIC = {
		index = 5,
		label = "MYTHIC",
		weight = 1.0,
		color = Color3.fromRGB(255, 120, 190),
		text = Color3.fromRGB(255, 160, 214),
	},
	SECRET = {
		index = 6,
		label = "SECRET",
		weight = 0.2,
		color = Color3.fromRGB(120, 230, 255),
		text = Color3.fromRGB(150, 240, 255),
	},
}

local rgb = Color3.fromRGB

local function entry(id, name, koName, tier, price, income, kind, body, accent, belly)
	return {
		id = id,
		name = name,
		koName = koName,
		tier = tier,
		price = price,
		income = income,
		kind = kind,
		body = body,
		accent = accent,
		belly = belly,
	}
end

-- The ten original figures, in catalogue order.
Roster.ANIMALS = {
	entry(
		"cream_cat",
		"Cream Cat",
		"크림 캣",
		"COMMON",
		10,
		2,
		"cat",
		rgb(252, 238, 214),
		rgb(255, 170, 196),
		rgb(255, 250, 240)
	),
	entry(
		"honey_bear",
		"Honey Bear",
		"허니 베어",
		"COMMON",
		25,
		5,
		"bear",
		rgb(222, 160, 96),
		rgb(255, 204, 140),
		rgb(255, 232, 200)
	),
	entry(
		"mint_cat",
		"Mint Cat",
		"민트 캣",
		"RARE",
		80,
		16,
		"cat",
		rgb(156, 232, 206),
		rgb(112, 196, 170),
		rgb(230, 252, 244)
	),
	entry(
		"perky_chihuahua",
		"Perky Chihuahua",
		"발랄 치와와",
		"RARE",
		150,
		30,
		"chihuahua",
		rgb(240, 198, 142),
		rgb(206, 152, 102),
		rgb(255, 236, 208)
	),
	entry(
		"matcha_bear",
		"Matcha Bear",
		"말차 베어",
		"EPIC",
		500,
		95,
		"bear",
		rgb(146, 196, 112),
		rgb(96, 150, 80),
		rgb(230, 244, 208)
	),
	entry(
		"starlight_cat",
		"Starlight Cat",
		"별빛 캣",
		"EPIC",
		1200,
		220,
		"cat",
		rgb(96, 104, 190),
		rgb(255, 230, 140),
		rgb(210, 216, 255)
	),
	entry(
		"golden_chihuahua",
		"Golden Chihuahua",
		"황금 치와와",
		"LEGENDARY",
		4000,
		700,
		"chihuahua",
		rgb(255, 208, 72),
		rgb(255, 168, 40),
		rgb(255, 244, 196)
	),
	entry(
		"cozy_crown_bear",
		"Cozy Crown Bear",
		"왕관 곰돌이",
		"LEGENDARY",
		10000,
		1700,
		"bear",
		rgb(196, 150, 106),
		rgb(255, 210, 96),
		rgb(250, 232, 208)
	),
	entry(
		"rainbow_bear",
		"Rainbow Bear",
		"무지개 베어",
		"MYTHIC",
		35000,
		5500,
		"bear",
		rgb(255, 168, 208),
		rgb(120, 210, 255),
		rgb(255, 244, 250)
	),
	entry(
		"galaxy_chihuahua",
		"Galaxy Chihuahua",
		"은하 치와와",
		"SECRET",
		120000,
		18000,
		"chihuahua",
		rgb(58, 44, 122),
		rgb(120, 230, 255),
		rgb(190, 170, 255)
	),
}

Roster.BY_ID = {}
Roster.BY_TIER = {}
for _, animal in ipairs(Roster.ANIMALS) do
	assert(Roster.BY_ID[animal.id] == nil, "duplicate animal id " .. animal.id)
	Roster.BY_ID[animal.id] = animal
	Roster.BY_TIER[animal.tier] = Roster.BY_TIER[animal.tier] or {}
	table.insert(Roster.BY_TIER[animal.tier], animal)
end

function Roster.get(id)
	return Roster.BY_ID[id]
end

function Roster.animalsInTier(tier)
	return Roster.BY_TIER[tier] or {}
end

function Roster.tierIndex(tier)
	local info = Roster.TIER_INFO[tier]
	return info and info.index or 0
end

function Roster.isLegendaryOrAbove(animal)
	return Roster.tierIndex(animal.tier) >= Roster.TIER_INFO.LEGENDARY.index
end

function Roster.isSecret(animal)
	return animal.tier == "SECRET"
end

--[[
	Luck-adjusted spawn weights, one per tier in Roster.TIERS order.
	A tier's weight is multiplied by luck^(tier index - 1), so higher luck
	shifts spawns towards rarer tiers. Luck 1 leaves the base weights alone.
]]
function Roster.weights(luck)
	luck = math.max(0.01, luck or 1)
	local weights = {}
	for i, tier in ipairs(Roster.TIERS) do
		weights[i] = Roster.TIER_INFO[tier].weight * luck ^ (i - 1)
	end
	return weights
end

-- Chance (0..1) of each tier at this luck, keyed by tier name.
function Roster.chances(luck)
	local weights = Roster.weights(luck)
	local total = 0
	for _, weight in ipairs(weights) do
		total += weight
	end
	local chances = {}
	for i, tier in ipairs(Roster.TIERS) do
		chances[tier] = weights[i] / total
	end
	return chances
end

--[[
	Picks an animal for a roll r in [0, 1). Deterministic, so tests can hold
	the roll fixed. Each tier owns a slice of [0, 1) sized by Roster.weights,
	and the slice is split evenly between the animals of that tier.
]]
function Roster.roll(r, luck)
	r = math.clamp(r or 0, 0, 0.999999)
	local weights = Roster.weights(luck)
	local total = 0
	for _, weight in ipairs(weights) do
		total += weight
	end
	local target = r * total
	local walked = 0
	for i, tier in ipairs(Roster.TIERS) do
		local nextWalked = walked + weights[i]
		if target < nextWalked or i == #Roster.TIERS then
			local animals = Roster.BY_TIER[tier]
			local share = (target - walked) / weights[i]
			local pick = math.clamp(math.floor(share * #animals) + 1, 1, #animals)
			return animals[pick]
		end
		walked = nextWalked
	end
	return Roster.ANIMALS[1]
end

return Roster
