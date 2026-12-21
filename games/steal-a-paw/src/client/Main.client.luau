-- Client entry point: HUD, effects, input and the frame loop.

local LocalizationService = game:GetService("LocalizationService")
local MarketplaceService = game:GetService("MarketplaceService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local UserInputService = game:GetService("UserInputService")
local Workspace = game:GetService("Workspace")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Config = require(Shared:WaitForChild("Config"))
local Economy = require(Shared:WaitForChild("Economy"))
local Roster = require(Shared:WaitForChild("Roster"))
local Strings = require(Shared:WaitForChild("Strings"))
local Remotes = ReplicatedStorage:WaitForChild("Remotes")
local ActionEvent = Remotes:WaitForChild("Action")
local EffectEvent = Remotes:WaitForChild("Effect")
local GlobalBannerEvent = Remotes:WaitForChild("GlobalBanner")

local Effects = require(script.Parent:WaitForChild("Effects"))
local Hud = require(script.Parent:WaitForChild("Hud"))

local player = Players.LocalPlayer
local rgb = Color3.fromRGB

local language = Strings.language(LocalizationService.RobloxLocaleId)
local strings = Strings.forLocale(LocalizationService.RobloxLocaleId)
local hud = Hud.new(strings)
local effects = Effects.new()

local GOLD = rgb(255, 224, 120)
local PINK = rgb(255, 170, 210)
local CYAN = rgb(150, 230, 255)
local RED = rgb(255, 130, 130)
local ORANGE = rgb(255, 186, 110)
local SOFT = rgb(220, 210, 235)

local function animalName(id)
	local animal = Roster.get(id)
	if not animal then
		return tostring(id)
	end
	if language == "ko" then
		return animal.koName
	end
	return animal.name
end

local function tierColor(id)
	local animal = Roster.get(id)
	local info = animal and Roster.TIER_INFO[animal.tier]
	return info and info.text or rgb(255, 255, 255)
end

local function rivalName(kind)
	if kind == "chihuahua" then
		return strings.rivalChihuahua
	end
	return strings.rivalBear
end

local function fireworkColors(colors, count)
	effects:fireworks(colors, count)
end

-- Local effects and banner text ------------------------------------------------

local function handleEffect(kind, a, b)
	if kind == "collect" then
		hud:showBanner(string.format(strings.collect, Economy.formatCoins(a)), GOLD, 1.2)
		effects:coinPopup(a)
	elseif kind == "bought" then
		hud:showBanner(string.format(strings.bought, animalName(a)), tierColor(a), 1.3)
	elseif kind == "notEnough" then
		hud:showBanner(string.format(strings.notEnough, animalName(a)), RED, 1.4)
	elseif kind == "carryFull" then
		hud:showBanner(strings.carryFull, ORANGE, 1.2)
	elseif kind == "placed" then
		hud:showBanner(string.format(strings.placed, animalName(a)), rgb(170, 240, 200), 1.3)
	elseif kind == "noBase" then
		hud:showBanner(strings.noBase, ORANGE, 2)
	elseif kind == "locked" then
		hud:showBanner(string.format(strings.locked, a), CYAN, 1.4)
	elseif kind == "lockCooldown" then
		hud:showBanner(string.format(strings.lockCooldown, a), SOFT, 1.4)
	elseif kind == "alreadyLocked" then
		hud:showBanner(strings.alreadyLocked, CYAN, 1.2)
	elseif kind == "baseLocked" then
		hud:showBanner(strings.baseLocked, CYAN, 1.3)
	elseif kind == "stolen" then
		hud:showBanner(string.format(strings.stolen, a, animalName(b)), RED, 2)
	elseif kind == "stealPicked" then
		hud:showBanner(string.format(strings.stealPicked, animalName(a)), PINK, 1.5)
	elseif kind == "stealSuccess" then
		hud:showBanner(string.format(strings.stealSuccess, animalName(a)), GOLD, 1.6)
	elseif kind == "slapHit" then
		hud:showBanner(string.format(strings.slapHit, a, animalName(b)), GOLD, 1.5)
	elseif kind == "slapped" then
		hud:showBanner(string.format(strings.slapped, animalName(a)), RED, 1.6)
	elseif kind == "slapWhiff" then
		hud:showBanner(strings.slapWhiff, rgb(255, 255, 255), 0.5)
	elseif kind == "stunned" then
		hud:showBanner(strings.stunned, RED, 1)
	elseif kind == "rivalIncoming" then
		hud:showBanner(string.format(strings.rivalIncoming, rivalName(a)), ORANGE, 2)
	elseif kind == "rivalBlocked" then
		hud:showBanner(string.format(strings.rivalBlocked, Economy.formatCoins(a)), GOLD, 1.6)
	elseif kind == "rivalBlockedLock" then
		hud:showBanner(string.format(strings.rivalBlockedLock, Economy.formatCoins(a)), GOLD, 1.6)
	elseif kind == "rivalStole" then
		hud:showBanner(string.format(strings.rivalStole, rivalName(a), animalName(b)), RED, 2.2)
	elseif kind == "rivalLost" then
		hud:showBanner(string.format(strings.rivalLost, animalName(a)), RED, 1.8)
	elseif kind == "rebirthFail" then
		hud:showBanner(string.format(strings.rebirthFail, Economy.formatCoins(a)), ORANGE, 1.5)
	elseif kind == "rebirthDone" then
		hud:showBanner(string.format(strings.rebirthDone, a, b), GOLD, 2.2)
		fireworkColors({ GOLD, PINK, CYAN }, 3)
	end
end

local function handleGlobalBanner(kind, a, b)
	if kind == "legendSpawn" then
		hud:showBanner(string.format(strings.legendSpawn, animalName(a)), GOLD, 2.4)
		fireworkColors({ GOLD, PINK, CYAN }, 5)
	elseif kind == "secretSpawn" then
		hud:showBanner(string.format(strings.secretSpawn, animalName(a)), CYAN, 3)
		fireworkColors({ CYAN, PINK, GOLD, rgb(190, 150, 255) }, 8)
	elseif kind == "legendBought" then
		hud:showBanner(string.format(strings.legendBought, a, animalName(b)), GOLD, 2.4)
		fireworkColors({ GOLD, PINK, CYAN }, 5)
	elseif kind == "rebirth" then
		hud:showBanner(string.format(strings.rebirthGlobal, a, b), GOLD, 2.2)
		fireworkColors({ GOLD, PINK, CYAN }, 3)
	elseif kind == "luckyWave" then
		hud:showBanner(string.format(strings.luckyWave, a), PINK, 2.4)
		fireworkColors({ GOLD, PINK, CYAN, rgb(190, 150, 255) }, 6)
	end
end

EffectEvent.OnClientEvent:Connect(handleEffect)
GlobalBannerEvent.OnClientEvent:Connect(handleGlobalBanner)

-- Input ------------------------------------------------------------------------

hud.rebirthButton.Activated:Connect(function()
	ActionEvent:FireServer("rebirth")
end)
hud.lockButton.Activated:Connect(function()
	ActionEvent:FireServer("lock")
end)
hud.slapButton.Activated:Connect(function()
	ActionEvent:FireServer("slap")
end)
hud.shopButton.Activated:Connect(function()
	hud:toggleShop()
end)
hud.shopClose.Activated:Connect(function()
	hud:setShopOpen(false)
end)

local function shopItemFor(key)
	for _, item in ipairs(hud.shopItems) do
		if item.key == key then
			return item
		end
	end
	return nil
end

for key, button in pairs(hud.shopButtons) do
	button.Activated:Connect(function()
		local item = shopItemFor(key)
		if not item then
			return
		end
		local productId = 0
		if item.kind == "pass" then
			local pass = Config.GAMEPASSES[key]
			productId = pass and pass.id or 0
		else
			local product = Config.DEV_PRODUCTS[key]
			productId = product and product.id or 0
		end
		if productId and productId > 0 then
			local ok
			if item.kind == "pass" then
				ok = pcall(function()
					MarketplaceService:PromptGamePassPurchase(player, productId)
				end)
			else
				ok = pcall(function()
					MarketplaceService:PromptProductPurchase(player, productId)
				end)
			end
			if not ok then
				hud:showBanner(strings.soonMessage, RED, 1.2)
			end
		else
			hud:showBanner(strings.soonMessage, SOFT, 1.2)
		end
	end)
end

UserInputService.InputBegan:Connect(function(input, processed)
	if processed then
		return
	end
	if input and input.KeyCode == Enum.KeyCode.F then
		ActionEvent:FireServer("slap")
	end
end)

-- Frame loop -------------------------------------------------------------------

local lastWidth, lastHeight = 0, 0

RunService.RenderStepped:Connect(function(dt)
	local touch = UserInputService.TouchEnabled == true
	if hud.touch ~= touch then
		hud:setTouchMode(touch)
	end
	local camera = Workspace.CurrentCamera
	local viewport = camera and camera.ViewportSize or nil
	if viewport and viewport.X > 0 and viewport.Y > 0 and (viewport.X ~= lastWidth or viewport.Y ~= lastHeight) then
		lastWidth, lastHeight = viewport.X, viewport.Y
		hud:applyLayout(viewport.X, viewport.Y)
	end
	hud:update(dt)
	effects:update(dt)
end)
