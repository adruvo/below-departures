# Plan

What is done and everything that is open until version 1.0. A point leaves this list only when it is
in the build and tested.

## Done: milestone 1, the core

- the simulation: belts in three speeds, merges, crossing, splitter, reader, diverter, sorter loop
  and exits, scanner, second look, early store, chutes, lost and found; undo, saves, replays
- Puddleton Regional complete, the first day of Alpine Halt
- building with mouse, keyboard and pad: drags, copies, blueprints, rules, heat map and late bags
- a solver bot that wins every contract at least once and finishes the airport with five seeds, signing
  only what its plan can carry; a scripted player that builds its plan by hand through the
  whole first airport and the first day of the second
- 60,000 bags on an RTX 3070 Ti, numbers in testing.md

## Milestone 2: the promised airports

Done so far:

- Puddleton is dense: three check-in halls, up to 500 bags below at once, fans of racks at the gates;
  the camera starts on the machine, rule signs never cover each other, bags have a middle model

- every airport has its own architecture, floor, light, landscape and weather, as data in
  `content/looks`

- special bags have rules (table in gdd.md), show what went wrong where it happened, and are explained once
- Alpine Halt is complete: eleven contracts, three check-in halls, heated grates for animals, unlocks,
  goal and medals

- Costa Mirage is complete: fifteen contracts, an evening wave of 2,200 bags that waits in racks,
  prams that fit into none; the bot builds racks several deep and a main belt for each hall

- Old Harbour City is complete: fifteen contracts, two check-in halls on a second floor, lift and
  spiral, one floor shown at a time, sealed pouches, instruments and wet boxes

- trouble announced on the board the night before: fog, gate change, broken motor, strike, football team
- Alpine Halt and Old Harbour City have an evening wave of their own: a thousand bags wait in racks three
  deep, and the bot leads a main belt from each hall when one does not carry it all
- medals with today's value every night, cups in the terminal, one thing to improve named by the
  report and shown in the hall

Open:

- Puddleton's shorter way was measured with the bot only (goal on day 9). That a person needs 8 to 12 days is a guess
  from the days one reviewer lost to wrong advice
- the depth rules of [depth.md](depth.md) are in: no machine wins more than half of the airports from the
  third on, and none can be copied from one to the next. Bots prove that; nobody but bots has tried it, so
  whether each rule is found, understood and enjoyed is not known
- Dune Gate Hub uses 26% of its own floor even on the last day, most of the rest is the south-west
- the lead of a tower decides Costa Mirage: with towers that wait for the gate the same machine loses 5% of
  the bags every day and never reaches the goal. The night report names the tower since then; whether people
  understand it is not known
- in every airport some works exclude each other until stamps are paid, and at Meridian the late money goes into the dome and
  one of three sites. Whether people want those things is not known (gdd.md, "What is left to want")
- the solver bot draws no way from a hall to a gate straight above it when nothing else goes there
  (Meridian, hall 11 to gate 18); no contract needs that now
- twice in about ten thousand placed parts a click of the scripted player put nothing down (an express belt at
  Alpine Halt and one at Meridian). The same nights played again are complete, so the cause is not known. The
  player's hand draws such a part again and says so
- the whole campaign has not been timed with a person. The bot needs 111 days and 12 open hours at 1x to all
  eight goals; about 20 hours is an estimate that rests on eight minutes of planning a night (gdd.md)

Added since:

- works: extensions, one-off machines, landmarks, colours of the house, packing for the next airport;
  works that exclude each other
- the first days of all eight airports are furnished
- endless mode, the schedule of the day, codes for blueprints and airports, the demo
- the clock runs ahead to the next thing that needs the player
- the end: Homecoming at Meridian and the page with the whole journey
- Fogmoor International, Dune Gate Hub, Aurora North and Meridian Intercontinental are complete
- yards: four late halls go around a garden that fills up with landmarks, Meridian is one full hall
- the scripted player has won all eight airports with mouse and keyboard, each with the machine its rules
  ask for: day 10, 10, 15, 13, 15, 17, 15 and 16, and Homecoming at Meridian on day 26. Dune Gate went on
  from its kept night 17, Meridian from its nights 16 and 26, after a mistake of the script was mended there
- one true cause for every bag that is lost or stuck, the same in the sign, the panel, the late view and the
  report; a bot breaks winning machines in 26 usual ways and the report names each break
- bags a minute on every part, what tomorrow brings to every hall and gate, one question before the doors
  open with a mistake, three careers
