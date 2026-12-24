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
- `native/sim/tests/world`: whole worlds. `table.rs` draws small machines as text, `parts.rs` checks each
  part, `causes.rs` builds a small broken machine for every cause, `planning.rs` the gestures, `care.rs` the
  bags that need care, `career.rs` the nights between the days, `works.rs` what buildings change, `modes.rs`
  schedules and their judge, `invariants.rs` holds the properties (proptest): no bag is lost or doubled, the same commands give the same day, a save goes
  on exactly like the original, undo restores the layout.
- `native/prover/tests/snapshot.rs`: threads that share a big picture leave no bag out.
- `native/prover/tests/campaign`: `confused.rs` is a player who breaks a winning machine in 26 usual
  ways, and the report has to name the real break every time; `contracts.rs` proves every contract with one or
  another of the works that exclude each other; `daily.rs` plays 24 schedules and has each score judged by its
  plan; `ideas.rs` holds the hard conditions of [depth.md](depth.md): which machines win where and which do not,
  that no copied layout and no building work wins with an old machine, and that every medal is in reach;
  `quiet.rs` lets no plan be called wrong before a day on which it loses nothing. About
  15 minutes in release with all cores, twice that with four (`RUST_TEST_THREADS=4`; each career is a thread of
  its own, so limit the cores of the process to keep the machine usable). CI runs all of it. The solver bot plays each airport with money, stamps and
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

Before a push all of this has to be green on the own machine too: `tools\lint.cmd`, the type check, the
tests and `tools\coverage_report.cmd`. Twice a push went red on the format and on the coverage report,
because only the tests had been run.

GDScript has no line coverage tool. The coverage report is a floor: it shows that a test exists.
Views are listed, not required; autoplay covers them.

## Playing

```
tools\autoplay.cmd                        every screen at 1920x1080
tools\autoplay.cmd 1280x800               the same at the size of a Steam Deck
tools\autoplay.cmd 1920x1080 career       all airports, each up to its goal (about three hours)
tools\autoplay.cmd 1920x1080 career costa_mirage   only one of them
tools\autoplay.cmd 1920x1080 career costa_mirage out\autoplay\costa_mirage_night07.json   from that night on
tools\autoplay.cmd 1920x1080 night costa_mirage out\autoplay\costa_mirage_night07.json   builds that one night, no day
tools\autoplay.cmd 1920x1080 demo         the demo from its menu to its last page
```

`tools/autoplay.gd` sends real mouse, key and pad events, with its own save and settings, and leaves the
real mouse pointer alone. In a career the solver bot says which contract to sign, what to unlock and what
to build, and `builder_hand.gd` builds it with clicks. `playtest.gd` holds what all of them share, `career_playtest.gd`
the whole airports and the demo. Every step checks what it expects; exit code 0 and
`AUTOPLAY OK` mean all of them held. The pictures in `out/autoplay` are there to be looked at.

The windows of all these tools take neither focus nor clicks (`DevTools`), so one can go on working beside
them. Before that a click got lost now and then when another window came to the front, and whole rows of
belts were missing. Only one of them at a time: they share a save.

`cargo run --release -p prover --example career -- puddleton 1 16` prints a career of the solver bot
day by day: bags, peak on the floor, money, medals, and which flights fell short. A contract as fourth
word makes the bot sign that one as soon as it is offered; `room` after it keeps room for it. `ledger` in place
of `career` prints the till, what is for sale and what was bought at each quarter of a career, and draws the
floor of the last day. With `KEEP=<folder>` in the environment `career` writes every night as
`<airport>_<day>.json`, and `-- --look=... airport=meridian save=<file>` opens it in the game in a second.

`-- --shot=FILE` takes one picture of an airport the bot built, at any hour and from any side, for
example `airport=alpine_halt day=4 seconds=trouble+8`, eight seconds into the trouble of that day. All
options are in `tools/shot.gd`. `day=0` is the first look before anything is built; `frames=600` also
prints the times of script, frame and GPU, triangles and draw calls of that view, to compare two states of
the code; `pixels=3686400` measures them with as many pixels as a 2560x1440 screen has. Days end when the
last plane has left, so `seconds` has to lie before that.

