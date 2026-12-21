# Tuning guide

All values are in [`src/shared/Config.luau`](../src/shared/Config.luau). Change a number, run the tests, then try it in Studio.

## Start here

| Value | Default | Effect |
| --- | --- | --- |
| `MAX_SPEED` | `78` | Top speed in studs/s. Around 60 suits beginners and 90 feels fast. |
| `DRIFT_SLIP` | `0.50` | How far the kart leans sideways in a drift, in radians |
| `DRIFT_TURN_RATE` | `2.95` | Higher values take hairpins more tightly |
| `BOOST_POWER` | `1.38` | Mini-turbo speed, as a multiple of `MAX_SPEED` |
| `DRIFT_CHARGE_BLUE` | `0.70` | Drift charge needed for a blue mini-turbo |
| `DRIFT_CHARGE_ORANGE` | `1.55` | Drift charge needed for an orange mini-turbo |

Charge builds by up to `DRIFT_CHARGE_RATE` per second. It builds more slowly below top speed or with neutral steering.

## Handling

| Value | Default | Effect |
| --- | --- | --- |
| `ACCEL`, `BRAKE` | `58`, `120` | Acceleration and braking in studs/s² |
| `TURN_RATE` | `1.72` | Steering without a drift, in rad/s |
| `DRIFT_MIN_SPEED` | `22` | Speed needed to start a drift |
| `DRIFT_SPEED_KEEP` | `0.95` | Share of top speed kept while drifting |

## Boosts

| Value | Default | Effect |
| --- | --- | --- |
| `N2O_POWER`, `N2O_TIME` | `1.52`, `1.65` | Stored boost strength and duration in seconds |
| `N2O_MAX` | `2` | Stored boost slots. The HUD has room for two. |
| `PAD_POWER`, `PAD_TIME` | `1.42`, `1.7` | Boost pad strength and duration |

When boosts overlap, the kart keeps the stronger power and the longer time.

## Race and controls

| Value | Default | Effect |
| --- | --- | --- |
| `TOTAL_LAPS` | `3` | Laps per race |
| `FINISH_RESET_DELAY` | `6` | Seconds before the grid resets |
| `MOBILE_AUTO_GAS` | `true` | Whether touch players start with auto-throttle on |
| `FORCE_TOUCH_CONTROLS` | `false` | Set to `true` to preview the touch buttons on a computer |

Keep `FORCE_TOUCH_CONTROLS` off when you commit. It would show the buttons to every desktop player.

## Mascots

| Value | Default | Effect |
| --- | --- | --- |
| `ENABLE_MASCOTS` | `true` | Builds and animates the mascots |
| `MASCOT_ANIM_RANGE` | `420` | Distance in studs beyond which mascots stop moving |
| `MASCOT_ANIM_MAX_PARTS` | `360` | Most parts animated per frame (mascots plus grandstand crowd). Lower it if phones struggle. |

## Scenery and effects (v1.4)

| Value | Default | Effect |
| --- | --- | --- |
| `ENABLE_SCENERY` | `true` | Builds trees, hills, grandstands, trackside props and landmarks |
| `EFFECTS_ENABLED` | `true` | Drift sparks, smoke, skid trails and exhaust flames |
| `SPEED_LINES_ENABLED` | `true` | Subtle screen-edge lines during boosts |
| `DRIFT_SPARK_COLOR_BLUE`, `DRIFT_SPARK_COLOR_ORANGE` | sky blue, orange | Spark colour for charge tier 1 and tier 2 |
| `EXHAUST_COLOR_TURBO`, `EXHAUST_COLOR_N2O`, `EXHAUST_COLOR_PAD` | orange, cyan, mint | Exhaust flame colour per boost type |
| `PAD_PULSE_SPEED` | `5.5` | Wave speed of the boost-pad chevron pulse |
| `BOOST_FOV_KICK` | `7` | Extra degrees of FOV that pop in when a boost starts |
| `BOOST_CAMERA_PULLBACK` | `2.2` | Studs the camera eases back during a boost |
