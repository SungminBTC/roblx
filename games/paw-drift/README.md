# Paw Drift!

An arcade kart racer for Roblox. Hold a drift to charge a mini-turbo, bank N2O boosts and race three laps past a cheering crowd of cats, bears and chihuahuas.

![Concept art of two karts racing past the mascots](docs/images/concept.jpg)

*Concept art, not an in-game screenshot.*

## Features

- Drifting with blue and orange mini-turbos, stored N2O and boost pads
- Keyboard and multi-touch controls, with one-handed auto-throttle on mobile
- Server-checked checkpoints, lap times and a leaderboard
- Twelve original animated mascots on photo-spot pedestals
- A full circuit world: 112 trees, bushes and flower beds, 20 distant hills, two roofed grandstands with a cheering crowd, lamps, flags, tyre walls, checkpoint portals, barrier banners, and an infield pond fountain, pit tents and control tower
- Driving juice: drift sparks that shift from blue to orange, smoke, skid trails, exhaust flames, boost FOV kick, speed lines and pulsing boost pads
- Drop-in Toolbox slots for karts, foliage and grandstands (see the [Toolbox swap guide](docs/toolbox-swap-guide.md))
- English and Korean text, chosen from the player's locale

## Play it locally

From the repository root:

```bash
rokit install
rojo build games/paw-drift --output paw-drift.rbxl
```

Open the file in Roblox Studio and press **F5**. To race two players, start a local server with two clients from Studio's **Test** tab.

## Controls

| Action | Keyboard | Touch |
| --- | --- | --- |
| Accelerate | `W` / `Up` | Automatic; `AUTO` toggles it |
| Brake, reverse | `S` / `Down` | `BRK` |
| Steer | `A` `D` / `Left` `Right` | `<` `>` |
| Drift | Hold `Shift` or `Space` while steering | Hold `DRIFT` while steering |
| Use N2O | `E` / `Ctrl` | `N2O` |
| Return to the last gate | `R` | `R` |

Releasing a charged drift fires the mini-turbo and stores one N2O. At top speed the blue charge takes about 0.7 seconds and the orange about 1.6.

## Rules

- The timer starts when you cross the start line.
- Checkpoints count only in order, so laps cannot be skipped.
- Six seconds after every racer finishes, the grid resets for a new race.

## Launch settings

Roblox stores these outside the place file. Set them in the Creator Dashboard or in Studio's settings:

| Setting | Value | Reason |
| --- | --- | --- |
| Maximum players per server | **2** | One per kart. Extra players wait for a free kart. |
| Devices | Computer, phone, tablet | There are no gamepad controls yet. |

To support more players, add karts to `KARTS` in [`TrackLayout.luau`](src/shared/TrackLayout.luau) and raise the maximum to match.

## Code map

| Path | Contents |
| --- | --- |
| [`src/shared/Config.luau`](src/shared/Config.luau) | Every tuning value; see the [tuning guide](docs/tuning.md) |
| [`src/shared/TrackLayout.luau`](src/shared/TrackLayout.luau) | Circuit shape, gates, pads, grid and mascot positions |
| [`src/shared/HudLayout.luau`](src/shared/HudLayout.luau) | Responsive HUD and touch-button rectangles (badge, panel, hint) |
| [`src/shared/DriveModel.luau`](src/shared/DriveModel.luau) | Kart handling, drift and boosts |
| [`src/shared/LapTracker.luau`](src/shared/LapTracker.luau) | Lap and checkpoint rules |
| [`src/shared/Strings.luau`](src/shared/Strings.luau) | Player-facing text |
| [`src/server/World`](src/server/World) | Builds the track, karts, scenery, mascots and lighting |
| [`src/server/Race`](src/server/Race) | Kart assignment and race flow |
| [`src/client`](src/client) | Input, driving, HUD, touch controls, camera, effects and animation |
| [`docs/toolbox-swap-guide.md`](docs/toolbox-swap-guide.md) | How to swap Toolbox models into `ServerStorage.CustomAssets` |

## How driving works

The player's client owns its kart's physics, which keeps steering responsive. `DriveModel` calculates speed and heading, and `KartController` applies them through a `LinearVelocity` and an `AngularVelocity`. Constant downforce replaces gravity, so karts cannot flip.

The server decides progress. Every frame, it checks whether a kart has crossed its next gate.

## Known limitations

- Speed is not verified on the server, so a cheating client could drive too fast. Add a speed check before introducing rewards or global leaderboards.
- An idle player who has started a race delays the grid reset until they finish or leave.
- Times are not saved between sessions.

## Custom assets (Toolbox)

The world is generated from code, but every visible slot can be replaced with a
Studio Toolbox model without touching the code. Drop a `Model` named `Kart_Blue`,
`Kart_Red`, `Tree_Round`, `Tree_Blossom`, `Tree_Pine`, `Bush`, `Flower`,
`Grandstand_Main` or `Grandstand_Infield` into `ServerStorage.CustomAssets`.
The builder clones it in place of the procedural model and wires up welding,
physics, effects and anchoring automatically.

See [docs/toolbox-swap-guide.md](docs/toolbox-swap-guide.md) (Korean) for the full
checklist, legal notes and troubleshooting.

## Mascots

The cat, bear and chihuahua are original designs made only from basic parts. To add one, create a module in [`src/server/World/Mascots`](src/server/World/Mascots), register it in `MascotBuilder.luau` and place it in `TrackLayout.luau`. Tests check that mascots stay clear of the track. Each pedestal carries a neon rim and a small flag; keep mascot `lateral` at 32 studs or more so the scaled pedestal stays clear of the barrier.
