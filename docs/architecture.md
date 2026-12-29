# Architecture

Two languages with one border between them. The rules of the game are a Rust library that knows
nothing about Godot. Godot 4.7.2 draws what the library reports and sends it what the player wants.
The reasons are in [architecture-decisions.md](architecture-decisions.md).

```
content/*.json                 airports, flights, contracts, parts, bags
      |
native/sim                     the rules: world, lines, flights, money, undo, saves
native/picture                 a moment of the airport as buffers for the graphics card
native/prover                  solver bot, proof of every contract, stress machine: not in the game that is sold
native/bridge                  GDExtension class SimWorld: translates, decides nothing
      |
src/airport                    Airport: one SimWorld plus the content that views need, signals
      |
src/sound                      what is heard and when: desk, voices, music
src/game                       the airport on screen: picture, tools of the player, sound, main menu
src/ui                         the shell, pages, theme; it knows only the port
      |
src/autoload, src/core, src/data, src/platform      settings, save files, input, Steam
```

`tools/check_layers.py` holds the layers of the Godot side and the length of files. What is not in order yet stands in
`tools/layer_debts.txt`: a debt may shrink, never grow, and who pays one takes it off the list.

Dependencies go upwards in this picture and never back: `sim` knows nobody, `src/airport` knows
`SimWorld`, views know `Airport`. `src/data` and `src/platform` are plain classes that know no node.

## The simulation

`native/sim` is deterministic. Time is a tick (20 a second), length is a thousandth of a tile, money
is whole. The only random numbers come from a seeded generator inside the world. Same content, seed
and commands give the same day, on every machine.

| Module | Job |
| --- | --- |
| `world` | one airport: applies commands, runs ticks, collects events |
| `command`, `edit`, `history` | what the player may do, checks with reasons, undo as inverse edits |
| `layout`, `part`, `grid`, `geometry`, `shape` | which part stands where, its lanes and curves, in whole units |
| `network`, `line`, `node`, `ring`, `flow/` | belts joined into lines, machines between them, sorter loops |
| `planner/` | what a gesture turns into: the way of a drag, belts, loops, carts, the rule of a new diverter |
| `rule` | rules of diverters and exits |
| `arrival` | parts and settings that are simply there from a certain evening on (`arrives` in the airport file) |
| `cause/` | why a bag does not get to its plane: one answer out of a closed list |
| `trace/` | the record of a bag: belts, pushes, floors, windows, how long it stood |
| `wish/` | what an airline wishes beyond its percent: the data, the judge, the count of the day |
| `evening/` | the calendar of an airport: `deal` puts its evenings in the order of a career, `diary` says what comes tonight and who leaves, `check` finds mistakes, `turn` is the night in between. Read by tests and bots so far, not by the game |
| `flight`, `bag`, `report` | the day and its page in the evening |
| `books/` | everything between two days: `till`, `contracts`, `unlocks`, `medals`, `works` (extensions, one-off machines, liveries), `gifts`, `endless`, `memory`; `day` closes the evening |
| `day`, `incident` | the timetable of tomorrow, and what happens on it that nobody planned |
| `gates` | which gate a flight gets, and that nobody moves one the player chose |
| `share` | codes of blueprints and airports, with the gates and the day of the host |
| `tip` | the one thing worth improving, for the night report |
| `rates`, `outlook` | bags a minute of every part, what tomorrow asks of every hall and gate, and what a letter would bring that the hall cannot take |
| `desks`, `animals` | how bags come down and what the board announces; who freezes in a crate |
| `heat`, `audit` | where bags stand; proof that none is lost or doubled |
| `save/` | what a save holds, whether it can be played, what becomes of it in a changed game |
| `refs` | everything that points to a flight, a stand, a hall, land or an unlock |
| `scenario/` | ways to play: the ruleset, changes of an airport, scores, solutions as codes, the jury |
| `content/`, `replay`, `rng`, `units` | game data and its mistakes, names, boards of the Model Room, seeds, constants |

`native/picture` looks at the simulation and is the only crate with fractions: `geometry` (where a thousandth of a tile
is in the picture), `snapshot`, `batch` and `models` (buffers for MultiMesh: bags, trays, belts, parts).

**Lines.** Belts that follow each other are one line. A line keeps its bags front to back with the
gaps between them. Bags that ride need no work at all, only the first one and those that close up
do. Lines are cut and joined again only around the cells that were edited.

**Commands.** `apply` checks and carries out, `check` and `cost_of` only answer. The answer is empty
or a reason (`no_ground`, `too_expensive`, ...), whose text is `ERROR_<REASON>`. An edit is a list of
removals and placements that happens as a whole, so one drag is one step of undo.

**Causes.** `Cause` is a closed list. `cause/route` follows the bags of every flight through the machine
without moving anything and finds mistakes in the plan (`Fault`: hall not connected, exit missing, side belt
on the wrong side, ...) before a bag is lost. `cause/blame` looks at belts that stand still and names what
holds them up, `cause/verdict` puts both together for a bag that is lost and says since when. A lost bag is
followed back to the place where it first stood still: `cause/wait` remembers where each bag had to wait,
`cause/way` knows how much every stretch had to carry, `cause/naming` picks the sign, the belt or the
machine that is named, and `cause/mend` looks for the smallest change that helps: another gate that a belt
leads to already, the free side of a diverter, further signs that need the same flight. What the game is
not sure of it does not say. Bags that went astray before the player mended the hall today are
`Cause::Mended`: the report counts them and sends nobody to look for a mistake that is gone. The "!" over a
part (`FaultView`), its panel, the late view and the report all show this one answer; `CauseText` has the
words and the repair that fits.

**Advice is tried before it is given.** `World.morning` keeps the evening before the day (not saved). `World::seek_advice` lays each
idea of `cause/advice` into the hall of that evening (`cause/trial`: faster belts all the way, fast belts in the bends, stores where the way is
straight, an earlier `lead`, two scanners, a way alone) and plays the same day again. Only what brings at least five bags and fifteen percent of the
lost ones is said, the cheapest of those that save nearly the most; `Nothing` says honestly that none of it helps. A mistake in the plan
(`Cause::is_about_time` is false) needs no trial. The bridge class `Adviser` does it on a thread of its own, `AdviceDesk` starts it when the
day ends, and `ReportPage` writes it down when `ADVICE` comes. Two of the ideas (`Scanner`, `Apart`) are directions, not a list of parts: no button.

**Wishes.** A contract may have one `Wish` beside its percent: past a window, never on a fast belt, all of them within
40 seconds. It is data in the airport file and changes nothing about the day; a property test plays the same whims with
and without one and compares the saves. Only the bags of such a contract carry a `Trace`: facts with a place and a tick, written where
they happen (`trace/watch`), without an opinion. `wish/judge` looks at one bag, `wish/group` at the order of loading, at
two contracts or at the hall. A `Slip` is a closed list like `Cause`, and `Breach` names the first bag, its place, its
number and, when the belt in front of it was held up at that moment, the same `Spot` the cause engine gives. A bag
that missed its plane breaks a wish only by what it did before, and a contract below its percent has the outcome
`TooFew`: nothing is said about bags that never flew. `World::wish_progress` is the count while the airport is open.

**Goals, wishes and flags.** The percent of a contract stays the only thing that
counts for the goal. Whatever else a contract, an incident or a story asks of bags is a `Wish` and is judged in one place, `wish`; nobody
else reads a `Trace`. The books keep what came of it: `ContractReport.wish` holds the verdict of a day, and
whether a wish was ever fulfilled, what it paid and which flag it sets belongs to `books/`: `close_day` calls `World::please` for every
contract whose wish was kept, and that pays its `thanks` once. A step of a story asks for it with `when.pleased`. When two people
want one slot, the choice of the evening decides which wish the contract carries from then on. A new kind of question is a new variant of `Wish`
with a `Slip` for each way to miss it, a check in `Wish::problems` and a test in `tests/world/wishes.rs`.

**Planes that come home.** A stand with `"reclaim": true` is a carousel, in every airport file behind the gates. A flight whose own stand is one comes
home: its bags enter through a hatch, `open` and `close` say how long its people wait, and only another carousel can take it (`CommandError::WrongDoor`).
Everything else, contracts, causes and wishes, works as for a plane that leaves. The player never sees a number for it: `Doors` (`src/airport/doors.gd`)
gives gates their numbers and carousels letters, and takes the text that ends in `_HOME` where one exists. `Parking` finds the plane of such a flight the
nearest gate that nobody needs at that time.

