# Changelog

## 1.4.0 - 2026-12-21

### Added

- Scenery across the whole map: 112 trees, bushes and flower beds, a ring of 20 distant hills, two roofed grandstands with 36 bobbing spectators, 12 lamps, flag poles, tyre walls, 14 barrier banners with original paw-print art, four checkpoint portals, and an infield with a pond fountain, two pit tents and a control tower.
- Driving effects: blue-to-orange drift sparks, drift smoke, skid trails, exhaust flames (orange for mini-turbos, mint for boost pads, cyan for N2O), a subtle screen-edge speed-line overlay and pulsing boost-pad chevrons.
- Detail pass on the karts: front splitter, diffuser fins, side trim, twin exhausts, end plates, brake light bar, steering wheel, hub caps and a boost antenna.
- Mascot pedestals got a neon rim and a small flag at each photo spot.
- Toolbox swap hooks for karts, trees, bushes, flowers and grandstands through `ServerStorage.CustomAssets`, documented in `docs/toolbox-swap-guide.md`.

### Changed

- Lighting is brighter arcade daylight, with clouds, bloom, sun rays and stronger colour correction.
- Mascots moved to photo spots clear of the grandstands and barriers, and the crowd bobs along with them.
- Camera adds a short FOV kick and a small pull-back during boosts.
- HUD layout is computed in one place (`HudLayout`) for every screen size and reads the Roblox top-bar inset.

### Fixed

- The `Paw Drift!` badge is centred below the Roblox top bar instead of hiding behind the corner menu and chat icons.
- The bottom-right race panel is anchored to the corner with its contents re-padded, so nothing is clipped off the right edge.
- Roblox's built-in VehicleSeat "Speed 0" bar is turned off on the server and again on the client.
- The key hint is a centred, auto-scaling strip with shorter text that stays on screen on narrow viewports.

## 1.3.0 - 2026-12-21

### Added

- The server now builds the map when it starts, so a deployed place no longer depends on a one-time Studio script.
- English text, with Korean for Korean players.
- Players who join while every kart is taken get the next free one.

### Changed

- The code is split into tested modules. Handling, track, HUD layout and visuals match 1.2.

### Fixed

- A slower lap in a later race no longer replaces a player's best time.

## 1.2.0

- Named the game Paw Drift! and added the title sign and HUD badge.
- Added twelve original mascots with idle animation.

## 1.1.0

- Added touch controls and a HUD that adapts to small screens.

## 1.0.0

- First playable version, with a circuit, two karts, drifting, boosts and lap timing.
