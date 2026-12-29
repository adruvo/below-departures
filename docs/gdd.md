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
- Day (4 to 6 min at 1x; pause, 2x, 4x, 8x, 16x): the departures board shows today's flights with their
  open and close times. Bags arrive, get read, screened, sorted, stored, loaded.
- Night: report (delivered, missed, slowest path as a heat map), earnings, choose tomorrow's new
  airline contract from three, buy land or machines, plan with time stopped.
- Airport (2 to 4 h): grows through contracts to its target rating, then the next two airports open, so that whoever is stuck at one can go to the other.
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
| Diverter | sends bags to the side by one readable rule: flights (one or several), airline, class, kind of bag, status, time left; "everything except" turns a rule round; from Costa Mirage on also "only when the way ahead is full" |
| Security scanner | takes time; 6% go to the second look; unscreened bags never load |
| Second look table | slow; clears or opens the bag |
| Hold bar | lies across a belt and lets nobody pass until 2 to 40 bags wait (or the first one for half a minute), an hour comes, a gate takes bags, or a field elsewhere is free; belts behind it stand and draw no power |
| Foil wrapper | wraps instruments and wet boxes, two seconds each; they survive trays, carts, spirals and any number of pushes. Everybody else rides through. A scanner sends what is wrapped to the second look, so scan first |
| Early store | a rack of three lanes that holds bags until their flight opens; first in, first out per lane |
| Tower | a high rack with a crane, 100 bags on 4 x 4 fields; gives any bag back, keeps it warm; not under a low ceiling |
| Big scanner | screens a moving belt, four bags a second; dear and long |
| Sorter loop | fast tray ring with many exits; full trays go around again |
| Lift | between two floors, both ways; one bag at a time, 1.2 seconds each, gentle |
| Goods lift | carries four at a time, one for each airport with two floors |
| Spiral | from the upper floor down, as fast as a belt; fragile bags break |
| Express cart | two stations and a rail over everything; ten bags, 15 fields a second; for tight transfers |
| Chute | one flight at a time; open and close times; assigned by the board or by the player |
| Lost and found | catches what nobody wanted; costs reputation, tells you why the bag came there |

Two of these were added while building. The **crossing** is there because on one floor any second
stream would otherwise need a detour round the whole hall. **Several flights in one rule** and the
**kind of bag** came with it: two gates on one branch are normal, and long bags need their own way
from the second airport on. Dragging a belt out of the side of another one, or straight on from a bend, puts a
diverter there by itself, and out of a loop an exit, because that is what the player means.

A drag is laid as it was drawn: only a tremble of one field is smoothed. Who begins where the last belt ended draws the same belt on. A
part that was not turned by hand looks to the belt it touches.

**When the way ahead is full** is a switch on any rule of a diverter or an exit, from the sixth evening at Costa Mirage on. Bags
go straight on, and only once the belt ahead has stood for a second they leave here, everybody or the flights that are named. It
goes straight on again as soon as that has room. On a full loop it takes one tray in five. A pointer on the machine shows where
bags go now. It is an extra choice of the sign, nothing announces it.

The **hold bar** comes on the third evening at Aurora North, where every moving belt draws from a small mains. It makes no
machine faster: it saves power, keeps early bags off a trunk, and lets two belts take turns. There it also learns to watch the fuse: it shuts when the wires
are warm and opens when half of that has gone, so a trunk with a few bars never blows it. A tie to a field is drawn on the
floor, and no chain has more than three of them.

The **foil wrapper** is for sale at Old Harbour. Whoever stops in it stops the belt, so it wants a lane of its own.
The **box machine** is for sale at Meridian from the first evening. It packs twelve bags of one flight into a box that takes the room of
one bag, on the belt and in the door. Bags of another flight wait for another box, so it wants them one flight after the other.

The **rebooking counter** of Aurora North is no part but a building work, bought once: with it every reader gives a late bag the tag of
the next plane of its airline. The contract of the missed plane has still lost the bag, only half the fee is saved. The bag has to get
to another gate, so it needs a belt that leads back past a reader to all of them. Who misses the second plane too, or whose airline
has no plane left, is late as ever.