**Closed roads.** The effect `close_road` names a tunnel of the airport and two seconds of the day. No cart sets out over it in that time, one that is on its
way arrives. `Trace` keeps the farthest ride of every bag and from where, so the wishes `ride` (at least so many fields at once) and `short_hops` (at most
so many, with `Slip::LongRide`) are judged from the same number. A bag that is late behind a closed road has the cause `road_closed`.

**Upstairs.** `airport.upstairs` offers the pieces that may stand in front of the desks of a hall, each with a price and the evening whose letter brings it (`with`).
`Books.upstairs` holds what stands there as `Stall { hall, piece, flight }`, two at most in a hall and one of each kind; the order `upstairs` sets
all of it at once, by night only, and can be taken back. No piece has a day of its own: `Flights::schedule` deals the bags as ever, then `walk_upstairs`
moves the arrivals of a flight (tea, signpost) and `stand_in_line` those of a hall (rope), so the number of bags never changes and saves need nothing
but the books. `World::wave(hall)` is the wave the page shows, already with everything that stands there. On the side of Godot `HallBook` reads it and `HallPage` shows it.

**Power by the hour.** `airport.spells` (and the `day` of an evening) hold hours with another share of the power; `World::power_limit` is the whole of it, which the
building works look at, `World::power_now` what there is this second, with everything an answer or a person on shift takes or gives. The effects are `power` (so many percent for
a while) and `spare` (a belt on another wire, `World::spared_lines`: it runs, and `Flow` does not count it). `dark_seconds` says how long a blown fuse takes to change,
`Stays.fuse` lets the whole building grow with an evening. A hold bar can wait for the fuse (`Until::Fuse(percent)`, learnt as `watch_fuse`): it shuts from that warmth on
until half of it is gone. A bar that lets a group pass opens again only after the next group has stood in front of it for three seconds (`hold::PAUSE_TICKS`), so two groups never touch.
Four wishes look at the clock and the wires, `wish/clock.rs`: `dim`, `teams`, `hush` and `show`. The ground of a `hush` is framed with chalk by `WishFloorView`.

**Evenings.** `content/evenings/<airport>.json` is a `Calendar`: evenings with a headline, the work it gives the hands, a letter
(contracts, their wishes, other hours, parts they bring along, two people at a crossroads), incidents, guests for one evening and rules
of the day (tape, parts that rest, planes that leave sooner). `stays` in an evening is for good: `damp` puts water on parts of the floor from that night on, where
racks and towers stand still and no new ones are built (`layout/day_off.rs`). `grown` in a letter lets flights of earlier letters bring more
bags from that evening on, so that a hard evening in the middle can be smaller and the last day stays as big. `Calendar::read` refuses a file with a mistake, and that means also: with
20 seeds and both people at the crossroads every day has room. `Calendar::deal(seed)` is the hand of a career. Pinned evenings keep their
place, the others are shuffled, up to two come from the reserve, never beside a new part, and beside a letter with a wish only when that wish was tried with them
(`beside`); no headline twice in a row, three different ones in any five evenings.
`Diary::tonight` gives the next card, or a quiet evening after a day below 80 percent, but never two of them in a row unless it was below 50 (`JAMMED`). `Calendar::night` finds room: whoever has
fulfilled the contract leaves in peace when somebody new needs the room, nobody else does, and a contract that finds no room asks
again. So no day has more than 105 percent of `load`, the bags of the day of the goal. A contract that left after bad days asks again as
well, one on each evening and all of them for the last, but not on the evening after it left (`resting`). After the last card come the
cards of the reserve that were not dealt, and two open contracts a night.
A guest of the reserve is noted with the card whose place it took (`Played::instead_of`), so stories, finds and pieces that hang on that card come all the same.

`Diary::asked` counts the letters of a contract. From the second one on `Calendar::write_again` gives it the wish and the hours of `again`, and `check`
refuses a calendar in which somebody would ask for the same thing twice. At a crossroads `World::people_for` then gives the one who did not have the slot.
`ContractBook` puts the words of a return together: what is remembered (`LETTER_BACK_*`, `LETTER_THIRD_*`) and why the wish is another one
(`LETTER_AGAIN_<CONTRACT>`).

`Diary::told` keeps every wish with its evening. Whoever asks again has the wish of `again`, the one of `or` when somebody has asked for the first kind
within three evenings, or none (`Diary::turns`). `When::quiet` lets a step of a story come on an evening without news.

`works` is the evening from which on `World::are_works_open`; `is_works_evening` lets `NightFlow` open the page of the works once. The work the
player saves for is `books.saving`, set by the command `save_for`, and nothing but a reminder: `PurseTag` draws it.

`World::career` starts a calendar, `World::new` does not. What the player has seen, signed and refused is `books.diary`; **a save without a
diary goes on as it began**, with three letters an evening, its goal and full pay. The airport of tonight is
`Calendar::turn(base, eve)`: all hours and wishes of the letters, the day of the card, its incidents. Guests have their numbers behind all other flights,
so no save changes its own. `SimWorld.evening()`, `offer()` and `wishes()` give the interface what it shows: `EveningBook`, `ContractBook`,
the page of the letters, `WishBoard` by day, `WishVerdict` in the report and `EveningFloorView` in the hall.

**Things to find.** `content/keepsakes.json` has a thing by name: the airport, the card with which somebody mentions it, a `deed` and
perhaps the airport where its owner asks for it. Deeds are one closed list (`keepsake::Deed`), judged once an evening in `close_day`, and
nothing is found before it was mentioned. What was found and given back is a flag in the memory (`found_ID`, `returned_ID`), so it goes along to
every airport. The texts are `KEEPSAKE_ID`, `_LABEL`, `_HINT` and `_OWNER`, the picture is `assets/textures/finds/ID.png`. `ShelfPage` shows them.

**Gates.** A flight keeps the gate it once had (`Berth::Dealt`), and one that the player sent somewhere
(`Berth::Chosen`) is only moved when its gate is gone. A new flight takes a free gate that a belt from its
hall leads to, as long as it lies in the same pier, else the one of the timetable, else the nearest free one.

**Events and motions.** Events matter to the books (delivered, lost, plane left, day ended). Motions
matter only to eyes and ears (a bag was read, an arm pushed) and carry a cell and a kind.

