# Contributing

## Workflow

1. Branch from `main`.
2. Make the change, with tests for any new behaviour.
3. Run the checks below.
4. Open a pull request. CI must pass before merging.

Merging to `main` publishes the affected games to live players, so keep `main` releasable.

## Checks

```bash
python3 scripts/validate.py
python3 -m unittest discover -s scripts/tests
lune run tools/testing/run.luau
stylua .
selene games packages templates
```

Formatting and lint results are advisory in CI. The other checks are required.

For anything that affects handling, layout or visuals, also playtest in Studio. The headless tests have no collisions or rendering.

## Code conventions

- Put tuning values in the game's `Config` module, not in the code that uses them.
- Put rules and calculations in `src/shared` modules that do not touch Instances. They are the easiest to test.
- Treat everything a client sends as untrusted. The server decides race progress and rewards.
- Build maps from code or files in the repository. Anything added only in Studio is lost on the next deploy.
- Put player-facing text in the game's `Strings` module, in every supported language.
- Comment on why the code does something, not on what it does.

## Commits and releases

Write commit subjects in the imperative and prefix them with the area, such as `paw-drift: widen the first corner`.

For a player-visible change, bump `version` in the game's `game.json` and add an entry to its `CHANGELOG.md`.