## Picture, speed

`tools\bench.cmd` builds the stress machine of `native/prover/src/stress.rs` and measures 600 frames
of a working view and of the whole floor, both with 2560x1440 pixels. "Undisturbed" is the tenth
percentile of the GPU time: other programs on the graphics card make frames longer, never shorter.
Look at the pictures in `out/bench` too; a camera that misses the airport is very fast.

It fails when the 99th percentile of a view is above 8 ms. RTX 3070 Ti, high quality, 63,705 bags,
almost 23,000 parts. Five rounds in a row, each begun when the card was idle, 99th percentile and
median of the frame:

| Round | Working view, 4,600 bags | Whole floor | Load by other programs right after it |
| --- | --- | --- | --- |
| 1 | 16.6 ms, 14.8 ms | 13.5 ms, 12.4 ms | 21% |
| 2 | 6.9 ms, 6.0 ms | 5.9 ms, 4.6 ms | 0% |
| 3 | 7.9 ms, 6.6 ms | 6.4 ms, 5.2 ms | 15% |
| 4 | 12.1 ms, 9.0 ms | 6.3 ms, 5.1 ms | 3% |
| 5 | 8.8 ms, 6.4 ms | 7.1 ms, 6.0 ms | 19% |

Only the second round is known to be undisturbed: there the GPU never took more than 6.3 ms in 99 of
100 frames, in the others it was slowed down meanwhile. The script takes 1.8 and 3.7 ms at the 99th
percentile. The working view has about 1 ms to spare, and that is the picture: whoever adds to it
measures again.

The busiest real moments are the last days of Meridian on the way to Homecoming: day 24 at second 437 with
1,640 bags below, 1,421 of them on the screen, and day 25 at second 560. All landmarks stand
(`--shot=... airport=meridian day=24 seconds=437 frames=600 pixels=3686400 works=all save=FILE`, with a career
kept by `KEEP=`). 2560x1440 pixels, high quality, 600 frames a round. The graphics card was idle, the
processor was not: other programs used about a fifth of it.

| Moment | GPU undisturbed, median | Frame undisturbed, median | Frame, 99 of 100, each round | Script, 99 of 100 |
| --- | --- | --- | --- | --- |
| Day 24, second 437 | 5.9 ms, 5.9 ms | 6.2 ms, 6.4 ms | 8.3, 7.5 ms | 1.9 to 2.8 ms |
| Day 25, second 560 | 5.1 ms, 5.1 ms | 5.4 ms, 5.5 ms | 7.3, 6.8 ms | 2.2 to 2.8 ms |

Every frame above 8 ms is printed with what took it and what happened in the airport. Two things
did: several boards asked the rules for all fifty flights in the same frame (now they share one list,
`Airport.flights`, and a gate board writes only what changed), and hits of about 2 ms at any place in the script,
where the system gave the core to another program. The second kind is left. One round in four was above
8 ms because of it (a later round of day 25 beside other programs that kept the card at 25 to 40%: 7.6 ms), so the budget is met on average and has still to be shown on a machine that does nothing else.

One step of the rules with the same machine: 0.24 ms (`cargo bench -p prover`, 4 ms allowed).

## CI

`.github/workflows/ci.yml`, on every push to `main` and on pull requests:

1. **rules**: format, clippy, tests; **proofs**: the careers of the solver bot on three machines, because one
   machine needs more than half an hour for them
2. **library**: the simulation for Windows and Linux
3. **game**: lint, types, tests with the real library, coverage, both exports with the library inside, the
   icon, name and version of the Windows exe (`tools/check_exe.py`), the Linux build started without and
   with the Steam extension
4. **pictures**: autoplay on a software renderer, screenshots as an artifact. It runs with a fixed
   number of frames per second, so that a slow machine plays the same game, and on Ubuntu 22.04:
   the software renderer of 24.04 (Mesa 26, LLVM 22) crashes
