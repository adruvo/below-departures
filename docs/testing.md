# Testing

| Layer | Command | What it proves |
| --- | --- | --- |
| Rules | `cargo test` in `native\` | units, properties, replays, every contract can be won |
| Rules, speed | `cargo bench -p prover` | one tick and one snapshot with 60 000 bags |
| Lint, types | `cargo fmt --check`, `cargo clippy --all-targets -- -D warnings`, `tools\lint.cmd` | style, no warnings, no unsafe code in GDScript |
| Godot side | `tools\run_tests.cmd --headless` | tools, panels, save, settings, content, scenes with the real library |
| Coverage | `tools\coverage_report.cmd` | every class that is not a view is named in a test |
| Playing | `tools\autoplay.cmd` | a scripted player gets through every screen; pictures |
| Picture, speed | `tools\bench.cmd` | frame times of the design budget |

## Rules (Rust)

- `native/sim/src/*`: unit tests next to the code.
- `native/sim/tests/world`: whole worlds. `table.rs` draws small machines as text, `parts.rs` checks
  each part, `career.rs` the nights between the days, `invariants.rs` holds the properties (proptest): no bag is lost or doubled, the same
  commands give the same day, a save goes on exactly like the original, undo restores the layout.
- `native/prover/tests/contracts.rs`: the solver bot plays each airport with money, stamps and
  unlocks as a player has them, reaches the target of every contract and prints how long it took.
  A bot proves that content can be won and how long a day is. It does not prove that it is fun.

Properties that failed once are kept in `proptest-regressions`.

## Godot side (gdUnit4)

`tools\run_tests.cmd --headless [res://test/unit/airport_test.gd]`, exit code 0 = green, reports in
`reports/`. The tests use the real simulation library, so build it first.

- Suites that use `Settings` or `Save` switch to a path from `create_temp_dir`, never the real files.
- Scene suites set `Settings.set_reduced_motion(true)` and `DevTools.force_automated = true`.
- A scene under test must not change scenes: it would replace the runner.
- `test/fixtures/saves` has a file per version of the profile and broken ones.
- `FakeSteam` stands in for Steam; the real client is checked with `tools\steam_check.cmd`.

GDScript has no line coverage tool. The coverage report is a floor: it shows that a test exists.
Views are listed, not required; autoplay covers them.

## Playing

```
tools\autoplay.cmd                        every screen at 1920x1080
tools\autoplay.cmd 1280x800               the same at the size of a Steam Deck
tools\autoplay.cmd 1920x1080 career       the whole first airport and a day at the second
```

`tools/autoplay.gd` sends real mouse, key and pad events, with its own save and settings, and leaves
the real mouse pointer alone. In a career the solver bot says what to build and `builder_hand.gd`
builds it with clicks. Every step checks what it expects; exit code 0 and `AUTOPLAY OK` mean all of
them held. The pictures in `out/autoplay` are there to be looked at.

`-- --shot=FILE` takes one picture of an airport the bot built, at any hour and from any side
(`tools/shot.gd`).

## CI

`.github/workflows/ci.yml`, on every push to `main` and on pull requests:

1. **rules**: format, clippy, tests
2. **library**: the simulation for Windows and Linux
3. **game**: lint, types, tests with the real library, coverage, both exports with the library
   inside, the Linux build started without and with the Steam extension
4. **pictures**: autoplay on a software renderer, screenshots as an artifact. It runs with a fixed
   number of frames per second, so that a slow machine plays the same game, and on Ubuntu 22.04:
   the software renderer of 24.04 (Mesa 26, LLVM 22) crashes
