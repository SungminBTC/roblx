--[[
	MonetizationService
	Game passes and developer products. Every product ID in Config starts at 0,
	which keeps the shop buttons in the safe "Soon" state and never calls the
	Marketplace. Enter real IDs in Config to switch purchases on.
]]

local MarketplaceService = game:GetService("MarketplaceService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Config = require(Shared:WaitForChild("Config"))
local Economy = require(Shared:WaitForChild("Economy"))
local Remotes = ReplicatedStorage:WaitForChild("Remotes")
local GlobalBanner = Remotes:WaitForChild("GlobalBanner")

local Decision = Enum.ProductPurchaseDecision
local PURCHASE_GRANTED = Decision.PurchaseGranted
local PURCHASE_DENIED = Decision["PurchaseDenied"]
local NOT_PROCESSED = Decision.NotProcessedYet

local MonetizationService = {}

local owned = {} -- [userId] = { [passKey] = true }
local waveUntil = 0

function MonetizationService.isConfigured(id)
	return type(id) == "number" and id > 0
end

local function playerByUserId(userId)
	for _, player in ipairs(Players:GetPlayers()) do
		if player.UserId == userId then
			return player
		end
	end
	return nil
end

-- Re-reads which passes a player owns. Missing or placeholder IDs mean none.
function MonetizationService.refresh(player)
	local playerOwned = {}
	for key, pass in pairs(Config.GAMEPASSES) do
		local has = false
		if MonetizationService.isConfigured(pass.id) then
			local ok, result = pcall(function()
				return MarketplaceService:UserOwnsGamePassAsync(player.UserId, pass.id)
			end)
			has = ok and result == true
		end
		playerOwned[key] = has
	end
	owned[player.UserId] = playerOwned
	player:SetAttribute("PassDoubleLuck", playerOwned.DOUBLE_LUCK == true)
	player:SetAttribute("PassSpeedBoost", playerOwned.SPEED_BOOST == true)
	player:SetAttribute("PassMegaLock", playerOwned.MEGA_LOCK == true)
	return playerOwned
end

function MonetizationService.forget(player)
	owned[player.UserId] = nil
end

function MonetizationService.owns(userId, key)
	local playerOwned = owned[userId]
	return playerOwned ~= nil and playerOwned[key] == true
end

function MonetizationService.anyOwner(key)
	for userId in pairs(owned) do
		if owned[userId][key] then
			return true
		end
	end
	return false
end

-- "prompted" opens the Robux prompt, "soon" keeps a placeholder ID in the safe state.
function MonetizationService.promptPass(player, key)
	local pass = Config.GAMEPASSES[key]
	if not pass or not MonetizationService.isConfigured(pass.id) then
		return "soon"
	end
	local ok = pcall(function()
		MarketplaceService:PromptGamePassPurchase(player, pass.id)
	end)
	return ok and "prompted" or "error"
end

function MonetizationService.promptProduct(player, key)
	local product = Config.DEV_PRODUCTS[key]
	if not product or not MonetizationService.isConfigured(product.id) then
		return "soon"
	end
	local ok = pcall(function()
		MarketplaceService:PromptProductPurchase(player, product.id)
	end)
	return ok and "prompted" or "error"
end

function MonetizationService.lockDuration(player)
	if MonetizationService.owns(player.UserId, "MEGA_LOCK") then
		return Config.MEGA_LOCK_DURATION
	end
	return Config.LOCK_DURATION
end

function MonetizationService.speedFor(player)
	if MonetizationService.owns(player.UserId, "SPEED_BOOST") then
		return Config.SPEED_BOOST_WALKSPEED
	end
	return Config.WALKSPEED
end

-- Server-wide spawn luck: rebirth leader bonus, Double Luck pass, Lucky Wave.
function MonetizationService.serverLuck(highestRebirths, hasDoubleLuck, now)
	local luck = Economy.luck(highestRebirths or 0)
	if hasDoubleLuck then
		luck *= Config.DOUBLE_LUCK_FACTOR
	end
	if (now or 0) < waveUntil then
		luck *= Config.LUCKY_WAVE_FACTOR
	end
	return luck
end

function MonetizationService.startLuckyWave(now)
	waveUntil = (now or 0) + Config.LUCKY_WAVE_TIME
	return waveUntil
end

function MonetizationService.isLuckyWaveActive(now)
	return (now or 0) < waveUntil
end

function MonetizationService.resetWave()
	waveUntil = 0
end

-- Applies a purchased developer product. Returns true when the product exists.
function MonetizationService.grantProduct(player, key)
	if key == "SERVER_LUCKY_WAVE" then
		MonetizationService.startLuckyWave(os.clock())
		GlobalBanner:FireAllClients("luckyWave", player.DisplayName)
		return true
	end
	return false
end

local function productKeyForId(productId)
	for key, product in pairs(Config.DEV_PRODUCTS) do
		if MonetizationService.isConfigured(product.id) and product.id == productId then
			return key
		end
	end
	return nil
end

-- MarketplaceService.ProcessReceipt handler.
function MonetizationService.processReceipt(receiptInfo)
	if type(receiptInfo) ~= "table" then
		return PURCHASE_DENIED
	end
	local key = productKeyForId(receiptInfo.ProductId)
	if not key then
		return PURCHASE_DENIED
	end
	local player = playerByUserId(receiptInfo.PlayerId)
	if not player then
		return NOT_PROCESSED
	end
	if not MonetizationService.grantProduct(player, key) then
		return PURCHASE_DENIED
	end
	return PURCHASE_GRANTED
end

function MonetizationService.init(_world)
	MarketplaceService.ProcessReceipt = function(receiptInfo)
		return MonetizationService.processReceipt(receiptInfo)
	end
end

return MonetizationService
