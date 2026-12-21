return function(t)
	local expect = t.expect
	local Roster = t.require("ReplicatedStorage", "Shared", "Roster")

	local EXPECTED = {
		{ id = "cream_cat", tier = "COMMON", price = 10, income = 2, kind = "cat" },
		{ id = "honey_bear", tier = "COMMON", price = 25, income = 5, kind = "bear" },
		{ id = "mint_cat", tier = "RARE", price = 80, income = 16, kind = "cat" },
		{ id = "perky_chihuahua", tier = "RARE", price = 150, income = 30, kind = "chihuahua" },
		{ id = "matcha_bear", tier = "EPIC", price = 500, income = 95, kind = "bear" },
		{ id = "starlight_cat", tier = "EPIC", price = 1200, income = 220, kind = "cat" },
		{ id = "golden_chihuahua", tier = "LEGENDARY", price = 4000, income = 700, kind = "chihuahua" },
		{ id = "cozy_crown_bear", tier = "LEGENDARY", price = 10000, income = 1700, kind = "bear" },
		{ id = "rainbow_bear", tier = "MYTHIC", price = 35000, income = 5500, kind = "bear" },
		{ id = "galaxy_chihuahua", tier = "SECRET", price = 120000, income = 18000, kind = "chihuahua" },
	}

	t.test("the roster has the ten planned animals with exact prices and incomes", function()
		expect.equal(#Roster.ANIMALS, 10)
		for _, want in ipairs(EXPECTED) do
			local animal = Roster.get(want.id)
			expect.truthy(animal, "missing " .. want.id)
			expect.equal(animal.tier, want.tier, want.id)
			expect.equal(animal.price, want.price, want.id)
			expect.equal(animal.income, want.income, want.id)
			expect.equal(animal.kind, want.kind, want.id)
			expect.truthy(#animal.name > 0 and #animal.koName > 0, want.id .. " needs English and Korean names")
		end
	end)

	t.test("tiers are ordered from common to secret and weights add up to 100", function()
		expect.equal(#Roster.TIERS, 6)
		local total = 0
		for index, tier in ipairs(Roster.TIERS) do
			local info = Roster.TIER_INFO[tier]
			expect.truthy(info, tier)
			expect.equal(info.index, index, tier)
			expect.truthy(info.weight > 0, tier)
			expect.truthy(#Roster.animalsInTier(tier) >= 1, tier)
			total += info.weight
		end
		expect.near(total, 100, 1e-9, "tier weights")
	end)

	t.test("no third-party names or brands appear anywhere in the roster", function()
		local forbidden = {
			"hello kitty",
			"sanrio",
			"rilakkuma",
			"san-x",
			"sanx",
			"brainrot",
			"skibidi",
			"pokemon",
			"disney",
			"line friends",
			"chiikawa",
		}
		for _, animal in ipairs(Roster.ANIMALS) do
			local text = string.lower(animal.id .. " " .. animal.name .. " " .. animal.koName .. " " .. animal.kind)
			for _, word in ipairs(forbidden) do
				expect.truthy(string.find(text, word, 1, true) == nil, animal.id .. " contains " .. word)
			end
		end
	end)

	t.test("rolls are deterministic and cover every animal at base luck", function()
		expect.equal(Roster.roll(0, 1).id, "cream_cat")
		expect.equal(Roster.roll(0.9999, 1).id, Roster.animalsInTier("SECRET")[1].id)
		expect.equal(Roster.roll(0.37, 1).id, Roster.roll(0.37, 1).id)

		local seen = {}
		local counts = {}
		for i = 0, 9999 do
			local animal = Roster.roll((i + 0.5) / 10000, 1)
			seen[animal.id] = true
			counts[animal.tier] = (counts[animal.tier] or 0) + 1
		end
		for _, animal in ipairs(Roster.ANIMALS) do
			expect.truthy(seen[animal.id], animal.id .. " never spawned")
		end
		expect.truthy(math.abs(counts.COMMON / 10000 - 0.58) < 0.02, "commons: " .. tostring(counts.COMMON))
		expect.truthy(counts.SECRET >= 1, "secret never spawned")
	end)

	t.test("luck shifts spawns towards rarer tiers", function()
		local base = Roster.chances(1)
		local lucky = Roster.chances(2)
		expect.truthy(lucky.LEGENDARY > base.LEGENDARY * 3, "legendary share should grow faster than common")
		expect.truthy(lucky.COMMON < base.COMMON, "common share should shrink")
		local sum = 0
		for _, tier in ipairs(Roster.TIERS) do
			sum += lucky[tier]
		end
		expect.near(sum, 1, 1e-9, "chances add up to 1")

		expect.equal(Roster.isLegendaryOrAbove(Roster.get("golden_chihuahua")), true)
		expect.equal(Roster.isLegendaryOrAbove(Roster.get("starlight_cat")), false)
		expect.equal(Roster.isSecret(Roster.get("galaxy_chihuahua")), true)
		expect.equal(Roster.tierIndex("MYTHIC"), 5)
	end)
end
