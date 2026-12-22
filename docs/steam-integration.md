# Steam integration

The game talks to the real Steam API through the GodotSteam GDExtension. This page says
what is in the repository, what was checked against a running Steam client, and what
could not be checked.

## What is used

| Piece | Version | Where |
| --- | --- | --- |
| GodotSteam GDExtension | 4.24 (Steamworks SDK 1.65, Godot 4.4 or newer) | `addons/godotsteam/` |
| Steam singleton | class `Steam` | used only by `src/platform/steam_backend.gd` |

Game code never sees any of it. It asks `Platform.backend` (`PlatformBackend`).

## Binaries are fetched, not committed

`addons/godotsteam/` in git holds only `godotsteam.gdextension` (trimmed to Windows x86_64
and Linux x86_64) and GodotSteam's MIT `license.md`. The libraries are ignored by git and
downloaded by a script:

```
tools\fetch_godotsteam.cmd        Windows (also called by export.cmd and steam_check.cmd)
sh tools/fetch_godotsteam.sh      Linux, used by CI
```

Both download the release archive `godotsteam-4.24-gdextension-plugin-4.4.zip` from
https://codeberg.org/godotsteam/godotsteam/releases, compare its SHA-256 with the pinned
value and copy `win64/` and `linux64/` into `addons/godotsteam/`.

Why: GodotSteam itself is MIT and may be committed. But `steam_api64.dll` and
`libsteam_api.so` are Valve's. The Steamworks SDK Access Agreement (section 1.1 b) allows a
licensee to "reproduce and distribute" the SDK redistributables "along with the Licensee
Software in object code form". A public source template is not a game build, so that
permission does not clearly cover it. GodotSteam does the same: its source repository holds
no Steam libraries, they ship only inside the release archives. Shipping the two files
inside an exported game is exactly what the agreement allows, and the export does that.

To update GodotSteam: change the version and checksum in both fetch scripts, run
`tools\fetch_godotsteam.cmd --force`, run `tools\steam_check.cmd`, and check the method
list at the end of this page against the new release.

A clone without the binaries still runs: Godot prints three "GDExtension dynamic library
not found" errors at start and the game uses `NullBackend`.

## How the backend is chosen

`PlatformFactory.create()` returns `SteamBackend` only when all of this holds, else
`NullBackend`:

1. the extension is loaded (class and singleton `Steam` exist);
2. the game was not started with `--no-steam` (before or after `--`) and the environment
   variable `NO_STEAM` is not `1`;
3. `Steam.steamInitEx(app_id, false)` answers status 0. With Steam not running the status
   is 2 and the log says `Steam not used: ...`.

The app id is `GameConfig.STEAM_APP_ID`. GodotSteam puts it into the process environment
itself, so no `steam_appid.txt` is needed for development runs (the file stays in
`.gitignore`; never ship one). When Steam starts the game, Steam has already set
`SteamAppId`; the backend then passes 0 so the id Steam chose is kept.

All `tools\*.cmd` scripts set `NO_STEAM=1` (in `tools\_godot.cmd`), so tests, screenshots
and benchmarks never touch a real Steam account. Only `tools\steam_check.cmd` turns Steam on.
A normal editor or exported run with Steam open does use Steam: with app id 480 friends see
"Spacewar" while the game runs.

## What was verified against the real Steam client

`tools\steam_check.cmd` runs the `Platform` autoload headless against the running client with app
480 (Spacewar): init, setting, reading and clearing the achievement `ACH_WIN_ONE_GAME`, rich
presence, shutdown. The same calls passed on 2026-12-12 in the shared template this adapter comes
from. The trimmed check of this repository has not been run yet, see `docs/plan.md`.

Not checkable on app 480: the overlay (`activateGameOverlayToStore`) exists only in a game that Steam
started. Without it the store page opens in the browser.

The leaderboards (`findOrCreateLeaderboard`, `uploadLeaderboardScore`, `downloadLeaderboardEntries` and
their three signals) were compared with the method list of the installed extension 4.24. They have never
run against a Steam client. There is one board a day, `daily_<days since 1970>`, highest score first.

## GodotSteam calls the adapter makes

`steamInitEx(app_id, embed_callbacks) -> {status, verbal}`, `steamShutdown`, `run_callbacks`,
`setAchievement(name)`, `getAchievement(name) -> {ret, achieved}`, `storeStats`,
`isOverlayEnabled`, `activateGameOverlayToStore(app_id, flag)`, `setRichPresence(key, value)`,
`clearRichPresence`. There is no `requestCurrentStats` since SDK 1.61.