A **tower** can hand out one kind of bag first or last, from the fourth evening at Costa Mirage on. The flight whose door
closes first still goes first. A rack cannot: nobody gets past in there. It saves no bag, it is for airlines that wish for an order.

Racks and towers have one setting, the **lead**: let go 4, 8, 12, 20 or 30 seconds before the gate opens. A rule can
also name a **gate** instead of flights, then it follows the board. Where the tower calls gates late the
board shows "?" until it does. Why these rules exist and which machines win where is in
[depth.md](depth.md).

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

### Wishes

An airline may ask for one thing beyond its percent. It is one sentence, the hall shows whether it is so, and it never counts for the goal: a
missed wish costs nothing and stays open for every later day.

| Asks for | Wishes |
| --- | --- |
| the way | past a window in the floor; past none of them; never on a fast belt; once around on a loop; so many fields on one cart; never on one belt with somebody else |
| the clock | all of them within some seconds; two planes neck and neck; almost everybody in before the first bag of somebody else; from the hall to the wing in some seconds; a nap on a warm grate; never standing still; past a window while the sky is green |
| the order at the gate | these first; those last; two kinds that take turns |
| the arms | at most so many pushes for each bag |
| the hall | silence for half a minute; little power for each bag; the marked floor stays empty; no belt carries more than its share; nobody comes down before the gate opens; never more than so many of them in the hall at once; the hall never draws more than so much; nothing moves on a marked floor for a while; loaded in teams of ten with a pause between them |

A plain machine that wins the day misses the wish in at least seven of ten plans, and two different machines can fulfil it
(measured, see [testing.md](testing.md)). The evening names the first bag that broke it, the place and the reason. When the plane went without too many
bags, it says that and nothing else. **Glass in the floor** is a fixed field of an airport. It changes nothing for a machine,
anything may stand on it, but whoever stands below sees the bags that cross it.

### Evenings, stories and finds

Puddleton, Alpine Halt, Costa Mirage, Old Harbour, Fogmoor, Dune Gate and Aurora North have a calendar: seven or eight evenings with a headline, two contracts each in one letter, and one thing in the
hall that is only so that night (glass, tape, a machine that is out). At Old Harbour one thing stays: the water of the fourth evening. A contract pays in full for three good
days, then half. On a day below 80 percent all of them pay half. The evening after it is quiet, but never two in a row unless
not even half of the bags got away. The rating counts
every contract that was on target once; it is reached with the number in the calendar, when the last card is on the table, on a day with 80
percent or more. **Nobody writes the same letter twice**: whoever comes back remembers how many bags came along the last time and wishes for
something else (`again` in the calendar), and at a crossroads the other one of the two asks. Whoever has just left does not write the next
evening. What was not dealt from the reserve comes after the last card. An airport takes nothing of an earlier one: no wish and no card with new
parts comes twice.

**Costa Mirage asks where a bag may stand.** The hall is large and bright and everybody comes at noon. Prams must not be pushed at all, towels
lie where the short way would be, two groups of children must not share a belt, the rings go in last, the dancers want a quiet hall while two
flights check in, and the sleeping prams wake when they stand for more than seven seconds. The holding bar comes on the evening of the dancers,
because a belt that stands draws nothing. Ships ring on the telephone from the first day on.

**Old Harbour asks how a bag gets down.** Two floors, and every way between them is a push, a wait or money. The violinist allows one push, a Mr
Smith wants no belt to carry more than 55 of a hundred of his pouches, so there are two ways down, the tram drivers keep theirs upstairs until the
gate opens and the chess club wants to be in the plane 34 seconds after the desk. The orchestra travels in twos, instrument and case by turns, and
one night the cellar by the harbour wall is under water. The foil comes with the first oysters.

**One evening is for the building works** (`works` in the calendar, the fifth at Puddleton and the third at Alpine Halt). Before it nobody
builds. On it the town comes with its two plans, the player chooses one and saves for it, and the label of the till shows how much is there.
The advice of the night names the work that would have helped. A bad day before that evening does not put it off: that is when it helps.

