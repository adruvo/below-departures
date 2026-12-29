# Depth: every airport is another machine

The first review said it plainly: towers behind the halls and one shared loop won every airport from the
third on, so the player stops learning after five hours. This page says what each airport asks now, which
rules make it ask that, and which tests keep it so. Numbers come from the solver bots (`native/prover`),
seed 1, unless noted.

## Principles

1. **The floor asks, not a penalty.** Something real is in the way and everybody sees it on the first
   evening: a road, a low ceiling, a harbour wall, one fuse. No machine is made worse in secret.
2. **An old layout breaks where one can see it break.** Bags pile up in front of the tunnel, the hall goes
   dark, the ring is full. The report names that very place.
3. **A won day is generous.** The right machine wins with room to spare. Where a machine must not win, it is
   the floor that stops it, not a target that is one bag too high.

## What the machine is

Six sentences, all different. "Home" is the idea a player finds there first.

| Airport | Here the machine is ... | What asks for it |
| --- | --- | --- |
| Costa Mirage | ... a stomach: it takes the whole evening in within minutes and digests it for hours | 2,000 bags in one wave; ducts keep racks away from half of the gates |
| Old Harbour City | ... a pair of careful hands on two floors: what waits, waits where it is dry | halls upstairs, gates downstairs, and from the fourth evening on water on the lower floor, where racks and towers stand still; wet cardboard, glass, sealed pouches |
| Fogmoor International | ... a carousel: nothing waits, everything goes round until its gate has a name | gates are called late; no rack and no tower for sale here |
| Dune Gate Hub | ... a ferry: small islands, and carts between them | four roads for tractors cut the hall, no belt crosses them; bags from the wall in between |
| Aurora North | ... one fuse: what runs when is the puzzle | a fuse of 800 units on the first evening and 1,000 on the last, two hours of the fourth and one and a half of the seventh with three fifths of it; what runs draws, what stands does not; bars that shut when the wires are warm |
| Meridian Intercontinental | ... a parcel office: what flies together travels together | doors half as long as a belt needs for the bags of their flight, a box machine that packs twelve of one flight, a road through the middle |

Puddleton and Alpine Halt come before that. They teach belts, signs, racks and special bags, and a comb of
racks in front of the gates wins both. That stays so with their calendars (`content/evenings`). Fourteen days, seeds 1 and 2, either
person at the crossroads, measured with the example `calendars`:

| Calendar | Bags on the day of the finale | Comb | Trunk | Loop | Hold | Isles | Loft | Shifts | Carts |
| --- | --- | --- | --- | --- | --- | --- | --- | --- | --- |
| Puddleton, 8 of 14 contracts | 1,156 (load 1,160) | **day 8** | 3 of 8 | 5 of 8 | 4 of 8 | 3 of 8 |  |
| Alpine Halt, 10 of 11 contracts | 1,798 (load 1,735) | **day 7** | 7 of 10 | 0 of 10 | 5 to 6 of 10 | 7 of 10 |  |
| Costa Mirage, 15 of 15 contracts | 3,150 (load 3,150) | later than day 10, finale 74 to 77% | **day 9** | **day 10 or 12**, 95 to 100% |  |  |  |
| Old Harbour, 12 of 15 contracts | 1,820 to 2,020 (load 1,950) | day 11 or later, finale 61 to 76% | **day 8 or 9** | not in 14 days |  |  | **day 8**, 87 to 91% |
| Fogmoor, 15 of 15 contracts | 1,830 to 1,870 (load 1,800) | not in 14 days | not in 14 days | **day 8**, 98% | **day 8**, 98 to 99% |  |  |
| Aurora North, 15 of 17 contracts | 2,060 (load 2,100) | 11 to 14 of 15 on day 10, six seeds | late in half of six careers, day 9, 9 and 10, with blackouts; the others 12 to 13 of 15 on day 10 | 0 of 15 | 0 of 15 | 0 of 15 |  | **day 8**, 85 to 94% | **day 8**, 94% |