**Names and numbers.** See [below](#names-and-numbers). `content/names` turns one into the other, `refs` is the only
place that knows where a number is kept.

**Saves.** A save holds the whole airport with a version, the names its numbers stood for, and the `revision` of the
content it was made with (a checksum, nobody has to raise it). `save/check` looks at everything a day is reckoned with
before anything is built, and `audit` counts the bags afterwards: a file is refused with a reason (`LoadError`) or
it can be played.

When the content is another one now, `save/settle` gives every number the place its name has today and pays back what the
game has no more: parts and land in money, unlocks in stamps. As long as every bag keeps its place the day goes on.
If not (a pillar where a belt stands, a flight that is gone) the day begins again with the machine as far as it can
stand. `World.settled` says what came back, `Rescue.tell_about_changes` tells the player. A schedule of the day is refused
(`outdated`): it is another day now. Saves of version 4 and older have no names; `save/numbers.json` keeps the lists of
that time and never changes again.

**Orders.** The save keeps every order since the last morning (`Logged`). The first day begins at an empty hall, so
there they are a whole replay: the board of the schedule uses it, `scenario::judge` plays the day of a stranger again and
says what was in the till. On later days they go with the file of the morning, which the game keeps beside the save:
`cargo run --release -p prover --example evenings` plays such a pair again and tells about the evening.

**The building.** The airport file has `glass` (six to ten windows in the floor, belts may lie on them), `tunnels` (roads only a cart crosses), `low` (ceilings nothing tall fits
under) and `power` (what the fuse holds, `fuse`). A work can take one of them away: `Layout` is altered when it is
built and again after loading (`alter_building`). Works with the same `choice` exclude each other
(`chosen_instead`).

## The bridge

`SimWorld` in `native/bridge` takes and returns dictionaries and packed arrays. Plain serde types
cross the border through `convert.rs`. A rule in there is in the wrong crate. `Jury` plays plans of strangers
in a thread of its own, `Scribe` writes saves in another one.

The library is built twice. The one that Godot loads in the editor, in tools and in tests has the feature `tools`: the class
`SolverBot` and with it `native/prover`. An export takes the other one, where nobody can call a bot (`simulation.gdextension`:
`debug` and `release`).

A panic in a step or an order is caught (`guard`). The world is half changed then, so nothing moves in it any more and
nobody can save it; `failure` says why. `Airport.broke_down` tells the game, which stops and offers the last save.

## What a screen may use

*Models that nobody shows yet (`ScenarioNow`, `RunNow`) are agreed, not built.*

A screen gets a `Port` and nothing else:

| Part | What |
| --- | --- |
| `port.read` | `AirportReader`: what is. One look at the simulation a frame at most, the most overdue one first |
| `port.orders` | `Orders`: what can be done, and why not |
| `port.hand` | `Hand`: what the player holds, what it costs here and why it does not fit. The interface wishes (`part_wanted`, `undo_wanted`), the game answers |
| `port.stage` | `Stage`: pace, floor and overlay of the picture, and the wish to be shown a place or a flight |
| `port.open(page)` | asks for a page |

`Shell` is what stands on the screen while somebody plays, `Page` is everything that lies over it. `ShellLink` in `src/game/modules`
joins the shell to the game: it writes `Hand` and `Stage` and alone knows what their wishes mean. So no file of `src/ui` knows
`src/game` or calls the simulation, `tools/check_layers.py` fails when one does.

A read model is a small typed class in `src/airport/read` with fields and no methods that change anything. Whoever holds one
holds a picture of one moment. Things are named by their id from the content (`flight: StringName`), never by their place in a file.

| Model | Holds | Changes |
| --- | --- | --- |
| `ClockNow` | day, minutes, seconds, is_day | with every step |
| `TillNow` | money, stamps, contracts met and needed, endless | with a sale, an order, a day |
| `PowerNow` | limit, draw, heat, dark | twice a second where power is short |
| `PartShop` (groups) | what is for sale, in seven groups with a fixed number, price and what is left | with the money, an unlock |
| `Worries` (list) | what goes wrong now, the worst first, in words with a place; the worst stays until another is far worse | four times a second |
| `FlightNow` (list) | id, plate, to, hall, gate or the gates it may get, phase, opens, closes, loaded, planned, lost, why the gate is fixed | one row at a time |
| `read.parts` (`PartBook`) | `PartNow` of a cell with its rule as a `SortRule` (`full`: only while the way ahead is full) and what a hold bar waits for (`HoldNow`), the questions and answers of its label, `RulePreview` of the last twenty bags, its fault | when it is asked |
| `read.gates` (`GateBook`) | why a flight can or cannot leave from a gate, the hours of the plan | when it is asked |
| `read.reports` (`ReportBook`) | `DayReport`: numbers, losses with their place, contracts, medals, the one thing for tomorrow | once a night |
| `read.contracts` (`ContractBook`) | `Letter` on offer or signed, `PartOffer` that a stamp opens | when a page asks |
| `read.works` (`WorksBook`) | `WorkNow`: price, what it gives, what is missing, rivals, colours of the house | when a page asks |
| `read.plans` (`PlanBook`) | parts and prices of a code | when it is asked |
| `CallNow` (`calls.now`) | id, words, answers with their price and whether they can be paid, until when | when somebody rings, gives up or was answered |
| `MachineNow` | undo and redo possible, tiles, help offered | with an edit |
| `ScenarioNow` | what the ruleset allows: orders, parts for sale, money without end, days, what is scored | never while it is open |
| `RunNow` | score so far, lives, best of others | with a day |

`AirportReader.changed(what: StringName)` says which model is out of date (`TILL`, `FLIGHTS`, `WORRIES`, ...). A panel asks again then,
never in every frame; only `ClockNow` is written each frame, into the same object. `FlightNow` has a `stamp` that changes with its
content, so a board touches only the rows that did.

Orders are built in `src/airport/orders.gd` and nowhere else. Each gives a `Refusal` (`&""` when it is fine) and, where a page asks
first, has a twin that only asks: `can_...`. Those of today: `build(edit)`, `configure(cell, rule)`, `move_flight(flight, gate)`, `sign_contract(contract)`,
`unlock(group)`, `buy_land(parcel)`, `build_work(work)`, `paint(livery)`, `pack(gift)`, `take(gift)`, `ask_for_help()`, `stay_open()`, `open_day()`,
`undo()`, `redo()`, `choose_shift(people)`, `send(person, pointed)`. New with incidents: `decide(incident, choice, target)`, for a telephone call, a person on shift and a page of a story. Which of them exist
in a mode is asked of the ruleset (`not_here`), a screen hides the button when `ScenarioNow` says so and decides nothing itself.

**A report of a problem** (`HandIn`). The game sends nothing by itself. `Save.make_report(airport.sim)` puts a folder together,
also when the airport has broken down or, without an argument, from the menu, and gives its path, `""` when the disk refused.
`ProblemReport.show(folder)` opens it for the player, who sends it or does not. Inside are `about.txt` (`Build.text()`, rules, system,
graphics card), the log of this game and of the one before, the profile, the airport that was played last with its morning,
and every order of the open day. Names of folders and of the user are taken out. "Report a problem" stands in the
pause menu, in the settings and in the window of `Rescue.tell_about_bug`; when `LastRun.ended_badly` is true the main menu has one more line
that offers it, until it was pressed. `Build.text()` is in a corner of the main menu.

### Newer parts and settings

What a panel needs for them; `PartSettings` and `RuleSheet` show them. `books().parts` names what is for sale tonight and `books().settings` which settings the
player knows; a panel shows a setting only when it is in there. Both come by day (`arrives`), nobody unlocks them, and an
order that comes too early is refused with `locked`.

| Setting or part | Read | Order | Words |
| --- | --- | --- | --- |
| `full_ahead`, on diverters and exits | `config.rule.full` of the part, missing when false. With `by: none` it means everybody, so the choice "all bags" goes with it. `except` can be combined with everything but `none` | `configure(cell, {"rule": {..., "full": true}})`, all other fields as they are | `SETTING_FULL_AHEAD` for the switch, `SETTING_FULL_AHEAD_TEXT` is the hint; `RuleText.sentence` has the line for the panel |
| `hold_bar`, one field across a belt | `PartNow.hold` (`HoldNow`): `by` is one of `HoldNow.TITLES`, `number` the bags, the second of the day or the gate, `cell` the tied field; `sentence` is the line for the panel, `short` the sign over the bar | `orders.set_hold(cell, HoldNow.of(by, number))` or `HoldNow.tied_to(field)`. Refused with `wrong_config`: fewer than 2 or more than 40 bags, an hour after the day, a chain of more than 3 ties or one that leads back | `HOLD_TITLE` over the four choices, `HoldNow.COUNTS` for bags, steps of `HOUR_STEP` seconds for the hour, a click on a field of the hall for the tie, `HOLD_HINT` is the hint |
| `keep_order`, on towers | `PartNow.order` (`TowerOrder`): `by` is one of `TowerOrder.TITLES`, `kind` the bag; `short()` is the sign over the tower | `orders.set_order(cell, TowerOrder.of(by, kind))`; `set_lead` keeps the order. Refused with `wrong_config` on a rack | `TowerOrder.TITLE` over the three choices, the kinds of tonight below (`RuleText.KIND_KEYS`), `TowerOrder.HINT` is the hint |
| `foil_wrapper`, three fields | nothing to set; `flags` of a bag have 32768 when it is in foil | `orders` as for every part, group "loop" of the bar | `PART_FOIL_WRAPPER_TEXT` is the hint |
| `box_machine`, 3 x 2 fields | nothing to set. A box is one bag of the picture that counts for all in it | `orders` as for every part | `PART_BOX_MACHINE_TEXT` is the hint |

`TieView` draws every tie on the floor. Sounds and lamps go by motions: `bar_up` (18) and `bar_down` (19) for the pole, a short motor and a
knock at its end; `way_full` (16) when a sign begins to push bags aside because the way ahead stands, `way_clear` (17)
when it stops. A soft relay click for each would do, the second one lower. `rebooked` (20) when a
reader gives a late bag a new tag, the knock of a stamp. `wrapping` (21) when the arm
of the wrapper starts, a film that is pulled off its roll for two seconds, `wrapped` (22) when it tears. `box_closing` (23) when the lid of the box
machine comes down, `box_out` (24) when the box is on the belt.

## Scenarios

*For whoever writes a new way to play.* `content/scenarios.json` has an entry for each: career, guest, the schedule of the day.
`Content::dealt(scenario, deal)` makes the airport for it, and `deal` stands for everything chance decides about that (a date, the
number of a stop). No rule asks which scenario it is.

| Field | What it says |
| --- | --- |
| `orders` | which orders there are. All others are refused with `not_here`, for the player, for a guest and for a plan somebody sent |
| `days` | after so many nothing can be ordered. An airport with an end is not carried over an update, it begins again |
| `sells_by_day` | whether a part gives its price back while the airport is open |
| `scores` | what is compared, in this order: `till`, `bags`, `price`, `room`, `time`, `energy` |
| `must_win` | who misses the goal, or a wish of a contract, has no scores at all |
| `builds_at_night` | nothing is built or moved while the airport is open, so a machine is all there is to a plan |
| `ends_with_last_bag` | the day is over when the last bag is in its plane |
| `most_changes`, `keeps_machine` | how far the machine that stood there may be changed: so many fields (`enough_changed`), or no part of it may go (`stays`). Signs can always be set |
| `is_silent` | nobody says what is wrong before the player asks. For the screens |
| `changes` | done to the airport before the first evening, one after the other: draw or sign contracts, purse, pay, prices, so many of a part, free land, all parts, an empty hall, closed areas, chance of trouble |

A quirk is a list of changes. A stop of a Relief Week is a known airport with a part of its floor closed: `sim/tests/fixtures` has one, and
`tests/world/scenarios.rs` plays it. A board of the Model Room brings its own scenario, see [there](#the-model-room). A new kind of change is a variant of `Change`, a new score one of `Score`. Lives, crates and the road between two stops are no matter of
one airport: they belong to the run around it.

`Content::edition` is a checksum of all files and of `sim::RULES`. A plan carries it, and the name of a board does. `RULES` is raised
when the same orders give another day; `judge_again` refuses to write other days without it.

## The Model Room

*Rules, boards, answers, profile, jury and screens.*

**A board** is `content/boards/<id>.json`: an airport file with only what is special about it (`size`, `floors`, `solid`, `warm`, `parts`,
`most`, `built`, halls, gates, flights). `sim::content::board` adds the rest: one contract for every bag, more money than anybody spends, the
looks of the flights, and the scenario `board` with the rules of `content/boards.json`. `contract` may give that one contract a wish (`{"wish": {"kind": "never_still", "seconds": 2}}`). `asks` in the file says what is special about playing
it: `moves_gates`, `most_changes`, `keeps_machine`, `is_silent`. A flight may say with `odd` how many percent of its bags a scanner does not
trust. `boards.json` has the drawers too: `needs` (the last airport whose parts they use), `solved` (so many of the drawer before) and the
boards in their order. A new board is a file, a line there, its two texts (`MODEL_<ID>`, `MODEL_<ID>_ASK`), its machines and its answers, see
[testing.md](testing.md#the-model-room).

A board has three numbers, less is better: `price`, `room` (fields), `time` (ticks until the last bag is in its plane). It has them only when
every bag arrived and its wish, if it has one, is kept. It is one evening long: after it nothing can be ordered, the next try is another world with the same machine.

**A solution is a code** (`World::solution`), an airport code without a day, so it is the same whenever it is taken. `World::lay` puts one in
the place of what stands there with the orders a player could give; a code that asks for more is refused and changes nothing.

**The jury.** A plan is handed in with each number and played again (`scenario::judge`). `BoardJury` shows only entries whose plan earns
their number. The names of the leaderboards are `least_<board>_<price|room|time>_<edition>`: on names that begin with `least_` the least score
is the best one, and the edition is a checksum of `sim::RULES`, the parts, the bags and this board alone. A change at an airport
leaves the boards alone; a change that matters to a board begins new leaderboards for it.

**The profile** keeps under `room` up to three solutions of a board, the best in each number, with the edition they were found in, and whether
the player has asked what is wrong (`RoomProfile`). It belongs to the player, not to a career. The room opens with the goal of the first airport; the
demo has none.

| For a screen | What it is |
| --- | --- |
| `RoomBook.new(Save.data)` | `is_open()`, `drawers()` (`RoomDrawer`: open or not, boards missing before, airport to come to) and `card(board)` (`BoardCard`: number, title, what is asked, best numbers, whether somebody asked what is wrong) |
| `ModelTable.new(board, solution)` | a board on the table. `airport` is an `Airport` like any other: parts are laid through its orders. `run()`, `again()` (same machine), `clear()`, `lay(code)`, `code()`, signal `opened` when `airport` is another one |
| `ModelTable.now()` | `BoardNow`: price and room at every moment, time and solved after the run, changes left at a repair. `wish` after the run: `outcome`, `kept`, `of` and `first` (the first bag that missed it, with its place). A missed wish is no cause, `ask_what_is_wrong` does not name it |
| `ModelTable.finish(Save.data)` | after `day_ended`: keeps the solution, hands the numbers in that are a new best and gives their places back. `Save.save_game()` follows |
| `ModelTable.ask_what_is_wrong(Save.data)` | the causes in words. At a repair the slip of the board says so from then on, so ask the player first. Until then a board with `is_silent` shows no "!" over parts |
| `RoomProfile.solutions(Save.data, board)` | up to three, each with the code that `lay` takes |
| `BoardCurve.of(values, own)`, `of_bots(board, number, own)` | columns of a histogram. The second one has the answers of our bots, and the page says so |
| `BoardJury.create(board, number)`, `BoardJury.leaderboard(...)` | like `DailyJury`: `Platform.backend.ask_for_board(name)`, then `look_at(rows)` |

**The screens.** `ModelRoom` (`src/game/room`) is a scene of its own: a table with a `SmallModel` of every board in the open drawer, the
cabinet behind them, and `RoomScreen` over it, which gets the places of the boards in the picture every frame and lays its labels there. `ModelRoom.is_from_airport`
says whether "Back" leads to the menu or to the airport whose pause was left. A board is played by the same `Game` as an airport:
`Session.play_board` puts a `ModelTable` on the table, `game.night` is a `TableDesk` instead of a `NightDesk`, and the interface is a `TableShell`
with a `BoardSlip` in the place of the purse. The look of all boards is `content/looks/model_room.json` (`AirportLook.is_table()`): `TableView` takes the
place of everything that stands around a hall. The machine that was left on a board is kept as its draft (`RoomProfile.draft`).

Still missing: the entries of others at twenty even ranks for the curve (`PlatformBackend` gives the best twenty; until then the page shows our bots and
says so), and the strip of film.

## The last bag

`SimWorld.farewell()` says where the last bag of Homecoming is. `farewell_ahead(steps)` runs a copy of the world on by so many steps and
collects the fields it passes, `farewell_known()` gives them back: `FinaleWay` asks for 24 steps a frame while the lights go down, so no frame
pays for all of it. `FinaleScript` knows only times and lines and can be tested without a picture, `FinaleDesk` turns
its scenes into light, camera and people, `FinaleLines` writes. `Pace.tempo` lets the ride take as long as the lines need.

`GlassView` is the floor above, `GlassCrowd` puts the groups where the bag is seen through the glass and moves them by its place. The
global shader uniform `last_bag` holds the place of the light: near it machines and people between the eye and the bag are dithered away
(`hides_last_bag` in `pit_light.gdshaderinc`). Who comes and what they say stands in `content/finale.json`.

## Incidents

*For whoever writes evenings, telephone calls and people.* An incident is something that happens to an airport: fog, a strike, a
captain on the line. Those that can come anywhere stand in `content/incidents.json`, those of one airport in its file under
`incidents`. The key is the `id`, the name of its sentences too (`TROUBLE_FOG`, `TROUBLE_FOG_ANSWER`).

| Field | What it says |
| --- | --- |
| `when` | `day` (from this one on), `card` (this card of the calendar is on the table or was), `after` (contracts that were on target once), `pleased` (contracts whose wish was fulfilled once), `seen` (incidents that have happened), `flags`, `unless` (flags). All of it has to hold. It comes once in a career, at most two a day, and only where the scenario has `stories`. Without `when` it takes its turn, see `troubles` of the airport |
| `effects` | on the board the night before |
| `again` | with `when`: on every day on which it holds |
| `asks` | `rings` with `at` and `seconds`: when and for how long; nobody knows of a call before. Without `rings` it is a page, asked at night until the airport opens. One to three `choices` with an `id` and `effects`, and `silence`, the effects when nobody answers. `all_day` is somebody on shift, see below. `about` (`belt`, `gate`, `hall`) says what the player points at, or whom a call means |

`Command::Decide { incident, choice, flight, hall, cell }` is an order like any other: checked, in the log, played again by a judge. The
last three are optional: whom the player points at. That is for every effect of the answer that names nobody itself.

The interface shows whoever waits on one card beside the clock (`CallNow`, `CallBook`, `CallCard`), a page at night on the same one. Its
sentences are `CALL_ID` for what is said and `CALL_ID_CHOICE` for each answer; a price is written behind it by itself. `F` and its button on a pad go
to the first answer. A call ends a run at high speed, and `ThinkPause` can stop the clock until it is answered.

**A call waits until the hall is quiet**: at its hour no belt may be jammed, nobody else may have called today and no gate may close before it is over.
Else it tries again every five seconds, up to a minute before the end of the day, and then on another day. With `about` it means the
first plane to leave for which every answer still does something, with `belt` the one behind its desks; `{flight}` and `{hall}` in its sentences are filled with it. The
telephone hangs in the hall (`PhoneView`), rings (`telephone` in `content/sounds.json`) and has a sign that is seen from everywhere.

**People on shift.** `content/incidents.json` says what each of them does, an airport's `shift` has the `seats` and the `people` with a
`since`, which is a `when`. `Command::Shift { people }` chooses them at night; while nobody was chosen the first ones come.
Each can be called once a day with `Command::Decide` and the place that `World::pointed(id, cell)` gives for a field. In the interface
that is `ShiftBook`, `ShiftPage` and `ShiftDesk`: the page calls, the next press in the hall sends them, the note at the pointer says
before what would come of it, and the clock stands still until then. Their sentences are `PERSON_ID` with `_SAYS`, `_JOB`, `_POINT`
and `_DOES`. The example `decisions` of the prover says how often each person and each answer is the best.

**Stories** go on over several airports. `content/stories.json` has the steps of each by name. A step is an incident with the
`airport` where it happens; its `id` is that of the story and its own, `quiet_passenger` and `postcard` make `quiet_passenger_postcard`.
Steps do not wait for each other unless `when` says so, so one that nobody saw blocks nothing.

**What is remembered** (`books::Memory`): `flags` and `seen`. The profile keeps both for the whole career, and the first order at the next
airport is `remember` with all of it. Nothing is ever taken out.

**Wishes** count for no goal. Whoever judges them calls `World::please(contract)` in the evening, before the next day is drawn. The
first time the `thanks` of the contract are paid (`money`, `stamps`, `flag`), and `pleased` holds from then on.

Effects are one closed list (`incident::EffectDef`), for incidents, answers and stories. Whoever is not named in it is found by
`incident::aim`, so that the day can still be won; an incident that finds nobody does not come, and an answer that finds nobody
changes nothing.

| `do` | Fields | What it does |
| --- | --- | --- |
| `later` | `seconds`, `flight` | the flight opens and closes later, those behind it at its gate make room. Without a flight: all that open in the second half of the day |
| `other_gate` | `flight`, `stand` | leaves from another gate, which the player cannot change |
| `stop_belt` | `seconds` | a busy belt smokes and stands still |
| `close_desks` | `seconds`, `hall` | nobody checks in, then everybody who waited |
| `crowd` | `bags`, `share`, `flight` | so many more bags at once; `share` 4 is a quarter of a big plane when that is more |
| `bring` | `flight`, `bag` | the last bag of the flight has a ribbon and a look of its own (`RibbonView`). Where it ends is remembered as the id of the incident with `_home`, `_kept` (lost and found) or `_missed`, and the report says `RIBBON_ID_END`. A diverter can ask for it (`Condition::Marked`) |
| `fewer`, `sooner` | `bags` or `seconds`, `flight` | of those who have not checked in yet so many stay away, or all come sooner |
| `carry` | `bags`, `seconds`, `cell` | takes bags of one flight off a belt and brings them to its gate |
| `rush` | `seconds`, `cell` | a belt runs twice as fast, and a dead motor on it lives again |
| `sit` | `seconds`, `cell` | nothing passes there |
| `spare` | `seconds`, `cell` | the belt there takes nothing from the fuse |
| `power` | `seconds`, `percent` | so much of the usual power |
| `money`, `stamps` | `amount` (less than nothing is a price), `count` | the till, the stamps |
| `flag` | `flag` | the airport remembers it, and a `when` can ask for it |

At night an effect waits on the board as `World.effects`; in the middle of a day the flights are planned again with it and go on where
they are. Views ask what is done (`Incidents.effects(airport, "close_desks")`), never by whom. A new effect is a variant of `EffectDef`
and `Effect` and what it does in `effect.rs` or `run.rs`. `tests/world/incidents.rs` has a captain, an ice cart, a door that is held, a goose, a story
over two airports and a wish as examples.

## The catalog

`content/index.json` says what there is to play. **A new airport** is an entry there, `content/airports/<id>.json`,
`content/looks/<id>.json`, a picture and its words. No script and no list of the export has to change.

| Field | What it says |
| --- | --- |
| `airports` | in the order a career visits them. `needs`: any finished one of these opens it (one that was begun stays open whatever comes before it later). `achievement` for its goal, `tips` that are explained here first, `demo` when the demo has it |
| `daily` | pools of the schedule of the day, each `from` a date (days since 1970) on. Never change a pool that has begun: add one that begins after the release, and every day before stays what it was |

`tools/demo_files.py` makes the list of files the demo leaves out from it: the airports without `demo` and the models only their looks
use. The lint refuses a list that is not up to date.

`content/parts.json` has the build bar too: `bar` with `lay` (`drag`, `ring`, `cart`, `click`), `traits` (`rule`, `mirror`, `merges`, `lead`,
`joins_floors`) and `other_end`, in the order of the bar. The rules do not read it.

## Names and numbers

*For whoever writes content.* In every file things are called by name. Numbers exist only in a running world, and no file, save,
code or order log on disk depends on the order of a list. So lists may be sorted, and new things may stand anywhere in them.

| Thing | Its name | Where it is written |
| --- | --- | --- |
| airport | file name without `.json`, `id` in it | `"airport": "fogmoor"` |
| flight | its two letters, `code` | `"flight": "MO"`; in a rule `{"by": "flight", "flights": ["MO", "PT"]}`; in a contract `"flights": ["MO"]` |
| gate | `id` of the stand, `g1` to `g20` today | `"stand": "g3"`, `"gates": ["g1", "g3"]`, `"piers": [["g1", "g2"]]` |
| hall, hatch | `id` of the source, `hall_1`, `hatch_1` | `"source": "hall_2"`, `"hall": "hall_1"` |
| piece of land | `id`, `home`, `land_1` | by itself only |
| unlock | `id` of the group, named after its first part | by itself only |
| contract, building work, evening, wish, incident, story | `id`, lower case with `_` | `"contract": "first_fog"`, `"needs": "new_gate"` |

- The word before a name says what it is the name of (`Names::number`), in any depth of a file. An evening that says
  `{"flight": "MO", "stand": "g3"}` needs no code of its own for that: read it as a `serde_json::Value`, call
  `Names::of(&airport).number(&mut value)`, and read its types with plain numbers after that. An unknown name is an error with the
  name in it.
- A name is unique in its list and is never used again for something else. What it stands for may move, change its price or
  its colour. Whoever drops a name takes something away from players; it is paid back.
- What a save keeps of an evening, a goal or an incident is the `id`, never the place in a list. A flight that only one evening
  needs stands in the airport file like all the others; nobody sees it as long as no contract and no evening puts it on the board.
- A new list of things that others point to gets a field in `Names` and a variant of `Ref`. Then saves and codes follow by
  themselves.
- `Airport.map` in Godot is the airport as the rules know it (`SimWorld.map`), with numbers. Only pictures read files themselves.

## The files of a player

| File | What |
| --- | --- |
| `running` | there while the game runs: when it is there at a start, the game before crashed (`LastRun`) |
| `reports/` | up to five folders of `ProblemReport` |
| `save.json` | the profile: careers, days, medals, blueprints, solutions of the Model Room, seen hints. Small, `SaveMigrations` has its versions |
| `save_worlds/0_puddleton.json` | one airport of the first career, the text of the simulation |
| `save_worlds/0_puddleton.morning` | the same when its day began, for reports |
| `save_worlds/daily.json` | the schedule that was begun |
| `.bak`, `.tmp` | the text before this one; one that is being written |
| `.old1`, `.corrupt`, `.newer`, `.older` | put aside, never thrown away: an airport nobody could read, a broken profile, one of a newer game, one from before an update |

`Save` (autoload) hands the airport to `Scribe`: only the copy is made in the frame, the text and the disk have a thread.
A new text goes beside the old one, is read back and then takes its place.

What is reached stays reached: `SaveProfile.store_airport` never takes back a goal, a medal or a star. An airport that cannot
be opened is not started again by itself. `Career.open_current` tries the copy before it, unless the newest one belongs to a
newer version of the game, and else gives null; `Rescue` asks the player. Without a profile it is put together
from what the airports say about themselves. A profile of a newer game waits as `.newer` with its airports and comes back
with the update.

## The picture

- `AirportView.advance(delta)` asks `Pace` how many ticks are due, runs them, takes one snapshot per
  beat (20 a second at every speed) and hands the buffers to the views.
- The ticks of a beat run half a beat early, with their snapshot; the buffers go out when the beat comes
  (`Pace.is_beat`). In a big airport both take milliseconds, and this way they fall into two frames. When
  frames are longer than half a beat, both happen in one.
- Everything but the machine, its bags, the ground, the furniture and the light is a `ViewLayer`, one entry in the list of
  `AirportView`: terminal, apron, people, weather, works, boards over the gates, ducts, joy and what speaks (`SpeakingSigns`). A layer gets the `ViewStage` once (airport,
  look, camera, furniture, what is taken) and is then only told what happened: `move` with the `ViewMoment` of the
  frame (one object, used again), `beat`, `handle` for an event, `rebuild`, `refresh_books`, `refresh_land`, `show_floor`, `step_aside`. A
  new view is a new layer in the list; it is not wired by hand and layers do not know each other.
- Bags, trays and parts are MultiMesh instances. A bag's custom data is the way back to where it was
  at the last snapshot; `glide.gdshaderinc` moves along it with the global `step_share`, so the
  picture is smooth at any frame rate. Belts move by the distances in the texture `belt_travel`.
- A snapshot holds only what the camera can see: whole lines are left out by their bounds, then single
  bags. From 6,000 bags on, six threads share the lines. The rules of a beat
  run half a beat early, and the picture after them is made in two rounds, one a frame (`build_round`): no
  frame does all of it, and the old picture stays until the new one is whole. A `Batch` keeps some free room behind its
  rows, so a buffer on the graphics card changes its size rarely, up and down.
- Every MultiMesh that is filled often has a `custom_aabb`. Without it Godot walks over all instances
  after every upload to find their bounds; that took ten times as long as the upload itself.
- Nothing reads from a MultiMesh or sets a single instance after its buffer was sent whole: Godot then
  fetches the buffer back and waits for the graphics card, up to 110 ms. `MachineView` keeps its own copy
  of the numbers.
- `SignView` turns its signs only while the camera or a sign moves, `MachineView.react` changes only
  machines in view, the crowd is counted once per step.
- Models carry their material number in UV2, so all machines share one material and all bags another
  (`surface.gdshaderinc`, list in `art/blender/kit.py`).
- `Errands` (`AirportView.errands`) runs what the start and the end of a day leave to do, one errand per frame:
  the picture of the machine, the furniture, the board, the first page of the night. A page builds itself in `_steps`,
  one per frame, before it fades in. Whatever is new at these two moments goes there as well, not into the frame of the
  event.
- `AirportLook` reads `content/looks/<airport>.json`: walls, pillars, lamps, what stands around, the
  landscape, colours and values for the shaders of floor, ground and sky, light and weather. No view
  names a wall or a lamp itself. A model `alpine/lamp` is `lamp` in `alpine.glb`, so that an airport
  loads only its own file. A new airport needs a look, not code; `airport_look_test.gd` checks it.
- `DecorView` furnishes the free floor of the player's own hall, so that it looks inviting on the first
  day: first the `islands` of the look (a lounge, a workshop, a covered machine), each kind once before
  one comes twice and never near its twin, then small groups of `decor`, only along walls, open edges and
  beside pillars. While a tool is in the hand all of it sinks into the floor (`step_aside`, called by
  `BuildView`) and the floor puts a striped rim around pillars: what still stands is really in the way.
  After the first picture the search is spread over frames (`furnish(true)`), and `furnished` tells `CrewView`
  where people can walk.
  An island with a place of its own (`at`) goes there first: that composes the picture of the first day. Zones on the
  floor, warm grates and, until something is built, the way of the first belt (`FirstWay`) stay free. They
  mean nothing to the rules. A thing goes when a part needs its fields, new ones come between days.
  One MultiMesh per model.
- The floor of the hall has an inlay from the look (`floor_inlay.gdshaderinc`): an emblem, a border,
  ornaments and a painted lane with a number in front of every gate. Large surfaces in the pit stay low
  in saturation, because the bags are the color there. Strong color goes high up, outside or into small
  things.
- `FloorMarksView` lays on that floor what years left there, from `marks` in the look: worn `ways`, painted
  `zones` with a word from the string table (sorting, storage, early bags). One MultiMesh
  with a shader that multiplies, so that lamps and shadows work below it; only on land of the player,
  and gone in the overlays.
- `RoofLight` is the daylight of the hall: a share of the open light, and sun through the windows of a roof that
  is not drawn. It sets global shader values once a frame, the include `roof_light.gdshaderinc` does the rest
  with one look into a picture that repeats. `hall_of` is a map of the hall, one texel a field: where something
  stands, and where there is a roof.
- `CourtView` is the yard some halls go around (`court` in the content of the airport: fields that are never
  for sale). It has a ground of its own one step lower, things that stand there from the first day
  (`court_things` in the look), guests who stroll, and room for the landmarks. A thing with `until` fills the
  plot of a landmark and goes when that one is built, like everything else on its ground. `court.gdshader` lays paths and
  small squares (`ways`, `plazas`) on the ground of the country (`land.gdshaderinc`). `LandForSaleView` fences the
  land that can still be bought, writes its price on it and stacks leftovers along its rim.
- `HallWalls` builds the walls in the north and west with their lamps.
- `SolidsView` puts pillars and the blocks of ground that were never dug away. A block gets the walls of
  the airport on every side that is seen.
- `ConcourseView` is for an airport whose people check in along the south edge: `concourse` in the look says
  how deep the hall and the road before it are, and what stands there for every pier (`things`) or only once.
- `TerminalView` furnishes the departures hall upstairs with `hall` of the look, or lets `HallLayout` put rows of
  seats, a cafe and plants wherever no line is. `hall` in the group `light` gives it lamps at night. It tells the
  stage which ground is taken and where one can sit (`Seats`, from `content/seats.json`: every piece of furniture
  with its height and its places).
- `OutskirtsView` lays the country around the block to the edge of the picture: `surround` in the look has
  its colors, farms, ripples, fog or a shore, `outskirts` what grows there. Without them it is the
  land of the airport.
- An airport with sources on the east side has a `yard` in its look: a court at the level of the pit where
  those people queue. `pools`, `growth` and a `runway` belong to the land, `spin` and `up` to scenery.
- `SceneryView` places single things of a look (`model`, `from`, `at`, `turn`, `size`, `up`, `paint`, `spin`)
  and turns what spins. `ApronView` has one for the scenery, `WorksView` one for every landmark.
- `RampView` (`src/game/view/ramp`) is everything that moves on the apron, and all of it follows from the clock
  of the airport: at any speed, after a jump and in a loaded game it is where it belongs. In the morning, and again
  when fog or a changed gate moves a flight, it makes a plan for the whole day:
  - `TaxiPlan` gives every flight a `PlaneCourse` (lands, turns in, stands, is pushed back, takes off) so that
    no two planes meet on the one taxiway. A plane comes earlier rather than late; only gates with less than
    24 seconds between two flights see their next plane after they opened.
  - `RampTimetable` then books a `RampTrip` for every vehicle in the `RoadBook`: who has which piece of the road
    in which half second. Planes book first, then the tractors that push them, fuel and food, at last the rounds
    of trains and buses. Nobody ever brakes for anybody, so nothing can jam or touch. A flight for which
    the road has no room goes without. A thread makes the table, up to four seconds at Meridian; the picture
    goes on meanwhile and only a jump of the clock waits for it.
  - `Boarding` moves the people of a flight as one line with one number: as many are on board as bags are.
    `ramp_people.gdshader` puts each of them on the way and moves the legs (`walk.gdshaderinc`): a foot on the
    ground goes back exactly as fast as its owner goes forward.
  - `RampPlaces` says where everything belongs on a stand, `StandsView` puts it there, `TrafficView` and
    `LoaderRides` fill the MultiMeshes of vehicles and bags.
  - `StandLife` is the corner beside every gate and the two who work there. `nook_of` gives each stand one of six
    corners, never the same as its neighbor. The loadmaster is a `Figure`: he goes to the loader before a plane
    comes, waves when it leaves with every bag, and goes back to his coffee.
- `FindsView` holds the small things to find, each a `ViewLayer` of its own in `src/game/view/finds`, listed as `finds`
  in the look. Two kinds belong to others: `companion` to `Companions` of the `CrowdView`, `returned` to `RampView`. The goose books the
  road in the `RoadBook` like a vehicle, so nothing has to brake for her.
- `WorksView` shows what `SimWorld.has_work` says was bought. `works` in the look has a list of things for
  every id, in the format of the scenery, with two more keys: `glow` hangs a lamp over the thing for the
  night, `instead_of` names the work whose place it takes (the stages of the dome). A new one rises out of
  the ground when `Airport.books_changed` comes, one of a loaded game is simply there. Its signal `built`
  tells `TerminalView` to take benches and plants away, `CrowdView` to stroll around it and `WeatherView` to
  let it steam. Trees and growth leave its place free from the first day
  (`AirportLook.things_outside`). `tools/shot.gd works=all` shows all of them without buying.
- The desks of an opening that belongs to a wing (`Airport.is_wing`) come with the wing, not with the airport.
- The colours of the house are the global shader value `house`. `painted()` in `surface.gdshaderinc` gives
  them to three colours of the models: the skirts of belts, the cream of rails and machines, the yellow of
  gear. So no model needs a second version. `tools/shot.gd livery=1` shows them without buying.
- `Session` says what is played: the career, the schedule of a date or a visit with a code. The menu sets
  it, `Game` opens and keeps through it. Only the career is written to the career part of the save.
- `ShareCode` is the door for texts of players. Format and every check are in `native/sim/src/share.rs`.
- A save file is JSON, so Godot reads every number back as a float. `convert.rs` makes whole ones whole
  again on the way to the rules; without that a saved blueprint could not be used after a restart.
- `Lookout` says when a clock that runs ahead has to stop. `AirportView.run_ahead` then gives the rules one
  tick at a time and at most 9 ms a frame, so it ends in the very tick in which somebody is needed.
- `WeatherView` knows `snow`, `rain`, `mist` (sheets of fog on the ground) and `sand` (drifting sand and
  hot air). The sheets lie over the apron and never over the pit.
- Bags are the only strong color in the hall. `calm()` in `art/blender/forms.py` takes saturation out of
  everything near the floor and gives it back towards the top of the walls; signs are added after it. The
  floor and the light of the lamps of an airport stay pale for the same reason. The four piers of Meridian
  differ by letter, by the form of the marks on the wall and by their light, not only by color.
- A look can ask for more than its models: `aurora` (northern lights, `AuroraView` and `aurora.gdshaderinc`,
  in land and sky), `frozen` and `blowing` (ice on the water, snow that drifts over the ground), `city`
  (lights of a city on the water), `inlay` (lines in floor pattern 11), `sunrise`, `sunset` and `highest`
  (the way of the sun), weather `drift`, and `steam` (place of the outlet: along, up, aside) of a thing in the
  scenery. Without them everything looks as before.
- `Materials`, `ModelLibrary` and `Prop` are the only places that load models and shaders.
- `DayLight` owns sun, sky and the quality levels. The shadows of the sun have two splits and reach twice
  as far as the camera is away, because it always looks down from a distance. From more than 200 fields
  away contact shadows are off: they would be smaller than a pixel or two.
- `LampView` hangs lamps with light cones over the pit, without wires, which looked like scratches.
  The pools of light are weak enough at night that a bag under a lamp keeps its color. Their light is no light of the engine: the lamps
  hang on a grid, so `pit_light.gdshaderinc` works out what the next one does to a surface. That is
  cheaper and has no limit on their number. `NookLight` tells the same shader where the crew sits at night: the
  islands of `DecorView.nooks()`, at most two.
- A view that looks at the airport every now and then, and not once a frame, asks for a `Turn`. All of them come around
  twice a second, each at another moment, so that no frame has to pay for several.
- People (`src/game/view/people`) mean nothing to the rules, and nobody moves them frame by frame. A `Figure` stands
  or goes straight from one spot to another; when it set out, how far it goes and what it does are four numbers of its
  instance, and `people.gdshaderinc` does the walking, sitting, reading and sweeping by the clock of the crowd.
  `Figures` owns the MultiMeshes and calls whoever arrives (`Wakes`), so a frame costs script only when somebody sets
  out: 0.04 ms in the middle and 0.06 on average at Meridian, how many stand there does not matter.
  - `DeskLine` is the line in front of one desk, from the door to the stairs behind the desks. `HallPeople` are those
    who are early: seats, groups, somebody with a dog. `CrewView` walks around the machine.
  - `FloorBook` knows who is on which field in which quarter of a second. Nobody sets out on a way that crosses
    somebody else's, so no two people are ever in one place. Fields where somebody rests are walls to the others.
- `TroubleView` shows where the trouble of the day is: sign at the gate, smoke, pickets. Fog belongs to
  `DayLight` and `WeatherView`, the football team to `CrowdView`. All of them ask `Incidents` and
  decide nothing. `TroubleText` has the words for the board.
- `RailView` draws the rails of the carts. The shader gets where each cart is (`SimWorld.cart_riders`).
- `KeeperView` draws what moves inside towers: cranes, the board with the number of bags, and the rails and
  carts of express carts. `DuctView` hangs the low ceiling of an airport over the fields of `low`.
- A look with `pier` has one set of walls for every pier of that width, in the order of the list.
- `CupView` puts the medals of the airport into the terminal, `HallBoardView` the departures board. That one
  and the panel on the screen take their words from `FlightStatus`.
- `GateBoardView` hangs a lit board over every gate: the flight that loads there now or next. `JamView` asks
  `SimWorld.jams()` where queues begin and hangs a pin there, one for all that would touch, red for the longest only; the belts turn red in the shader from the
  third value of a line in `belt_travel` (`sim::jam`). Both and `RuleSign` are put together from `SignParts`.
- `CelebrationView` throws paper over a gate whose plane left complete and lights the sky at the goal. It never
  moves the camera. `NightFlow` lets it play (`GoalMoment`) before the first page opens.
- `FlowOverlay` answers one question at a time, heat or late bags. It sets global shader values,
  `overlay.gdshaderinc` turns the world grey and colours the answer. `OverlayLegend` explains it.
- An airport may have a second floor (`"floors": 2`). A cell upstairs is the same cell 1000 rows
  further south; `Floors` is the only class in GDScript that turns cells into places. `DeckView` is
  the deck. `AirportView.show_floor` moves the global shader value `shown_floor`: looking down, the
  machine above is a thin veil (`floors.gdshaderinc`), looking at the deck, the floor below lies in
  the shade. Leaving out pixels costs time, so airports with one floor use shaders without it.
- `SignView` shows the rules. Neighbours with the same rule share one sign, flights that have left
  are not on it. All signs that float over the machine (rules, queues, mishaps) are a `FloatingSign`.
  `SpeakingSigns` is the layer that holds them, `FloatingSigns` gives them their places once a frame: queues first, then mishaps, mistakes and rules. `SignLayout`
  moves one up on the screen until it covers no other, lies under no panel (`Shell.covered`) and is not cut
  by the edge of the picture; what finds no room comes back when the camera is closer. Under the pointer a sign
  says all its flights (`CursorLabel`), and `SignLine` leads from it to its machine.
- `BagView` has three models for each kind: close, `_mid` (outline, straps, wheels; the distance where
  people play) and `_far`.
- `AirportView.look_at_machine` is the first look: `CameraRig.frame` fills the screen with what is
  built, not with the plot. While nothing is built that is the way from the first check-in opening to the gate
  next to it, and on the first day never much more. Of two sides it takes the one that comes closer: a hall
  that runs away from the camera, as at Meridian, is seen from the east.
- Parts are drawn in squares of 32 by 32 tiles, so that what is off screen costs nothing.

## The player's hand

`BuildInput` turns mouse, keys and pad into calls of `BuildTool`. `BuildTool` knows which tool is
held, asks the simulation for a plan (`plan_belts`, `plan_ring`, `plan_machine`, `plan_copy`) and
places it. `BuildView` draws plan, price and refusal. None of the three knows the others' business,
so `BuildTool` is tested without a scene.

In the shell the keys 1 to 7 take a group: its last part comes into the hand and the drawer opens, where 1 to 9 choose another one.
A press on a tile takes the part, a second or a long one opens the drawer. A pad has the wheel: the stick points at a group, the
cross or the shoulders choose the part, and its last place holds the tools. The key of a group pressed again takes
its next part. The setting `part_keys` gives each of the first twenty parts its own key; later ones are actions `part_21` to `part_24` without a
key, which appear among the keys of the settings as soon as such a part is sold (`ToolCase.later_parts`).

`Game` makes airport, picture, build tool and port, then a list of `GameModule`s (`src/game/modules`), and tells each one: `join` when
the ones before it are there, `begin` when all are, `advance` once a frame. A module asks for another one by its name on `Game`
(`game.keeper.store()`), never for its insides.

| Module | Does |
| --- | --- |
| `ShellLink` | joins the interface, owns the `PageDesk` |
| `GuideDesk` | the first lesson and the tips (`Onboarding`), the place that the report spoke of (`Improvement`) |
| `SaveKeeper` | writes the save every 45 s, in the morning, before anything big, when the window closes |
| `PageOpener` | works, pause, the code of an airport, the day that begins again from its `.morning` file |
| `DayDesk` | opens the airport after a question (`OpeningCheck`), runs the clock |
| `NightDesk` | the pages of the evening (`NightFlow`), what comes along from the last airport (`Unpacking`), the way on |
| `BuildDesk` | mouse, keys and pad on the machine (`BuildInput`), and how building sounds |
| `KeyDesk` | the keys that are not about building |
| `ThinkPause` | stops the clock while a rule is open or somebody rings: on the first three days, later by setting. A call ends a run at high speed |
| `AwayPause` | opens the pause when the window is left or the pad in use goes away, unless the settings say no |
| `PadRumble` | short, weak vibration for a part that sits, one that is refused, and a plane that left bags behind |
| `Listeners` | the sound and the achievements: they watch and change nothing |

Every page goes through `PageDesk.open`: the shell steps back while a page lies over it, but not for a `ConfirmDialog`. A page is a
`BoardPage` (a clipboard whose head and foot stay while the sheet scrolls), a `CardsPage` (loose sheets to choose from) or its own
`Page`. It knows nothing of the game: it gets a `Port` or a read model and says what is wanted with a signal. `MainMenu` in
`src/game/menu` does the same for the pages of the main menu, before a copy of the last airport at work (`Career.copy_of_current`),
of which nothing is ever written.

`NightFlow` leads from report to contracts to unlocks. Whether the goal is new is written in the report by the simulation, never read
from the profile: that may have been saved while the report was open. `Improvement` then shows the place
that the tip of the report is about. After the last contract of the last airport `EndingPage` opens, once: a mark beside the hints in
the profile remembers it (`Career.is_ending`). `Onboarding` watches the airport and shows one hint at a time.
`TipHome` knows the airport where each tip belongs; at a later one it never comes.

## Autoloads

Order in `project.godot` matters.

| Name | Job |
| --- | --- |
| `Events` | signals for toasts, settings, input device |
| `Settings` | loads `user://settings.cfg` into `SettingsData`, applies it. The picture is `PictureData`: `GameWindow` applies window, monitor and frame limit, `PictureLevels` resolution, shadows and smoothing (also for the preview in the settings), `DayLight` the rest. `Hardware` chooses the first picture. `PlayData` is how the camera moves and what happens when nobody is there |
| `Platform` | the platform backend: Steam or a local file |
| `Save` | the loaded profile; files are handled by `SaveStore` |
| `Audio` | the door to `src/sound`: `play` a sound by name, `enter` an airport, captions, sounds of buttons |
| `InputHints` | last used device, last mouse position, glyphs |
| `SceneRouter` | scene changes with a fade, toast, dev tools |

## The sound

`FlowSound` only reports: what moved where, what the simulation said, how full the airport is, how close the camera.
`SoundDesk` decides what is heard and hands out cues that are due; it knows no player and no bus, so its rules are tested
with recorded days and without a sound card. It asks `MachineBodies` (what moves), `MachineVoices` (the tones that go with
it), `SignalDesk` (distances, one gong at a time) and `SoundBook`, which reads the rules from `content/sounds.json`.

- `SoundBank` knows the files and their levels from `content/bank`, which the scripts write. It unpacks all short sounds
  once in a thread of its own: starting an ogg costs the main thread 0.6 ms, starting an unpacked one 0.03 ms. Only the
  feast of a won goal stays packed, nine seconds that are heard once.
- `VoicePool` has the players, a group for every rank. `SoundBuses` is the only place that names buses and effects.
- `MusicBox` plays a piece as one `AudioStreamSynchronized`, so its layers cannot drift. `MusicPlan` says which round
  is silent, `MusicLayers` how loud each layer is, `MusicChart` holds bars, chords and masks, and `MusicClock` turns the
  jumping position of the player into a time that never runs backwards. Pieces are read in a thread. `MusicLog` knows
  which tune was heard when, over days and airports. At night `NightPhrases` says which phrase may begin at a bar, and a
  `SoloPlayer` plays it; the same one plays the ending (`MusicBox.perform`).
- `Announcer` is the voice of the hall: one sentence in 90 seconds at most, on a bus of its own. `Audio.announce` rings
  the gong before it and shows the words.
- A new sound: a script in `art/audio`, a rule in `content/sounds.json`, a call `Audio.play(&"name")`. A test fails when
  one of the three is missing.

## Profile and settings

`SaveStore` writes JSON to a temporary file, reads it back, keeps the old file as backup and renames.
A broken file is set aside and the backup used; a file of a newer version is never overwritten.
`SaveMigrations` upgrades old versions step by step. `SaveProfile` is the only place that knows the
keys: airports with day and medals; blueprints; seen hints. Since version 2 there are three careers: the one that is
played lies open, the others wait on the "shelf" in the same shape. Since version 3 every airport has a file of its own, since version 4 blueprints are share codes.

## Platform

`Platform.backend` is a `PlatformBackend`: achievements, rich presence, store page. `PlatformFactory`
picks `SteamBackend` when the GodotSteam extension is loaded and Steam answers, else `NullBackend`,
which keeps achievements and the own scores in a local file. `Feats` listens to the airport that is
played and says which `Achievement` it earned; it asks the rules and decides none. `SteamBoards` does the leaderboards. See [steam-integration.md](steam-integration.md).

## Tools in the game

`DevTools` attaches a script from `tools/` when the game starts with `-- --autoplay`, `--shot`,
`--thumbnails`, `--film`, `--sound-film`, `--sound-cost`, `--bench` or `--moments`. Exports do not contain the
folder.

## Models from scripts

Everything in `assets/models` comes from `art/blender`, run by Blender without a window. Shared: `kit`
(mesh, materials, export), `forms` (rounded shapes, `calm`), `shapes`, `craft`. Machines: `belting`,
`machines`, `vane` (the pointer of signs that look ahead), `gates`, `tower`, `express`, `harbour_lift`, `ducts`; bags: `bags`. Airports, one file each:
`ramp` (vehicles and gear on every apron), `airport` (Puddleton), `alpine`, `costa`, `harbour`, `fogmoor`, `dune`, `aurora`, `meridian`, with `yard` for
the furniture of all halls and `lighthouse` for the coasts. What only stands around has files of its own:
`people` (what they carry and use, children, a dog), `yards` (Dune Gate and Aurora), `finds` (small things to find), `keepsakes` (lost and found, with `paper`), `aurora_hall` (pit) and `aurora_front` (departures hall), `meridian_hall` and `meridian_south` (concourse, taxis).
Only `signers` is not in the game: it writes `out/portraits`, from which `tools/keepsakes.gd` takes the pictures.
