# Below Departures - game design

One line: build the hidden machine under an airport that gets every suitcase onto the right
plane before the doors close.

Steam only (Windows, Linux, Steam Deck). Single player. Target price 14.99 USD, demo first.

## Why this game

- Automation keeps the best odds of the strategy genres: tag "Automation" about 13.6% of games
  reach 1,000 reviews against 3 to 4% on Steam overall. Store counts on 2026-12-21: shapez 2
  9,525 reviews at 97%, Sandustry 3,929 at 97%, MineMogul 3,589 at 96%, Modulus 891 at 90%.
- Airport interest exists: Airport CEO 4,715, SimAirport 2,693. Nobody made the baggage system
  itself the factory game. Nearest: Airport Baggage Simulator, first person, 122 reviews at 92%.
  Baggage Belt is an idle game, Baggage Bedlam and Carry On are party games.
- Everybody has stood at a carousel and wondered. The theme explains the goal without a tutorial.
- The three second clip: a cutaway airport, planes above, thousands of coloured bags pouring
  through loops below, one goose in a crate going the wrong way.

## Pillars

1. Flow you can read. Any problem is visible as a jam, a gap or a red tag. No hidden numbers.
2. Time is the resource. Every bag has a door that closes. That is what other factory games lack.
3. Growth without teardown pain. Rebuilding is free of penalty, blueprints from the start.
4. Dry humour in the bags, never in the interface.

## Loop

- Minute: watch the flow, find the pinch, change a junction, see it clear.
- Day (4 to 6 min at 1x; pause, 2x, 4x, 8x): the departures board shows today's flights with their
  open and close times. Bags arrive, get read, screened, sorted, stored, loaded.
- Night: report (delivered, missed, slowest path as a heat map), earnings, choose tomorrow's new
  airline contract from three, buy land or machines, plan with time stopped.
- Airport (2 to 4 h): grows through contracts to its target rating, then the next airport opens.
  Each one stays playable.

Length: 8 airports, about 20 h; then endless mode, daily schedule with leaderboard, blueprints
and airport share codes.

## Parts

| Part | Rule |
| --- | --- |
| Belt | carries bags in order; three speeds |
| Curve, merge, splitter | merge has a priority side; splitter alternates or prefers |
| Tag reader | before it a bag is unknown; after it the bag shows its flight colour and symbol |
| Crossing | two belts pass through each other without mixing |
| Diverter | sends bags to the side by one readable rule: flights (one or several), airline, class, kind of bag, status, time left; "everything except" turns a rule round |
| Security scanner | takes time; 6% go to the second look; unscreened bags never load |
| Second look table | slow; clears or opens the bag |
| Early store | lanes that hold a bag until its flight opens; first in, first out per lane |
| Sorter loop | fast tray ring with many exits; full trays go around again |
| Lift | between two floors, both ways; one bag at a time, 1.2 seconds each, gentle |
| Spiral | from the upper floor down, as fast as a belt; fragile bags break |
| Express cart | point to point, few bags, very fast; for tight transfers |
| Chute | one flight at a time; open and close times; assigned by the board or by the player |
| Lost and found | catches what nobody wanted; costs reputation, tells you why the bag came there |

Two of these were added while building. The **crossing** is there because on one floor any second
stream would otherwise need a detour round the whole hall. **Several flights in one rule** and the
**kind of bag** came with it: two gates on one branch are normal, and long bags need their own way
from the second airport on. Dragging a belt out of the side of another one puts a diverter there by
itself, because that is what the player means.

Staff carry a bag away by hand when it stands at a chute that will never load it for 8 seconds. It is
lost and costs its fine, but it does not block the gate for the rest of the day: one wrong rule should
hurt, not end the day.

Bags: cabin case, trolley, duffel, pram (wide), skis (long, no curves at top speed), instrument
(fragile, no drops), pet crate (never waits long, warm belt), diplomatic pouch (not opened),
wet cardboard box (may break), priority tag. Each new kind asks for a new shape of solution, not a
bigger number.

| Bag | What goes wrong | The way around it | Taught at |
| --- | --- | --- | --- |
| skis | one pair slows a curved express belt; they do not fit on trays | a straight way, or a belt of their own | Alpine Halt |
| pet crate | in a cold hall it has enough after 15 seconds of standing, all stops together | waiting over a heated grate | Alpine Halt |
| pram | too wide for a rack: staff lift it out where the rack begins | a diverter for prams before the rack | Costa Mirage |
| instrument | breaks when it drops, off a tray for example | belts and diverters | Old Harbour City |
| diplomatic pouch | needs no screening; a scanner cannot see into it, and the second look opens it: an incident, twelve times the fee | around security, by kind | Old Harbour City |
| wet box | one push of an arm softens it, the second bursts it | fewer arms on its way | Old Harbour City |

The kind has one `nature` in `content/bags.json`, the rules are in `native/sim/src/flow`. A bag that
was harmed goes on to its plane, rattling, and counts as lost there; the words for it appear where it
happened. The first bag of a kind on the first day it can go wrong stops for one sentence of advice.