At Dune Gate the Carts belong into that table as well: with 15 of 16 contracts and 2,440 bags on the day of the finale (load 2,500) the **Carts win on day 8 or 9** (99% at the
finale), the **Isles on day 8 to 10** (92%), and Comb, Trunk, Loop and Hold please nobody in 14 days: not one of their belts gets across a road.

The bot also furnishes the hall upstairs: every night it tries each piece in front of each hall and keeps what helps (`prover::hall`).
All of it with half the reward from the fourth good day on, and on every day below 80 percent.

That bot makes no mistakes. An average player does (`prover::clumsy`: one plan an evening, half of the first ones miss a contract or two; what went
worst is mended first, and the warnings of the board are heard on a good evening). Not everybody has the same hand: a third of them is careful, a third
in a hurry. Six careers: **Puddleton is won on day 8, 10, 8, 7, 8, 10, Alpine Halt on day 8, 8, 8, 8, 9, 8, Costa Mirage on day 9, 8, 9, 9, 10, 9, Old Harbour on
day 9, 9, 8, 8, 9, 8, Fogmoor on day 8, 8, 8, 9, 8, 9, Dune Gate on day 8 six times, Aurora North on day 9, 8, 9, 9, 9, 8.** Day 8 is the evening of the finale, the first one on which they can be won, and whoever takes longer has missed somebody: at Costa Mirage
everybody who ever wrote has to be pleased once, and the night prams rarely are at the first try. Kids Club and
Surf Camp, who are too many at once for a loop, come back with fewer bags after they left.

**How new the winner is.** The machine that wins an airport is laid over the next one in the place where most of it fits, and the parts that do not
stand there already are counted (`cargo run --release -p prover --example novelty`, seed 1, against the winner before that comes closest).

| Airport | Wins | Loses | Parts of the winner that are new |
| --- | --- | --- | --- |
| Puddleton | Comb | Trunk, Loop, Hold, Isles | all, it is the first |
| Alpine Halt | Comb | Trunk, Loop, Hold, Isles | 89% |
| Costa Mirage | Trunk, Loop | Comb | Trunk 88%, Loop 90% (68 and 86% against the trunk of Alpine Halt, which did not win) |
| Old Harbour | Trunk, Loft | Comb, Loop | Trunk 74% against the trunk of Costa Mirage, Loft 91% |
| Fogmoor | Loop, Hold | Comb, Trunk | Loop 93%, Hold 88% against the trunk of Old Harbour |
| Dune Gate | Carts, Isles | Comb, Trunk, Loop, Hold | Carts 88% against the hold of Fogmoor, Isles 65% against its loop: an island is a small loop, the carts between them are new |
| Aurora North | Shifts, Carts | Comb, Loop, Hold, Isles; a trunk without bars is late | Shifts 99% against both winners of Dune Gate, Carts 52% against its carts (84 and 79% against the hold of Fogmoor) |

**Dune Gate has two questions of its own.** *How do people come home?* Four of the sixteen contracts bring bags from the hatches to a carousel at the far end of the hall, fifteen are the goal, so
nobody gets there without a way back. *Which road may be dug up?* Played with four finished machines at 100 and 130 percent of the bags, closing the west road in the morning
saved up to 42 bags more in two cases, closing the east road at noon up to 375 more in six (`native/prover/tests/parts/roads.rs`). The city pays for the first answer, so it is not a free one.

**Carts win twice in a row, for different reasons.** At Dune Gate they cross a road that may be dug up, and nothing else gets people home. At Aurora North there is no road and nobody
to bring home: they win since they hardly draw power, while every belt they replace would run all day on a small fuse. Half of the machine stands elsewhere (other halls, other gates, towers that stay
warm), and half is the same, more than with any other winner. Whoever wants something else has the trunk with bars, of which one part in six is known.

**What stayed out of Dune Gate: the tidal belt**, one belt that runs west in the morning and east at noon. It needs a floor that is too narrow for two belts, and there is none: the way home crosses the
roads, only carts do that, a cart reaches 4 to 100 fields and turns round by itself, and not a third of the floor is used. A second line was always as good and cheaper to understand.

