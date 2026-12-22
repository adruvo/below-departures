# Decision: why Below Departures

Date: 2026-12-22. Market data and method: [research.md](research.md).

## Decision

Build Below Departures, a top-down automation game about the baggage system under an airport,
where every bag has a flight whose doors close. Steam only (Windows, Linux, Steam Deck), single
player, 14.99 USD, free demo before launch.

## Reasons, from the data

1. **Automation has one of the best medians of the indie genres.** Compact factory games released
   in 2025-2026 keep reaching thousands of reviews at 96-97 %: Sandustry 3,930, MineMogul 3,597,
   shapez 2 15,157.
2. **Readable logistics puzzles sell for years.** Mini Motorways 23,993 reviews (96 %), Mini Metro
   12,940 (95 %), both at 9.99 and 500k-1M owners.
3. **Airports have an audience and nobody owns this angle.** Airport CEO 7,807 reviews and
   500k-1M owners. The baggage machine itself as a factory game does not exist; the nearest title
   (Airport Baggage Simulator) is a first-person job sim with 122 reviews.
4. **Time is the resource.** Every bag has a door that closes, which no other factory game has.
   It gives each day a clear end, a score and a natural session length for Steam Deck.
5. **The hook reads in five seconds.** A cutaway airport, planes above, thousands of coloured
   bags pouring through loops below, one goose in a crate going the wrong way.
6. **A premium look is reachable.** The spectacle is the simulation (60,000 bags at once, lit,
   with shadows), not a large set of hand-made assets.

## Scope chosen to be finished at 100 %

Eight airports, about 20 hours for a completionist, then endless mode and a daily challenge with
share codes. No sandbox editor, no multiplayer, no mod tools at 1.0. What is not finished is not
in the build; the open list is [plan.md](plan.md).

## Revenue scenarios

Net to the developer = copies x 14.99 x 0.40 (method in research.md).

| Scenario | Reviews | Copies (x30) | Net |
|---|---|---|---|
| Weak launch | 300 | 9,000 | about 54,000 USD |
| Comparable median (Sandustry / MineMogul level) | 3,500 | 105,000 | about 630,000 USD |
| Breakout (Mini Motorways level) | 15,000 | 450,000 | about 2.7M USD |

## Risks and what we do about them

| Risk | Answer |
|---|---|
| Factory players are demanding and the genre has giants. | Depth tests: the plain "rack comb" layout must not win late airports (bot test in CI); each airport adds one new rule, not only more volume. |
| Interest in the baggage theme is an estimate, not proven by a direct comparable. | Store page and demo early; the kill criteria below decide before content grows. |
| Performance with tens of thousands of bags on Steam Deck. | Rust simulation crate with a committed bench, frame budget measured in CI. |
| A dry theme reads as "work". | Dry humour in the bags (the goose), warm light, a departures board with personality. |

## Kill and pivot criteria

- Store page live for 3 months with under 2,000 wishlists: rework the capsule, trailer and hook
  before building more airports.
- Demo median playtime under 20 minutes, or under 30 % finishing the first day: fix onboarding.
- Under 7,000 wishlists one month before the planned launch: move the date, not the scope.
