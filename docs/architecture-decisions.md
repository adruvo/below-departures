# Architecture decisions

Base rules (layers, saves, platform) come from `architecture.md`. These are the decisions
specific to this game.

## 1. The simulation is a Rust crate
`native/sim` is a plain Rust library: no Godot, no clock, no global random, fully deterministic,
integer or fixed-point arithmetic only, tested with `cargo test` and benchmarked with a
committed bench. `native/bridge` is a thin GDExtension (godot-rust, `api-4-7`) that translates
calls and packed arrays. It contains no rules.
Reason: 60,000 bags at 20 steps a second is out of reach for GDScript, and a separate crate gives
real unit tests, property tests and clippy.
CI builds the library for Windows and Linux. Binaries are build products and are not committed;
`tools\build_native.cmd` builds them locally.

## 2. Bags live on transport lines
Belts that follow each other form one line. A line stores the gaps between bags, so a moving line
costs one update, not one per bag. Work is proportional to lines and heads, not to bags. Lines are
rebuilt only where the player edits.

## 3. Commands in, events and snapshots out
The view sends commands (`PlacePart`, `Remove`, `SetRule`, ...), each validated in the sim and
answered with a result. The sim returns events (loaded, missed, jammed) and a render snapshot.
Undo is the inverse command. A replay is the seed plus the command list; that is also the bug
report format and the test format.

## 4. Drawing
Bags and belts are MultiMesh. The snapshot has the previous and the current position; the vertex
shader interpolates between steps, so the frame rate is free of the step rate. Belt motion is a
shader offset.

## 5. Content is data
Parts, bag kinds, airports, contracts and schedules are data files, validated by tests. A solver
bot builds a reference layout for each contract and proves that it can be won.

## 6. 3D assets are built by scripts
`art/blender/*.py` build the models in Blender in background mode and export GLB to
`assets/models/`. Scripts and GLB are both committed.

## 7. Desktop only
Mobile code of the shared template is removed, not disabled.

## 8. Machine parts are drawn in chunks
Parts are MultiMesh instances grouped by model and by a square of the floor. A MultiMesh is culled as
a whole, so one per model would draw 20,000 parts into every shadow cascade no matter what the camera
sees.

## 9. The solver bot lives in its own crate
`native/prover` knows how to build a comb of belts and diverters for any contract, with the money and
the parts a player has at that point. Tests use it as a proof, autoplay as a plan for its hands, the
menu as the builder of its airport. The game itself never helps the player with it.

## 10. The lamps of the pit are no lights of the engine
They hang on a regular grid, so the shader works out what the next lamp does to a surface
(`pit_light.gdshaderinc`). Measured before the change: a fill light and a spot per lamp cost more GPU
time than all bags and parts together, and the engine shows only a limited number of lights at once,
so a big airport had dark regions. Sun, moon and the masts on the apron stay real lights.
Consequence: a lamp casts no shadow. The sun does.

## 11. The upper floor is a row offset, not a third coordinate
A cell upstairs is the cell below plus 1000 rows (`grid::UPSTAIRS`). Neighbours, drags, copies, rules,
undo, saves and replays work on both floors without knowing about them, old saves and commands stay
valid, and a belt can never lead to the other floor by accident. Only the parts that join floors, the
heights in `geometry` and the class `Floors` in the view know the number. Consequence: whoever turns a
cell into a place must ask `Floors`, and a third floor would be one more offset.

## 12. The bot has a mind
`prover::bot::Mind` says which machines a bot may think of: only the comb, only one idea of
`machine::Idea`, or all of them. Contracts are proved with all, the conditions of depth.md with one at a
time. That is how "the comb must not win" can be a test and not an opinion.

## 13. What an airport forbids is data
Low ceilings, power limits, cold halls, late gates, hatches and works are fields of the airport file. The
rules know the field and never the name of an airport.