- tunnels, low ceilings, the harbour wall, one fuse for Aurora North, piers with different demands
- decoration stands at the edges and sinks while somebody builds; pictograms in the build bar; signs in
  the world keep clear of each other, of panels and of the edge of the picture, tested in all airports

- rails of carts side by side are one thin bundle, whole only around a cart and under the pointer; the bags
  shine over everything else from afar
- tips stay at the airport that first needs them
- no plan is called wrong before a day on which it loses nothing (`quiet.rs`)
- no gate that the player chose is ever dealt again, share codes carry gates and works, a drag follows the hand and
  every click has an answer, a new diverter knows its rule
- Puddleton asks for eight contracts, every finished airport opens two, a day that goes well runs at 16x
- 35 achievements, none that can be missed for good (`src/game/feats.gd`)
- the Steam page: texts, survey, capsules, badges, screenshots, trailer, short cut, film of the demo and loops, all
  made by scripts (`store/README.md`); the steps of the owner (`release.md`)

Model Room, rules and 25 boards are built, open:

- its screens; what they get and what is missing for them stands in [architecture.md](architecture.md#the-model-room)
- "Heavy first" needs a rack with an order, "Full ahead" a diverter that looks at the jam, "Foil" the wrapper
- bots have solved every board; how hard they are for people is not known

## Milestone 3: a game that lasts

- the leaderboard of the day runs through the platform layer, and a score without a plan that earns it is not
  shown: tested with a stand-in for Steam, never against the real client. Without Steam it lists the own tries
- the demo needs its own Steam app; nobody has played the exported demo to its last page by hand
- Slovak and English are complete; more languages

## Evenings and wishes

The engine of the wishes is in the game's simulation, the calendars of Puddleton and Alpine Halt are written and won by bots, but the game
does not read them yet. Open:

- their texts are in `strings.csv`; `WAITING` in `test/unit/theme_and_locale_test.gd` names them until a page reads them
- wiring: letters, quiet evenings, farewells and the crossroads in the night, see "Evenings" in [architecture.md](architecture.md)
- wishes on the other six airports exist as measured cases (`native/prover/tests/wishes/cases.json`), their calendars are not written
- the money of a calendar: a contract pays in full on three good days, then half (`evening::diary::reward`); the bots were still paid in full
- nobody but bots has played an evening with a wish

## Parts that wait for the build bar

The **rebooking desk** is complete: rule, model, texts, proofs in `native/prover/tests/parts/rebooking.rs`. It is not for sale, because
with "a key for every part" twenty keys carry the twenty parts of today (`ToolCase.KEYS`, once plain and once with Shift) and
this is the twenty-first. Once the bar has room it takes `"bar": {"lay": "click"}` in `content/parts.json`, a place in
`PartShop.GROUPS` (`lost`), and `"rebooking_desk": 8` in `arrives` of Aurora North, `1` at Meridian.

## Open around the core

- `tools\bench.cmd` never ends since the ramp keeps a `RoadBook` (3e906c2): the road of the stress machine gets a size below zero
  (`road_book.gd`, `resize`), so there is no new frame time with 60,000 bags. `tools\moments.cmd` works.
- **Playtests with people.** Nobody but bots and the developer has played it. Difficulty, length and
  the introduction are guesses until then.
- Night planning time has not been measured, only the length of the open hours.
- A real Steam Deck: performance and controls. The Deck numbers of the budget are not measured;
  Low at 1280x800 is, on a desktop card (testing.md).
- The stress bench with 63,705 bags at 1440p, 99th percentile on a quiet card: 7.4 to 7.6 ms in the working view, 7.7 to
  8.2 ms for the whole floor, where 8 is the limit. One round of four misses it (testing.md).
- Steam overlay, achievements and cloud with an own app id; `tools\steam_check.cmd` with this build.
- Sound has been checked by levels and spectrum only. Nobody has listened to a whole day yet, nor to the trailer. Until
  a person has, the tones of the machine are a guess; `Settings > The machine sounds like` has both designs.
- Every airport has its own music, night, goal and announcements, and nobody has heard any of it. Whether the tunes stay
  welcome and whether the voice is charming or uncanny only a person can say.
- The volume of the announcements is stored and works; the page of settings has no row for it yet.
- The films for the store have new music written for their cuts (`art/audio/film.py`, `store/music`); they are to be
  filmed and cut again when the picture is done.
- Texts and pictures of the store page have been seen by nobody outside; the Slovak ones need a native reader.

## Needs the owner

- Steamworks app, fee, store page, price: every step in [release.md](release.md)
