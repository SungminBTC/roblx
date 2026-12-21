return function(t)
	local expect = t.expect
	local Strings = t.require("ReplicatedStorage", "Shared", "Strings")

	t.test("every locale has the same keys and placeholders as English", function()
		for name, locale in pairs(Strings.LOCALES) do
			for key, english in pairs(Strings.LOCALES.en) do
				local text = locale[key]
				expect.truthy(text, name .. " is missing " .. key)
				expect.truthy(#text > 0, name .. "." .. key .. " is empty")
				local expected = string.gsub(english, "[^%%]*(%%?%a?)[^%%]*", "%1")
				local actual = string.gsub(text, "[^%%]*(%%?%a?)[^%%]*", "%1")
				expect.equal(actual, expected, name .. "." .. key)
			end
			for key in pairs(locale) do
				expect.truthy(Strings.LOCALES.en[key], name .. " has an unknown key " .. key)
			end
		end
	end)

	t.test("picks the language, falling back to English", function()
		expect.equal(Strings.forLocale("ko-kr"), Strings.LOCALES.ko)
		expect.equal(Strings.forLocale("en-gb"), Strings.LOCALES.en)
		expect.equal(Strings.forLocale("fr-fr"), Strings.LOCALES.en)
		expect.equal(Strings.forLocale(nil), Strings.LOCALES.en)
		expect.equal(Strings.language("ko-kr"), "ko")
		expect.equal(Strings.language("ja-jp"), "en")
	end)
end