**Old Harbour is a puzzle of two floors.** Until 2026-12-28 the comb of the first two airports won there on day 8, for the third time in a row. Now the harbour comes in on
the fourth evening and stays: racks and towers in the water stand still, and a comb has its racks exactly there, below the gates. What is left of it on dry ground
carries 61 to 76 percent of the finale. The trunk puts its towers on the dry platform in front of hall 3 and upstairs behind the desks, the loft moves all racks upstairs and gives every gate a
way down of its own. No price and no reward was changed for it.

**Fogmoor is a puzzle of when.** There is no rack for sale, the tower names a gate nine seconds before it opens, and on the last evening five. Everybody comes early then,
to be safe: Night Heath checks in up to 86 seconds before its gate opens and Last Lamp 104, both in hall 3, in which Will o Wisp is waiting already. No floor plan the bot
knows carries that alone. The hold gets 11 of its 12 contracts and the loop 10; with a signpost that takes one flight to the next hall both carry 98 percent. All fifteen contracts that have
ever written count for the goal, so a miss on the last evening costs one more. That is what an average player learns there: the report names the hall, and the answer is upstairs.
With the radar or a seventh gate a trunk gets there in the end, on day 13 or 14, because every repeated goal day brings one contract more. Its goal day stays at 80 to 84 percent.

**Aurora North is a puzzle of time on one wire.** Every plan of an average player needs 104 to 175 percent of the fuse at its busiest moment from the second evening on (before, 11 to 19 percent). Two
machines answer it. Shifts is a trunk with three bars across its long belts that watch the fuse: bags stand while the wires cool, and the fuse blows once in eight evenings. Carts have so little
that runs that they stay near the line, and the hours without power find them with empty belts. The same trunk without bars goes dark on the evening of the cable, up to four times when the fast belts are frozen, and
each time for longer, 25, 50 and 75 seconds: those evenings bring 30 to 64 percent of the bags. **It is not shut out:** with three of six deals, those without the frozen belts among them, it still reaches the goal on day 9 or 10, late and
with blackouts. Whatever stopped it there stopped the average player as well, so it stands neither with the winners nor with the losers. What the game says about the bars is heard: all six average players had some on their
third or fourth evening, after the letter that brings them or the report of a dark one.

The forty dogs were the evening nobody survived: 0 percent, because they came down through the same opening as two other flights, stood in the
queue before the scanner on cold belts, and with 16 duffels needed four warm stores where three stood. Now they come when that opening is free, there
are as many of them and fewer duffels, and they sleep for 45 seconds instead of 35. Two of three plain machines still miss that wish; more than half of the average
players keep it at the first or second try (`native/prover/tests/campaign`), the others get 75 to 85 percent.

There are no towers and no carts for sale at either, so trunk and isles are what their friends make of it with belts alone.

## Rules that change the answer

| Rule | What a player sees | What it does |
| --- | --- | --- |
| Road for tractors | asphalt with kerbs and tractors on it, sunk into the floor | nothing stands on it and no belt or loop crosses it; a cart flies over |
| Fuse | a gauge with a groove, then a dark hall with red lamps | everything that runs draws; above the limit the wires heat, after 6 seconds the lights are out for 8 |
| Water on the floor | a shallow, moving sheet of water from an evening on, with dry stone in front of one hall | racks and towers do not stand in it, and those that do stand still; belts have feet |
| Low ceiling | ducts over a marked piece of floor | racks, towers and carts do not fit, belts do |
| Not for sale here | the part is missing in the build bar, and the night card of the airport says so | Fogmoor has no racks, Costa Mirage no carts, Dune Gate and Aurora North have their own sets |
| Tower | a glazed high rack with a crane: 100 bags on 4 x 4 fields | waiting moves away from the gate |
| Lead | a setting of racks and towers: let go so many seconds before the gate opens | long ways become possible |
| Late gates | "?" on the board until the tower calls the gate | racks at the gate are a guess |
| Rule by gate | a diverter that follows the board | one machine for any plan of the day |
| Hatches | connecting bags come out between the gates | the main belt has no single start |
| Trays | "31 of 64 trays taken" in the panel of a loop | a ring is a store too, and it can be full |
| Express cart | a cart on a rail over everything, 10 bags, 15 fields a second, from 4 to 100 fields far | far corners get close, but in bursts |
| Cold | animals suffer where they stand | racks do not do for animals, towers do |
| Late bags | a bag that missed its plane runs on to lost and found | one mistake stays one mistake |

