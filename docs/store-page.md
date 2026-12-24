# Store page

Texts, tags, requirements and survey answers for the Steam page of Below Departures, ready to be
copied. Only the owner can enter and publish them ([release.md](release.md)). The pictures and films
are made by scripts, see `store/README.md`.

Rules were read in the Steamworks documentation on **2026-12-24**. Its pages carry no date of their
own, so every rule below names its page. Pages behind the login were not read.

Everything promised here is in version 0.1.0. When something leaves the build, it leaves this page in
the same change.

## Short description

Limit: "a few hundred characters", plain text, no links
([description](https://partner.steamgames.com/doc/store/page/description)). Kept under 300.

**English** (236 characters)

> Under every airport is a machine nobody sees. Build it. Every suitcase has a plane, and every plane
> shuts its door. Lose a bag and the game tells you the true reason. Get your machine to run like a
> clock, and the next airport breaks it.

**Slovak** (234 characters)

> Pod každým letiskom je stroj, ktorý nikto nevidí. Postav ho. Každý kufor má svoje lietadlo a každé
> lietadlo raz zavrie dvere. Keď sa kufor stratí, hra ti povie skutočnú príčinu. A keď stroj beží
> ako hodinky, ďalšie letisko ho rozbije.

## Long description

No prices, no other games, no links out, no buttons that look like Steam's (same page). `[img]` lines
name the loops of `store/trailer.py` and one screenshot; upload them in the "About this game" editor
with an alt text. For the loops: "Hundreds of suitcases move up in their racks below an airport" and
"A mixed belt passes a diverter, and only the bags of flight EB turn off to their rack".

### English

```
You put your suitcase on the belt, it goes through the rubber curtain, and you never think about it
again. This game begins behind the curtain.

[h2]Every bag has a door that closes[/h2]
[img]loop_hall.mp4[/img]
Bags come down the chutes from check-in. A reader finds out where each one wants to go. After that it
is up to you: belts, diverters, racks, sorter loops, lifts, and a rule for every place where a bag has
to turn. "Flight GG leaves here." "Everything except late bags." Upstairs the planes come and go by the
clock, and they do not wait.

By day you watch the machine and the departures board. At night the clock stands still, and you
rebuild for tomorrow. Tearing something down gives all of its money back, so you can change your mind
as often as you like.

[h2]The machine that won here loses there[/h2]
[img]loop_sorting.mp4[/img]
There are eight airports, and each of them takes away what carried you through the last one.
[list]
[*]In the mountains nothing boards without security, and skis do not like quick curves.
[*]At the seaside everybody checks in at noon and flies at sunset. All of it has to wait somewhere.
[*]Under the old harbour there are two floors, hardly any room, and boxes that burst when you push them twice.
[*]On the moor the tower does not know the gates yet. Your bags have to keep moving without knowing where to.
[*]In the desert roads run through the hall that no belt may cross. Carts fly over them.
[*]In the far north the whole station hangs on one fuse. Fast belts are hungry.
[*]And then there is Meridian: four piers, twelve halls, more than eleven thousand suitcases a day.
[/list]

[h2]The game tells you why[/h2]
[img]08_the_true_reason.jpg[/img]
A bag that misses its plane is not bad luck. The game follows every single one and names the one
thing that stopped it: this belt was too slow, this diverter had no rule, this rack let go too late. In
the evening the report says it in a sentence, and then it takes you to the spot.

It never hides a number from you, and it never builds for you.

[h2]What is in the game[/h2]
[list]
[*]A career of eight airports with an ending: 142 contracts, 200 flights
[*]Nineteen kinds of machine, from a plain belt to a tower with a crane and a scanner for a whole hall
[*]Ten kinds of luggage. One of them is a goose
[*]Fog, strikes, broken motors, moved gates and football teams, always announced the night before
[*]Medals for being on time, compact and thrifty
[*]Works to spend your money on: duck ponds, landmarks, colours of the house, a glass dome
[*]Airports that stay open after their goal and keep growing
[*]One schedule a day, the same for everybody, with a leaderboard. Every result is played again before it counts
[*]Codes for blueprints and for whole airports, to send to a friend
[/list]

[h2]Play it your way[/h2]
[list]
[*]Pause whenever you want and build while time stands still, or let it run eight times as fast
[*]Mouse, keyboard or controller, and all keys can be changed
[*]Every flight has a colour, a symbol and two letters. There is a palette for colour blind players
[*]A larger interface, less motion, clicking instead of holding
[*]The picture stands still. Nothing shakes
[/list]

The texts are in English and Slovak. Nobody speaks aloud.
```

### Slovak

```
Položíš kufor na pás, zmizne za gumovým závesom a viac naňho nemyslíš. Táto hra sa začína za tým
závesom.

[h2]Každému kufru raz zavrú dvere[/h2]
[img]loop_hall.mp4[/img]
Kufre padajú sklzmi z odbavenia. Čítačka zistí, kam ktorý chce. Zvyšok je na tebe: pásy, výhybky,
regály, triediace okruhy, výťahy a pravidlo všade tam, kde má kufor odbočiť. „Tu odbočí let GG."
„Všetko okrem tých, čo nestíhajú." Hore zatiaľ lietajú lietadlá podľa hodín a na nikoho nečakajú.

Cez deň sleduješ stroj a tabuľu odletov. V noci hodiny stoja a ty prestavuješ na zajtra. Čo zbúraš,
za to dostaneš všetky peniaze späť, takže si to môžeš rozmyslieť, koľkokrát chceš.

[h2]Stroj, ktorý vyhral tu, prehrá tam[/h2]
[img]loop_sorting.mp4[/img]
Letísk je osem a každé ti vezme to, čo ťa nieslo na tom predošlom.
[list]
[*]V horách nič neodletí bez kontroly a lyže nemajú rady rýchle zákruty.
[*]Pri mori všetci prídu na obed a letia pri západe slnka. Niekde to všetko musí počkať.
[*]Pod starým prístavom sú dve poschodia, skoro žiadne miesto a krabice, ktoré po druhom postrčení prasknú.
[*]Na vresovisku veža ešte nepozná východy. Kufre sa musia hýbať, aj keď nevedia kam.
[*]V púšti vedú halou cesty, cez ktoré pás nesmie. Ponad ne lietajú vozíky.
[*]Na ďalekom severe visí celá stanica na jednej poistke. Rýchle pásy sú hladné.
[*]A potom je tu Meridian: štyri móla, dvanásť hál a vyše jedenásťtisíc kufrov za deň.
[/list]

[h2]Hra ti povie prečo[/h2]
[img]08_the_true_reason.jpg[/img]
Kufor, ktorý nestihne lietadlo, nemal smolu. Hra sleduje každý jeden a pomenuje tú jedinú vec, ktorá
ho zastavila: tento pás bol pomalý, táto výhybka nemala pravidlo, tento regál pustil kufre neskoro.
Večer to správa povie jednou vetou a potom ťa na to miesto zavedie.

Žiadne číslo pred tebou neskrýva a nikdy nestavia za teba.

[h2]Čo je v hre[/h2]
[list]
[*]Kariéra na ôsmich letiskách s koncom: 142 zmlúv, 200 letov
[*]Devätnásť druhov strojov, od obyčajného pásu po vežu so žeriavom a skener pre celú halu
[*]Desať druhov batožiny. Jeden z nich je hus
[*]Hmla, štrajky, pokazené motory, presunuté východy a futbalisti, vždy ohlásení noc vopred
[*]Medaily za presnosť, úspornosť miesta a energie
[*]Za čo utrácať: kačacie jazierka, dominanty, farby domu, sklenená kupola
[*]Letiská, ktoré zostanú otvorené aj po cieli a rastú ďalej
[*]Každý deň jeden rozpis, pre všetkých rovnaký, s rebríčkom. Každý výsledok sa pred zápisom prehrá ešte raz
[*]Kódy na plány aj na celé letiská, ktoré pošleš kamarátovi
[/list]

[h2]Hraj po svojom[/h2]
[list]
[*]Zastav, kedy chceš, a stavaj, kým čas stojí, alebo ho pusti osemkrát rýchlejšie
[*]Myš, klávesnica alebo ovládač, a všetky klávesy sa dajú zmeniť
[*]Každý let má farbu, symbol a dve písmená. Pre farboslepých je samostatná paleta
[*]Väčšie rozhranie, menej pohybu, klikanie namiesto držania
[*]Obraz stojí pokojne. Nič sa netrasie
[/list]

Texty sú v angličtine a slovenčine. Nahlas nikto nehovorí.
```

Before it goes public a native speaker has to read both languages. Nobody has done that yet.

Not promised on the page, because nobody has measured it: how long the career takes. The solver bot
needs twelve open hours, the time people spend building is unknown.

## Tags

At least 5, up to 20 count; the first five weigh most and some lists use only the first 15
([tags](https://partner.steamgames.com/doc/store/tags)). Enter them in the Tag Wizard in this order.

| # | Tag | Why |
|---|---|---|
| 1 | Automation | what the player builds all the time; the people we look for search by it |
| 2 | Building | every night, field by field |
| 3 | Management | contracts, money, land, a report each evening |
| 4 | Logistics | the subject itself |
| 5 | Simulation | every bag is followed through the rules, none is a number |
| 6 | Base Building | the machine grows over days and stays |
| 7 | Puzzle | each airport asks for another shape of machine |
| 8 | Strategy | what to sign, buy and prepare for tomorrow |
| 9 | Singleplayer | fact |
| 10 | Resource Management | power, room, money, time |
| 11 | Relaxing | pause at any time, nothing to react to; not among the first, planes do leave |
| 12 | Colorful | what the pictures show |
| 13 | Isometric | the view, though it turns |
| 14 | 3D | fact |
| 15 | Time Management | doors that close |
| 16 | Economy | fees, fines, rewards |
| 17 | Transportation | airports, carts, tractors |
| 18 | Replay Value | medals, airports that stay open, a new schedule every day |
| 19 | Funny | a goose in a crate; dry, so near the end |
| 20 | Indie | fact |

Left out on purpose: *City Builder* and *Flight* (nobody builds a city or flies), *Multiplayer* (the
leaderboard is all there is), *Idle* and *Clicker* (bags do not carry themselves), *Sandbox* (there is no
mode without money in the career). The exact names have to be checked in the wizard, which needs the login.

## Features to tick

- Single-player. Full controller support. Steam Achievements (35). Steam Cloud. Steam Leaderboards.
  Family Sharing is on by default.
- Not: Workshop (codes go through a chat), Trading Cards, Remote Play Together, commentary. **Captions** exist for the
  sounds that matter, off by default; read the definition in the wizard before ticking it.
- Languages, interface only: English, Slovak. Subtitles and full audio stay empty: the voice in the halls
  speaks no language, and its words are always on the screen.
- Accessibility ([list](https://partner.steamgames.com/doc/store/accessibility_features)):

| Feature | Answer | What it stands on |
|---|---|---|
| Save Anytime | yes | saved every 45 seconds and on exit, in the middle of a day too |
| Custom Volume Controls | yes | all, music, machine, signals, interface, announcements |
| Adjustable Text Size | yes | size of the interface |
| Color Alternatives | yes | symbol and letters on every flight, a second palette |
| Camera Comfort | yes | the camera moves only when the player moves it, reduced motion |
| Playable without Quick Time Events | yes | pause at any time, build while paused |
| Playable at Your Own Pace | yes | nights have no clock, days can be paused |
| Stereo Sound | yes | a switch gives both ears the same |
| Keyboard Only, Mouse Only | **not claimed** | nobody has tried either |
| Adjustable Difficulty, Narrated Menus, Surround, Contrast, Touch Only, Playable without Vision | no | not in the build |

## System requirements

What was measured: Windows 11, Ryzen 7 3700X, RTX 3070 Ti (8 GB). What is a **guess** says so. No weaker card, no
laptop and no Steam Deck has ever run the game, and the exported Linux build was only started by CI, without a
screen.

| Windows | Minimum | Recommended |
|---|---|---|
| OS | Windows 10, 64 bit (guess: only 11 was tried) | Windows 11, 64 bit |
| Processor | 4 cores, Intel Core i5-6500 or Ryzen 3 1200 (guess) | 6 cores, Ryzen 5 3600 or Core i5-10400 (guess from 2 to 3 ms a frame on the 3700X) |
| Memory | 8 GB (measured: the game takes up to 1.4 GB on the busiest day) | 16 GB |
| Graphics | 2 GB, Vulkan 1.2, GeForce GTX 1050 Ti or Radeon RX 560, quality Low at 1280x800 (guess; 227 MB of its memory measured) | GeForce RTX 2060 or Radeon RX 6600, quality High at 1920x1080 (guess from 4 ms a frame on the RTX 3070 Ti; 525 MB measured) |
| Storage | 500 MB (measured: 165 MB on Windows, 132 MB on Linux; leaves room for updates) | 500 MB |

Linux: Ubuntu 22.04 or SteamOS 3, 64 bit, a Vulkan 1.2 driver, the rest as above.

## Content survey

[Content survey](https://partner.steamgames.com/doc/gettingstarted/contentsurvey). It also makes the
age ratings.

| Question | Answer |
|---|---|
| Violence, gore | none |
| Sexual content, nudity | none |
| Strong language | none |
| Drugs, alcohol, tobacco | none |
| Gambling, purchases in the game | none |
| Interaction between players, user content | no chat. The leaderboard of the day shows Steam names; codes are text in the clipboard and go through whatever the player uses |
| Personal data | none collected, no account, no network beyond the Steam client |
| Description of mature content | leave empty, there is none |

### Content made with AI

Steam asks about AI "in creating content that ships with your game, and is consumed by players. This
includes content such as artwork, sound, narrative, localization, etc." and says that gains in
efficiency through such tools are "not the focus of this section" (content survey page, read on
2026-12-24, no date on the page). *Pre-generated* is "any kind of content that ships with your game
and is consumed by players that is created with the help of AI tools during development",
*live-generated* is content made "while the game is running".

- Pre-generated: **yes**.
- Live-generated: **no**. The game has no model in it and asks none.

Text for the field that customers read:

> **English.** Below Departures was made by one person together with an AI language model. The model
> wrote the program, and it wrote the scripts from which the 3D models, the symbols, the sounds and the
> music are computed. No image or sound generator was used. The announcements in the halls are made-up syllables
> from a small synthesiser that is one of these scripts; nobody was recorded or imitated. The instruments are played from
> recordings by others that are free for everybody (CC0) and named in the credits; no pictures by others were used. The texts were written with the same model and translated by it. The pictures and films on this
> page come from the game and from the same scripts. Nothing is generated while you play.

> **Slovak.** Below Departures vytvoril jeden človek spolu s jazykovým modelom AI. Model písal program aj
> skripty, z ktorých sa počítajú 3D modely, symboly, zvuky a hudba. Generátor obrázkov, zvuku ani hlasu
> sa nepoužil. Nástroje znejú z cudzích nahrávok, ktoré sú voľné pre každého (CC0) a uvedené v titulkoch hry;
> cudzie obrázky sa nepoužili. Texty vznikli s tým istým modelom a on ich aj preložil.
> Obrázky a filmy na tejto stránke pochádzajú z hry a z tých istých skriptov. Počas hrania sa nič
> negeneruje.

The owner has to say whether "one person" is true and what part a person had in the texts before this
is sent. The typeface is by others under the Open Font License, the engine, godot-rust and GodotSteam
under their own, the recordings of the instruments are CC0; the licences are in the build.

| Content | How it is made |
| --- | --- |
| Models (machines, bags, planes, people, airports) | Blender scripts in `art/blender/` |
| Symbols and icons | drawn as SVG by hand of the model, `art/symbols/` |
| Sounds and music | scripts in `art/audio/` that play free recordings (CC0, `art/audio/LICENCES.md`) and compute the rest |
| Texts, English and Slovak | written with an AI model, `locale/strings.csv` |
| Code and shaders | written with an AI model |
| Capsules, logo, trailer | scripts in `store/` from the game and the same models |

## Pictures and films

Files without a folder of their own are in `store/pictures/`.

| What | Rule | File |
|---|---|---|
| Small capsule | 462x174, name almost fills it, readable at 120x45 | `store/small_capsule_462x174.png` |
| Header capsule | 920x430 | `store/header_capsule_920x430.png` |
| Main capsule | 1232x706 | `store/main_capsule_1232x706.png` |
| Vertical capsule | 748x896 | `store/vertical_capsule_748x896.png` |
| Demo capsules | the same sizes; "clearly indicate that the app is a demo" ([demos](https://partner.steamgames.com/doc/store/application/demos)) | `demo/` |
| Page background | 1438x810, quiet, optional | `store/page_background_1438x810.png` |
| Library capsule | 600x900 | `library/library_capsule_600x900.png` |
| Library header | 920x430 | `library/library_header_920x430.png` |
| Library hero | 3840x1240, no words, what matters within the middle 860x380 | `library/library_hero_3840x1240.png` |
| Library logo | transparent PNG, 1280 wide or 720 high | `library/library_logo_1280.png` |
| Client icon | 256x256 or 512x512, ICO or PNG | `icons/shortcut_icon.ico`, `icons/shortcut_icon_512.png` |
| Community icon | 184x184 JPG | `icons/community_icon_184.jpg` |
| Achievement icons | 256x256 advised, one done and one locked | `achievements/` |
| Event cover, event header | 800x450, 1920x622, only when an event is announced | `events/` |
| Screenshots | at least 5, 1920x1080 or larger, 16:9, no words added | `store/screenshots/` |
| Trailer | up to 1920x1080, 30 or 60 frames, over 5 Mbit/s, H.264 and AAC, sound at 44 or 48 kHz | `below_departures_trailer.mp4`, `below_departures_short.mp4`, not in git |
| Loops in the text | under 5 MB each, 15 MB together | `loop_hall.mp4`, `loop_sorting.mp4`, not in git |

Sizes from [standard assets](https://partner.steamgames.com/doc/store/assets/standard),
[library assets](https://partner.steamgames.com/doc/store/assets/libraryassets),
[community](https://partner.steamgames.com/doc/store/assets/community) and
[trailer](https://partner.steamgames.com/doc/store/trailer). Capsules hold artwork and the name, nothing
else; the library hero holds no word at all
([rules](https://partner.steamgames.com/doc/store/assets/rules)). The first trailer should show mostly
play, and Steam cuts a preview of six seconds from it by itself.

The demo may have a page of its own. It then needs "a trailer and at least five screenshots that are
specific to your demo content": `store/screenshots/demo/` and `below_departures_demo.mp4` show
nothing but Puddleton and the first day of Alpine Halt.

### Screenshots, in this order

At least five, at least four of them marked as fit for all ages, only of the running game
([standard assets](https://partner.steamgames.com/doc/store/assets/standard)). All of ours are, and all
are fit for all ages.

| File | Text for those who do not see it |
|---|---|
| `01_bags_in_the_curve.jpg` | A row of suitcases with violet tags rides around a bend below Costa Mirage |
| `02_the_last_day_at_meridian.jpg` | The departures board of Meridian beside racks with hundreds of bags |
| `03_early_bags_wait_at_alpine_halt.jpg` | Bags in six colours wait in racks for their gates under a wooden hall in the snow |
| `04_night_shift.jpg` | At night a diverter is put into a belt that was just drawn to gate 2 |
| `05_a_rule_for_a_diverter.jpg` | The panel of a diverter, flight GG is chosen as what leaves here |
| `06_two_floors_at_old_harbour.jpg` | A steel deck over a brick hall, racks shine through its grating |
| `07_the_fuse_at_aurora_north.jpg` | The lights are out, belts stand, the display says dark for 7 seconds |
| `08_the_true_reason.jpg` | The report of the day: 92 percent, 36 bags lost because no belt reaches gate 2 |
| `09_and_the_place.jpg` | The night after: the camera stands at gate 2, the same sentence below |
| `10_carts_at_dune_gate.jpg` | A service road with a baggage train between racks and tall towers |
| `11_no_gates_yet_at_fogmoor.jpg` | Orange bags wait in racks, the board shows a question mark instead of most gates |
| `12_the_evening_wave_at_costa_mirage.jpg` | Violet and orange bags stand on long belts across a tiled hall |
| `13_racks_full_of_bags.jpg` | Nothing but racks full of bags in red and violet, seen from above |
| `14_evening_at_meridian.jpg` | Planes at their gates over a hall of towers, racks and carts in the evening |

The nights in them were built by the solver bot and filmed by a script; what is on the screen is the game as it
runs, with no element drawn later. In 07 two sorter loops were added on purpose to blow the fuse, and in 08 and
09 one belt was turned the wrong way.
