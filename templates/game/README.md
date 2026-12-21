# {{NAME}}

One or two sentences on what the player does and why it is fun.

## Play it locally

```bash
rokit install
rojo build games/{{SLUG}} --output {{SLUG}}.rbxl
```

Open the file in Roblox Studio and press **F5**.

## Code map

| Path | Contents |
| --- | --- |
| `src/shared` | Tuning values and pure game logic |
| `src/server` | Map setup and authoritative rules |
| `src/client` | Input, UI and camera |
| `tests` | Headless tests |
