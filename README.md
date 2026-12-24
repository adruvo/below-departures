# Below Departures

Build the hidden machine under an airport that gets every suitcase onto the right plane before
the doors close.

A single player automation game for Windows, Linux and Steam Deck. Bags come down from the
check-in desks, a reader finds out where they want to go, diverters and sorter loops send them on,
and every one of them has a door that closes. By day you watch the machine and the clock, by night
you rebuild it for tomorrow's flights.

The rules run in Rust, the picture and the controls in Godot 4.7.2.

## Status

In development. All eight airports are playable from the first day to the goal, with an endless mode, a
schedule of the day and a demo. Only bots and the developer have played it so far.
[docs/plan.md](docs/plan.md) lists everything that is still missing before version 1.0.

## Build and run

Needs Godot 4.7.2 (standard build), Rust 1.88 or newer, and Python with
`pip install "gdtoolkit==4.5.0"` for the lint step. Set `GODOT_BIN` to the console executable of
Godot if the scripts do not find it.

```
tools\build_native.cmd             the simulation, needed once and after changes in native\
godot --path .                     the game

tools\lint.cmd                     format, lint, type check
tools\run_tests.cmd --headless     tests of the Godot side
cargo test                         tests of the rules, in native\
tools\autoplay.cmd                 a scripted player walks through every screen
tools\autoplay.cmd 1920x1080 career     and through the whole first airport
tools\bench.cmd                    frame times with 60 000 bags
tools\export.cmd                   Windows and Linux builds in build\
```

On Linux `sh tools/build_native.sh` builds the simulation; the other steps are in
[.github/workflows/ci.yml](.github/workflows/ci.yml).

## Where things are

| Folder | What |
| --- | --- |
| `native/sim` | the rules: deterministic, without Godot |
| `native/picture` | a moment of the airport as buffers for the graphics card |
| `native/prover` | a bot that builds a machine for every contract and proves that it can be won |
| `native/bridge` | the thin layer between both languages |
| `content/` | airports, flights, contracts, parts and bags as JSON |
| `src/` | picture, sound, controls, menus |
| `art/` | scripts that build every model, symbol and sound |
| `store/` | scripts for every picture and film of the Steam page, see [store/README.md](store/README.md) |
| `docs/` | [design](docs/gdd.md), [architecture](docs/architecture.md), [decisions](docs/architecture-decisions.md), [testing](docs/testing.md), [release](docs/release.md), [store page](docs/store-page.md), [plan](docs/plan.md) |

## Third party

- [godot-rust](https://github.com/godot-rust/gdext), MPL-2.0
- [GodotSteam](https://godotsteam.com), MIT; its binaries are downloaded, not committed
- [gdUnit4](https://github.com/godot-gdunit-labs/gdUnit4), MIT
- [Overpass](https://github.com/RedHatOfficial/Overpass), SIL Open Font License 1.1
- [Bitter](https://github.com/solmatas/BitterPro), SIL Open Font License 1.1

## License

All rights reserved. See [LICENSE](LICENSE).
