# Deployment

## Link a game

Do this once per game. Until then, its deploys are skipped.

1. **Create the experience.** Build the game, open the file in Studio and choose **File > Publish to Roblox**. Keep it private for now.
2. **Record its IDs.** Copy the universe ID and the start place ID from the [Creator Dashboard](https://create.roblox.com/dashboard/creations) into the game's `game.json`:

   ```json
   "roblox": { "universeId": 1234567890, "placeId": 9876543210 }
   ```

   IDs are not secret. Two games can never share a place ID.
3. **Check the game's launch settings.** Its README lists any that Roblox stores outside the place file, such as the maximum number of players.

## Set up the API key

Do this once for the repository.

1. In the Creator Dashboard, create an [API key](https://create.roblox.com/docs/cloud/auth/api-keys) under a user account. The publishing API does not accept group-owned keys.
2. Add the **universe** permission with the **publish** operation (`universe:publish`). To upload versions without publishing them, also add **universe-places** with **write**.
3. Restrict the key to the games in this repository. Add each new game to it later.
4. In GitHub, open **Settings > Environments > production** and add the key as a secret named `ROBLOX_API_KEY`.

To approve each release by hand, add yourself as a required reviewer on the `production` environment, if your GitHub plan offers it.

## Release

Merge to `main`. The **Deploy** workflow tests everything, then publishes the games that changed.

Servers that are already running keep the old version. To move players over, restart the experience's servers from the Creator Dashboard.

To deploy a game again, or to upload a version for review, run the **Deploy** workflow by hand. Turn off **Make the version live** to save the version without publishing it.

> [!WARNING]
> A deploy replaces the whole place. Changes made only in Studio are overwritten, so bring them into the repository first.

## Roll back

Revert the commit and merge the revert. For an urgent fix, restore an earlier version from the place's version history in the Creator Dashboard, then revert the commit so that the next deploy does not bring the problem back.

## Deploy from your computer

```bash
rojo build games/paw-drift --output paw-drift.rbxl
ROBLOX_API_KEY=... python3 scripts/publish.py paw-drift paw-drift.rbxl --save-only
```

## Troubleshooting

| Message | Fix |
| --- | --- |
| `has no Roblox IDs in game.json` | [Link the game](#link-a-game) |
| `ROBLOX_API_KEY is not set` | Add the secret to the `production` environment |
| `HTTP 401` or `HTTP 403` | Check that the key is active, has the right permission and includes this game |
| `still processing the upload` | Check the version history before retrying, as the version may already exist |

Roblox does not update some instance types through this API, including `EditableMesh`, `PartOperation` (unions) and `SurfaceAppearance`. Publish those from Studio. See the [API guide](https://create.roblox.com/docs/cloud/guides/usage-place-publishing).
