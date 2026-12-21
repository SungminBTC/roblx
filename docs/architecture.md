# Architecture

## Principles

**The repository is the source of truth.** A place file is a build output. `rojo build` turns a game folder into a complete, playable place, which is what gets published.

**Games are independent.** Each has its own project file, tests, version and Roblox IDs. Games may use `packages/`, but never each other.

**Rules are separate from Roblox.** Calculations such as kart handling and lap validation live in modules that never touch Instances, so they can be tested without Studio.

## A game folder

```
games/<game>/
  game.json               Name, version and Roblox IDs
  default.project.json    Maps files to the Roblox data model
  src/shared/             Config, text and pure logic   -> ReplicatedStorage.Shared
  src/server/             Map building and rules        -> ServerScriptService.Server
  src/client/             Input, UI and camera          -> StarterPlayerScripts.Client
  tests/                  *.spec.luau files
```

`packages/common/src` is mounted as `ReplicatedStorage.Common` in every game.

Each side has one entry point, `Main.server.luau` or `Main.client.luau`. Everything else is a ModuleScript with a single responsibility.

## Why maps are generated at startup

Paw Drift's map is about 1,750 parts computed from a list of curve points. The server builds it when it starts, which keeps the track reviewable in a diff and testable in CI. If a future game has a hand-made map, save it as an `.rbxm` model in the game folder and reference it from `default.project.json`.

## Delivery

```
pull request ──> CI: validate, test, build
merge to main ─> CI ─> select changed games ─> build ─> publish to Roblox
```

A change to a game deploys that game. A change to `packages/` or `rokit.toml` deploys every game. Changes to documentation and tests deploy nothing.