**A letter warns of what nobody sees in it** (`outlook`): a hall whose busiest minute is more than one scanner takes, with both numbers and
how many scanners it needs, and animals that are down before their gate opens, with their number, the stores they fill and the stores that
stand over a warm grate now. Until it is built the board of the night says the same.

It also says when a door is not open long enough for one plain belt, with both numbers (the board over the gate has them too), and when
animals that have to wait would leave from a gate without a warm grate; the tower gives them a warm one when it is free. Hours are only
mentioned when the bags wait longer than any so far. What is only nice to look at (pond, rink, slide) makes every airline stand one more bad day
in a row, two at most.

**One bag with a ribbon** belongs to somebody. It may be sorted by its ribbon, the report says what became of it, and a later letter
or page remembers it: a trolley of quills, a violin, a class on a visit, a goose. **Twelve things to find** lie on the shelf of the
lost and found. Each has a rumour in a letter and one deed that brings it to light, never a hunt over the floor. Whoever gives a
thing back when its owner flies again gets an answer. Neither changes what an evening pays.

### Trouble

Every second or third day from day 4 or 5 on something goes wrong. The board says it the night before,
with the hour and with what helps; the kinds take turns, so each airport shows all of its own. The
first time a kind comes up, one more sentence explains it. When the trouble is over, the line goes.

| Trouble | What happens | What helps | In the picture |
| --- | --- | --- | --- |
| fog | planes come and leave 24 seconds later, bags do not | room to wait: racks, long branches | fog over the apron, the machine stays clear |
| gate change | the tower moves one flight to another gate and will not discuss it | the flight in another rule | a sign over the old gate with the new number |
| motor | one belt smokes from the morning, stops at the announced hour, for 40 seconds | a new belt drawn over it, or a way around it | smoke and a warning sign, later a mechanic beside it |
| strike | no desk of one hall works for 30 seconds, then its bags come without gaps | nothing narrow behind that hall | pickets in front of the desks, a queue behind them |
| football team | 15 bags or a quarter of a flight, at one desk, without gaps | a splitter, a faster belt | red shirts at the desk, red duffels on the belt |

Fair means: known the night before, never so late that a bag cannot make it (a strike or team that
would leave less than 25 seconds is not drawn), and with an answer that costs no stamp. The solver bot
wins every contract with trouble switched on and only ever replaces the smoking belt during the day.

### Hands by day

The day has decisions of its own, few and never in the middle of a jam. All of them are orders with an hour, so a day can be judged and
played again.

**People on shift**, from Alpine Halt on. Two stand in the hall, chosen the night before. Each does one thing once a day, when the
player calls and points: no wages, no levels, no moods. The note at the pointer says what will come of it, the clock waits, and
somebody walks there. A good hand saves a few bags, never a machine that is too small.

| Who | Once a day | Comes with |
| --- | --- | --- |
| Gustav Rehn, mechanic | a belt runs twice as fast for 60 s, a dead motor lives again | Alpine Halt, "Smoke below" |
| Bo Larkin, runner | up to 16 bags of one flight from a belt to its gate in 10 s | Alpine Halt, forty dogs |
| Ines Vidal, gate desk | one gate stays open 8 s longer, the next plane there comes 8 s later | Alpine Halt, "Cheese or rescue" |
| Harold, goose | nothing passes one belt for 30 s | Alpine Halt, when he has a job there |
| Mrs Pell, check-in | the desks of one hall close for 35 s | Costa Mirage, day 5 |
| Sigrid Aas, electrician | one belt takes nothing from the fuse for 60 s | Aurora North, "The cable" |

**Upstairs**, at Fogmoor and Aurora North. The hall above decides when and where bags come down, so it can be furnished too: a click on an opening in the
wall opens the page of its hall, with the wave of tomorrow and two free places in front of the desks. Everything is paid like a machine and given
back for the full price.

