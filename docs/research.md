# Market research - two Steam-only games

Date of data: 2026-12-22. Shared by `skybloom` and `below-departures`; the per-game choice is in
each repository's `docs/decision.md`.

## Question

Which two games can a very small team (one developer plus AI help, no art outsourcing budget)
build to a premium standard and sell on Steam with a real chance of earning money?

## Method

1. **Review counts** come from the public Steam store search (query scripts kept outside the
   repository) and SteamSpy's `appdetails` API for full price and owner range. Reviews
   are not sales.
2. **Sales estimate** uses the review multiplier (Boxleiter method). Published ratios: VG Insights
   found a median of 31 sales per review for 2020 releases and 20-55 for 2021; Gamalytic found
   about 30 for games above 90 % positive and close to 60 around 70 % positive; GameDiscoverCo
   found 20x for games under 1,000 units. We use **30 as the central value and 20-60 as the
   range**. Treat every estimate as an order of magnitude.
3. **Net revenue to the developer** is estimated as copies x full price x 0.40 (launch and
   seasonal discounts, regional pricing, refunds, VAT and Valve's 30 % share together).
4. Prices in the tables are full prices where SteamSpy knows them; the Steam search price was
   taken during the winter sale and is marked "sale".
5. Market-wide context comes from public summaries of Gamalytic and similar estimators.

## Market context

- The median Steam release earns very little: Gamalytic's estimate for 2025 releases is about
  249 USD gross, and two thirds of releases earned under 1,000 USD. Other estimators give
  347-570 USD for all games and 1,100-3,500 USD for paid indie games. The mean is far higher,
  so the market is a hit market: the goal is to be in the top tenth, not average.
- Factory and automation games show one of the highest medians among indie genres for titles
  that reach 100+ reviews (one estimator gives 200,000-500,000 USD, a single source).
- Games tagged co-op earn about four times the indie median (one source).
- Among 2025 games with 1,000+ reviews, narrative games, simulators and horror are the most common.
- 2D platformers have one of the lowest medians.
- Steam's own data (top sellers and Next Fest) keep showing the same pattern: a clear hook that
  reads in a 5-second clip, a theme nobody has used yet, and wishlists collected for months
  before launch decide the result more than content size.

## Concepts considered

Scores 1 (bad) to 5 (good). "Demand" is how many reviews comparable games get. "Competition" is
higher when the space is less crowded. "Feasibility" is how well a tiny team can reach a premium
look in it. Revenue is the net estimate for a well-executed game near the comparable median.

| # | Concept | Hook in one sentence | Demand | Competition | Feasibility | Risk | Price | Net estimate (good execution) | Verdict |
|---|---|---|---|---|---|---|---|---|---|
| 1 | Fireworks workshop craft sim with customers (Skybloom) | What you place in the shell by hand blooms exactly like that in the sky. | 4 | 4 | 4 | medium | 11.99 | 60k-400k USD | **chosen** |
| 2 | Airport baggage automation (Below Departures) | Build the machine under the airport that gets every bag on the right plane before the doors close. | 4 | 3 | 4 | medium | 14.99 | 80k-500k USD | **chosen** |
| 3 | Snow shovelling sim | Clear a whole winter town with satisfying physics. | 3 | 1 | 5 | high | 6.99 | under 20k USD | rejected: flooded |
| 4 | "Million things" incremental sim | Watch a number of objects climb into the billions. | 4 | 1 | 5 | high | 6.99 | under 40k USD | rejected: flooded, short tail |
| 5 | Roguelike deckbuilder | Combo-driven runs with a new card twist. | 5 | 1 | 4 | high | 14.99 | 0-50k USD for most | rejected: giants dominate |
| 6 | Online co-op "friendslop" horror | Friends fail together on voice chat in a funny horror job. | 5 | 2 | 2 | very high | 7.99 | 0 or millions | rejected: needs online and moderation, extreme variance |
| 7 | Cozy restoration / job sim | Repair or clean objects to a perfect finish. | 5 | 2 | 3 | medium | 14.99 | 30k-300k USD | rejected: crowded, similar to 1 without its unique hook |
| 8 | 2D precision platformer | Tight movement with a new mechanic. | 3 | 1 | 3 | high | 14.99 | under 30k USD | rejected: lowest genre median |

## Comparable games

Data from 2026-12-22. "Est. copies" = reviews x 30.

### Concept 1: crafting, shop and cozy simulation

| Game | Released | Reviews | Positive | Full price | SteamSpy owners | Est. copies |
|---|---|---|---|---|---|---|
| Probably Stolen | 2026-10 | 41,016 | 95 % | 19.99 | 2M-5M | 1.23M |
| Potion Craft: Alchemist Simulator | 2022-12 | 38,639 | 92 % | 19.99 | 1M-2M | 1.16M |
| Unpacking | 2021-11 | 35,704 | 93 % | 19.99 | 500k-1M | 1.07M |
| Dressmaker | 2026-09 | 24,542 | 99 % | 14.99 | - | 736k |
| Tiny Glade | 2024-09 | 23,384 | 97 % | 14.99 | 500k-1M | 702k |
| Strange Horticulture | 2022-01 | 15,231 | 94 % | 15.99 | 500k-1M | 457k |
| ReStory: Chill Electronics Repairs | 2026-08 | 8,853 | 96 % | 19.99 | - | 266k |
| Fireworks Mania | 2020-12 | 7,625 | 97 % | 14.99 | 500k-1M | 229k |
| Wanderstop | 2025-03 | 3,049 | 92 % | 24.99 | 50k-100k | 91k |

Fireworks on Steam today: Fireworks Mania (a sandbox, no story, no shell building) is the only
established title. Announced and not yet released: Hanabi Craft, Fireworks Designer, Festival
Fireworks Simulator (released 2026-11, 0 reviews). The theme is proven (Fireworks Mania keeps
selling five years later) and nobody owns "build the shell by hand and design a show".

### Concept 2: automation, logistics and transport puzzles

| Game | Released | Reviews | Positive | Full price | SteamSpy owners | Est. copies |
|---|---|---|---|---|---|---|
| Kingdoms and Castles | 2017-07 | 30,637 | 93 % | 19.99 | 1M-2M | 919k |
| Dorfromantik | 2022-04 | 27,643 | 96 % | 13.99 | 1M-2M | 829k |
| Mini Motorways | 2021-07 | 23,993 | 96 % | 9.99 | 500k-1M | 720k |
| shapez 2 | 2026-04 (1.0) | 15,157 | 97 % | 29.99 | 500k-1M | 455k |
| Big Ambitions | 2026-08 (1.0) | 15,130 | 92 % | 25.99 | 500k-1M | 454k |
| Mini Metro | 2015-11 | 12,940 | 95 % | 9.99 | 500k-1M | 388k |
| Airport CEO | 2021-03 | 7,807 | 83 % | 24.99 | 500k-1M | 234k |
| Sandustry | 2026-08 | 3,930 | 97 % | (sale 9.99) | - | 118k |
| MineMogul | 2025-12 | 3,597 | 96 % | 14.99 | - | 108k |
| Airport Baggage Simulator | 2026-05 | 122 | 92 % | (sale 9.96) | - | 4k |

Airports are proven (Airport CEO), small readable logistics puzzles are proven (Mini Metro, Mini
Motorways) and compact factory games launched in 2025-2026 keep reaching thousands of reviews
(Sandustry, MineMogul). A top-down factory about baggage with flight deadlines does not exist;
the closest title (Airport Baggage Simulator) is a first-person job sim with 122 reviews.

### Rejected spaces, for the record

| Game | Released | Reviews | Positive |
|---|---|---|---|
| Clear the Snow | 2026-11-30 | 237 | 73 % |
| Snowed In | 2026-12-15 | 61 | 47 % |
| Let It Snow | 2026-12-16 | 25 | 72 % |
| JUST SHOVEL IT! | 2026-12-21 | 0 | - |
| SCRAPSCRAP | 2026-12-01 | 4,857 | 97 % |
| SHRED A BILLION | 2026-11-24 | 3,809 | 95 % |
| Quadrillion Carrots | 2026-12-03 | 1,377 | 89 % |
| 50 Trillion Grains Of Sand | 2026-12-16 | 141 | 44 % |
| Slay the Spire 2 | 2026-03 | 86,656 | 93 % |
| Balatro | 2024-02 | 164,535 | 97 % |
| Coven of Thorns | 2026-12-14 | 122 | 98 % |
| Epic Auto Towers | 2026-12-10 | 662 | 70 % |
| Lethal Company | 2023-10 | 412,694 | 96 % |
| R.E.P.O. | 2025-02 | 361,243 | 96 % |
| PEAK | 2025-06 | 152,466 | 95 % |
| Content Warning | 2024-04 | 73,917 | 92 % |
| Mage Arena | 2025-07 | 11,583 | 90 % |

Snow: four releases in three weeks, the newest ones under 75 % positive. Million-things: the
first two to arrive did well and the followers already fail (44 %). Deckbuilders: the giants hold
the attention, new entries end near a hundred reviews. Co-op horror: huge winners, but the genre
needs online play, voice, anti-grief and fast content updates, which a tiny team cannot staff
without cutting corners.

## Selection criteria and result

A concept had to (1) have comparables that reach thousands of reviews at 90 %+, (2) have a
theme no established game owns, (3) show its hook in a 5-second clip, (4) reach a premium look
with stylised art, real lights and simulation instead of hand-made assets in volume, (5) play
well with a controller on Steam Deck, (6) be finishable to 100 % at a fixed, small scope.
Concepts 1 and 2 are the only ones that pass all six.

## Sources

- VG Insights, review-to-sales ratio study: https://wp.vginsights.com/?p=468
- Game Developer, "Using Steam reviews to estimate sales": https://www.gamedeveloper.com/business/using-steam-reviews-to-estimate-sales
- Game Developer, "How to estimate Steam video game sales in 2021": https://gamedeveloper.com/business/how-to-estimate-steam-video-game-sales-in-2021-
- Gamalytic, "How to accurately estimate Steam sales": https://gamalytic.com/blog/how-to-accurately-estimate-steam-sales
- Game World Observer, review multiplier 2022: https://gameworldobserver.com/2022/11/15/how-to-count-game-sales-steam-2022-review-multiplier
- impress.games, Steam benchmarks and estimates: https://impress.games/blog/steam-benchmarks-and-estimates-analysis
- Grey Alien Games, using reviews to estimate sales: https://greyaliengames.com/blog/using-steam-reviews-to-estimate-sales/
- Steam Page Analyzer, indie revenue data 2026: https://www.steampageanalyzer.com/blog/indie-game-revenue-data
- Grishakof, median vs average revenue on Steam: https://grishakof.com/blog/en/guides/how-much-do-indie-games-make-on-steam/
- Superjump, State of Indie 2026: https://www.superjumpmagazine.com/state-of-indie-2026-part-1/
- Notebookcheck, indie share of Steam revenue 2025: https://www.notebookcheck.net/Indie-games-accounted-for-25-of-Steam-s-revenue-in-2025.1189429.0.html
- OP Game Marketing, 2024 indie and AA market: https://opgamemarketing.substack.com/p/the-2024-indie-and-aa-game-market
- Steam store search and app pages (review counts, dates, prices): https://store.steampowered.com
- SteamSpy API (owners, full price): https://steamspy.com/api.php