## The reference machines

| Name | What it is |
| --- | --- |
| Comb | a fan of racks in front of every gate, one main belt a hall with diverters past all of them |
| Trunk | towers behind check-in, one belt a hall past all gates |
| Loop | towers behind check-in, one sorter loop below all gates |
| Hold | no store at all: the loop folds up below the gates and early bags ride on it |
| Carts | towers behind check-in, sorted there, a cart to every part of the hall, short belts to the gates |
| Isles | the same with a small loop in every part |
| Shifts | a trunk with bars across its long belts that shut while the fuse is warm |
| Loft | racks on the upper floor, a stack above every gate that fills one rack after the other, a way down behind each, and a counter for late bags in front of every gate |
| Hours | towers let one flight after the other out, a box machine behind each packs it, and one belt a hall brings the boxes past all gates |
| Doors | everything runs loose to its gate and is packed there; the boxes wait in front of the door |
| Mix | a machine for each pier of Meridian, in two versions, from the time before its boxes |

A bot that may only build one of them plays a whole career with the money, stamps and offers of a player.

## Who wins where

| Airport | reaches the goal | does not |
| --- | --- | --- |
| Costa Mirage | Trunk, Loop | Comb |
| Old Harbour City | Trunk, Loft | Comb, Loop |
| Fogmoor International | Loop, Hold | Comb, Trunk |
| Dune Gate Hub | Carts, Isles | Comb, Trunk, Loop, Hold |
| Aurora North | Shifts, Carts (a trunk without bars gets there late) | Comb, Loop, Hold, Isles |
| Meridian Intercontinental | Doors, Hours | Comb, Trunk, Loop, Hold, Isles, Shifts, Carts |

Seed 1. The day of the goal, or how many contracts it got to before the days in brackets were over.

| Airport | Comb | Trunk | Loop | Hold | Carts | Isles | Mix |
| --- | --- | --- | --- | --- | --- | --- | --- |
| Costa Mirage (14) | 74% at the finale | **day 9**, 94% | **day 12**, 95% |  |  |  |  |
| Old Harbour City (14) | 61% at the finale | **day 8**, 94% | not in 14 days |  |  |  |  |
| Fogmoor International (14) | not in 14 days | not in 14 days, 82% | **day 8**, 98% | **day 8**, 99% |  |  |  |
| Dune Gate Hub (14) | 0 of 15 | 0 of 15 | 0 of 15 | 0 of 15 | **day 8**, 99% | **day 8**, 92% |  |
| Aurora North (10; Shifts **day 8**) | 13 of 15 | 13 of 15 | 0 of 15 | 0 of 15 | **day 8** | 0 of 15 |  |
| Meridian Intercontinental (14; Doors **day 9**, 98%, Hours **day 10**, 73%) | 1 of 17 | 3 of 17 | 1 of 17 | 1 of 17 | 3 of 17 | 3 of 17 |  |

All of them have a calendar, so the idea plays the evenings of a player. It has lost when it does not reach the goal within ten
days and the crowd of the finale was too much for it at the first try (less than 80 percent of the bags). At Old Harbour the loft wins as well, on day 8.

**Why each one loses.** The comb: at Costa Mirage the crowd of the finale, which checks in long before the gates open, at Old Harbour City the water below the gates, at Fogmoor there is no rack, at Dune Gate the
road, at Aurora North twenty heated racks are the whole fuse. The trunk: at Fogmoor no store that waits for a
name, at Dune Gate the road. The loop: at Old Harbour City trays tip instruments and wet boxes; at Dune Gate the road; at Aurora North a ring draws power for every
tray that moves. At Meridian a door stands open for 20 to 25 seconds and 200 to 260 bags want in: one by one
no belt is quick enough, whatever feeds it.

## A layout copied from the airport before