| Piece | What it does | Comes with evening |
| --- | --- | --- |
| Tea stall | every third passenger checks in 25 s later | 2 |
| Rope queue | never more than two bags a second in this hall | 3 |
| Signpost | one flight checks in at the next hall | 5 |
| Goodbye corner, only at Aurora North | the bags of one flight all come within a minute, shortly before its gate opens | 6 |

**Homeward**, at Dune Gate, from the third evening on. Every fourth contract brings people home: their bags come out of the wall in the middle of the
hall and have to get to a carousel at its far end, A in the west or B in the east, where the families wait. They land in a quarter of a minute, not in
one, and the way leads across two or three roads against the stream of everything else. Four of the sixteen contracts are such flights and fifteen are
the goal, so nobody finishes the airport without a way back.

**News by choice**, at Dune Gate. On the fourth evening the city asks which road it may dig up: the first one in the morning, for which it pays, or the last
one at noon. Every machine has another right answer. On the last evening the wind closes two roads and then the other two, for half a minute each.

**The telephone**, from Costa Mirage on. At most one call a day, never when a belt is jammed or a gate is about to close. It hangs in
the hall, is seen and heard, and rings for 15 seconds. Each answer says its price before it is chosen. Not picking up is always
allowed and changes nothing.

## Airports

| # | Place | New idea |
| --- | --- | --- |
| 1 | Puddleton Regional | belts, reader, diverter, chutes |
| 2 | Alpine Halt | long bags, security |
| 3 | Costa Mirage | holiday peaks, early store |
| 4 | Old Harbour City | tight odd-shaped basement, two floors, bags that must not be pushed or dropped |
| 5 | Fogmoor International | gates are called late: rules by gate, sorter loops, nothing to store in |
| 6 | Dune Gate Hub | roads for tractors that no belt crosses, express carts, planes that come home, a road that you choose to close |
| 7 | Aurora North | cold, and one fuse for everything that runs |
| 8 | Meridian Intercontinental | doors that are open for half the time a belt needs, boxes of twelve, twenty gates, and everybody from the seven airports before |

### Here the machine is ...

One sentence for each airport from the third on. When two of them become alike, one of the airports is
superfluous. Which rules ask for it and which tests keep it: [depth.md](depth.md).

- **Costa Mirage: a stomach.** It takes the whole evening in within minutes and digests it for hours.
- **Old Harbour City: a pair of careful hands.** It carries down gently and never pushes twice.
- **Fogmoor International: a carousel.** Nothing waits. Everything goes round until its gate has a name.
- **Dune Gate Hub: a ferry.** Small islands, and carts between them.
- **Aurora North: one fuse.** What runs when is the puzzle.
- **Meridian Intercontinental: a parcel office.** What flies together travels together.

**An airport asks its question by the second evening.** At Dune Gate a road lies between every hall and every
gate from the first bag on. Aurora North has one fuse of 800 units,
which the plan of the second evening already fills. At Meridian the first door of the first evening is
open for 22 seconds, and 220 bags want in. Puddleton says on the contract card that bags come before their
gate opens, until a day with such bags went well.

## Progress and rewards

Each airport is a floor of parcels. The first one belongs to the player, others are bought. Every
delivered bag pays a small fee, every lost one costs a fine, contracts pay a reward when their target
is met. Parts cost money once; removing one gives all of it back (pillar 3).

Contracts give money and stamps. Stamps unlock parts in an order the player picks from three.
Efficiency medals per airport (on time share, bags per hundred fields, energy per bag). No upgrade is
only "+10% speed".

The night report ends with **one thing for tomorrow**: the reason that cost the most money, or on a
clean day the nearest medal with the numbers from here to there. Bags that came too late after a rack or
tower had kept them until the gate was open point at that machine and its lead, not at a jam. Then the
camera goes to that place and marks it. The medals show today's value and the next step every night, also before they count. They
stand as cups in the departures hall, an empty pedestal is an open offer. A finished airport can be
opened again at any time to earn the rest.

An airline that misses its target three days running takes its flights away and may ask again later;
the last one always stays. Without this rule an airport that signed too much fell to no money at all
and could not get up again: the solver bot found that trap.

### What money builds

