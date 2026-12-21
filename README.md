# roblx

Roblox games built, tested and deployed from code.

Each game's map, scripts and settings live in this repository. Merging to `main` tests every game, builds the ones that changed and publishes them to Roblox.

## Games

| Game | Genre | Status |
| --- | --- | --- |
| [Paw Drift!](games/paw-drift) | Arcade kart racing for desktop and mobile | In development |
| [Steal a Paw!](games/steal-a-paw) | Steal, collect and showcase cute animal figures | In development |

## Quick start

You need [Roblox Studio](https://create.roblox.com) and [Rokit](https://github.com/rojo-rbx/rokit), which installs the pinned toolchain.

```bash
git clone https://github.com/SungminBTC/roblx.git
cd roblx
rokit install
rojo build games/paw-drift --output paw-drift.rbxl
```

Open `paw-drift.rbxl` in Studio and press **F5**. For live syncing while you edit:

```bash
rojo plugin install          # once
rojo serve games/paw-drift   # then press Connect in Studio's Rojo plugin
```

## Repository layout

```
games/<game>/       One folder per game: source, tests, docs and Roblox IDs
packages/common/    Code shared by every game
templates/game/     Starting point for new games
tools/testing/      Headless Roblox test environment
scripts/            Validation, scaffolding and publishing
docs/               Guides that apply to every game
```

## Common tasks

| Task | Command |
| --- | --- |
| Run all tests | `lune run tools/testing/run.luau` |
| Check game metadata | `python3 scripts/validate.py` |
| Create a game | `python3 scripts/new_game.py my-game "My Game"` |
| Format | `stylua .` |
| Lint | `selene games packages templates` |

## Documentation

- [Architecture](docs/architecture.md): how the repository and the games are structured
- [Adding a game](docs/adding-a-game.md)
- [Testing](docs/testing.md)
- [Deployment](docs/deployment.md): Roblox setup, releases and rollbacks
- [Contributing](CONTRIBUTING.md)

## License

Copyright (c) 2026 SungminBTC. All rights reserved. See [LICENSE](LICENSE).
