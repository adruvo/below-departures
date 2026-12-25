# Release

Everything the owner has to do so that Below Departures can be bought on Steam, in order. Texts, tags
and answers to copy are in [store-page.md](store-page.md), pictures in `store/pictures`, films come from
`python store/trailer.py`. Dates of campaigns are in [marketing.md](marketing.md).

Rules and dates were read in the Steamworks documentation on **2026-12-24**, those marked with a star
on 2026-12-23. Pages behind the login were not read, so a button may have another name than here.
Nothing below has been done yet: there is no account, no app id, and no build has been uploaded.

## What is sold

One premium game, 14.99 USD, for Windows and Linux (Steam Deck runs the Linux build). A free demo as an
app of its own: Puddleton and the first day of Alpine Halt. No purchases in the game, no paid random
rewards, no DLC.

## Shortest possible calendar

| Step | Takes at least |
|---|---|
| Account, tax and bank papers checked | 15 to 30 days* ([onboarding](https://partner.steamgames.com/doc/gettingstarted/onboarding)) |
| From paying the fee for the app to its release | 21 days* (same page) |
| Page under review | 3 to 5 working days*, hand it in 7 before you need it ([review](https://partner.steamgames.com/doc/store/review_process)) |
| Page public as "coming soon" before release | 2 weeks* |
| Build under review | up to 12 working days* |
| Price under review | 1 to 2 working days* |

These run partly side by side; two months are a realistic least. The plan is longer on purpose, because
the page needs time to collect wishlists.

## 1. Account

1. Register at https://partner.steamgames.com with the Steam account that shall own everything. Use the
   legal name of the person or company that gets the money.
2. Sign the agreements, enter bank account and tax data, prove your identity.
3. Pay the fee of 100 USD for one app. It comes back after 1,000 USD of adjusted gross revenue*
   ([fee](https://partner.steamgames.com/doc/gettingstarted/appfee)). The 21 days start here.
4. Turn on Steam Guard with the mobile app. After a change to it some actions are locked for 3 days*.
5. Under Users & Permissions make a second account only for uploads, with "Edit App Metadata" and
   "Publish App Changes To Steam" for this app and nothing else.

## 2. The app

1. Create the app "Below Departures", type Game. Write down its **app id**.
2. Before anything is public, search the name on Steam and in the trademark registers of the EU and the
   US. No legal check has been made.
3. App Admin > Installation > General: launch options
   - `BelowDepartures.exe`, Windows, 64 bit
   - `BelowDepartures.x86_64`, Linux + SteamOS, 64 bit
4. SteamPipe > Depots: one for Windows, one for Linux, each limited to its system, language "all".
5. Associated Packages: put **both** depots into the store package, the developer comp package and the
   beta package. A forgotten depot is the usual reason for an empty install.
6. Supported systems: Windows and Linux. Leave macOS off.
7. Upload `store/pictures/icons/shortcut_icon.ico` (client icon) and
   `store/pictures/icons/community_icon_184.jpg` (community icon).
8. **Publish.** Every change in App Admin is only a draft until the Publish tab has been used.

## 3. Ids into the repository

| File | What goes in |
|---|---|
| `src/data/game_config.gd` | `STEAM_APP_ID` = app id of the **full game**, for the demo too, so that its button leads to the full game. Until then it is 480, the test app of Valve |
| `ci/steam/app_build.vdf`, `depot_windows.vdf`, `depot_linux.vdf` | 1000000, 1000001, 1000002 |
| `ci/steam/app_build_demo.vdf`, `depot_demo_windows.vdf`, `depot_demo_linux.vdf` | 1000010, 1000011, 1000012 |

Ids are not secret. Passwords and `config.vdf` are and never go into git.

## 4. Achievements

Stats & Achievements > Achievements, one by one. The api names have to match letter by letter:

| Api name | Name EN / SK | Description EN / SK |
|---|---|---|
| `ACH_FIRST_DAY` | First Shift / Prvá zmena | Bring a day below to its end. / Dotiahni jeden deň v podzemí až do konca. |
| `ACH_CLEAN_DAY` | Nobody Called / Nikto nevolal | Finish a day without losing a single bag. / Dokonči deň bez jediného strateného kufra. |
| `ACH_FOUND_IT` | So That Was It / Tak tým to bolo | Lose ten bags on one day and none on the next. / Strať za deň desať kufrov a na druhý deň ani jeden. |
| `ACH_PUDDLETON` | Off the Trolley / Už bez vozíka | Reach the goal of Puddleton Regional. / Splň cieľ letiska Puddleton Regional. |
| `ACH_SECURITY` | A Second Look / Druhý pohľad | Reach the goal of Alpine Halt. / Splň cieľ letiska Alpine Halt. |
| `ACH_HIGH_SEASON` | High Season / Hlavná sezóna | Reach the goal of Costa Mirage. / Splň cieľ letiska Costa Mirage. |
| `ACH_TWO_FLOORS` | Mind the Cello / Pozor na violončelo | Reach the goal of Old Harbour City. / Splň cieľ letiska Starý prístav. |
| `ACH_FOG` | Gate to Be Announced / Východ upresníme | Reach the goal of Fogmoor International. / Splň cieľ letiska Fogmoor International. |
| `ACH_CONNECTIONS` | Over the Road / Ponad cestu | Reach the goal of Dune Gate Hub. / Splň cieľ letiska Dune Gate Hub. |
| `ACH_COLD` | One Fuse / Jedna poistka | Reach the goal of Aurora North. / Splň cieľ letiska Aurora North. |
| `ACH_MERIDIAN` | Four Piers / Štyri móla | Reach the goal of Meridian Intercontinental. / Splň cieľ letiska Meridian Intercontinental. |
| `ACH_HOMECOMING` | Homecoming / Návrat domov | Fulfil the last contract at Meridian. / Splň poslednú zmluvu na Meridiane. |
| `ACH_STAR` | Something Had to Be Built / Bolo treba niečo postaviť | Fulfil the great contract of any other airport. / Splň veľkú zmluvu na ktoromkoľvek inom letisku. |
| `ACH_GOLD_ON_TIME` | The Plane Did Not Wait / Lietadlo nečakalo | Win the gold medal for bags on time. / Získaj zlatú medailu za kufre načas. |
| `ACH_GOLD_COMPACT` | Not One Belt Too Many / Ani o pás viac | Win the gold medal for a compact machine. / Získaj zlatú medailu za úsporný stroj. |
| `ACH_GOLD_ENERGY` | Lights Off, Please / Zhasnite, prosím | Win the gold medal for little energy. / Získaj zlatú medailu za nízku spotrebu. |
| `ACH_SILVER_SET` | The Good Cutlery / Strieborný príbor | Have silver or better in all three medals at one airport. / Maj na jednom letisku všetky tri medaily aspoň strieborné. |
| `ACH_EIGHT_GOLD` | A Shelf in Every Terminal / Polička v každom termináli | Win a gold medal at every airport. / Získaj zlatú medailu na každom letisku. |
| `ACH_TROUBLE` | What Trouble? / Aký problém? | Lose nothing on a day with trouble on the board. / Nestrať nič v deň, keď tabuľa hlási problém. |
| `ACH_GATE_CHANGE` | We Read the Board / Tabuľu sme čítali | Lose nothing on a day when a gate changes. / Nestrať nič v deň, keď sa zmení východ. |
| `ACH_STRIKE` | And Then All at Once / A potom všetci naraz | Lose nothing on a day when a hall goes on strike. / Nestrať nič v deň, keď jedna hala štrajkuje. |
| `ACH_GOOSE` | It Looked at Me / Pozrela sa na mňa | Get a goose on board. / Dostaň na palubu hus. |
| `ACH_CELLO` | Not a String Broken / Ani struna nepraskla | Get an instrument on board in one piece. / Dostaň na palubu nástroj v jednom kuse. |
| `ACH_POUCH` | We Know Nothing / My nič nevieme | Get a diplomatic pouch on board unopened. / Dostaň na palubu neotvorenú diplomatickú poštu. |
| `ACH_EXPRESS` | Seven Seconds / Sedem sekúnd | Bring a bag from check-in to its plane in seven seconds. / Dostaň kufor od odbavenia do lietadla za sedem sekúnd. |
| `ACH_THOUSAND` | By the Thousand / Na tisíce | Load a thousand bags in one day. / Nalož za jeden deň tisíc kufrov. |
| `ACH_TEN_THOUSAND` | A Small Town on Wheels / Malé mesto na kolieskach | Load ten thousand bags in one day. / Nalož za jeden deň desaťtisíc kufrov. |
| `ACH_CARRIED` | None of Them Was Mine / Ani jeden nebol môj | Load a hundred thousand bags in one career. / Nalož v jednej kariére stotisíc kufrov. |
| `ACH_TOWER` | Do Not Disturb / Nerušiť | Let bags sleep in a tower for a day. / Nechaj kufre jeden deň spať vo veži. |
| `ACH_CART` | By Rail / Po koľajnici | Run a day with an express cart. / Prejdi deň s expresným vozíkom. |
| `ACH_LOOP` | Round and Round / Dookola | Run a day with a sorter loop. / Prejdi deň s triediacou slučkou. |
| `ACH_FUSE` | Who Turned That On? / Kto to zapol? | Blow the fuse at Aurora North and carry on. / Vyhoď poistku na Aurora North a pokračuj. |
| `ACH_BEAUTY` | No Bag Will Ever Need It / Žiadny kufor to nepotrebuje | Build something that is only nice to look at. / Postav niečo, na čo sa dá len pekne pozerať. |
| `ACH_DAILY` | Same Plan for Everybody / Pre všetkých rovnako | Play a schedule of the day to its evening. / Dohraj rozvrh dňa až do večera. |
| `ACH_VISIT` | A Look Next Door / Nakuknúť k susedom | Visit an airport that came as a code. / Navštív letisko, ktoré prišlo ako kód. |

The same table is `store/achievements.csv`; a test compares it with the game. The pictures are
`store/pictures/achievements/<api name>.png` and `<api name>_locked.png`. `src/game/feats.gd` says when each
of them is given. None is hidden, none needs a place on the leaderboard, and none can be missed for good:
every airport stays open, and what is not done today can be done on another day. There are no statistics
to create. They count in the career only; `ACH_DAILY` and `ACH_VISIT` are for the other two ways to play.

What stands behind "within reach": the solver bot earned 30 of them on its nights. The five others are the
star of an airport, gold for compactness, a blown fuse, a finished schedule of the day and a visit.
Contracts and medals are won in the tests of `native/prover`, the rest needs only that somebody does it.

## 5. Leaderboards of the schedule of the day

One board a day and edition of the game, `daily_<days since 1 January 1970>_<edition>`, for example `daily_20811_1f0c22ab` on 24 December 2026. The
game creates each board itself on the first score of the day, there is nothing to do for each one.

1. Check once in Stats & Achievements > Leaderboards that a board made by the game has these values:
   sort **descending**, display **numeric**, writes "Trusted" **off**, reads "Friends" **off**
   ([leaderboards](https://partner.steamgames.com/doc/features/leaderboards)).
2. A game may have up to 10,000 boards at first, which are 27 years of days (same page). No board
   needs a "Community Name"; with one it would show on the community page.
3. The plan of the day hangs on each score as user content in the player's own cloud. **Without the cloud of
   the next chapter the boards stay empty for others.**
4. Play a schedule on two accounts and look whether each sees the other. This has never been tried with a
   second account.

## 6. Cloud

Application > Steam Cloud ([cloud](https://partner.steamgames.com/doc/features/cloud)):

| Field | Value |
|---|---|
| Byte quota per user | 20 MB or more, for the plans of the schedules |
| Number of files allowed per user | 1,000 |
| Root path | `WinAppDataRoaming` |
| Subdirectory | `BelowDepartures` |
| Pattern | `save.json`, not recursive, and as a second path `save_worlds/*.json` in the same folder |
| OS | all, root set to cross-platform |
| Root override | Linux: `LinuxXdgDataHome`, no other change |

Only the profile and its airports. Settings belong to the machine, `.bak`, `.morning` and everything put aside are spare
copies. Test it once from
Windows to Linux and back; this has never been tried.

## 7. What friends see, and the controller

- Community > Rich Presence: upload the localization with the token `#Playing_<airport>` for each of
  `puddleton`, `alpine_halt`, `costa_mirage`, `old_harbour`, `fogmoor`, `dune_gate`, `aurora_north` and
  `meridian`, for example `"#Playing_dune_gate" "Working below Dune Gate Hub"`. The game sets
  `steam_display` to it.
- Steam Input: choose "gamepad" as the default template and state full support.

Publish again.

## 8. The first build

On the machine that has the repository:

1. `tools\fetch_godotsteam.cmd`, then start the game with Steam running and logged in, and run
   `tools\steam_check.cmd`. It uses an achievement of Valve's test app; put one of ours at its top first.
2. `tools\lint.cmd`, `tools\run_tests.cmd --headless`, `tools\coverage_report.cmd`, and `cargo test` in
   `native`: all green.
3. Take the exports from CI, or `tools\export.cmd` from a committed state (it writes its number into the build, and
   the first line of every log says it) after both libraries are built (the Linux one only on
   Linux, `tools/build_native.sh`). Next to each program must lie the GodotSteam library and
   `steam_api64.dll` or `libsteam_api.so`.
4. `python tools/check_exe.py build/windows/BelowDepartures.exe` compares icon, name and version.
5. Download steamcmd from Valve (https://partner.steamgames.com/doc/sdk/uploading) into a folder of its own
   and log in once by hand; it asks for the Steam Guard code:

```
steamcmd +login <upload account>
steamcmd +login <upload account> +run_app_build <repository>\ci\steam\app_build.vdf +quit
```

6. SteamPipe > Builds: set the new build live on a branch "beta" with a password. `SetLive` in the files
   stays empty: the default branch is only ever changed by hand.
7. Install from the Steam client on Windows and on Linux or a Deck. Play at least five minutes, check the
   overlay, an achievement, the cloud, a schedule of the day, and leave with the menu's own Quit.
8. Then set the same build live on **default**. The review looks at that one.

A released app asks for a confirmation on the phone when default changes. Uploads from CI are not set up;
they would need the upload account's `config.vdf` as a secret.

## 9. The store page

1. Basic info: name, developer, publisher, genres Simulation and Strategy (Indie as well), single-player,
   release date shown as "Q3 2027" or "to be announced".
2. Texts in English and Slovak from [store-page.md](store-page.md). A native speaker reads both first.
3. System requirements, languages, accessibility: tables in the same file.
4. Tags with the Tag Wizard. They are published apart from the page.
5. Content survey, with the AI section. Read our answer, correct what is not true, then send it.
6. Support: an e-mail address or page that you read. Players and Valve both see it.
7. Pictures: `store/pictures/store` into Store Assets, `store/pictures/library` into Library Assets,
   `store/screenshots` in the order of the file. Mark all as suitable for all ages.
8. Trailer `below_departures_trailer.mp4` first; `below_departures_short.mp4` second. The conversion takes
   hours, and the game cannot be released while it runs.
9. Loops and pictures into "About this game", each with its alt text.
10. **Watch the trailer with sound before you upload it.** Nobody has listened to it, nor to the music of the game.
11. Preview the page, tick the checklist, "Mark as ready for review". After the approval press publish
    yourself: from then on wishlists count.

Never on a capsule: scores, awards, prices, "wishlist now", another product
([rules](https://partner.steamgames.com/doc/store/assets/rules)).

## 10. Price

1. Packages > the store package > pricing: 14.99 USD, then "suggested prices" for all other currencies. Look
   at EUR, GBP, PLN, CZK and TRY once with your own eyes.
2. Hand it in. It has to be approved before the build can be released.
3. Launch discount: 10 % for 7 days. Set it **before** release, it cannot be added later. After the release
   and after every discount 30 days have to pass before the next one*. From 20 % on Steam writes to everybody
   with the game on their wishlist*.
4. The price cannot change in the first 30 days*.

## 11. Demo

1. Associated Packages & DLC > Add Demo. It gets its own **app id**, depots, launch options
   (`BelowDeparturesDemo.exe`, `BelowDeparturesDemo.x86_64`), packages, build and review
   ([demos](https://partner.steamgames.com/doc/store/application/demos)).
2. Ids into the `*_demo*.vdf` files, export again, upload with `app_build_demo.vdf`, test as above.
3. **No achievements** in the demo app; Valve advises against them. The game then simply gets a "no".
4. **Cloud**: "The saved game from the demo can be stored to the full game's cloud storage". Set the full
   game's app id as the shared cloud, then the career goes on after buying. On the same computer it does so
   by itself, both use the same folder.
5. A page of its own is a choice. It brings reviews of the demo and needs a trailer, five screenshots and
   capsules that say it is a demo. All of that is made: `store/pictures/demo`, `store/screenshots/demo`,
   `below_departures_demo.mp4`.
6. After the demo is out, publish the page of the full game once more so that the button appears.
7. "Wishlist notifications may only be triggered once, within 14 days of the demo releasing". Send it only
   when the demo has run a few days without a fault.

## 12. Next Fest

One festival per game, ever. The page and a demo have to be public, the game must not be released before the
festival is over ([June 2027](https://partner.steamgames.com/doc/marketing/upcoming_events/nextfest/june_2027)).

| Date, Pacific time | What |
|---|---|
| 25 April 2027, 23:59 | last moment to register |
| 3 May | Steam takes trailers for its own from the pages |
| 10 May | demo and page handed in for review, to be in the press preview |
| 24 May | last day to hand everything in |
| 3 June, 10:00 | press preview |
| 14 June, 10:00 to 21 June, 10:00 | the festival |

The one of February 2027 is cancelled*, the next after June is planned for October 2027. Our plan says June.
Move to October if nobody outside has played the demo before the end of April.

## 13. Steam Deck

After a build has passed its review: app landing page > Technical Tools > Steam Hardware Compatibility
Review ([requirements](https://partner.steamgames.com/doc/steamdeck/compat)). It takes about a week and is
possible before the release. A game that is Verified on the Deck is Verified on the Steam Machine too.

| Valve asks for | State |
|---|---|
| everything reachable with the default controller layout | ring menu, cursor and all pages tried by a script, never by a hand |
| controller signs that fit the device in use | in the build |
| text entry with the controller | nothing has to be typed; codes come from the clipboard |
| "30fps at 800p" | never tried on a Deck; on a desktop the processor needs 1.7 ms a frame at Low, see [testing.md](testing.md) |
| smallest letters 9 pixels, better 12, at 1280x800 | compare `tools\autoplay.cmd 1280x800` |
| no warnings, no launcher | none |

Borrow a Deck before you hand it in: play Puddleton, an evening at Meridian, sleep and wake.

## 14. Release

Two weeks before, the date can no longer be moved without writing to Valve*.

1. Version in `project.godot`, `native/Cargo.toml` and in the Windows presets of `export_presets.cfg`. 1.0.0
   is what the store gets.
2. A person has played the career from beginning to end. Nobody has yet; its length stands nowhere on the page.
3. Export, upload, beta branch, test on Windows and Linux, default, "ready for review". Hand it in three
   weeks before the date.
4. Both checklists on the landing page are green, price and discount approved, trailer converted.
5. Avoid the week of a seasonal sale.
6. On the day press **Release** yourself, at about 10:00 Pacific time. It does not happen on its own.
7. Buy a copy with another account, install it, play five minutes.
8. First week: read every discussion and review once a day. Fixes go to beta, then default. Write an update
   note for each.

## Before every version

- CI green, `tools\autoplay.cmd` looked at in both sizes, `career` green
- `tools\bench.cmd` within the budget, see [testing.md](testing.md)
- a save of the last public version loads
- the version is raised in all three places
- both exports started once by hand, one of them from Steam with the overlay
- one hour on a real Steam Deck

## Technical notes

- The demo is the same project with other export presets and without the files of the other airports. The
  game asks `Edition`.
- GodotSteam 4.24 is not in git, because it holds Valve's libraries; the pinned release is fetched by
  `tools\fetch_godotsteam.cmd`. Reasons, licences and checked calls: [steam-integration.md](steam-integration.md).
- No `steam_appid.txt`: the adapter passes the id, and keeps Steam's own when Steam starts the game.
- Without Steam, with `--no-steam` or `NO_STEAM=1` the game runs with `NullBackend`.