Machines come back for all they cost, so money alone never asks for a decision. These things do: they
are built at night, once, and nobody gives the money back. There is no "+10% speed" among them.

| Kind | What it does | For example |
| --- | --- | --- |
| extension | one more gate, or a wing of the terminal with a second belt for a hall; an airline that waits for it asks for a contract | One more gate at Costa Mirage, two of the four wings of Meridian |
| one-off machine | there is one of it, and it allows a machine that was not possible before | the used tower, the express cart |
| service | crew, radar, power, batteries, rebooking: they change what the night plan has to allow for | the well of Aurora North |
| way | belts may cross where a road was, or tall machines stand where pipes hung | the underpass of Dune Gate and Meridian, the boiler house |
| landmark | stands in the hall or outside for everybody to see, changes no number | the pool with a slide, the stages of the dome |
| colours of the house | paint belts, rails, machines, vehicles and the edge of the roof; two for each airport | Lagoon and Coral at Costa Mirage |

**One of these.** In every airport some works share one site, and money buys only one of them. Another one takes two
stamps besides its price, so stamps are worth something until the end. The night screen
shows them side by side with what each allows, names what is given away before it is paid, and the losers
are gone for this career. All of them stand in the world afterwards.

| Airport | There is only one ... | One of |
| --- | --- | --- |
| Puddleton Regional | lorry from the scrap yard | a second-hand tower, or an old milk cart |
| Alpine Halt | ride of the big cabin | the Big Eye, or a tower that was a ski depot |
| Costa Mirage | summer for the builders | one more gate, or an express cart |
| Old Harbour City | heavy thing that fits down the harbour stairs | a goods lift, or a big scanner |
| Fogmoor International | dry hill on the moor | a radar that hears the gates 6 seconds sooner, or one more gate |
| Dune Gate Hub | caravan with builders | a quicker loading crew, one more gate, or a way below one road |
| Aurora North | ship before the ice closes | a warm well with 100 more power, or batteries that carry the fuse for 6 seconds more |
| Meridian Intercontinental | piece of land beside the runway | a way below the road, or a boiler house: the pipes over the first pier are gone |

At Meridian each of the two costs 80,000 and turns the finished machine into another one. The wings there
exclude each other as well: a second belt for the West or for the Garden, and one for the River or for the East
(50,000 each), so it is the player who says which two halls get easier. Nobody can have
all of them, so the last thing one saves up for is a decision and not a list.

**Packing.** Money left at a finished airport pays for up to two things that go along to the next one: a
stamp, a piece of land, or a machine that already stands there on the first morning. The rest stays.

### Building forgives

- **Numbers to plan with.** Every part says how many bags a minute it takes, in the build bar and in its
  panel; a loop says how many of its trays are taken. At night a plate over each hall and each gate says
  how many bags the busiest minute of tomorrow will bring there, red when the belt behind a hall takes
  less. A contract says before it is signed what its bags cannot stand, and which land its hall is on.
- **The question before the doors open.** When a mistake would cost bags of tomorrow the game names it and
  asks once: show me, or open anyway. It does not ask the same again.
- **A till that is empty is not the end.** The town lends enough for a plain machine and keeps the next stamp.
- **Keys stay.** A part has the same key for the whole career. X is the eraser, Delete takes away the one
  part under the pointer. A click on a sign counts for the part it talks about.
- **Long loops are drawn tooth by tooth.** A rectangle is a loop, and a second rectangle over a straight
  piece of its edge leads the loop around, outwards or inwards. So everything the solver bot builds can be
  drawn by hand (`ring_drags_test.gd`). A larger rectangle still takes the place of the old loop.
- **A drag follows the hand.** Every straight stretch of three fields is a leg of its own, so a snake is one drag;
  a slanting drag has one bend, and R turns it. Belts that would turn are red before the button is let go. In front of
  a pillar or foreign land the belt ends and the pointer says why.
- **What the game knows it fills in.** A new diverter or exit whose side leads to gates gets the rule for them, by
  flight in Puddleton, by gate from the second airport on. The pointer reads it out, a click changes it. The
  first lesson leaves it to the player.
