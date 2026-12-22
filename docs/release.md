# Release

The game is sold on Steam: Windows and Linux (Steam Deck runs the Linux build). One price, no
purchases inside, no paid random rewards.

## Builds

`tools\export.cmd` writes `build\windows`, `build\linux` and the demos `build\demo_windows` and `build\demo_linux`. It needs the simulation for both
systems in `addons/simulation/bin`: `tools\build_native.cmd` builds the Windows library on Windows,
`tools/build_native.sh` the Linux one on Linux. CI builds both and uploads the finished exports, so a
release is taken from CI.

## Needs the owner

- a Steamworks partner account and the app fee; `GameConfig.STEAM_APP_ID` is Valve's test app 480
  until then
- the app, its depots and ids in `ci/steam/*.vdf`
- store page, capsule pictures, age rating, review by Valve
- a login for SteamCMD

## Steamworks

- **Achievements**: create them with the names in `GameConfig` and publish.
- **Rich presence**: the game sets `steam_display` to `#Playing_<airport>`; define these tokens.
- **Cloud**: Steam Auto-Cloud for `save.json` only. Settings belong to the machine.
- **Upload**: `steamcmd +login <account> +run_app_build <path>\ci\steam\app_build.vdf +quit`. The
  build goes to a beta branch by hand first, then to `default`.

## Before every release

- CI green, `tools\autoplay.cmd` looked at in both sizes, `career` green
- `tools\bench.cmd` within the budget
- a save of the last public version loads
- version in `project.godot` and `native/Cargo.toml`
- both exports started once by hand, one of them from Steam with the overlay
- one hour on a real Steam Deck
