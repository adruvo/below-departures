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
  each part, `care.rs` the bags that need care, `career.rs` the nights between the days, `invariants.rs` holds the properties (proptest): no bag is lost or doubled, the same
  commands give the same day, a save goes on exactly like the original, undo restores the layout.
- `native/prover/tests/snapshot.rs`: threads that share a big picture leave no bag out.
- `native/prover/tests/contracts.rs`: the solver bot plays each airport with money, stamps and
  unlocks as a player has them, reaches the target of every contract and prints how long it took.
  To win one certain contract it plays in two ways, growing with everything else first or keeping
  room for it: one of them has to succeed.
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
tools\autoplay.cmd 1920x1080 career       all airports, each up to its goal (about an hour)
tools\autoplay.cmd 1920x1080 career costa_mirage   only one of them
```

`tools/autoplay.gd` sends real mouse, key and pad events, with its own save and settings, and leaves
the real mouse pointer alone. In a career the solver bot says which contract to sign, what to unlock and what to build, and `builder_hand.gd`
builds it with clicks. Every step checks what it expects; exit code 0 and `AUTOPLAY OK` mean all of
them held. The pictures in `out/autoplay` are there to be looked at.

`cargo run --release -p prover --example career -- puddleton 1 16` prints a career of the solver bot
day by day: bags, peak on the floor, money, medals, and which flights fell short. A contract as fourth
word makes the bot sign that one as soon as it is offered; `room` after it keeps room for it.

`-- --shot=FILE` takes one picture of an airport the bot built, at any hour and from any side, for
example `airport=alpine_halt day=4 seconds=trouble+8`, eight seconds into the trouble of that day. All
options are in `tools/shot.gd`.

## Picture, speed

`tools\bench.cmd` builds the stress machine of `native/prover/src/stress.rs` and measures 600 frames
of a working view and of the whole floor, both with 2560x1440 pixels. "Undisturbed" is the tenth
percentile of the GPU time: other programs on the graphics card make frames longer, never shorter.
Look at the pictures in `out/bench` too; a camera that misses the airport is very fast.

It fails when the 99th percentile of a view is above 8 ms. RTX 3070 Ti, high quality, 63,705 bags,
almost 23,000 parts. The 99th percentile of six rounds, each begun when the card was idle, while the
work of a beat was still done in one frame:

| Round | Working view, 4,600 bags | Whole floor | What else happened |
| --- | --- | --- | --- |
| 1 | 7.3 ms | 7.8 ms | |
| 2 | 8.3 ms | 8.2 ms | another program drew at the end |
| 3 | 7.6 ms | 7.6 ms | |
| 4 | 9.3 ms | 8.4 ms | another program drew at the end |
| 5 | 14.3 ms | 9.8 ms | a scripted player ran beside it |
| 6 | 7.5 ms | 8.3 ms | |

Average frame of the undisturbed rounds: 6.2 to 6.6 ms and 4.9 to 5.3 ms. The whole floor was on the edge
because of the script: rules, snapshot and upload in one frame. Since then they are in two, see `Pace`.

One step of the rules with the same machine: 0.24 ms (`cargo bench -p prover`, 4 ms allowed).

## CI

`.github/workflows/ci.yml`, on every push to `main` and on pull requests:

1. **rules**: format, clippy, tests
2. **library**: the simulation for Windows and Linux
3. **game**: lint, types, tests with the real library, coverage, both exports with the library
   inside, the icon, name and version of the Windows exe (`tools/check_exe.py`), the Linux build started without and with the Steam extension
4. **pictures**: autoplay on a software renderer, screenshots as an artifact. It runs with a fixed
   number of frames per second, so that a slow machine plays the same game, and on Ubuntu 22.04:
   the software renderer of 24.04 (Mesa 26, LLVM 22) crashes