- **Every click has an answer** (`tool_answers_test.gd`): something is built, or a sentence says why not.
- **Fast and express belts wear coloured corners** while a belt is in the hand.
- **Carts look for their belts.** One drag builds both stations: the first one turns to the belt that leads
  to it, the second one to the belt or gate that waits for it, and R turns that one.
- **A sign does not hide a machine.** A click on a sign shows the machine it speaks about, a second click the
  one that lies below the sign.
- **Three careers** stand side by side in the main menu. Blueprints belong to all of them.
- Whoever leaves in the middle of the first lesson finds it again where the machine stands.
- No panel ever leaves the picture: what does not fit is drawn smaller as a whole (`FitBox`), tested in
  all airports, both languages and at the largest interface on 1280x800.

### Time runs ahead

The clock has 1x, 2x, 4x, 8x, 16x and "to the next thing that needs you". That one runs until a queue forms, a
bag is lost or harmed, a bag of a new kind comes or trouble begins, then goes on at 1x. The same thing at
the same place stops it once a day. So a day that runs well is over in seconds, and one with a fault
lasts as long as the fault. At 16x the clock goes back to 8x while a queue stands somewhere.

### Money and pacing, measured with the solver bot

`cargo run --release -p prover --example career -- puddleton 1 16` prints every day. The bot signs a
contract only when the plan for tomorrow can carry it.

| Airport, seed 1, with a machine that suits it | Days to the goal | Open minutes at 1x | Most bags below on the last day | On time on that day |
| --- | --- | --- | --- | --- |
| Puddleton, comb | 9 | 28 | 435 | 99.8% |
| Alpine Halt, comb | 10 | 52 | 948 | 99.7% |
| Costa Mirage, loop with towers | 15 | 89 | 1,008 | 100% |
| Old Harbour City, comb | 14 | 84 | 534 | 99.9% |
| Fogmoor International, loop with a waiting line | 15 | 86 | 282 | 100% |
| Dune Gate Hub, carts | 17 | 102 | 396 | 100% |
| Aurora North, carts | 15 | 79 | 399 | 99.5% |
| Meridian Intercontinental, a machine for each pier | 16 | 183 | 936 (1,364 on day 14) | 99.7% |

These careers have trouble in them. They were measured before the airports up to Dune Gate had evenings; since then each of those is over on day 8 to 10.

### What is left to want

`cargo run --release -p prover --example ledger -- fogmoor 1 16` prints the till at a quarter, half, three
quarters and the end of a career, what was for sale and what was bought, and draws the floor of the last day.
The bot picks the machine itself, buys works that help as soon as twice their price is there, and a landmark
when it could still pay for all of those. After the goal it saves for nothing. Seed 1, measured while Puddleton
still asked for ten contracts and not for eight:

| Airport | Money at 25 / 50 / 75 / 100% | Bought on the way | Own floor in use |
| --- | --- | --- | --- |
| Puddleton, 11 days | 1,086 / 3,322 / 3,992 / 4,734 | land 1, land 2, `used_tower` | 48% |
| Alpine Halt, 10 days | 2,012 / 2,800 / 5,674 / 11,446 | land 1 | 51% |
| Costa Mirage, 18 days | 3,405 / 5,483 / 13,984 / 32,404 | land 1, land 2, `new_gate`, `water_slide`, `beach_bar` | 30% |
| Old Harbour City, 16 days | 2,186 / 5,286 / 7,320 / 16,305 | land 2, land 3, `goods_lift`, `carousel` | 65% |
| Fogmoor International, 16 days | 2,464 / 4,333 / 14,807 / 25,207 | land 1, land 2, `big_eye`, `new_gate`, `flap_board`, `tea_garden` | 45% |
| Dune Gate Hub, 17 days | 7,120 / 19,000 / 25,235 / 39,425 | land 1, `new_gate`, `courtyard` | 26% |
| Aurora North, 15 days | 9,530 / 12,542 / 23,640 / 30,618 | land 1, `well`, `greenhouse` | 33% |
| Meridian Intercontinental, 25 days | 9,061 / 19,312 / 58,578 / 50,663 | land 1 to 3, `underpass`, `dome_1`, `dome_2`, `dome_3` | 39% |

