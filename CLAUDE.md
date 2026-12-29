# Neon City

Project coordinates and standing rules for agents working in this repository.

## Coordinates

| Field | Value |
| --- | --- |
| Name | Neon City |
| Owner | Lbviscontigamer (User ID: 5800674048) |
| Universe ID | 10796501885 |
| Root Place ID | 92448206749817 |
| Experience URL | https://www.roblox.com/games/92448206749817 |
| Creator Hub | https://create.roblox.com/dashboard/creations/experiences/10796501885/overview |
| GitHub (public) | https://github.com/clebervisconti/roblox-neon-city |
| TIGER local path | `/Users/clebervisconti/Library/Mobile Documents/com~apple~CloudDocs/Cyberlabs/Games/roblox-neon-city` |

Builders: Cleber Visconti and Lorenzo (11). Workflow: Rojo for Luau, Roblox Studio for the place, playtest before publish.

## Standing rules

- Kid-friendly Roblox game for ages 9–14, built with Lorenzo, 11.
- Portuguese-only (PT-BR) for all player-facing UI, prompts, signs, and text.
- Free game. No Robux, no paid monetization, no gore.
- Clean gameplay HUD. No center menus blocking gameplay.
- Public GitHub repository: never commit secrets, API keys, tokens, or sensitive/private personal data.
- Keep prior live revisions for rollback. Audit, review, and playtest changes before publishing.
- Roblox Open Cloud publishing uses the `roblox-open-cloud-api-key` secret in 1Password, once Universe 10796501885 is added to its permissions. Never put the key value in the repo, chat, or Project docs.

## Rojo

`default.project.json` maps `src/shared` to ReplicatedStorage, `src/server` to ServerScriptService, and `src/client` to StarterPlayerScripts.

Serve with `rojo serve default.project.json`, then connect from Roblox Studio.
