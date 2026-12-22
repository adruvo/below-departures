# Depth: more than one machine that wins

Why every winning layout used to be the same comb, which rules make other machines better, and what
each airport asks. Numbers come from the solver bots (`native/prover`), seed 1, unless noted. The hard
conditions at the end are tests.

## Why the comb won everywhere

The comb is a fan of racks in front of every gate and one main belt with diverters past all of them.
A bot that knows nothing else and a bot that may try everything played the same careers:

| Airport | goal on day | open minutes | bags that day | racks | money left |
|---|---|---|---|---|---|
| Puddleton | 10 to 13 | 33 to 46 | | | |
| Alpine Halt | 10 to 11 | 52 to 64 | 1,774 to 1,884 | 69 to 78 | 11,000 to 15,000 |
| Costa Mirage | 14 | 68 to 71 | 3,900 to 4,270 | 120 to 132 | 28,900 to 29,700 |
| Old Harbour | 14 to 15 | 82 to 86 | 2,270 to 2,280 | 84 to 87 | 19,000 to 22,000 |

Five reasons:

1. **A rack was the cheapest answer to everything.** 18 bags for 140 money and 6 energy. It stores,
   it sorts nothing wrong, and it can stand anywhere.
2. **The gate was known when the bag came down.** So the best place to wait was always at the gate.
3. **Gates had free floor in front of them**, at every airport.
4. **The evening was one short wave.** Costa Mirage wanted 2,220 bags through six gates in 70 seconds.
   No line carries that, only racks that stand at the gate already.
5. **A late bag blocked its gate.** The gate clears one in 8 seconds, and everything on the same belt
   waited behind it. Machines with long lines paid for that, the comb did not.

## Rules that change the answer

Each one is something a player sees on the floor or on the board. None is a hidden penalty.

| Rule | What a player sees | What it does |
|---|---|---|
| Low ceiling | ducts over a marked piece of floor | racks and towers do not fit, belts do |
| Tower | a glazed high rack with a crane: 100 bags on 4 x 4 fields, 5 a second, keeps bags warm | waiting moves away from the gate |
| Lead | a setting of racks and towers: let go so many seconds before the gate opens | long ways become possible |
| Late gates | "?" on the board until the tower calls the gate | racks at the gate are a guess |
| Rule by gate | a diverter that follows the board | one machine for any plan of the day |
| Hatches | connecting bags come out between the gates | the main belt has no single start |
| Express cart | a cart on a rail over everything, 10 bags, 15 fields a second | far corners get close, but in bursts |
| Cold | animals suffer where they stand | racks do not do for animals, towers do |
| Power limit | a gauge: all parts together | heated racks and express belts compete |
| Late bags | a bag that missed its plane runs on to lost and found | one mistake stays one mistake |

The sorter loop runs at 10 fields a second now, twice an express belt. It pushes bags off, so it breaks
instruments. That is its price, and it is on the part card.

## What every airport asks

"Comb", "trunk" and "loop" are the reference machines of the bots. Trunk: towers behind check-in and
one belt a hall past all gates. Loop: towers and one sorter loop below all gates.

| Airport | Ideas that win | What each trades |
|---|---|---|
| Puddleton | comb, single belts | nothing yet: it teaches |
| Alpine Halt | comb with warm waiting | compactness against room to grow |
| Costa Mirage | comb around the low ceiling; loop with towers; trunk with towers | comb: every bag on time, but it needs the corner where the yard is and stops one contract short of the goal. Loop: least energy, dearer. Trunk: simple, slowest |
| Old Harbour | comb; towers upstairs with a trunk; towers upstairs with a loop | comb: gold for punctuality, bronze for floor. Towers: gold for floor, the lift is their bottleneck |
| Fogmoor | loop by gate; trunk by gate | loop: indifferent to gate changes, needs room. Trunk: cheaper, more energy |
| Dune Gate | trunk with carts; loop | trunk: carts cross the hall. Loop: takes hatches directly, less energy |
| Aurora North | trunk with towers; loop with an own way for instruments | trunk: safe for everything, more power. Loop: least power, breaks instruments |
| Meridian | trunk a pier; loop a pier; a mix | trunk: one hall a line, 30 percent more floor. Loop: one ring a pier, two days sooner, dear to start |

**The shape of the floor.** Costa Mirage, Fogmoor, Dune Gate and Aurora North go around a yard that is never
for sale. A machine that spreads everywhere has to fold, one that stores by the hatches does not. At Costa
Mirage this is the first airport where a plain comb gets stuck, at 14 of 15 contracts: near enough that one
new idea, a store by the hatch or a loop, finishes it.

## Measured with the new rules

Careers, seed 1. "Never" means not within the days in brackets.

| Airport | comb | trunk | loop |
|---|---|---|---|
| Costa Mirage | never (21), 14 of 15 | day 18, medals 2 3 0 | day 15, 3 3 2 |
| Old Harbour | day 18, 3 3 2 | day 16, 3 3 0 | day 15, 2 3 0 |
| Fogmoor | never (18), 3 of 15 | day 15, 3 3 2 | day 15, 3 3 3 |
| Dune Gate | never (20), 1 of 17 | day 17, 3 3 2 | day 17, 3 3 3 |
| Aurora North | never (20), 12 of 15 | day 15, 3 3 0 | day 15, 3 3 1 |
| Meridian | never (24), 3 of 17 | day 19, 2 2 2 | day 19, 2 3 3 |

Medals are on time, compact, energy; 3 is gold.

## Hard conditions, kept as tests

- The comb alone does not reach the goal at airports 5 to 8.
- The comb alone does not get gold in all three medals at airports 2 to 4, also not with five days more.
- From airport 3 on, at least two reference machines reach the goal.

Bots prove that a way exists and that another one does not. They do not prove that finding it is fun.