At Costa Mirage, Old Harbour, Fogmoor, Dune Gate, Aurora North and Meridian part of what is for sale is
gone for good once something else was bought, so nobody ever owns the whole list. At Meridian the dome, one
site, two wings and both paints cost 364,000. The bot finishes the dome, wins Homecoming on day 25 and has
52,000 left, not enough for a site: `homecoming_can_be_won_and_the_money_is_not_left_over` keeps it under
100,000. Puddleton and Alpine Halt are the easy ones, and what is left there goes along to the next airport
as packing. A bot has no taste, so this shows only that there is something to choose, not that people want it.

**How long the campaign is.** 111 days to all eight goals and 12 open hours if nobody ever touches the clock,
one evening more to Homecoming.
With the clock running ahead a day took 45 to 80 seconds at the first five airports, with five to nine
stops of eight seconds each: the whole campaign can be watched in about two and a half hours. The rest is
building. The target of 20 hours means some eight minutes of planning a night on top of that. That is an
estimate: no person has been timed, see plan.md.

The crowd comes from waiting, not from more traffic: late flights check in 60 to 100 seconds before
their gate opens. The sorter loop takes 6.7 bags a second, so the two lower halls together stay below
that. A rack costs 140, because a good hall needs forty of them.

Costa Mirage pays 1 a bag where Puddleton pays 2, because it has three times as many. Until day 6 the
bot spends nearly all it earns on racks; after that it piles up. One
evening wave checks in at every gate from 180 to 320 seconds and leaves after 326: whoever has too
few racks sees the queue go back up the hatches. Racks one behind the other work as one long rack.

Alpine Halt and Old Harbour City have an evening wave as well: six and seven flights of 180 to 320 bags
check in from about 210 seconds on and leave after 370 and 390. Most gates get two of them, one after the
other and from different halls, so a gate needs room for both. With every contract signed 1,276 and
1,406 bags wait below. The first splitter behind a hatch lets some 3.3 bags a second through and a main
belt seven, so a hall gets its share of the wave and not more, and a big evening wants a main belt for
each hall.

Old Harbour City is small on purpose: 44 by 28 fields, of which the player owns two thirds, and a deck
above half of them. Two of three check-in halls are upstairs, all gates downstairs. Every bag is
screened, instruments must not take the slide, pouches must not see the scanner, wet boxes stand only
one push.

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
  few words, big letters, one symbol per flight. The name of an airport and the numbers on its floor
  take the colours of the house; everything that speaks about flights (boards, gates, rules) looks the
  same in all eight airports. Yellow belongs to the player: it marks what can be pressed or chosen.
- Bags are the colour. Shapes differ so that a kind is readable from far. A bag has the coat its
  owner bought; the flight is a broad strap or tag with colour and symbol, put on by the reader.
  Painting the whole bag in the colour of its flight was tried: all bags looked like one product.
- Sound is mixed from the flow itself: the machine is a percussion band and plays along with the music, in its key
  and on its beat. Gongs mark openings and closings, and only a full plane hears the last note of the tune. Drums come
  in when the belts are full and leave when they jam. Every airport has a
  band and tunes of its own, and the ending brings all of them together. See "Audio direction" in [art-bible.md](art-bible.md).
- Zoomed out, the machine must look beautiful as a pattern. That picture sells the game.

### The picture stands still

The owner's rule for every game. In ordinary play the camera moves only when the player moves it.
No shake, no sway, no freeze, not for jams, alarms, trouble or a departure. Departures and goals are
celebrated in the world, by planes, lights, people and sound. The one exception that is allowed, not
needed: a single soft swing of about 5 px, under half a second, for a truly rare moment such as the
goal of an airport. The night report still brings the camera to the place of the one thing for
tomorrow.

## The end

Meridian has its goal like every airport, and then one evening more. **Homecoming** comes after the goal, when the dome stands. The
airlines give the dome in three steps, for five, ten and sixteen contracts, nobody buys it. The seven small planes of the airports
before are at their gates, and at the end somebody brings one last bag to the desk: a brown case that has been under way since
Puddleton. It rides alone.