Disturbances announced ahead on the board: fog delays (flights stay open longer, stores fill),
gate change, early school holidays, a broken belt motor, a strike at the desks, a football team.

## Airports

| # | Place | New idea |
| --- | --- | --- |
| 1 | Puddleton Regional | belts, reader, diverter, chutes |
| 2 | Alpine Halt | long bags, security |
| 3 | Costa Mirage | holiday peaks, early store |
| 4 | Old Harbour City | tight odd-shaped basement, two floors |
| 5 | Fogmoor International | delays and gate changes, loops |
| 6 | Dune Gate Hub | transfers with short connections, express carts |
| 7 | Aurora North | pets, fragile, cold; power limit |
| 8 | Meridian Intercontinental | everything, 40,000 bags a day |

## Progress and rewards

Each airport is a floor of parcels. The first one belongs to the player, others are bought. Every
delivered bag pays a small fee, every lost one costs a fine, contracts pay a reward when their target
is met. Parts cost money once; removing one gives all of it back (pillar 3).

Contracts give money and stamps. Stamps unlock parts in an order the player picks from three.
Efficiency medals per airport (on time share, bags per tile, energy). No upgrade is only
"+10% speed".

An airline that misses its target three days running takes its flights away and may ask again later;
the last one always stays. Without this rule an airport that signed too much fell to no money at all
and could not get up again: the solver bot found that trap.

### Money and pacing, measured with the solver bot

`cargo run --release -p prover --example career -- puddleton 1 16` prints every day. The bot signs a
contract only when the plan for tomorrow can carry it.

| Airport | Days to the goal | Open hours at 1x | Most bags below at once | On time on the last day |
| --- | --- | --- | --- | --- |
| Puddleton, seeds 1 to 5 | 10 to 11 | 30 to 36 min | 246 to 454 | 99.2 to 100% |
| Alpine Halt, seeds 1 to 5 | 8 to 11 | 33 to 48 min | 189 to 215 | 94.6 to 99.3% |
| Costa Mirage, seeds 1 to 5 | 12 | 51 to 57 min | 920 to 1184 | 100% |
| Old Harbour City, seeds 1 to 5 | 10 to 11 | 41 to 46 min | 312 to 347 | 98 to 99.8% |

The crowd comes from waiting, not from more traffic: late flights check in 60 to 100 seconds before
their gate opens. The sorter loop takes 6.7 bags a second, so the two lower halls together stay below
that. A rack costs 140, because a good hall needs forty of them.

Costa Mirage pays 1 a bag where Puddleton pays 2, because it has three times as many. Until day 6 the
bot spends nearly all it earns on racks; after that the money piles up (36,000 on the last day). One
evening wave checks in at every gate from 180 to 320 seconds and leaves after 326: whoever has too
few racks sees the queue go back up the hatches. Racks one behind the other work as one long rack.

Old Harbour City is small on purpose: 44 by 25 fields, of which the player owns two thirds, and a deck
above half of them. Two of three check-in halls are upstairs, all gates downstairs. Every bag is
screened, instruments must not take the slide, pouches must not see the scanner, wet boxes stand only
one push. Its flights stay at 60 to 320 bags: the puzzle is the way, not the crowd.

## Onboarding

First airport starts with a running, slightly wrong system: two flights, one bag stream, one missing
diverter. The player watches for 15 seconds as the first yellow bags ride past their gate, then time
stops by itself: take a diverter, put it down, give it the yellow circle, run. (The first plan was
"playing in two inputs". Four are needed, because the rule of a diverter is the heart of the game and
must be chosen once by hand.)
Hints are one sentence at the place where they matter. Undo and redo everywhere.

## Look and sound

- Isometric-like perspective cutaway: the bright terminal and apron on top, the machine below in
  warm industrial light. Clean, slightly toy-like industrial design with real bevels and
  materials: rubber, painted steel, brushed metal. Signage in the spirit of airport wayfinding:
  strong yellow, black, white, one symbol per flight.
- Bags are the colour. Shapes differ so that a kind is readable from far. A bag has the coat its
  owner bought; the flight is a broad strap or tag with colour and symbol, put on by the reader.
  Painting the whole bag in the colour of its flight was tried: all bags looked like one product.
- Sound is mixed from the flow itself: rollers, thuds, scanner beeps rising with load; airport
  chimes mark openings and closings. Quiet lounge music.
- Zoomed out, the machine must look beautiful as a pattern. That picture sells the game.

## Accessibility

Flights have colour, symbol and two-letter code. UI scale, reduced motion, rebinding, pause and
plan at any time, no reflex input, full controller play with a radial build menu.

## Performance budget

60,000 bags and 20,000 parts moving: simulation step under 4 ms at 20 steps per second on a
Ryzen 5800X, frame under 8 ms on an RTX 3070 Ti at 1440p; 60 fps with 10,000 bags on Steam Deck.

## Demo

Puddleton complete and the first day of Alpine Halt. The save carries over. The open hours of
Puddleton take about 35 minutes at 1x when the solver bot plays; the time a person spends building at
night comes on top and has not been measured with people yet, so the 90 minutes planned here are a
guess.
