-- LightingBuilder: a bright arcade daylight look with puffy clouds, gentle haze,
-- bloom, sun rays and a touch of extra saturation.

local Lighting = game:GetService("Lighting")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Create = require(ReplicatedStorage:WaitForChild("Common"):WaitForChild("Create"))

local REPLACED = { "Atmosphere", "Clouds", "BloomEffect", "SunRaysEffect", "ColorCorrectionEffect" }

local LightingBuilder = {}

function LightingBuilder.apply()
	for _, className in ipairs(REPLACED) do
		local existing = Lighting:FindFirstChildOfClass(className)
		while existing do
			existing:Destroy()
			existing = Lighting:FindFirstChildOfClass(className)
		end
	end

	Lighting.ClockTime = 14.3
	Lighting.GeographicLatitude = 35
	Lighting.Brightness = 3.0
	Lighting.Ambient = Color3.fromRGB(118, 128, 150)
	Lighting.OutdoorAmbient = Color3.fromRGB(156, 170, 196)
	Lighting.GlobalShadows = true
	Lighting.EnvironmentDiffuseScale = 0.72
	Lighting.EnvironmentSpecularScale = 0.95
	Lighting.ShadowSoftness = 0.28
	Lighting.ExposureCompensation = 0.08

	Create("Atmosphere", Lighting, {
		Density = 0.22,
		Offset = 0.15,
		Color = Color3.fromRGB(232, 240, 252),
		Decay = Color3.fromRGB(102, 124, 164),
		Glare = 0.45,
		Haze = 1.8,
	})
	Create("Clouds", Lighting, {
		Cover = 0.58,
		Density = 0.62,
		Color = Color3.fromRGB(255, 252, 246),
		Enabled = true,
	})
	Create("BloomEffect", Lighting, { Intensity = 0.62, Size = 26, Threshold = 1.05 })
	Create("SunRaysEffect", Lighting, { Intensity = 0.14, Spread = 0.6 })
	Create("ColorCorrectionEffect", Lighting, {
		Brightness = 0.03,
		Contrast = 0.08,
		Saturation = 0.16,
		TintColor = Color3.fromRGB(255, 250, 242),
	})
end

return LightingBuilder
