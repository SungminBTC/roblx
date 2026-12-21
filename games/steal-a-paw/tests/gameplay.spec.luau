--[[
	End-to-end tests: the real server and client scripts run together while the
	tests drive the belt, bases, steals, slaps, rebirths, rivals and shop.
]]

return function(t)
	local expect = t.expect

	-- Creates a fresh world, optionally tunes Config before the server starts,
	-- then starts the server, a local player and the client.
	local function session(options)
		options = options or {}
		local world = t.newWorld()
		local storage = world.game:GetService("ReplicatedStorage")
		local server = world.game:GetService("ServerScriptService").Server
		local shared = {
			config = world:require(storage.Shared.Config),
			economy = world:require(storage.Shared.Economy),
			roster = world:require(storage.Shared.Roster),
			strings = world:require(storage.Shared.Strings),
		}
		if options.tune then
			options.tune(shared.config, world)
		end
		world:startServer()
		local player = world:addPlayer(options.name or "Mina", options.client ~= false)
		if options.client ~= false then
			world:startClient()
		end
		world:run(0.1)
		return {
			world = world,
			player = player,
			config = shared.config,
			economy = shared.economy,
			roster = shared.roster,
			strings = shared.strings,
			baseService = world:require(server.BaseService),
			beltService = world:require(server.BeltService),
			stealService = world:require(server.StealService),
			rivalService = world:require(server.RivalBotService),
			monetization = world:require(server.MonetizationService),
			folder = world.workspace.StealAPawWorld,
		}
	end

	local function rootOf(player)
		return player.Character.HumanoidRootPart
	end

	local function placeAt(player, position)
		rootOf(player).CFrame = CFrame.new(Vector3.new(position.X, 3.5, position.Z))
	end

	local function baseFolder(s, index)
		return s.folder["Base_" .. index]
	end

	local function baseCenter(s, index)
		return baseFolder(s, index).Platform.Position
	end

	local function padPosition(s, index)
		return baseFolder(s, index).CollectPad.Position
	end

	local function stepUntil(s, predicate, limit, label)
		local deadline = s.world.time + (limit or 20)
		while not predicate() and s.world.time < deadline do
			s.world:step(1 / 60)
		end
		expect.truthy(predicate(), label or "timed out waiting")
	end

	local function waitForItem(s, limit)
		local deadline = s.world.time + (limit or 20)
		while #s.beltService.getItems() == 0 and s.world.time < deadline do
			s.world:step(1 / 60)
		end
		return s.beltService.getItems()[1]
	end

	-- Makes every later belt roll return one fixed animal until restored.
	local function forceRoll(s, animalId)
		local original = s.roster.roll
		s.roster.roll = function()
			return s.roster.get(animalId)
		end
		return function()
			s.roster.roll = original
		end
	end

	local function giveFirstCat(s, player)
		local item = waitForItem(s)
		expect.truthy(item, "the first belt animal never spawned")
		expect.equal(item.animalId, "cream_cat")
		item.prompt.Triggered:Fire(player)
		local index = player:GetAttribute("BaseIndex")
		placeAt(player, baseCenter(s, index))
		s.world:run(0.1)
		expect.equal(player:GetAttribute("Carried"), 0, "Cream Cat should be placed at the base")
		expect.equal(player:GetAttribute("Income"), 2)
		return item
	end

	-- Buys the next belt animal for a second player and places it on their base.
	local function giveHoneyBear(s, player, animalId)
		local restore = forceRoll(s, animalId or "honey_bear")
		local item = s.beltService.getItems()[1]
		if not item then
			item = s.beltService.spawnItem()
		end
		expect.truthy(item, "no belt animal for " .. player.Name)
		item.prompt.Triggered:Fire(player)
		restore()
		local index = player:GetAttribute("BaseIndex")
		placeAt(player, baseCenter(s, index))
		s.world:run(0.1)
		return item
	end

	local SHOP_KEYS = { "DOUBLE_LUCK", "SPEED_BOOST", "MEGA_LOCK", "SERVER_LUCKY_WAVE" }

	local function shopButton(hud, key)
		return hud.ShopPanel["Row_" .. key].BuyButton
	end

	t.test("the server and client start, build the world and the HUD", function()
		local s = session()
		expect.truthy(s.folder:FindFirstChild("PawMarketBelt"))
		expect.equal(s.player:GetAttribute("BaseIndex"), 1)
		expect.equal(s.player.leaderstats.Coins.Value, 50)
		expect.equal(s.player.leaderstats.Rebirths.Value, 0)
		expect.equal(s.player.leaderstats.Steals.Value, 0)

		local hud = s.player.PlayerGui:FindFirstChild("StealAHud")
		expect.truthy(hud, "HUD missing")
		expect.equal(hud.Wallet.CoinsLabel.Text, "50")
		expect.equal(hud.HintLabel.Visible, true, "desktop shows the keyboard hint")
		expect.equal(hud.SlapButton.Visible, false, "desktop has no touch SLAP button")

		local topInset = s.world.guiInset.Y
		expect.truthy(hud.Wallet.AbsolutePosition.Y >= topInset, "wallet below the top bar")
		expect.truthy(hud.LockButton.AbsolutePosition.Y >= topInset, "buttons below the top bar")

		expect.equal(#s.world.output, 1)
		expect.truthy(string.find(s.world.output[1], "Steal a Paw!", 1, true))

		-- the player spawns on their own base
		local spawnDistance = (rootOf(s.player).Position - baseCenter(s, 1)).Magnitude
		expect.truthy(spawnDistance < 12, "spawned away from own base: " .. spawnDistance)
	end)

	t.test("the first belt animal is a Cream Cat and buying it places it in a slot", function()
		local s = session()
		local item = waitForItem(s)
		expect.equal(item.animalId, "cream_cat")
		expect.equal(item.prompt.ActionText, "Buy 10c")
		expect.equal(item.prompt.Enabled, true)
		expect.equal(item.model:GetAttribute("AnimalId"), "cream_cat")

		-- stand away from the base, buy, and watch the animal float above the carrier
		placeAt(s.player, Vector3.new(0, 0, 0))
		item.prompt.Triggered:Fire(s.player)
		expect.equal(s.player.leaderstats.Coins.Value, 40)
		expect.equal(s.player:GetAttribute("Carried"), 1)
		s.world:run(0.1)
		local model = s.folder.Animals:FindFirstChild("Animal_cream_cat")
		expect.truthy(model, "carried model missing")
		expect.truthy(model.PrimaryPart.Position.Y > rootOf(s.player).Position.Y + 2, "carried above the head")

		-- walk to the base: the animal drops into the first slot
		placeAt(s.player, baseCenter(s, 1))
		s.world:run(0.2)
		expect.equal(s.player:GetAttribute("Carried"), 0)
		expect.equal(s.player:GetAttribute("Income"), 2)
		expect.equal(model:GetAttribute("Slot"), 1)
		expect.near(model.PrimaryPart.Position.Y, 1.8, 0.01, "stands on the pedestal")
		expect.truthy(s.baseService.getBase(1).slots[1] ~= nil)
		local pedestal = baseFolder(s, 1).SlotPedestal1
		expect.equal(pedestal.StealPrompt.Enabled, true)
		expect.equal(pedestal.StealPrompt.ObjectText, "Cream Cat")
	end)

	t.test("income banks on the collect pad and pays out only when the owner steps on it", function()
		local s = session()
		giveFirstCat(s, s.player)

		placeAt(s.player, baseCenter(s, 1))
		s.world:run(5)
		local pending = s.player:GetAttribute("Pending")
		expect.truthy(pending >= 9 and pending <= 11, "pending: " .. pending)
		expect.equal(s.player.leaderstats.Coins.Value, 40, "coins must not be credited before collecting")
		expect.equal(baseFolder(s, 1).CollectPad.BankGui.Label.Text, "BANK " .. s.economy.compact(pending))

		placeAt(s.player, padPosition(s, 1))
		s.world:run(0.1)
		expect.equal(s.player:GetAttribute("Pending"), 0)
		expect.truthy(s.player.leaderstats.Coins.Value >= 49, "collected: " .. s.player.leaderstats.Coins.Value)
		expect.truthy(#s.world:messages("Effect", "collect") >= 1, "collect effect")
	end)

	t.test("locking a base raises the laser walls, blocks stealing and recharges", function()
		local s = session({
			tune = function(config)
				config.BELT_SPACING = 999
				config.LOCK_DURATION = 2
				config.LOCK_COOLDOWN = 1
			end,
		})
		giveFirstCat(s, s.player)
		local jun = s.world:addPlayer("Jun")
		s.world:run(0.2)
		expect.equal(jun:GetAttribute("BaseIndex"), 2)
		giveHoneyBear(s, jun, "honey_bear")
		expect.equal(jun:GetAttribute("Income"), 5)
		expect.equal(baseFolder(s, 2).SlotPedestal1.StealPrompt.Enabled, true)

		-- Mina locks her base with the HUD button
		local hud = s.player.PlayerGui.StealAHud
		hud.LockButton.Activated:Fire()
		s.world:run(0.1)
		expect.equal(s.player:GetAttribute("Locked"), true)
		expect.equal(s.player:GetAttribute("LockRemaining"), 2)
		local folder1 = baseFolder(s, 1)
		expect.equal(folder1.WallFront.Transparency, 0.55)
		expect.equal(folder1.WallFront.CanCollide, true)
		expect.equal(folder1.SlotPedestal1.StealPrompt.Enabled, false)
		expect.equal(hud.LockButton.Text, "LOCKED 2s")
		expect.equal(#s.world:messages("Effect", "locked"), 1)

		-- Jun cannot steal while the shield is up
		folder1.SlotPedestal1.StealPrompt.Triggered:Fire(jun)
		expect.truthy(s.baseService.getBase(1).slots[1] ~= nil, "animal must stay while locked")
		expect.equal(jun:GetAttribute("Carried"), 0)
		expect.truthy(#s.world:messages("Effect", "baseLocked") >= 1)

		-- the shield drops and the lock enters a cooldown
		s.world:run(2.1)
		expect.equal(s.player:GetAttribute("Locked"), false)
		expect.equal(folder1.WallFront.Transparency, 1)
		expect.equal(folder1.WallFront.CanCollide, false)
		expect.equal(s.player:GetAttribute("LockCooldown"), 1)
		expect.equal(folder1.SlotPedestal1.StealPrompt.Enabled, true)

		hud.LockButton.Activated:Fire()
		s.world:run(0.05)
		expect.equal(s.player:GetAttribute("Locked"), false, "cannot re-lock during the cooldown")
		expect.truthy(#s.world:messages("Effect", "lockCooldown") >= 1)

		s.world:run(1.1)
		expect.equal(s.player:GetAttribute("LockCooldown"), 0)
		hud.LockButton.Activated:Fire()
		s.world:run(0.05)
		expect.equal(s.player:GetAttribute("Locked"), true, "can lock again after the cooldown")
	end)

	t.test("stealing works on unlocked bases and a slap returns the animal", function()
		local s = session({
			tune = function(config)
				config.BELT_SPACING = 999
			end,
		})
		giveFirstCat(s, s.player)
		local jun = s.world:addPlayer("Jun")
		s.world:run(0.2)
		giveHoneyBear(s, jun, "honey_bear")
		expect.truthy(s.baseService.getBase(2).slots[1] ~= nil)

		-- Jun walks over to Mina's base (far from his own, or he would place it at once)
		placeAt(jun, baseCenter(s, 1) + Vector3.new(6, 0, 0))
		local prompt = baseFolder(s, 1).SlotPedestal1.StealPrompt
		prompt.Triggered:Fire(jun)
		s.world:run(0.05)
		expect.equal(s.baseService.getBase(1).slots[1], nil, "slot is empty after the steal")
		expect.equal(jun:GetAttribute("Carried"), 1)
		expect.equal(prompt.Enabled, false)
		expect.equal(#s.world:messages("Effect", "stolen"), 1)
		expect.equal(#s.world:messages("Effect", "stealPicked"), 1)

		-- Jun is next to Mina; Mina presses F to slap
		placeAt(jun, baseCenter(s, 1) + Vector3.new(6, 0, 0))
		placeAt(s.player, baseCenter(s, 1))
		local input = s.world.game:GetService("UserInputService")
		input.InputBegan:Fire({ KeyCode = Enum.KeyCode.F }, false)
		s.world:run(0.1)

		local returned = s.baseService.getBase(1).slots[1]
		expect.truthy(returned ~= nil, "animal must return to the original slot")
		expect.equal(returned.animalId, "cream_cat")
		expect.equal(returned.slotIndex, 1)
		expect.equal(jun:GetAttribute("Carried"), 0)
		expect.equal(jun:GetAttribute("Stunned"), true)
		expect.equal(s.player:GetAttribute("Stunned"), false)
		expect.truthy(rootOf(jun).AssemblyLinearVelocity.Magnitude > 30, "knockback velocity")
		expect.truthy(#s.world:messages("Effect", "slapHit") >= 1)
		expect.truthy(#s.world:messages("Effect", "slapped") >= 1)
		expect.equal(s.player.leaderstats.Steals.Value, 0, "slapping is not a steal")
	end)

	t.test("a thief who reaches home keeps the animal and earns a Steal", function()
		local s = session({
			tune = function(config)
				config.BELT_SPACING = 999
			end,
		})
		giveFirstCat(s, s.player)
		local jun = s.world:addPlayer("Jun")
		s.world:run(0.2)
		giveHoneyBear(s, jun, "honey_bear")

		placeAt(jun, baseCenter(s, 1) + Vector3.new(6, 0, 0))
		baseFolder(s, 1).SlotPedestal1.StealPrompt.Triggered:Fire(jun)
		s.world:run(0.05)
		expect.equal(jun:GetAttribute("Carried"), 1)

		placeAt(jun, baseCenter(s, 2))
		s.world:run(0.2)
		expect.equal(jun:GetAttribute("Carried"), 0)
		expect.equal(jun.leaderstats.Steals.Value, 1)
		expect.equal(s.player.leaderstats.Steals.Value, 0)
		expect.equal(s.baseService.getBase(2).slots[2].animalId, "cream_cat")
		expect.equal(s.baseService.getBase(1).slots[1], nil)
		expect.equal(jun:GetAttribute("Income"), 7)
		expect.truthy(#s.world:messages("Effect", "stealSuccess") >= 1)
	end)

	t.test("rebirth spends coins, raises income, unlocks a slot and announces it", function()
		local s = session({
			tune = function(config)
				config.BELT_SPACING = 999
			end,
		})
		giveFirstCat(s, s.player)

		s.baseService.grantCoins(s.player, 2500 - 40)
		expect.equal(s.player:GetAttribute("CanRebirth"), true)
		local hud = s.player.PlayerGui.StealAHud
		hud.RebirthButton.Activated:Fire()
		s.world:run(0.1)

		expect.equal(s.player.leaderstats.Rebirths.Value, 1)
		expect.equal(s.player.leaderstats.Coins.Value, 0)
		expect.equal(s.player:GetAttribute("Multiplier"), 1.5)
		expect.equal(s.player:GetAttribute("Income"), 3)
		expect.equal(s.player:GetAttribute("Slots"), 7)
		expect.equal(s.player:GetAttribute("RebirthCost"), 7500)
		expect.equal(s.player:GetAttribute("CanRebirth"), false)
		expect.equal(baseFolder(s, 1).SlotCover7.Transparency, 1, "seventh slot opens")
		expect.equal(baseFolder(s, 1).SlotCover7.CoverGui.Enabled, false)
		expect.equal(baseFolder(s, 1).SlotCover8.CoverGui.Enabled, true, "eighth slot stays covered")
		expect.equal(#s.world:messages("GlobalBanner", "rebirth"), 1)
		expect.equal(#s.world:messages("Effect", "rebirthDone"), 1)

		-- without enough coins the button is rejected
		hud.RebirthButton.Activated:Fire()
		s.world:run(0.05)
		expect.equal(s.player.leaderstats.Rebirths.Value, 1)
		expect.equal(#s.world:messages("Effect", "rebirthFail"), 1)

		-- income now accrues at 1.5x
		placeAt(s.player, baseCenter(s, 1))
		s.world:run(2)
		expect.truthy(s.player:GetAttribute("Pending") >= 5, "pending at 3/s")
	end)

	local RIVAL_TUNE = function(config)
		config.BELT_SPACING = 999
		config.RIVAL_FIRST_DELAY = 4
		config.RIVAL_APPROACH_TIME = 2
		config.RIVAL_RETRY = 1
	end

	t.test("a rival that reaches a locked base is blocked and pays a bonus", function()
		local s = session({
			tune = function(config, world)
				RIVAL_TUNE(config)
				config.RIVAL_FLEE_TIME = 4
				config.LOCK_DURATION = 30
				world.guiInset = Vector2.new(0, 58)
			end,
		})
		giveFirstCat(s, s.player)
		expect.equal(s.rivalService.getActiveBot(), nil, "no rival before the first delay")
		stepUntil(s, function()
			return s.rivalService.getActiveBot() ~= nil
		end, 10, "rival never spawned")
		local bot = s.rivalService.getActiveBot()
		expect.equal(bot.baseIndex, 1)
		expect.equal(bot.state, "approach")
		expect.equal(#s.world:messages("Effect", "rivalIncoming"), 1)

		s.player.PlayerGui.StealAHud.LockButton.Activated:Fire()
		s.world:run(0.05)
		expect.equal(s.player:GetAttribute("Locked"), true)
		stepUntil(s, function()
			return s.rivalService.getActiveBot() == nil
		end, 5, "rival did not leave")

		expect.truthy(s.baseService.getBase(1).slots[1] ~= nil, "animal stays behind the shield")
		expect.equal(s.player.leaderstats.Coins.Value, 40 + 150)
		expect.equal(#s.world:messages("Effect", "rivalBlockedLock"), 1)
	end)

	t.test("slapping a rival returns the animal and pays a bonus", function()
		local s = session({
			tune = function(config, world)
				RIVAL_TUNE(config)
				config.RIVAL_FLEE_TIME = 4
				world.guiInset = Vector2.new(0, 58)
			end,
		})
		giveFirstCat(s, s.player)
		stepUntil(s, function()
			return s.rivalService.getActiveBot() ~= nil
		end, 10, "rival never spawned")
		stepUntil(s, function()
			local bot = s.rivalService.getActiveBot()
			return bot ~= nil and bot.state == "flee"
		end, 5, "rival never grabbed an animal")
		local bot = s.rivalService.getActiveBot()
		expect.truthy(bot.record ~= nil)
		expect.equal(s.baseService.getBase(1).slots[1], nil, "rival grabbed the animal")
		expect.equal(#s.world:messages("Effect", "rivalStole"), 1)

		local botPosition = bot.model.PrimaryPart.Position
		placeAt(s.player, botPosition + Vector3.new(2, 0, 0))
		local input = s.world.game:GetService("UserInputService")
		input.InputBegan:Fire({ KeyCode = Enum.KeyCode.F }, false)
		s.world:run(0.05)

		expect.equal(s.rivalService.getActiveBot(), nil, "rival should be scared off")
		local returned = s.baseService.getBase(1).slots[1]
		expect.truthy(returned ~= nil, "animal must come back")
		expect.equal(returned.animalId, "cream_cat")
		expect.equal(s.player.leaderstats.Coins.Value, 40 + 150)
		expect.equal(#s.world:messages("Effect", "rivalBlocked"), 1)
	end)

	t.test("a rival that is not stopped escapes with the animal", function()
		local s = session({
			tune = function(config, world)
				RIVAL_TUNE(config)
				config.RIVAL_FLEE_TIME = 2
				world.guiInset = Vector2.new(0, 58)
			end,
		})
		giveFirstCat(s, s.player)
		stepUntil(s, function()
			return s.rivalService.getActiveBot() ~= nil
		end, 10, "rival never spawned")
		stepUntil(s, function()
			local bot = s.rivalService.getActiveBot()
			return bot ~= nil and bot.state == "flee"
		end, 5, "rival never grabbed an animal")
		stepUntil(s, function()
			return s.rivalService.getActiveBot() == nil
		end, 5, "rival never escaped")

		expect.equal(#s.world:messages("Effect", "rivalLost"), 1)
		expect.equal(s.baseService.getBase(1).slots[1], nil)
		expect.equal(#s.folder.Animals:GetChildren(), 0, "the stolen model is gone")
		expect.equal(s.player.leaderstats.Coins.Value, 40)
	end)

	t.test("shop buttons stay Soon with placeholder IDs and receipts are guarded", function()
		local s = session()
		local hud = s.player.PlayerGui.StealAHud
		expect.equal(hud.ShopPanel.Visible, false)
		hud.ShopButton.Activated:Fire()
		s.world:run(0.1)
		expect.equal(hud.ShopPanel.Visible, true)

		for _, key in ipairs(SHOP_KEYS) do
			expect.equal(shopButton(hud, key).Text, "SOON", key .. " should be Soon while its ID is 0")
		end
		shopButton(hud, "DOUBLE_LUCK").Activated:Fire()
		shopButton(hud, "SERVER_LUCKY_WAVE").Activated:Fire()
		s.world:run(0.05)
		expect.equal(#s.world.monetization.passPrompts, 0, "placeholder pass ID must not open a purchase")
		expect.equal(#s.world.monetization.productPrompts, 0, "placeholder product ID must not open a purchase")
		expect.equal(hud.Banner.Text, "Coming soon!")
		expect.equal(s.monetization.promptPass(s.player, "DOUBLE_LUCK"), "soon")
		expect.equal(s.monetization.promptProduct(s.player, "SERVER_LUCKY_WAVE"), "soon")

		-- receipts for unconfigured products are denied
		local denied = s.monetization.processReceipt({ ProductId = 0, PlayerId = s.player.UserId })
		expect.equal(denied.Name, "PurchaseDenied")

		-- turning on real IDs switches everything on
		s.config.GAMEPASSES.MEGA_LOCK.id = 777
		s.world.monetization.owned["777"] = true
		s.config.DEV_PRODUCTS.SERVER_LUCKY_WAVE.id = 999
		s.monetization.refresh(s.player)
		expect.equal(s.player:GetAttribute("PassMegaLock"), true)
		expect.equal(s.monetization.lockDuration(s.player), s.config.MEGA_LOCK_DURATION)
		expect.equal(s.monetization.promptPass(s.player, "MEGA_LOCK"), "prompted")
		expect.equal(#s.world.monetization.passPrompts, 1)
		expect.equal(s.world.monetization.passPrompts[1].id, 777)

		local before = s.baseService.serverLuckNow()
		local granted = s.monetization.processReceipt({ ProductId = 999, PlayerId = s.player.UserId })
		expect.equal(granted.Name, "PurchaseGranted")
		expect.equal(s.monetization.isLuckyWaveActive(s.world.time + 1), true)
		expect.equal(s.monetization.isLuckyWaveActive(s.world.time + 61), false)
		expect.truthy(s.baseService.serverLuckNow() > before * 2, "Lucky Wave boosts spawn luck")
		expect.equal(#s.world:messages("GlobalBanner", "luckyWave"), 1)
		expect.equal(s.monetization.promptProduct(s.player, "SERVER_LUCKY_WAVE"), "prompted")
		expect.equal(#s.world.monetization.productPrompts, 1)
		expect.equal(s.world.monetization.productPrompts[1].id, 999)

		-- putting the placeholders back returns everything to the safe state
		s.config.GAMEPASSES.MEGA_LOCK.id = 0
		s.config.DEV_PRODUCTS.SERVER_LUCKY_WAVE.id = 0
		s.world.monetization.owned["777"] = nil
		s.monetization.resetWave()
		s.monetization.refresh(s.player)
		expect.equal(s.player:GetAttribute("PassMegaLock"), false)
		s.world:run(0.1)
		expect.equal(shopButton(hud, "MEGA_LOCK").Text, "SOON")
	end)

	t.test("touch devices get a round SLAP button and the HUD stays below the top bar", function()
		local world = t.newWorld()
		local storage = world.game:GetService("ReplicatedStorage")
		local config = world:require(storage.Shared.Config)
		config.BELT_SPACING = 999
		world.guiInset = Vector2.new(0, 58)
		local input = world.game:GetService("UserInputService")
		input.TouchEnabled = true
		world.camera.ViewportSize = Vector2.new(844, 390)
		world:startServer()
		local player = world:addPlayer("Mina", true)
		world:startClient()
		world:run(0.2)

		local hud = player.PlayerGui.StealAHud
		expect.equal(hud.SlapButton.Visible, true)
		expect.equal(hud.HintLabel.Visible, false)

		local corner, size = hud.SlapButton.AbsolutePosition, hud.SlapButton.AbsoluteSize
		expect.truthy(corner.X >= 0 and corner.Y >= 0, "SLAP on screen")
		expect.truthy(corner.X + size.X <= 844.5 and corner.Y + size.Y <= 390.5, "SLAP inside the screen")

		local walletCorner, walletSize = hud.Wallet.AbsolutePosition, hud.Wallet.AbsoluteSize
		expect.truthy(walletCorner.Y >= 57.5, "wallet below the top bar: " .. walletCorner.Y)
		expect.truthy(hud.LockButton.AbsolutePosition.Y >= 57.5, "buttons below the top bar")
		expect.truthy(hud.Banner.AbsolutePosition.Y >= walletCorner.Y + walletSize.Y, "banner below the wallet")

		hud.SlapButton.Activated:Fire()
		world:run(0.1)
		expect.equal(#world:messages("Action", "slap"), 1)
		expect.equal(#world:messages("Effect", "slapWhiff"), 1)
	end)

	t.test("Korean players see Korean HUD text", function()
		local world = t.newWorld()
		world.game:GetService("LocalizationService").RobloxLocaleId = "ko-kr"
		world:startServer()
		local player = world:addPlayer("Mina", true)
		world:startClient()
		world:run(0.1)

		local hud = player.PlayerGui.StealAHud
		expect.truthy(string.find(hud.HintLabel.Text, "때리기", 1, true))
		expect.equal(hud.LockButton.Text, "잠금")
		expect.equal(hud.ShopButton.Text, "상점")
		hud.ShopButton.Activated:Fire()
		world:run(0.05)
		expect.equal(hud.ShopPanel.Row_DOUBLE_LUCK.BuyButton.Text, "준비중")
	end)

	t.test("a full server fills four bases, extra players watch, and leaving frees a base", function()
		local s = session({
			tune = function(config)
				config.BELT_SPACING = 999
			end,
		})
		local jun = s.world:addPlayer("Jun")
		local ari = s.world:addPlayer("Ari")
		local sol = s.world:addPlayer("Sol")
		s.world:run(0.1)
		expect.equal(s.player:GetAttribute("BaseIndex"), 1)
		expect.equal(jun:GetAttribute("BaseIndex"), 2)
		expect.equal(ari:GetAttribute("BaseIndex"), 3)
		expect.equal(sol:GetAttribute("BaseIndex"), 4)
		expect.equal(baseFolder(s, 2).OwnerSign.OwnerGui.Label.Text, "Jun's Base")

		giveFirstCat(s, jun)
		expect.truthy(#s.folder.Animals:GetChildren() >= 1, "Jun's cat model")

		local fifth = s.world:addPlayer("Fifth")
		s.world:run(0.1)
		expect.equal(fifth:GetAttribute("BaseIndex"), 0)
		expect.equal(#s.world:messages("Effect", "noBase"), 1)

		-- Sol leaves: Base_4 opens up and Fifth takes it
		s.world:removePlayer(sol)
		s.world:run(0.1)
		expect.equal(baseFolder(s, 4).OwnerSign.OwnerGui.Label.Text, "OPEN BASE")
		local sixth = s.world:addPlayer("Sixth")
		s.world:run(0.1)
		expect.equal(sixth:GetAttribute("BaseIndex"), 4)
		expect.equal(baseFolder(s, 4).OwnerSign.OwnerGui.Label.Text, "Sixth's Base")

		-- Jun leaves: his animals are removed and Base_2 opens for the next joiner
		s.world:removePlayer(jun)
		s.world:run(0.1)
		expect.equal(#s.folder.Animals:GetChildren(), 0, "leaving removes the base animals")
		expect.equal(baseFolder(s, 2).OwnerSign.OwnerGui.Label.Text, "OPEN BASE")
		expect.equal(s.baseService.getBase(2).pending, 0)
	end)
end
