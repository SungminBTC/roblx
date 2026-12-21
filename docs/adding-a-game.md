# Adding a game

1. Create it from the template:

   ```bash
   python3 scripts/new_game.py my-game "My Game"
   ```

2. Open it in Studio:

   ```bash
   rojo build games/my-game --output my-game.rbxl
   ```

3. Replace the sample code. Keep tuning values in `src/shared/Config.luau`.
4. Fill in the game's `README.md` and add a row to the table in the root [README](../README.md).
5. Run `python3 scripts/validate.py` and the [tests](testing.md).
6. When it is ready for players, [link it to Roblox](deployment.md#link-a-game).

CI tests and builds the new game automatically. It is not published until its `game.json` has Roblox IDs.

## Sharing code

Move a module to `packages/common/src` once a second game needs it. A change there redeploys every game, so keep the package small and well tested.