Then the lights go out. The hall upstairs has a floor of glass, and whoever was helped on the way here comes to look down through it. One warm
light rides with the bag, the picture goes along, and as it passes, they speak, one after the other, with silence between them. Whose
wish was never kept comes too, with another line or somebody else in their place. The bag reaches its plane and the light goes up into it, or
it ends at lost and found. Mr Quill has the last word, and the player writes page eight of the notebook. The scene has a
small "To the end", whoever moves the picture may leave the bag and go back to it, and it can be watched again from the page of the career.

- The way is known before the bag rides: a copy of the airport runs ahead, and the people stand where it will pass.
- A bag that stands still for twelve seconds of the airport brings the tools back, so that one can help it. The day ends in any case.
- Whoever leaves in the middle finds the evening again as it was before the doors opened.

## After the goal

- **Stay open for good.** A finished airport can stay. After a day with 95% on time the world brings 5%
  more bags, after one below 90% it brings 5% less, up to three times the timetable. The best good day is
  the record. Medals no longer change then.
- **Schedule of the day.** From the date everybody gets the same airport, six to nine contracts, all
  parts, all land and the same purse. Airlines pay and fine ten times as much; the money in the till in
  the evening is the score. A score stands on the board when its plan earns it: the orders of the whole day
  are handed in with it, and every game that shows the board plays that day again before it shows the line.
  The first draft had usual pay: a machine costs more than a day brings, so
  an empty hall won every date. The bot plays 24 dates as a test: at least 70% of the bags arrive, and it
  ends far ahead of an empty hall. The next try begins in an empty hall or with the machine of the last one,
  as much of it as the purse pays.
- **Codes.** A blueprint or a whole airport as text (`BELOW2-...`) for a chat. It carries
  the gates of all flights and the day, so a guest has the very evening of the host. A visitor may build with
  50,000 and all parts; nothing of a visit or a schedule reaches the career or unlocks an achievement.

### The Model Room

Small boards on a table, open from the goal of Puddleton: fixed parts, a fixed timetable, no money, no career. A board
is one evening of 20 to 120 seconds and is solved when every bag has arrived and what the board wishes is kept. Then three numbers: price of the parts,
fields they take, time of the last bag. Nobody is first in all three, and each has a leaderboard of its own.

- Four drawers, 25 boards. A drawer opens when four boards of the one before are solved (three before the last) and a career has come to the airport
  whose parts it uses. Any board may be left.
- The best solution in each number is kept, so nobody has to destroy a cheap one for a quick one. It is a code of a few words.
- Repair boards bring a machine that is wrong and say nothing about it. Whoever asks gets an honest answer, and the board a question mark.
- Five boards carry a wish as well: nobody waits longer than two seconds, two flights never share a belt. Whoever misses it has not solved the board.
- Every board turns on one thought, for example: change the gates and not the belts; one belt is a rack; stand where it is warm; let the last
  one ride. What comes to mind first fails, and a test proves that ([testing.md](testing.md#the-model-room)).

The screens are still to be drawn ([architecture.md](architecture.md#the-model-room)).

## Accessibility

Flights have colour, symbol and two-letter code. UI scale, reduced motion, rebinding, pause and
plan at any time, no reflex input, full controller play with a radial build menu.

## Performance budget

60,000 bags and 20,000 parts moving: simulation step under 4 ms at 20 steps per second on a
Ryzen 5800X, frame under 8 ms on an RTX 3070 Ti at 1440p; 60 fps with 10,000 bags on Steam Deck.

## Demo

Puddleton complete and the first day of Alpine Halt, then a page that thanks and shows the way to the
shop. The save carries over: demo and game write the same file. The demo is an export of its own
(`Windows Demo`, `Linux Demo`) without the files of the other airports, see `Edition`. The open hours of
Puddleton take about 35 minutes at 1x when the solver bot plays; the time a person spends building at
night comes on top and has not been measured with people yet, so the 90 minutes planned here are a
guess.
