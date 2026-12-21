--[[
	Config
	Every gameplay tuning value for Steal a Paw! lives here.
	The world is generated from code when the server starts, and the numbers
	below are shared by the server, the client HUD and the headless tests.
]]

local Config = {}

-- Identity -------------------------------------------------------------------
Config.GAME_TITLE = "Steal a Paw!"
Config.VERSION = "1.0.0"

-- Economy --------------------------------------------------------------------
Config.STARTING_COINS = 50 -- enough for a Cream Cat (10c) right away
Config.REBIRTH_BASE_COST = 2500 -- coins needed for the first rebirth
Config.REBIRTH_COST_GROWTH = 3 -- each rebirth costs this much more
Config.REBIRTH_MULTIPLIER_STEP = 0.5 -- +0.5x income per rebirth, forever
Config.REBIRTH_LUCK_STEP = 0.10 -- +10% spawn luck per rebirth, forever
Config.BASE_SLOTS = 6 -- display slots every base starts with
Config.MAX_SLOTS = 10 -- display slots after rebirths
Config.CARRY_LIMIT = 4 -- animals a player can carry at once

-- Bases ----------------------------------------------------------------------
Config.BASE_COUNT = 4
Config.BASE_POSITIONS = {
	Vector3.new(-40, 0, -32),
	Vector3.new(40, 0, -32),
	Vector3.new(40, 0, 32),
	Vector3.new(-40, 0, 32),
}
Config.BASE_WIDTH = 26
Config.BASE_DEPTH = 22
Config.BASE_PLATFORM_TOP = 1.0 -- top surface of the raised base platform
Config.BASE_PLACE_RADIUS = 15 -- walk within this of your base to set carried animals down
Config.BASE_SPAWN_LOCAL = Vector3.new(0, 3.5, 8.5) -- owner spawn, in base-local space (on the collect pad)
Config.PAD_RADIUS = 4.5 -- step within this of the collect pad to bank pending coins
Config.PAD_LOCAL = Vector3.new(0, 0, 7) -- collect pad position, in base-local space
Config.LOCK_DURATION = 60 -- seconds the laser shield stays up
Config.LOCK_COOLDOWN = 15 -- seconds after the shield drops before locking again
Config.MEGA_LOCK_DURATION = 120 -- seconds with the Mega Lock pass

-- Steal and Slap -------------------------------------------------------------
Config.STEAL_COOLDOWN = 1.5 -- seconds between steals per player
Config.SLAP_RANGE = 16 -- studs a slap reaches
Config.SLAP_COOLDOWN = 1.0 -- seconds between slaps
Config.STUN_TIME = 3.5 -- seconds a slapped thief is stunned
Config.KNOCKBACK_SPEED = 85 -- studs/s the slap pushes a thief
Config.KNOCKBACK_LIFT = 30 -- upward velocity of the slap
Config.WALKSPEED = 16 -- default character walk speed
Config.SPEED_BOOST_WALKSPEED = 24 -- walk speed with the Speedy Paws pass

-- Paw Market Belt ------------------------------------------------------------
Config.BELT_HALF_X = 18 -- half length of the belt loop (x axis)
Config.BELT_HALF_Z = 11 -- half width of the belt loop (z axis)
Config.BELT_WIDTH = 5 -- belt deck width
Config.BELT_Y = 0.72 -- top surface of the belt deck
Config.BELT_SPEED = 2.6 -- studs per second the belt moves
Config.BELT_SPACING = 3.2 -- seconds between new animals
Config.BELT_MAX_ITEMS = 16 -- most animals on the belt at once
Config.BELT_FIRST_DELAY = 1.2 -- seconds until the first animal (always a Cream Cat)
Config.BELT_LIFETIME_LOOPS = 1.35 -- laps before an unsold animal leaves the belt
Config.BELT_FIRST_ANIMAL = "cream_cat"
Config.BELT_PROMPT_DISTANCE = 9 -- how close a player must be to use a belt Buy prompt

-- Rival bots (single-player fun) ---------------------------------------------
Config.RIVAL_FIRST_DELAY = 45 -- seconds until the first rival appears
Config.RIVAL_INTERVAL = 50 -- seconds between rivals
Config.RIVAL_RETRY = 10 -- seconds to wait when no unlocked base has anything to steal
Config.RIVAL_APPROACH_TIME = 7 -- seconds a rival takes to sneak up to a base
Config.RIVAL_FLEE_TIME = 8 -- seconds a rival runs with a stolen animal before escaping
Config.RIVAL_SPAWN_OFFSET = 24 -- studs towards the plaza from the base centre
Config.RIVAL_TARGET_OFFSET = 13.5 -- studs from the base centre when the rival arrives
Config.RIVAL_BLOCK_BONUS = 150 -- coins for locking out or slapping a rival
-- Monetization hooks (0 keeps every button in the safe "Soon" state) -------
Config.GAMEPASSES = {
	DOUBLE_LUCK = { id = 0 },
	SPEED_BOOST = { id = 0 },
	MEGA_LOCK = { id = 0 },
}
Config.DEV_PRODUCTS = {
	SERVER_LUCKY_WAVE = { id = 0 },
}
Config.DOUBLE_LUCK_FACTOR = 1.5 -- server spawn luck multiplier while the pass owner plays
Config.LUCKY_WAVE_TIME = 60 -- seconds a Lucky Wave lasts
Config.LUCKY_WAVE_FACTOR = 2.5 -- spawn luck multiplier during a Lucky Wave

return Config
