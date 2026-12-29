# Testing

| Layer | Command | What it proves |
| --- | --- | --- |
| Rules | `cargo test` in `native\` | units, properties, replays, every contract can be won |
| Rules, speed | `cargo bench -p prover` | one tick and one snapshot with 60 000 bags |
| Rules, held still | `cargo test --release -p prover --test recorded` | no day ends in another way than when it was recorded; damaged saves are refused or can be played |
| Lint, types | `cargo fmt --check`, `cargo clippy --all-targets -- -D warnings`, `tools\lint.cmd` | style, no warnings, no unsafe code in GDScript |
| Godot side | `tools\run_tests.cmd --headless` | tools, panels, save, settings, content, scenes with the real library |
| Coverage | `tools\coverage_report.cmd` | every class that is not a view is named in a test |
| Playing | `tools\autoplay.cmd` | a scripted player gets through every screen; pictures |
| Sound | `python art\audio\check.py`, `tools\sound_film.cmd` | every file, every piece of music on paper and in numbers; whole days of the real game as sound files, the take `whole` with a log of what the band did |
| Picture, speed | `tools\bench.cmd` | frame times of the design budget |
| Picture, long frames | `tools\moments.cmd NIGHT AIRPORT` | saving, the start and the end of a day do not stop the game |

## Rules (Rust)

- `native/sim/src/*`: unit tests next to the code.
- `native/sim/tests/world`: whole worlds. `table.rs` draws small machines as text, `parts.rs` checks each
  part, `causes.rs` builds a small broken machine for every cause, `planning.rs` the gestures, `drags.rs` a drag on every kind of field, `care.rs` the
  bags that need care, `gates.rs` who leaves from where, `career.rs` the nights between the days, `works.rs` what buildings change, `endless.rs` and `scenarios.rs`
  schedules and their judge, `wishes.rs` a machine that fulfils and one that breaks every wish, `invariants.rs` holds the properties (proptest): no bag is lost or doubled, the same commands give the same day, a save goes
  on exactly like the original, undo restores the layout.
- `native/sim/tests/evenings.rs`: the calendars. 500 deals keep the rules, 17 kinds of mistakes are refused, and any way
  a career can go keeps the diary in order (proptest): nothing new after a bad day unless somebody asks or the last evening was quiet already, nobody asks three times.
  No airport asks for what an earlier one has asked.
- `native/prover/tests/wishes`: every wish of `cases.json` in two ways. `machines/` keeps at least two different machines for each,
  found by the bot and played again in a second. `plain_machines_miss_the_wishes` builds all plans of the bot with six seeds, and at
  least 66 percent (two of the three kinds of belts, for the wish to walk; 33 for the wish to be together at Puddleton, which has to be fair) of those on target have to miss the wish. `every_wish_can_be_fulfilled_beside_whoever_was_dealt` takes the wishes of
  the calendars: beside every company of airlines that a deal of 300 seeds can bring together, one kept machine keeps the
  wish and is on target. For the other airports a wish is proven beside some or all of the airlines of the day, see `Company`.
  When an hour or a rule changes: `cargo run --release -p prover --example wishes -- keep [EVENING]` looks for the machines
  again, `fair [EVENING]` adds one for every company that has none and says NOBODY where it finds none, `plans` counts, and
  `seconds=20,30` tries other numbers.
- `native/sim/tests/world/stories.rs`: ribbons, postcards, the shelf and its owners. `native/prover/tests/campaign/finds.rs` follows every
  rumour in careers of the bot until everything was found, `calendars.rs` lets somebody who lost a week
  still win.
- `native/prover/tests/campaign/calendars.rs`: a bot with the money and stamps of a player wins both calendars, with
  either person at the crossroads, and the day of the finale has 95 to 105 percent of the bags. The example `calendars` prints every
  day of such careers; with the name of a machine it may build only that one, `clumsy` lets an average player play, and `stay` looks for contracts that fit on the last day.
- `prover::clumsy` is that average player: one plan an evening and only half of the first tries as good as it gets, one or two contracts missed in the
  others, repaired a day later, no land before it is needed. Nobody builds for one wish when less than three of four bags would fly, and after a dark evening
  this player does what the report says: bars that watch the fuse. A third of the players is careful, a third in a hurry. The rate of mistakes was set after the diary of a stranger. `an_average_player_reaches_the_goal_in_time` in `calendars.rs` holds
  what decisions.md asks for: eight to nine evenings on average.
- The example `novelty` counts how much of the machine that wins an airport stood in the one before, `sketch` draws a machine and plays its day, with the water of
  the evenings.
- `native/prover/tests/snapshot.rs`: threads that share a big picture leave no bag out.
- `native/prover/tests/parts`: every newer part on nights of the recorded careers (`src/evening.rs`), three times the best
  answer and three times a mistake. Whoever records the careers again looks for new places with `examples/small_answers.rs`.
- `native/prover/tests/campaign`: `confused.rs` is a player who breaks a winning machine in 26 usual
  ways: the report has to name the real break every time, and `mender.rs` then does literally what the report
  says, after which fewer bags may be lost; `evenings.rs` holds evenings of real careers as saves
  (`tests/cases`, with the airports of that time beside them, cut out with the example `evenings`): what the
  page has to say, that its advice helps, and that a visitor with a code has the same evening; `contracts.rs` proves every contract with one or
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

### The telephone and the people on shift

`native/prover/tests/hands` plays recorded evenings of Costa Mirage with 100 to 250 percent of their bags on to the end once for every
answer: no answer is the best one in more than 80 of 100 states. The best man is left out, he pays with a stamp. The same is asked of
the people on shift, tried every 20 seconds at every gate, hall and long queue; that takes minutes, so it runs only with `--ignored`:
everybody is the best call somewhere and nobody in more than half, and a machine that is much too small brings at most 15 percent more
bags away with any of them. The example `decisions` prints every single evening.

### The Model Room

`native/prover/tests/boards` proves every board of `content/boards.json` with the answers in `content/answers.json`, which are played
again, not believed:

- P1: the cheapest, the smallest and the quickest machine are three different ones on at least 88 of 100 boards;
- P2: no machine is first in all three numbers, and there are at least three ideas on the front, except on the first two boards. Two
  machines have the same idea when they send flights to the same gates, have the same machines on them and share two thirds of
  their fields; at a repair only the fields count that were changed;
- the machines in `machines/<board>.txt` show the thought of a board. Those called `not ...` are what comes to mind first, and they fail;
- how many steps a machine takes to build (drags with one corner, clicks, signs): the first three boards need eight at most;
- a plan is worth what the jury says, and nothing on another board, cut short, or when it solves nothing.

```
cargo run --release -p prover --example boards -- knot                      the answers of a board, drawn
cargo run --release -p prover --example boards -- knot tries=20000          look for better ones, about a minute
cargo run --release -p prover --example boards -- knot tries=20000 keep     and write them down
```

The bot (`prover::boards::search`) changes a machine a little, plays the day and keeps what helps. It knows nothing about ideas. What it finds
is the best we know, not the best there is.

### By hand

A bot gives orders below the interface. That a player gets there too is what `test/integration/*_click_test.gd` are for:
`PlayerHand` sits at the real game on the smallest screen, moves the mouse, presses the pad and sees only what is on top.

- `evening_click_test`: a night, a day and an evening of every airport with a calendar, everything pressed on every page that comes,
  every caller answered;
- `parts_click_test`: every part that is for sale anywhere taken from its tile, laid, opened, and every answer of its label pressed.
  `test_nothing_was_left_out` fails when a new part has no airport there;
- `arrival_click_test`: what is brought along, land, stamps for parts; `machine_click_test`: copy, keep, lay again, undo, erase;
- `hall_page_click_test`: the hall upstairs by its plate, its opening and the pad.

New content with a page, a part or a call of its own is not finished before one of these has clicked it.

`keys_test` knows every text whose key is put together while the game runs (`KeyFamilies`) and asks for all of them in both languages.
A list of airports is never written by hand in a test: `Catalog.airports()`, `KeyFamilies.with_calendar()`, in Rust
`evening::airports()`.

### Recorded runs

`native/prover/tests/recorded/runs` holds 23 runs with every order that was given: the eight airports from
the first day to their goal, six evenings of somebody who clicks everywhere, eight schedules and a visit. Each is
played again and every one of its 151 days has to end as it did when it was recorded, on Linux and on Windows.
A line of `hashes.txt` is a day: `outcome` is everything that happened with its tick, the books, the machine, the
report and the board of tomorrow; `words` is what the player is told about causes and tips. Flights and gates go
in by name, so the hashes survive another format of the saves and another order in the content files.

Whoever only moves code about must not change a line of it. When a rule or the content changes on purpose:

```
cargo test --release -p prover --test recorded -- --ignored judge_again   the same orders, new days
cargo test --release -p prover --test recorded -- --ignored play_again    new orders too, about 5 minutes; RUNS=career_puddleton,... only these
```

and the reason goes into this table with the change:

| When | Runs | Why the days end in another way |
| --- | --- | --- |
| 2026-12-24 | all | recorded for the first time |
| 2026-12-24 | 13, played again | flights keep the gate the player chose, a new one goes where a belt leads already, the motor of one of the busiest belts fails |
| 2026-12-24 | 7, played again | other contracts come first at Puddleton, Meridian and Aurora North; a flight that is called late moves others to the gate nearest to their own (with the old content this changed one day of 159, at Meridian) |
| 2026-12-24 | 3, judged again | only `words`, on ten days: nobody is sent to a mistake that is mended by now |
| 2026-12-24 | 2 schedules, played again | nobody can build works or take gifts on the schedule of a day any more, and these two had |
| 2026-12-25 | 1, judged again | something is found on the shelf after a day at Puddleton; no bag and no coin is different (rules 2) |
| 2026-12-27 | 2 careers, played again, the rest judged again | evenings are quiet once and not twice, whoever comes back wants something else, building works have their evening, a day below 80 percent pays half, Alpine Halt sells no part twice; the advice names other causes (rules 3) |
| 2026-12-27 | 2 careers, played again | Costa Mirage and Old Harbour have calendars with letters, calls and wishes of their own, so the old careers order cards that are not sold any more |
| 2026-12-29 | 3, played again | Aurora North has a calendar, other power for belts and racks, a longer dark after a blown fuse, and its well and batteries give less; the runs of the other airports did not change |
| 2026-12-29 | 3, played again | Meridian has a calendar, other flights with short doors, a box machine instead of the foil wrapper, a goal of 17 contracts and another last evening; the runs of the other airports did not change |

`advice.rs` beside it asks for the advice after every recorded day (`prover::advised`): of 18 evenings with bags that were not in time the
words from before the trial helped on 6, the advice of today helps on 15 and says on 3 that nothing small does. Over careers of the average player
(`tests/campaign/advice.rs`, `cargo run --release -p prover --example advice`) it was 26 of 59 and is 48 of 48.

`damage.rs` beside it spoils saves of three of these airports in 900 ways: a number out of range, an entry twice or
gone. Each file is refused, or it can be played for two days with every bag accounted for. Once 1,800 and once
18,000 were tried.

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

`ramp_timetable_test.gd` runs the apron of all eight airports for a whole day with every flight they ever have and puts
boxes around planes and vehicles (`test/fixtures/ramp_boxes.gd`): no two may touch. It is the slowest unit test, about half
a minute. Whoever changes a model on the apron changes its box there.

`people_test.gd` lets two and a half minutes pass in all halls and below: nobody touches anybody, nobody of the crew is on
a belt, two of three seats are taken.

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

A player who has never seen the game finds what no test looks for. `tools/pilot.gd` is the way to play
like one: it reads steps from a file, sends them as mouse, keys or pad to the real game, and takes a
picture after them. The next step is decided by that picture alone. Every change of a page or of the
build tool is played like this once, the first two days with a pad alone.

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

`--look` takes pictures of the interface in any state, its steps stand in `tools/look.gd`.
`scale=1.5` another size of it, `language=sk` or `longer` (every text a good third longer) other words, `pad` the buttons of a pad.
The step `cost:900` prints what the interface costs a frame; the goal is 0.5 ms on average and never more than 4 ms.
`shell_layout_test.gd` lays it out in all airports, languages and sizes and counts how much of the picture is covered.
The steps `page:works` and `tab:2` open a page of `tools/look_pages.gd` and print the longest frame of its opening (the
goal is under 33 ms), `set:size=1280x800`, `set:scale=1.5`, `set:language=sk` and `set:longer=1` change the picture on the way,
so that one run shows a page in every shape. `pages_layout_test.gd` does the same for every page without a picture and finds
what is cut, lies outside its card or leaves the screen.

`-- --shot=FILE` takes one picture of an airport the bot built, at any hour and from any side, for
example `airport=alpine_halt day=4 seconds=trouble+8`, eight seconds into the trouble of that day. All
options are in `tools/shot.gd`. `day=0` is the first look before anything is built; `frames=600` also
prints the times of script, frame and GPU, triangles and draw calls of that view, to compare two states of
the code; `pixels=3686400` measures them with as many pixels as a 2560x1440 screen has. `mask=FILE`
takes the same moment again with every bag in one plain colour, and `python tools/bag_light.py MASK BEFORE
AFTER` says how bright the bags are in two pictures of it. Days end when the
last plane has left, so `seconds` has to lie before that.

## Picture, speed

`tools\bench.cmd` builds the stress machine of `native/prover/src/stress.rs` and measures 600 frames
of a working view and of the whole floor, both with 2560x1440 pixels. "Undisturbed" is the tenth
percentile of the GPU time: other programs on the graphics card make frames longer, never shorter.
Look at the pictures in `out/bench` too; a camera that misses the airport is very fast.

It fails when the 99th percentile of a view is above 8 ms, about once in four runs. RTX 3070 Ti,
high quality, 63,705 bags, almost 23,000 parts, 625 marks for jams and mistakes (the blocks end in nothing on
purpose). 99th percentile of the frame, and of the script in it:

| Round | Working view, 4,600 bags | Whole floor | Load by other programs right after it |
| --- | --- | --- | --- |
| before the marks were made cheaper | 11.1 ms, script 8.9 | 38.6 ms, script 34.1 | 4% |
| marks asked for without words, arranged only on a change | 8.4 ms, script 3.9 | 9.4 ms, script 5.9 | 2% |
| signs that stand still are left alone | 9.1 ms, script 3.1 | 10.1 ms, script 5.3 | 27% |
| the picture of the bags is made in two frames, four rounds | 7.4, 7.6, 7.4, 7.5 ms, script 2.6 to 3.0 | 7.9, 8.2, 7.7, 7.9 ms, script 3.4 to 4.0 | 2 to 3% |

The third round was disturbed: the card itself took 1 to 2 ms longer than in the one before. The last four had a quiet
card: 5.5 to 5.9 ms of GPU time in the median, 0.1 ms above undisturbed. The working view keeps the budget with a
little room, the whole floor lies on its edge and missed it once by 0.2 ms.

What went away: the rules (0.9 ms) and the picture of all 63,705 bags (3.2 ms with six threads) fell into the same
frame, 20 times a second. Now the picture is made in two rounds in the frames after the rules. No airport comes near that
number: Meridian has 1,640 bags below on its busiest day.

The busiest real moments are the last days of Meridian on the way to Homecoming: day 24 at second 437 with
1,640 bags below, 1,421 of them on the screen, and day 25 at second 560. All landmarks stand
(`--shot=... airport=meridian day=24 seconds=437 frames=600 pixels=3686400 works=all save=FILE`, with a career
kept by `KEEP=`). 2560x1440 pixels, high quality, 600 frames a round, seven rounds in a row. Other programs used 2 to 9%
of the card before and after them, once 24%. All seven keep the budget, and one frame of 4,200 took longer than
8 ms. The three rounds before, while other programs were still busy, had 13.7 to 15.6 ms.

| Moment | GPU undisturbed, median | Frame undisturbed, median | Frame, 99 of 100, each round | Script, 99 of 100 |
| --- | --- | --- | --- | --- |
| Day 24, second 437 | 5.9 ms, 6.0 ms | 6.3 ms, 6.5 ms | 7.6, 7.5, 7.4, 7.6 ms | 1.8 to 1.9 ms |
| Day 25, second 560 | 5.1 ms, 5.1 ms | 5.5 ms, 5.7 ms | 6.7, 6.7, 6.6 ms | 1.7 to 2.2 ms |

The same card with people in the terminal, the working apron, yards, sunlight through the roof and small things to find
(2026-12-24, same view, 600 frames a round, other programs 2 to 3% of the card after each round):

| Moment | GPU undisturbed | Frame undisturbed | Frame, 99 of 100, each round | Script, 99 of 100 |
| --- | --- | --- | --- | --- |
| Day 24, second 437, hall | 5.8, 5.8 ms | 6.2, 6.2 ms | 7.4, 7.3 ms | 2.6 ms |
| Day 24, second 437, apron | 5.9, 5.7 ms | 6.3, 6.1 ms | 7.4, 7.6 ms | 2.6 ms |
| Day 14, second 437, hall | 5.5, 5.6 ms | 6.0, 6.0 ms | 7.1, 7.0 ms | 2.1 ms |
| Day 14, second 560, hall | 5.5 ms | 5.9 ms | 6.9 ms | 1.9 ms |
| Day 24, Low, 1280x800, hall | 1.3 ms | 1.8 ms | 4.7 ms | 2.1 ms |

With the interface, the wishes and the newer parts (2026-12-25, day 24, second 437, the state of 2026-12-24 in turns with it, other
programs 1 to 3% of the card): 7.8, 7.7, 7.9 ms at 99 of 100, before 7.9, 8.2, 8.1 ms.

All of that cost 0.3 ms of the card more than before and went over the budget once, 8.3 ms. `godot --gpu-profile` showed
0.65 ms for screen space reflections that nobody could see. They are gone.

Every frame above 8 ms is printed with what took it and what happened in the airport. Two things
did: several boards asked the rules for all fifty flights in the same frame (now they share one list,
`Airport.flights`, and a gate board writes only what changed), and hits of about 2 ms at any place in the script,
where the system gave the core to another program. The second kind is left, and it is rare on a
quiet machine.

### Single long frames

An average says nothing about the one frame in which the game stands still. `tools\moments.cmd
out\nights\meridian_24.json meridian` plays five days from the kept night 24 at Meridian (62 flights, up to 1,750
bags) and measures the calls that used to stop the game and the longest of the 120 frames from then on, the one with
the call included. It fails above 33 ms, above 16 ms for a changed gate, and above 3 ms for a save in the middle of a day. The night comes from
`KEEP=out/nights` and `cargo run --release -p prover --example career -- meridian 1 24`; the tool needs a window.
RTX 3070 Ti, Ryzen 7 3700X, 1600x900, the worst of five days in each of three runs (2026-12-24):

| Moment | Before | Now, three runs |
| --- | --- | --- |
| save in the middle of a day | 57 ms, up to 128 | 1.3 to 1.5 ms |
| start of a day | 111 to 121 ms, only the call | 25, 30, 33 ms, the longest frame |
| end of a day | 364 ms, only the call | 25, 25, 30 ms, the longest frame |
| back to the building after the night | 461 to 534 ms, only the land | 23, 28, 29 ms, the longest frame |
| new land | 461 to 534 ms | 18, 19, 25 ms, the longest frame |
| another gate for a flight in the middle of a day | 18 to 25 ms, the longest frame | 8 to 9.5 ms, the longest frame, one run of five days |

Later the same day, with the new interface, two runs of five days while other programs used 30 to 45% of the processor,
1,100 to 1,900 bags at noon. The first is the interface as it was finished, the second after what the run had shown:

| Longest frame | First | After |
| --- | --- | --- |
| start of a day | 38 ms | 29 ms |
| end of a day | 51 ms | 35 ms, 23 to 32 in the other four |
| back to the building | 54 ms | 22 ms |
| new land | 22 ms | 22 ms |
| another gate | 19 ms | 14 ms |

Aurora North, the kept night 12, five days (2026-12-29): start of a day 18 ms, end of a day 29, back to the building 18, new land 11, another gate 8, one step of
the rules 0.5 ms with 60,000 bags. A night in which nothing was built for four flights ended with 959 lost bags in one tick, each an event of its own: 47 to 60 ms once. Now
only the first is told of, and the report counts the others.

Meridian, the kept night of `four_quarters` (13 contracts, 7,830 bags the day before), 1920x1080, ten days in two runs while other programs were busy
(2026-12-29): start of a day 19 to 36 ms, end of a day 19 to 36, back to the building 22, new land 19, another gate 11, a save 1.3 ms. With the belts below
three halls cut 1,542 to 1,597 bags are left when the airport closes, and the end of the day takes 19 to 40 ms: no longer than with 132. The longest is each time
that of the first day after loading, when the page of the report is built for the first time.

The last evening is measured scene by scene when the night given is that of Homecoming (`--moments=NIGHT airport=meridian`), all 23,800 frames from the first dark
one to the last word, 1920x1080 (2026-12-29). The worst frame was 1,176 ms at first: the models of seven airports were read when the
glass came on, and its shader was built with them. Now the models are read beside the game while the lights go down, the glass is drawn unseen while the airport
loads, and the guests come one group a frame: 7.6 ms at worst, on average the 4.2 ms at which the game is held.

The end of a day is still over its limit now and then when the machine is busy. What it was: the interface read every book at once after each order, although its
reader looks at one a frame by itself; the clipboard of the night laid out and drew all of its 60 lines in one frame and
again whenever a flight changed (now six a frame, and only lines on which something is new); the report was read and built
in the same step; a hand that holds nothing made its plan again. An earlier note here said 19 ms and less: that run had not found its night and
measured an empty hall. The tool now stops without a night and fails when a day has no bags.

What took so long: the save was written again for all airports, the letters on the floor were cut out again, the
furniture searched for its places in one go, all lines of the board were built again, hundreds of lost bags played the
same sound, the band read its next piece from the disk, every achievement wrote the whole local file. What is left is
done one thing per frame (`Errands`), and the clipboard brings six lines in a frame. The calls themselves take 5 to
10 ms. The third of the five days has a tired motor: whatever an incident shows has to be made before the day begins, the
smoke alone took 13 ms of that frame. The planes of a day get their
times in a thread of low priority (`RampView`), in the frame of the start it took 30 to 40 ms. The same thread plans anew
when fog or a changed gate moves flights (12 to 17 ms before): it works on copies of the courses, and what begins within the
next two seconds stays as it is. There is little room left at the
start of a day: the longest frame is the one in which the board lists its flights, and with other programs at work single runs
go over the limit.

Opening a day that runs already, as the menu and a loaded game do: `AirportView.set_up` took 4.4 s in Meridian on day
24, 3.0 s of them waiting for the timetable of the apron. Now the planes are placed at once and the vehicles come when
their timetable is made: 0.7 to 0.9 s.

### What made single frames of the script long

Day 24 at Meridian from second 437, 600 frames, every call of the views timed (2026-12-24). The run is the same every
time, so each frame counts with its shortest time out of three or four runs. What other programs do is then gone, and
what is left is ours:

| Script of a frame | Median | 99 of 100 | Longest |
| --- | --- | --- | --- |
| before | 1.46 ms | 3.01 ms | 6.65 ms |
| looks spread over the frames, signs, plates and vehicles touched only when they change | 1.10 to 1.38 ms | 2.08 to 2.61 ms | 2.51 to 2.82 ms |

The long frames were ours, not those of other programs: seven views looked at the airport every half second, all in the
same frame, and one flight that left made all signs anew (0.9 ms).

### What the settings of the picture cost

Day 24 at Meridian, 1920x1080, quality High, camera 45 fields away, time of the graphics card (tenth percentile of 240 frames,
2026-12-24, an RTX 3070 Ti with other programs on it, so half a millisecond more or less is chance):
`--shot=... quality=2 shadows=0..3 smoothing=0..3 share=0.5..1.5 fine=0..1 frames=240`

| | ms |
| --- | --- |
| High | 3.2 to 3.9 |
| resolution 75% / 50% / 150% (150% measured from farther away, where High takes 3.8) | 2.5 / 1.8 / 7.3 |
| no shadows | 3.1 |
| MSAA 2x / FXAA / none | 3.2 / 2.6 / 2.6 |
| no soft light | 3.2 |
| Medium / Low | 3.2 / 1.5 |

The words in the settings ("about a fifth") come from this table. First pictures: High with a card of its own, Low without one, on a
Deck Low in full resolution with 40 frames a second. The Deck values are a guess until somebody plays on one.

### Low, as a stand-in for the Steam Deck

Nobody has run the game on a Deck. What can be measured here is what the processor does for a frame, on day 24 at
Meridian, second 437, with all landmarks, quality Low, 1280x800, 600 frames, two rounds
(`--shot=... quality=0 frames=600`, 2026-12-24). Other programs used about 55% of the card, so the frame times mean little:

| | Median | 99 of 100 |
| --- | --- | --- |
| Script and rules | 0.9 ms | 2.1 ms |
| Handing the picture to the card | 0.8 ms (average) | |
| Graphics card, undisturbed | 1.0 ms | |

1.7 ms on a Ryzen 7 3700X. The cores of the Deck are of the same generation with a lower clock: twice as long would be
3.4 ms of the 33 ms that Valve asks for, a **guess**, and the much smaller graphics card is not in it at all.

Memory at the same moment: 1.4 GB, the most over the whole start; on the graphics card 227 MB at Low in 1280x800 and 525 MB at
High in 1920x1080.

One step of the rules with the same machine: 0.24 ms (`cargo bench -p prover`, 4 ms allowed).

## CI

`.github/workflows/ci.yml`, on every push to `main` and on pull requests:

1. **rules**: format, clippy, tests, recorded runs; **proofs**: whole careers of the bots in seven jobs of their own, because one
   machine needs more than half an hour for them
2. **library**: the simulation for Windows and Linux, with and without the solver bot; the recorded runs once more on Windows.
   **supply**: `cargo deny` with `native/deny.toml` (licences, sources, known holes)
3. **game**: lint, layers and sizes of files (`tools/check_layers.py`), types, tests with the real library, coverage, both exports with the library inside, the
   icon, name and version of the Windows exe (`tools/check_exe.py`), the Linux build started without and
   with the Steam extension
4. **windows**: the exported game and the demo are started on Windows, then all Godot tests run there
5. **pictures**: autoplay on a software renderer, screenshots as an artifact. It runs with a fixed
   number of frames per second, so that a slow machine plays the same game, and on Ubuntu 22.04:
   the software renderer of 24.04 (Mesa 26, LLVM 22) crashes

Everything from outside is held still: Rust in `native/rust-toolchain.toml`, libraries in `Cargo.lock` (`--locked`), Godot in
`tools/fetch_godot.sh` with its checksum, actions by their commit. Only one of them is raised at a time, with a run of its own. CI builds for
Windows with MSVC, `rustup` on the machine of the developer may use the GNU one: the recorded runs are the same with both.
