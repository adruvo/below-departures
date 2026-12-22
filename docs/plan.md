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
- the frame budget with 60,000 bags on an RTX 3070 Ti, numbers in testing.md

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
- medals with today's value every night, cups in the terminal, one thing to improve named by the
  report and shown in the hall

Open:

- "thousands of bags on screen" is true for one airport so far, and just: Costa Mirage holds 1,300 to
  1,800 bags at once. Alpine Halt and Old Harbour City stay under 400
- the south of Alpine Halt and of the lower floor of Old Harbour City stays empty even on the last day
  of the bot: half of the picture is bare floor there
- the bot wins every bag at Costa Mirage: too easy for a machine, unknown for people
- money piles up in the last days of Alpine Halt, Costa Mirage and Old Harbour City (numbers in
  gdd.md); it needs something worth buying
- Fogmoor International, Dune Gate Hub, Aurora North,
  Meridian Intercontinental, each with its new idea (see gdd.md)
- express cart
- power limit

## Milestone 3: a game that lasts

- endless mode, daily schedule with a leaderboard, share codes for airports and blueprints
- stats, leaderboards and DLC in the platform layer, removed from the template until needed
- demo build as its own Steam app: export preset, content limit, button to the store page
- Slovak and English are complete; more languages

## Open around the core

- **Playtests with people.** Nobody but bots and the developer has played it. Difficulty, length and
  the introduction are guesses until then.
- Night planning time has not been measured, only the length of the open hours.
- Glyph pictures for pad buttons instead of letters.
- A real Steam Deck: performance and controls. The Deck numbers of the budget are not measured.
- Steam overlay, achievements and cloud with an own app id; `tools\steam_check.cmd` with this build.
- Sound has been checked by levels and spectrum only. Nobody has listened to a whole day yet.
- The frame budget: the working view keeps it on an idle machine, the whole floor was on the edge (8.3 ms
  in one of three undisturbed rounds) before the work of a beat went into two frames. To be measured
  again on an idle machine.

## Needs the owner

- Steamworks app, fee, store page, price
