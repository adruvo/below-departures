# Conventions for agents working in this repository

A desktop game (Steam: Windows, Linux, Steam Deck). The rules are a Rust crate, everything else is
Godot 4.7.2 (standard build, not .NET) with GDScript. Read `docs/architecture.md` first,
`docs/architecture-decisions.md` for the reasons, `docs/plan.md` for what is open.

## Hard rules

- Rules of the game live only in `native/sim`: no Godot, no clock, no global random, integers or
  fixed point, the same input gives the same day. `native/bridge` only translates. GDScript never
  decides what a bag does, what a part costs or whether something may be built: it asks `SimWorld`.
- The view changes the airport only through `Airport.order(command)` and learns what happened from
  its signals.
- Content is data in `content/`, the look of an airport too (`content/looks`). A new
  contract needs a proof by the solver bot (`cargo test -p prover`).
- Static typing everywhere. `untyped_declaration`, `unsafe_property_access`,
  `unsafe_method_access`, `unsafe_cast` and `unsafe_call_argument` are errors in `project.godot`.
  Do not lower them. Values from JSON and from the simulation are read with `Fields`.
- Clippy warnings are errors. No `allow`, no `@warning_ignore`.
- Autoloads never contain rules. No Steam calls outside `src/platform/steam_backend.gd`.
- UI text is a key from `locale/strings.csv` with both `en` and `sk` filled.
- Every screen works with keyboard, mouse and pad: set a first focus, keep focus visible, open
  modals with `UiOverlay.open` and close them with `UiOverlay.close`.
- Models, symbols, sounds, thumbnails and the icon are made by the scripts in `art/` and `tools/`.
  Change the script and run it, never the result. Script and result are committed together.
- Never use the em dash or en dash characters. Plain hyphen only.
- Commits: short imperative subject, no AI attribution, no Co-Authored-By lines.
- Never chain tests and `git push` in one command. Run, read the result, then push.
- Something unfinished is not in the build but in `docs/plan.md`. Documents change in the same
  commit as the code.
- No secrets, personal e-mail addresses or local user paths in the repository.

## Commands (from the repository root)

```
tools\build_native.cmd              build the simulation, after every change in native\
                                    (with "tools" only the one for editor and tests)
cargo fmt / clippy / test           in native\, clippy with --all-targets -- -D warnings
cargo test --release -p prover --test recorded
                                    kept runs end as they did; new hashes: docs/testing.md
cargo bench -p prover               one step of the rules with 60 000 bags
tools\lint.cmd [--fix]              gdformat, gdlint, layers, compile all scripts
tools\run_tests.cmd --headless      all Godot tests, exit code 0 = green
tools\coverage_report.cmd           every class that is not a view is named in a test
tools\autoplay.cmd [WxH] [career]   scripted player, screenshots in out\autoplay
tools\bench.cmd [blocks]            frame times of the picture
tools\moments.cmd NIGHT AIRPORT     the single long frames: saving, start and end of a day
tools\build_theme.cmd               src\ui\theme\main_theme.tres from ThemeBuilder
tools\build_symbols.cmd             flight symbols from art\symbols
tools\build_thumbnails.cmd          pictures of the parts and the app icon
tools\build_postcards.cmd           pictures of the airports for the page where one is chosen
tools\build_keepsakes.cmd           pictures of the finds and the people who sign (run signers.py first)
tools\build_showcase.cmd            the airport behind the menu, after content or save changes
python tools\build_credits.py       content\libraries.txt, after a change of native\Cargo.lock
tools\export.cmd                    release builds in build\
tools\steam_check.cmd               the Steam adapter against the running Steam client
blender -b --factory-startup --python art\blender\<bags|machines|airport|people|yards|...>.py
python art\audio\build.py           every sound again, from the recordings (once pip install -r requirements.txt)
python art\audio\play.py PIECE      one piece of music (art\audio\pieces), then check_music.py PIECE
tools\sound_film.cmd                whole days of the game as sound files, then art\audio\scenes.py
```

`GODOT_BIN` overrides the Godot executable, `CARGO_TARGET_DIR` is respected.

## Workflow

1. Make the change with tests. Rules are tested in Rust, everything else with gdUnit4.
2. Lint, then the tests of both sides.
3. Anything visible changed: run `tools\autoplay.cmd` at 1920x1080 and 1280x800 and look at the
   pictures. One picture of any situation: `godot --path . -- --shot=C:/a.png day=5 seconds=120`,
   options in `tools/shot.gd`.

## Things that cost time once

- A new `class_name` needs `godot --headless --path . --import` before scripts know it.
- Scripts started with `-s` cannot use the names of autoloads. Tools that need them are attached
  through `DevTools`.
- An open Godot holds the simulation library. Close it before `build_native.cmd` on Windows.
- Set `custom_aabb` on a MultiMesh that is filled again and again, not only on its node.
- Do not tween the position of a child of a container. `Juice.slide_in` is for anchored nodes.
- Typed parameters reject freed objects at the call. Hold possibly freed nodes in a `Variant` and
  check `is_instance_valid` first.
- gdUnit4 `scene_runner` scenes must not call `SceneRouter`: it would replace the runner. Changes
  of scene are covered by autoplay.
- glTF export writes only the active color attribute, see `finish()` in `art/blender/kit.py`.
- The mouse position comes from `InputHints.pointer`, so scripted input works without moving the
  real pointer.

## Changing shared pieces

- Save format of the profile: bump `SaveMigrations.CURRENT_VERSION`, add a step, a fixture, a test.
  The airport inside has its own version in `native/sim/src/save.rs`.
- New sound: a script in `art/audio`, a rule in `content/sounds.json`, `Audio.play(&"name")`. Trouble and the
  airport also need a caption key.
- New music: a file in `art/audio/pieces`, its name in "stages" of `content/sounds.json`, `check_music.py`. When it
  belongs to an airport outside the demo: `python tools/demo_files.py --write`.
- New setting: `SettingsData` (default, read, write, reset), setter in `Settings`, a row in
  `settings_screen.gd`, keys, tests.
- Steam: read `docs/steam-integration.md`. Tools run with `NO_STEAM=1`. Keep `FakeSteam` equal to
  the real signatures and run `tools\steam_check.cmd` after changes.
