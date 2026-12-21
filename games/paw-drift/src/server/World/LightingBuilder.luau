-- LightingBuilder: a bright late-afternoon look with light haze and bloom.

local Lighting = game:GetService("Lighting")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Create = require(ReplicatedStorage:WaitForChild("Common"):WaitForChild("Create"))

local REPLACED = { "Atmosphere", "BloomEffect", "SunRaysEffect", "ColorCorrectionEffect" }

local LightingBuilder = {}

function LightingBuilder.apply()
	for _, className in ipairs(REPLACED) do
		local existing = Lighting:FindFirstChildOfClass(className)
		while existing do
			existing:Destroy()
			existing = Lighting:FindFirstChildOfClass(className)
		end
	end

	Lighting.ClockTime = 15.4
	Lighting.GeographicLatitude = 35
	Lighting.Brightness = 2.6
	Lighting.Ambient = Color3.fromRGB(108, 116, 134)
	Lighting.OutdoorAmbient = Color3.fromRGB(142, 152, 172)
	Lighting.GlobalShadows = true
	Lighting.EnvironmentDiffuseScale = 0.6
	Lighting.EnvironmentSpecularScale = 0.85
	Lighting.ShadowSoftness = 0.25

	Create("Atmosphere", Lighting, {
		Density = 0.28,
		Offset = 0.1,
		Color = Color3.fromRGB(230, 236, 248),
		Decay = Color3.fromRGB(92, 110, 148),
		Glare = 0.35,
		Haze = 1.4,
	})
	Create("BloomEffect", Lighting, { Intensity = 0.5, Size = 22, Threshold = 1.1 })
	Create("SunRaysEffect", Lighting, { Intensity = 0.1, Spread = 0.55 })
	Create("ColorCorrectionEffect", Lighting, {
		Brightness = 0.02,
		Contrast = 0.05,
		Saturation = 0.08,
		TintColor = Color3.fromRGB(255, 250, 244),
	})
end

return LightingBuilder
