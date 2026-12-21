# Steal a Paw!

A bright pastel "steal, collect and showcase" party game for Roblox. Buy original animal figures from the Paw Market belt, carry them to your base, bank the coins they produce, and raid the other bases while guarding your own with a laser shield and a slap bat.

## Features

- **Paw Market belt**: a conveyor loop that spawns ten original animal figures (`COMMON` to `SECRET`) with price, income and tier signs. The very first spawn is always a Cream Cat, so the first purchase fits inside the first ten seconds.
- **Four symmetric bases**: six display slots each (up to ten with rebirths), a collect pad that banks pending coins when you step on it, and a lock kiosk.
- **Steal and Slap**: steal from unlocked bases, run home to place the animal, and slap thieves to stun them and send your animal back where it came from.
- **Shield lock**: a pastel laser wall protects a base for 60 seconds, then needs 15 seconds to recharge.
- **Rebirth**: spend coins to gain +0.5x income, +10% spawn luck and an extra display slot, up to ten.
- **Single-player rivals**: a Mischief Bear or Sneaky Chihuahua sneaks up to an unlocked base every so often. Lock the base or slap the rival to earn a bonus; a rival that gets away takes an animal for good.
- **Global celebrations**: `LEGENDARY` and rarer spawns or catches trigger sky fireworks and an announcement banner for everyone.
- **Shop hooks**: three game passes and one developer product are wired to `Config.GAMEPASSES` / `Config.DEV_PRODUCTS`. While their IDs are `0` every button stays in a safe "Soon" state and never touches the Marketplace.
- **English and Korean text**, chosen from the player's locale, and a HUD that avoids the Roblox top bar on desktop and small phones.

## Animal roster

| Tier | Animal | Price | Income |
| --- | --- | --- | --- |
| COMMON | Cream Cat | 10c | 2/s |
| COMMON | Honey Bear | 25c | 5/s |
| RARE | Mint Cat | 80c | 16/s |
| RARE | Perky Chihuahua | 150c | 30/s |
| EPIC | Matcha Bear | 500c | 95/s |
| EPIC | Starlight Cat | 1,200c | 220/s |
| LEGENDARY | Golden Chihuahua | 4,000c | 700/s |
| LEGENDARY | Cozy Crown Bear | 10,000c | 1,700/s |
| MYTHIC | Rainbow Bear | 35,000c | 5,500/s |
| SECRET | Galaxy Chihuahua | 120,000c | 18,000/s |

Every figure is built from basic parts at runtime in [`src/server/AnimalModels.luau`](src/server/AnimalModels.luau); there are no imported models.

## Play it locally

From the repository root:

```bash
rokit install
rojo build games/steal-a-paw --output steal-a-paw.rbxl
```

Open the file in Roblox Studio and press **F5**. For multiplayer, start a local server with two to four clients from Studio's **Test** tab.

## Controls

| Action | Keyboard | Touch |
| --- | --- | --- |
| Buy from the belt / steal from a slot / lock base | Walk up and use the prompt (`E`) | Tap the prompt |
| Slap (thief or rival) | `F` | `SLAP` button |
| Rebirth | `REBIRTH` button | `REBIRTH` button |
| Lock base | `LOCK` button or the base kiosk | `LOCK` button |
| Open the shop | `SHOP` button | `SHOP` button |

## Rules

- You start with 50 coins and one of four bases.
- Animals you buy or steal float above your head until you step onto your own base, where they move into a free slot and start earning coins each second.
- Income collects into the base bank (shown on the collect pad). Step on the pad to move it into your coins.
- Only unlocked bases can be robbed. A thief who reaches their own base keeps the animal and earns a Steal.
- Slapping a thief within reach stuns and knocks them back and returns anything they took from your base to its original slot.
- After 60 seconds the shield drops and recharges for 15 seconds before it can be raised again.
- Rebirth costs 2,500 coins and triples in price each time.

## Launch settings

Roblox stores these outside the place file. Set them in the Creator Dashboard or in Studio's settings:

| Setting | Value | Reason |
| --- | --- | --- |
| Maximum players per server | **4** | One base per player. Extra players can still watch and walk around. |
| Devices | Computer, phone, tablet | Touch devices get the round `SLAP` button. |

## Monetization

| Hook | Key | Effect when a real ID is set |
| --- | --- | --- |
| Game pass | `DOUBLE_LUCK` | Server spawn luck x1.5 while the owner is in the server |
| Game pass | `SPEED_BOOST` | Owner walks at 24 studs/s |
| Game pass | `MEGA_LOCK` | Owner's shield lock lasts 120 seconds |
| Developer product | `SERVER_LUCKY_WAVE` | Server spawn luck x2.5 for 60 seconds |

Put the real product IDs in [`src/shared/Config.luau`](src/shared/Config.luau). `MonetizationService` guards every Marketplace call, so placeholder IDs never raise an error.

## Code map

| Path | Contents |
| --- | --- |
| [`src/shared/Config.luau`](src/shared/Config.luau) | Every tuning value: economy, bases, belt, rivals, shop hooks |
| [`src/shared/Roster.luau`](src/shared/Roster.luau) | Tiers, spawn weights, the ten animals and their colours |
| [`src/shared/Economy.luau`](src/shared/Economy.luau) | Pure income, rebirth and number-formatting rules |
| [`src/shared/Strings.luau`](src/shared/Strings.luau) | English and Korean text |
| [`src/shared/HudLayout.luau`](src/shared/HudLayout.luau) | Responsive HUD geometry checked by tests |
| [`src/server/WorldBuilder.luau`](src/server/WorldBuilder.luau) | Lighting, belt, bases and scenery generated at startup |
| [`src/server/AnimalModels.luau`](src/server/AnimalModels.luau) | Original cat, bear and chihuahua figures and tier auras |
| [`src/server/BeltService.luau`](src/server/BeltService.luau) | Belt motion, spawning and buying |
| [`src/server/BaseService.luau`](src/server/BaseService.luau) | Coins, slots, collect pad, shield lock, carrying and rebirth |
| [`src/server/StealService.luau`](src/server/StealService.luau) | Steal prompts and the slap bat |
| [`src/server/RivalBotService.luau`](src/server/RivalBotService.luau) | Single-player rival bots |
| [`src/server/MonetizationService.luau`](src/server/MonetizationService.luau) | Game passes, developer products and receipt handling |
| [`src/client`](src/client) | HUD, fireworks and coin popups, input and the frame loop |
| [`tests`](tests) | Headless tests, including a full buy -> collect -> steal -> slap -> rebirth simulation |

## Known limitations

- Multiplayer feel (character physics, ProximityPrompt tap targets and rendering) has not been checked in Roblox Studio from this repository's test environment.
- Belt prompt text is English only; the HUD is localized.
- Robux purchases are untested until real product IDs are configured.
- Nothing is saved between sessions yet: coins, rebirths and collections reset when a player leaves.
