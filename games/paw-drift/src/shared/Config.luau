--[[
	Config
	Every gameplay tuning value for Paw Drift! lives here.
	See docs/tuning.md for guidance. Most-used knobs: MAX_SPEED, DRIFT_SLIP,
	BOOST_POWER, MOBILE_AUTO_GAS, ENABLE_MASCOTS.
]]

local Config = {}

-- Identity -------------------------------------------------------------------
Config.GAME_TITLE = "Paw Drift!" -- arch sign, HUD badge and log prefix

-- Driving --------------------------------------------------------------------
Config.MAX_SPEED = 78 -- top speed (studs/s, roughly km/h)
Config.DOWNFORCE = 6 -- constant downward velocity (studs/s) that keeps karts on the road
Config.ACCEL = 58 -- acceleration (studs/s^2)
Config.BRAKE = 120 -- braking deceleration (studs/s^2)
Config.REVERSE_SPEED = 24 -- top reverse speed
Config.COAST_DECEL = 26 -- deceleration with no throttle
Config.OVERSPEED_DECEL = 46 -- how fast excess speed bleeds off after a boost

-- Steering -------------------------------------------------------------------
Config.TURN_RATE = 1.72 -- maximum grip turn rate (rad/s)
Config.FULL_TURN_SPEED = 32 -- steering has full authority above this speed
Config.MIN_TURN_SPEED = 5 -- steering has no authority below this speed

-- Drift and mini-turbo -------------------------------------------------------
Config.DRIFT_SLIP = 0.50 -- maximum slip angle (rad, about 29 degrees)
Config.DRIFT_TURN_RATE = 2.95 -- maximum yaw rate while drifting (rad/s)
Config.DRIFT_STEER_BASE = 0.56 -- share of the drift turn rate at neutral steering
Config.DRIFT_STEER_GAIN = 0.44 -- share added when steering fully into the drift
Config.DRIFT_MIN_SPEED = 22 -- minimum speed needed to start a drift
Config.DRIFT_SPEED_KEEP = 0.95 -- top-speed multiplier while drifting
Config.DRIFT_SLIP_RATE = 2.4 -- how fast the slip angle reaches its target (rad/s)
Config.DRIFT_SLIP_NEUTRAL = 0.55 -- slip target share when steering neutral or outwards
Config.DRIFT_CHARGE_RATE = 1.0 -- gauge charge per second
Config.DRIFT_CHARGE_BLUE = 0.70 -- charge needed for a blue mini-turbo
Config.DRIFT_CHARGE_ORANGE = 1.55 -- charge needed for an orange mini-turbo
Config.GRIP_SLIP_RECOVER = 11 -- how fast slip returns to zero after a drift (rad/s)

-- Boosts ---------------------------------------------------------------------
Config.BOOST_POWER = 1.38 -- mini-turbo speed multiplier
Config.BOOST_ACCEL = 165 -- acceleration while boosting
Config.MINI_TURBO_BLUE_TIME = 0.85 -- seconds
Config.MINI_TURBO_ORANGE_TIME = 1.45 -- seconds
Config.N2O_POWER = 1.52 -- stored booster speed multiplier
Config.N2O_TIME = 1.65 -- seconds
Config.N2O_MAX = 2 -- stored booster slots
Config.N2O_PER_DRIFT = 1 -- slots earned per mini-turbo
Config.PAD_POWER = 1.42 -- boost pad speed multiplier
Config.PAD_TIME = 1.7 -- seconds

-- Race rules -----------------------------------------------------------------
Config.TOTAL_LAPS = 3
Config.PAD_COOLDOWN = 1.6 -- seconds before the same kart can use a pad again
Config.FINISH_RESET_DELAY = 6 -- seconds between the last finish and the grid reset
Config.STUDS_TO_KMH = 1.008 -- 1 stud is about 0.28 m

-- Touch controls -------------------------------------------------------------
Config.FORCE_TOUCH_CONTROLS = false -- true shows touch buttons on desktop, for previewing
Config.MOBILE_AUTO_GAS = true -- AUTO throttle default on touch devices

-- Mascots --------------------------------------------------------------------
Config.ENABLE_MASCOTS = true -- false skips both building and animating mascots
Config.MASCOT_BOUNCE_ENABLED = true -- vertical bounce of heads, faces and flags
Config.MASCOT_BOUNCE_HEIGHT = 0.16 -- base amplitude (studs), scaled per part by MascotAmp
Config.MASCOT_BOUNCE_SPEED = 2.4 -- angular frequency (rad/s)
Config.MASCOT_SWAY_ENABLED = true -- sideways sway of tails, arms and scarf ends
Config.MASCOT_SWAY_DEGREES = 5 -- base tilt (degrees), scaled per part by MascotSway
Config.MASCOT_ANIM_RANGE = 420 -- mascots further than this from the camera are skipped
Config.MASCOT_ANIM_MAX_PARTS = 360 -- cap on parts updated per frame

-- Scenery --------------------------------------------------------------------
Config.ENABLE_SCENERY = true -- trees, hills, grandstands and trackside props

-- Driving effects (juice) -----------------------------------------------------
Config.EFFECTS_ENABLED = true -- drift sparks/smoke, skid trails, exhaust flames
Config.SPEED_LINES_ENABLED = true -- subtle edge lines while boosting
Config.DRIFT_SPARK_COLOR_BLUE = Color3.fromRGB(95, 180, 255)
Config.DRIFT_SPARK_COLOR_ORANGE = Color3.fromRGB(255, 156, 54)
Config.EXHAUST_COLOR_TURBO = Color3.fromRGB(255, 170, 60)
Config.EXHAUST_COLOR_N2O = Color3.fromRGB(90, 220, 255)
Config.EXHAUST_COLOR_PAD = Color3.fromRGB(110, 255, 200)
Config.PAD_PULSE_SPEED = 5.5 -- boost-pad chevron wave speed (rad/s)

-- Camera ---------------------------------------------------------------------
Config.CAMERA_DISTANCE = 21
Config.CAMERA_HEIGHT = 8.5
Config.CAMERA_LOOK_HEIGHT = 2.2
Config.CAMERA_YAW_RATE = 7 -- how fast the camera follows the travel direction
Config.BASE_FOV = 70 -- boosts widen this further
Config.BOOST_FOV_KICK = 7 -- extra degrees that fade in quickly when a boost starts
Config.BOOST_CAMERA_PULLBACK = 2.2 -- studs the camera eases back during a boost

return Config
