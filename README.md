# Neon City

Open-source Roblox experience built by **Cleber Visconti** and **Lorenzo (11)**. Kid-friendly for ages **9–14**.

Player-facing UI, prompts, signs, and text are **Portuguese-only (PT-BR)**.

## Experience

| Field | Value |
| --- | --- |
| Name | Neon City |
| Owner | Lbviscontigamer (User ID: 5800674048) |
| Universe ID | 10796501885 |
| Root Place ID | 92448206749817 |
| Experience | https://www.roblox.com/games/92448206749817 |
| Creator Hub | https://create.roblox.com/dashboard/creations/experiences/10796501885/overview |
| GitHub | https://github.com/clebervisconti/roblox-neon-city |

## Standing rules

- Kid-friendly for ages 9–14, built with Lorenzo (11).
- Portuguese-only (PT-BR) for all player-facing text.
- Free game. No Robux, no paid monetization, no gore.
- Clean gameplay HUD. No center menus blocking gameplay.
- Public repository: never commit secrets, API keys, tokens, or private personal data.
- Keep prior live revisions for rollback. Audit, review, and playtest before publishing.

## Workflow

Edit Luau in this repo with **Rojo**. Build the place in **Roblox Studio**. Sync scripts, playtest, then iterate.

After this scaffold, import the existing Neon City place from Roblox Studio and continue from there.

## Rojo layout

```text
src/
  client/          StarterPlayerScripts
  server/          ServerScriptService
  shared/          ReplicatedStorage
default.project.json
```

`default.project.json` maps:

- `src/shared` → ReplicatedStorage
- `src/server` → ServerScriptService
- `src/client` → StarterPlayerScripts

## Serve and sync

Install [Rojo](https://rojo.space/docs/v7/getting-started/installation/) and the Rojo Studio plugin, then from the repo root:

```bash
rojo serve default.project.json
```

In Roblox Studio, open the Neon City place, connect the Rojo plugin to the serve session, and sync. Playtest in Studio before any publish.