`native/prover/src/copy.rs` lays the machine that won one airport into the next one: every way in which a
gate can meet a gate is tried, signs point to the new gates, and each hall is joined to the machine with a
reader and belts as a player would do it. The best of all of them on the first days fulfils this
much, every machine that wins in turn:

| From, machine | To | Contracts it fulfils | What stops it |
| --- | --- | --- | --- |
| Costa Mirage, Trunk | Old Harbour City | 0 of 12 | a gate no belt reaches |
| Costa Mirage, Loop | Old Harbour City | 0 of 12 | a belt that ends in front of nothing |
| Old Harbour City, Loft | Fogmoor International | 2 of 15 | a gate no belt reaches |
| Old Harbour City, Trunk | Fogmoor International | 1 of 15 | a gate no belt reaches |
| Fogmoor International, Loop | Dune Gate Hub | 0 of 15 | a hall no belt leaves |
| Fogmoor International, Hold | Dune Gate Hub | 0 of 15 | a hall no belt leaves |
| Dune Gate Hub, Carts | Aurora North | 4 of 15 | a gate no belt reaches |
| Dune Gate Hub, Isles | Aurora North | 0 of 15 | a belt that ends in front of nothing |
| Aurora North, Shifts | Meridian Intercontinental | 0 of 16 | a hall no belt leaves |
| Aurora North, Carts | Meridian Intercontinental | 0 of 16 | a hall no belt leaves |

As a control the same machine is copied into its own airport: from Dune Gate on it wins everything there. With a calendar the last
day has fewer contracts than the goal, so a machine is good enough with two of three of them: the loop of Costa Mirage fulfils 11, the
trunk of Old Harbour 10, the loop and the hold of Fogmoor 12. The loft is copied badly (6), its way over two floors is more than the copying hand understands, so its
row says less than the others.

## Upstairs, and what stayed out

One piece in front of one hall on an evening of the calendar at Fogmoor, seed 1, everything else unchanged. The tests are in
`native/prover/tests/parts/upstairs.rs`; `cargo run --release -p prover --example upstairs_answers -- fogmoor hold 1` prints every night.

| Piece | Evening and machine | Bags | Contracts |
| --- | --- | --- | --- |
| Tea stall | A cup of tea first, trunk, hall 1: the best piece that night | +14 | +1 |
| | The thickest fog, hold, hall 3: the last third runs into the closing door | -26 | -2 |
| Rope queue | The clocks go back, loop, hall 1: the best piece that night | +22 | 0 |
| | The thickest fog, hold, hall 2: three planes, and two bags a second are too few | -336 | -3 |
| Signpost | The thickest fog, hold, Will o Wisp to the next hall | +89 | +1 |
| | The thickest fog, loop, Last Lamp to the next hall | +129 | +1 |
| | The thickest fog, hold, Ministry West to the next hall | -143 | -3 |

| Goodbye corner | Aurora North, long goodbyes, Shifts, hall 3 for Steam Vents: the best piece that night | +86 | +2 |
| | the same evening, for the Ice Core Camp: its gate closes before the last kiss | -218 | -2 |

The signpost is by far the strongest. Tea and rope are small help on small evenings, and in a full hall they are a trap.

The goodbye corner is made for the evening with one plane too many at once: of eleven flights of that evening three gain by it and eight lose.
Its tests are in `north.rs` beside the others.

The plan had ten pieces. Six were not built, and so not measured; each would need its own proof first:

- **Bag drop** (a third comes sooner) and **second counter** (all in half the time) make the wave earlier or higher. At Fogmoor the early
  and high wave is the problem, so they could only ever be the mistake.
- **Photo wall** (flights of one hall one after the other) does nearly what the hours of the flights do already.
- **Fast lane** needs bags with priority. Only the royal visit has any.
- **Play corner** and **weighing scale** are for prams and long bags. Neither flies from Fogmoor or Aurora North.

## What the newer parts are good for, and when not

Every one of them has to be the best answer in at least three situations of real days and a mistake in at least three. The hall is that
of the recorded career on that night, built by somebody who saved money: belts one class slower, or a machine less. Then one
single change is allowed. `examples/small_answers.rs` tries every place where a belt can reach another one, with a splitter, a sign for
each flight and the new sign. The tests are in `native/prover/tests/parts`, bags that got to their planes:

| Part | Night | Nothing changed | Best old answer | With it |
| --- | --- | --- | --- | --- |
| When full ahead | Old Harbour 8, a scanner less: one flight gives way | 1,027 | 1,030 | **1,044** |
| | Old Harbour 10, slower belts: a trunk gives way in front of the gates | 1,274 | 1,275 | **1,282** |
| | Costa Mirage 13, slower belts: two trunks help each other | 3,103 | 3,103 | **3,110** |
| | Dune Gate 15, slower belts: too much for the trunk all day | 1,562 | **2,428**, a flight with its own belt | 2,033 |
| | Dune Gate 8, slower belts: two equal ways | 1,108 | **1,279**, a splitter | 1,108 |
| | Aurora North 6, slow belts: a second way round, which only takes some when it always takes some | 798 | **812**, a splitter | 798 or less |
| Bar that watches the fuse | Aurora North, the evening of the cable, trunk: three bars | 454, dark four times | - | **952**, never dark |
| | Aurora North, long goodbyes: the same three | 608, dark twice | - | **1,280**, never dark |
| | Aurora North, the green sky: the same three | 1,272, dark twice | - | **1,746**, never dark |
| | Aurora North, the evening of the cable: shut from 40 percent on already | **952** | - | 892 |
| | Aurora North, long goodbyes: shut from 40 percent on, it holds back the right ones | 1,280 | - | **1,445** |
| | Aurora North, the dog race, and the last evening: there is nearly enough power | 656 and **2,003** | - | **660** and 2,002 for 360 dollars more |
| Hold bar | Aurora North 4: a trunk that stands until noon, two halls that wait for their gates | 117 power, silver | - | **100, gold**, the same 620 bags |
| | Aurora North 5, express belts: the house has too little power for them, one bar lets ten go at once | 245 | - | **790**, all |
| | Aurora North 14: a bar for one gate on the belt of all | **2,460** | - | 1,927 |
| | Aurora North 7: a bar that opens at noon | **1,100** | - | 240 |
| | Aurora North 6: tied to a belt that is always busy | **930** | - | 370 |
| Rebooking counter, in dollars of profit | Old Harbour 10, belts one class slower: 65 bags get another plane | 3,286 | - | **3,410** |
| | Old Harbour 8, slow belts: everybody is late already, and the new tags take their room | **1,744** | - | 1,368 |
| | Old Harbour 7, the same | **1,638** | - | 1,453 |
| Foil wrapper | Old Harbour 13, a loop, the wrapper in a lane of its own | 1,635 | - | **1,670** and 177 dollars more |
| | the same evening, the wrapper on the belt of all | **1,635** | - | a third fewer |
| Box machine | Meridian 2, one behind each hall or at each gate | 412, 0 contracts | - | **900 of 900, 3** |
| | Meridian 4, the same | 1,030, 0 | - | **2,154 of 2,190, 5** |
| | Meridian 6, the same | 1,416, 0 | - | **3,388 of 3,400** |
| | Meridian 8, the same | 1,909, 0 | - | **4,276 of 4,300** |
| | Meridian 3, one more on a belt that many flights share | **1,590, 3, $3,540** | - | 216, 0, -$2,532 |
| | Meridian 4, the same | **2,154, 4, $4,520** | - | 698, 1, -$1,726 |
| | Meridian 5, the same | **2,898, 5, $6,454** | - | 1,578, 3, $864 |
| Order of a tower, machines that fulfil the wish | Costa Mirage 5, boxes of the wedding last | 0 of 8 | 0 | **8**, boxes last; 0 with boxes first |
| | Dune Gate 7, cabin cases of the lantern last | 0 of 12 | 0 | **12**, cabin cases last; 0 with them first |
| | Dune Gate 8, boxes of the bazaar first | 0 of 12 | 0 | **12**, boxes first; 0 with boxes last |

Of the sign over 46 such halls: it was the best single sign in 6, an old one in 14, and in the others neither helped more. It saves the bags of a
peak. A way that is too narrow all day needs a second one that is used from the start.

`examples/bar_answers.rs` puts a bar on every few fields with everything it can wait for. Of some 22,000 bars at Aurora North and Meridian
half lost bags, a fifth saved power, and one in fourteen brought more bags, nearly all of them in halls that draw more than the
house has. In a hall that works it saves 2 to 5 percent each, and no bar ever beat the machine built for the day. That was before
the calendar of Aurora North and before bars could watch the fuse: on its evenings with little power three of them double the day, see above.

Barred belts are no cheap racks. A comb at Aurora North whose racks were replaced by belts with a bar for the gate missed the goal on both seeds
like the one with racks. It was the better comb on 11 of 20 nights, for 20 to 35 percent less power, but on 12 of 20 when all those
bars stood open: the bot hangs up more racks than such an evening needs, and the bar has no part in it.

The rebooking counter is for the few who miss a plane, never for a hall that is too slow: a bag with a new tag needs the way to all gates
a second time. As a part of the floor it was worth too little to learn, so it is a building work now and the readers do the rest.
`examples/desk_answers.rs` plays evenings with and without it: machines without a way back past a reader notice nothing.

The foil wrapper gives a machine back to an airport: trays tip instruments, so a loop breaks every one of them. A sign for
instruments, a side lane and the wrapper save them all. It takes two seconds for each, some 25 a minute, and a third kind of place is
as bad as none: before the scanner, where foil sends the bag to the second look. The best machine of Old Harbour has no trays and does
not need it. Meridian sold it as well until its boxes came: no machine that wins there tips anything, so it brought no decision and went.

The box machine is what a short door asks for. It closes its box when twelve bags of one flight
are in it, when a bag of another flight stands before it, or six seconds after the last one, and that box takes the room of one bag on
the belt and in the door. Where flights arrive mixed it closes one nearly empty box after the other, and everybody behind it stands: the same part that wins the evening behind a tower loses it on a belt of many flights. The numbers
in the table are of `native/prover/tests/parts/boxes.rs`.

"When full ahead" is an extra choice in the sign and stays one. Its gains are small, so no letter and no lesson announces it.

One part was tried with rough rules and left out:

- **A belt that changes its direction** (tidal). Of all belts that run side by side in opposite directions, on eleven evenings from Costa
  Mirage to Meridian, six fields were never busy at the same time. They are worth 240 dollars together. It needs
  flights that bring bags home before it has work.

A **container station** was left out as well at first. With the way from the door into the hold four times as short the trunk at Meridian
and the comb at Aurora North still missed the goal, and a wish for bags that travel together was fulfilled without it: as long as a door
stands open for minutes, a box is only a belt with more steps. The doors of Meridian changed that. They are open for half the time a belt
needs, the station became the box machine, and now it decides every evening there.

The order was thought of for racks as well, by weight, and with kinds that take turns. In a rack nobody gets past, no airline asks for weight,
and taking turns fulfilled the wish for pairs on none of 72 machines, so none of these was built. An order never saves a bag: on an evening
without such a wish it is of no use.

## Hard conditions, kept as tests

In `native/prover/tests/campaign/ideas.rs`:

- The table above, for every airport and two seeds (Meridian one).
- The loop, the trunk and the comb alone each miss the goal at three or more of the airports 4 to 8.
- No machine wins more than half of the airports 3 to 8, and each airport has at least two that win.
- A layout copied from the airport before never reaches the goal.
- No building work brings an old machine back: given away on the first night, none of the works that exclude
  each other lets the comb, the trunk or the loop win where it lost. The first run of this test found three that
  did (a radar of 12 seconds at Fogmoor, one of 15 and padded trays at Meridian).
- Every medal is in reach of a machine that wins, and none of them takes all three in gold.

In `contracts.rs`: every contract can be won, with whatever machine and whichever of the works that exclude
each other. In `confused.rs`: when a winning machine is broken in one of 26 usual ways, the report names the
real break.

Bots prove that a way exists and that another one does not. They do not prove that finding it is fun.
