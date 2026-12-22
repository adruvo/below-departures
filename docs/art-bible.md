# Below Departures - art bible

This document describes the look and sound the game has today, read from the code, the content
files, the build scripts in `art/` and the autoplay screenshots in `out/autoplay`. It is not a new
direction. Where the game and the intent in [gdd.md](gdd.md) disagree, the disagreement is listed in
"Gaps found" at the end instead of being smoothed over. Values are the ones in the files at the time
of writing; the file named next to a value is the place to change it.

## Purpose and mood

A warm, toy-like diorama of an airport cut open: bright terminal and apron on top, the baggage
machine below in amber work light, thousands of small suitcases as the only strong colour.
Calm and readable first, busy second: the player should be able to watch it like an aquarium and
still see at once which bag is in trouble.

## Palette

Colours are sRGB hex unless marked "linear". Shader constants are linear values; their sRGB
equivalent is given so they can be compared with the rest.

### UI (src/ui/theme/palette.gd)

| Name | Hex | Where |
| --- | --- | --- |
| BACKGROUND_DEEP | 0b0c0f | board panels (93% alpha), menu gradient, flap divider line, label outlines |
| BACKGROUND | 121418 | screen backgrounds |
| BACKGROUND_GLOW | 2a2d35 | background highlights |
| SURFACE | 17191e | dialog panels, disabled buttons, flap cells |
| SURFACE_RAISED | 24272e | buttons, rows (55% alpha), keycaps, toasts, board border |
| SURFACE_HOVER | 31353e | button hover |
| OUTLINE | 3a3f49 | 2 px borders, separators, slider track |
| OUTLINE_BRIGHT | 6b7280 | hover border, keycap border, scroll grabber |
| TEXT | f6f5f0 | all body text |
| TEXT_DIM | a8adb8 | secondary text, column heads, gone flights |
| ACCENT | ffc72c | primary buttons, focus ring, section labels, clock, sign panels, tip card, "Late" word signs, mishap words, closing status |
| ACCENT_BRIGHT | ffdb70 | primary hover, sign border |
| ACCENT_TEXT | 17140a | ink on yellow |
| positive() | 5fd38d, colour-safe 4cc9f0 | boarding status, checks |
| negative() | ff6b6b, colour-safe f77f00 | lost counts, failures |

Boot splash and clear colour: 0e0f12 (`project.godot`). Main menu shade: 0b0c0f at 94% to 78% to
0% alpha from left to right (`src/ui/main_menu/main_menu.tscn`).

### Flights (content/airports/*.json, src/airport/flight_colors.gd)

The default set, shared by all airports. Each airport file gives every flight a colour; the same
colour is reused by flights that are never below at the same time (checked by
`test/unit/content_test.gd`).

| Hex | Name in use | Example flights |
| --- | --- | --- |
| ffc72c | yellow (same as UI ACCENT) | PH 101, CM 61 (Puddleton) |
| 2f7de1 | blue | GG 22, CN 62 |
| 56c6f0 | sky | EB 5 (Puddleton only) |
| 14b8a6 | teal | SC 12, EN 71 |
| 2fb36b | green | ST 31, LC 13 |
| a3d12e | lime | DD 40 |
| f97316 | orange | PP 7, NO 2 |
| e5484d | red | BB 88 |
| ec4899 | pink | HR 300 |
| 8b5cf6 | violet | RT 4 |
| a0673a | tan | DE 41 (Puddleton only) |
| 7a4a2b | brown | Alpine Halt, Costa Mirage, Old Harbour City |
| 1f2a44 | navy | Costa Mirage, Old Harbour City |
| f2f2ee | white | GF 9 (the goose fair), EM 70 |

Colour-safe set (`FlightColors.SAFE`, handed out in check-in order so no two flights below at once
share one): e69f00, 56b4e9, 009e73, f0e442, 0072b2, d55e00, cc79a7 (Okabe and Ito), plus f4f4f4,
5a5a5a, 7a3b00, 1c2038, ffc4cf. Ink on a flight plate is ACCENT_TEXT when the colour's luminance is
above 0.45, else TEXT (`FlightColors.ink_on`).

An unread bag's strap and tag are the blank colour linear 0.5, 0.5, 0.48 (sRGB bcbcb8,
`native/sim/src/snapshot.rs` BLANK). The reader replaces it with the flight colour and the symbol.

### Bags (art/blender/bags.py, src/game/view/shaders/bag.gdshaderinc)

The body is the coat its owner bought, one of eight (linear in the shader, sRGB here):
282b32 black, 3c526f navy, 7e353c burgundy, 9b9ba0 grey, 426152 green, 8b6f52 brown, 613f65
plum, 3f6f76 petrol. Fixed paints from the scripts: card b98a55, tape e3d2a4, goose feathers
fbfaf5, beak f28a1c, kit DARK 15171b, STEEL a9afb8, WHITE eeeae0.

States on a bag (all in `bag.gdshaderinc`):

| State | Look | sRGB |
| --- | --- | --- |
| late flight or suspicious | pulsing red emission, 7 rad/s | ff3f27 |
| trouble (a bag that rattles) | 45% orange-red albedo, blinking at 9 rad/s, shaking | f36119 |
| priority | golden rim around the tag | f9bc27 |
| late overlay | red, bag 35% larger | ff3f27 |
| hurry overlay | amber, bag 35% larger | ffbc27 |

### Belts and machines (art/blender/kit.py, art/blender/machines.py, surface.gdshaderinc)

| Hex | Where |
| --- | --- |
| 2b2d31 (linear 0.024, 0.026, 0.031) | belt rubber, ribs, pale arrow 959590 once per tile |
| f2b705 | side stripe of the normal belt |
| 2f8fe0 | side stripe of the fast belt; reader body; source rails |
| e8502f | side stripe of the express belt; sorter track; second look |
| 2b2e35 GRAPHITE, a9afb8 STEEL, 15171b DARK | frames, legs, housings |
| ffc21f YELLOW | machine accents, hazard caps |
| 2fa36b | splitter disc and corners |
| 7b61c9 | rack (early store) frames |
| e07a2f, 2b9c8f | lift, spiral slide |
| c7453a | lost and found walls |
| 3fe0ff | reader light bars (lamp material) |
| ffb020 | diverter, store, lift and exit lamps |
| ff5a3c | scanner beacon |
| 57ffb0 | screens and chute lights |
| f9bf1d on 242424 | hazard stripes (HAZARD material, linear 0.95, 0.52, 0.012) |

### Build tools (src/game/build/build_view.gd, ghost_view.gd)

Pointer ffc72b at 90%, erase ff5245, copy 54d6ff; ghost fits 53d6ff, ghost refused ff5147.

### Overlays (overlay.gdshaderinc, src/ui/hud/overlay_legend.gd)

Everything else turns near black (luminance x 0.13 over 0.01) at 94%. Heat ramp: 306fad cold,
30c4bc, ffc430, ff3f27 hot; the legend uses the same four stops (2f6fb0, 2fc4bb, ffc02f, ff3f24).
Late ff3f24, hurry ffbb2f.

### Airports (content/looks/*.json)

| | Puddleton Regional | Alpine Halt | Costa Mirage | Old Harbour City |
| --- | --- | --- | --- | --- |
| Floor low / high | 68696a / 8b8983 | 565c64 / 7a7f84 | a3937c / c2b296 | 4a4b50 / 6c6a69 |
| Bare floor | 534e4a / 746d66 | 6b5240 / 8e6f55 | a58f6c / c5ae87 | 4b4038 / 6c5a4d |
| Floor gloss, pattern | 0.7, 0 | 0.35, 1 | 0.6, 2 | 0.95, 3 |
| Emblem | symbol 22, ffd45c | 23, d9eef7 | 14, f7d774 | 11, c69a3f |
| Land | 4e7335 / 739348 grass | dbe6f0 / f7fafd snow | d3b884 / ecd9ab sand, water 1e8fa8 | 6a645e / 8b847b stone, wet 0.7, water 2c4146 |
| Kerb | d9553f | eef4f8 | c8683f | 2f5d54 |
| Desk | ffc21f | b5433f | 2f8fe0 | 2f5d54 |
| Name board / letters | 1b1f27 / ffc21f | 4a2f1d / fff3dc | f1e9da / 2b73b8 | 1f3430 / e9c877 |
| Sky high / low / dusk | 86b3dc / ccdee9 / f9b57c | 7fa9d6 / dfe9f1 / f0b9b4 | 4f9fe0 / d8ecf0 / ff9a62 | 7f94a6 / c3ccd0 / e79a72 |
| Table under the model | 415769 | 5b7185 | 3d7688 | 394a53 |
| Sun noon / low | fffbf3 / ffcf9e | eaf3ff / ffc7a6 | fff3dc / ffcb9a | eef0ee / ffbe8a |
| Pit lamps | ffc27a | ffb765 | ffd08c | ffb35c |

### Warnings

Warning icon (`assets/icons/warning.svg`): ffc72c triangle, 17140a stroke and mark. Smoke over a
failing motor: 4c4c54 soft puffs. Ground prices: ACCENT at 85%. Trouble words on the board use the
ACCENT colour. There is no separate warning red in the UI palette; failure is `negative()`.

## Colour-blind safety of bags and tags

What carries a flight, by distance (`BagView.REACH`: close under 30, mid under 140, far beyond;
24 and 60 when more than 2,500 bags are shown):

- close and mid models: coloured strap plus a tag with the flight symbol in black or white ink
  (luminance above 0.17 gets black ink) and a white or golden rim;
- far models: only a flight-coloured lid (`lid()` in `art/blender/bags.py`), no symbol;
- HUD: flight plate with colour, symbol and two-letter code (`src/ui/hud/flight_plate.gd`);
- rule signs over diverters: plates in the flight colour with the symbol (`rule_sign.gd`).

The two-letter code never appears in the world. 24 symbols exist (`art/symbols/01_circle.svg` to
`24_snowflake.svg`, plus `31_question.svg` for lost and found), packed into an 8 x 4 atlas
`assets/textures/symbols.png` (1024 x 512) by `tools/build_symbols.cmd`; every flight in an airport
has its own symbol (tested).

Colour-safe mode (`Settings > Colour-safe palette`, off by default) swaps flight colours to the
SAFE set and turns positive/negative into blue/orange. It does not touch the shader alarm colours,
belt stripes, rack frames or ghost colours.

Known risky pairs in the default palette that are below at the same time (Puddleton, times from
`content/airports/puddleton.json`):

- BB e5484d red and ST 2fb36b green (check-in from 56 and 62, both open until after 150):
  red-green for protanopes and deuteranopes;
- GG 2f7de1 blue and RT 8b5cf6 violet: blue-violet merge for protan and deutan vision;
- GG 2f7de1 and EB 56c6f0: two blues for everyone at distance;
- SC 14b8a6 teal and ST 2fb36b green: close even for normal vision under warm pit light.

At the mid distance the symbol saves these cases; at the far distance nothing does.

## Shape language

- World: chunky, bevelled boxes and tubes (`kit.box` bevel 0.015 by default, bags 0.06 to 0.085
  with 3 to 4 segments), a toy scale with oversized wheels, rubber corner caps and handles. Bags
  are a little wider than the belt and each kind has its own silhouette: upright ribbed cabin case,
  big trolley with four corner balls, sagging duffel, card box with tape, cello-shaped instrument,
  pram, long skis, pet crate with a goose head, sealed pouch, soaked box.
- Machines read by a coloured element on dark steel: a stripe on belts, a lamp on top of diverters
  and stores, light bars on readers, a beacon on the scanner. Hazard stripes mark ends and caps.
- People (`walker.gd`, crew and crowd) are small capsule figures with hi-vis vests; they never
  matter to the rules.
- Pictograms: filled white silhouettes on a 100 x 100 grid, no strokes, rounded, one idea each
  (circle, triangle, square, diamond, star, plus, crescent, heart, drop, bolt, leaf, anchor, crown,
  umbrella, sun, fish, key, bell, cup, flag, wave, mountain, goose, snowflake).
- UI icons (`assets/icons/*.svg`): simple white line icons, round caps, one weight.
- UI: rectangles with small radii (buttons 6, rows and toasts 8, dialogs 12), 2 px borders, soft
  drop shadows, pill sliders and switches drawn in code (`theme_icons.gd`).

## Lighting and post-processing

Owned by `src/game/view/day_light.gd`; one `WorldEnvironment` built in code, no `.tres`.

- Renderer Forward+, `project.godot`: MSAA 3D default 4x, directional shadow atlas 4096, soft shadow
  filter quality 3, ambient occlusion quality 2.
- Tone mapping AgX, exposure 1.12. Adjustments on: contrast 1.06, saturation 1.16.
- Glow on: intensity 0.55, bloom 0.04, HDR threshold 1.1.
- Sky: shader `sky.gdshader`, radiance 128, ambient light from the sky. Below the horizon the sky
  draws a flat "table" (table_day by day, linear 0.012, 0.016, 0.03 at night) the model stands on.
- Sun: `DirectionalLight3D`, shadows on, two splits at 0.5, bias 0.03, normal bias 1.2. Rises 5.6 h,
  sets 20.3 h; pitch 24 to 58 degrees with the sun's height, yaw 100 to -25 degrees, always over
  the open side of the pit so walls never shade the machine. Colour blends low to noon from the
  look, moon 809eff at night. Energy 0.2 at night up to the look's strength (Puddleton 1.5, Alpine
  1.3, Costa 1.75, Harbour 1.05), minus 45% in thick fog. Ambient energy 0.4 at night up to the
  look's shade (0.6 to 0.78).
- Shadow distance: twice the camera distance, in steps of 20, capped by quality at 80, 120, 160.
- SSAO: radius 0.7, intensity 2.6, light affect 0.15; on for Medium and High while the camera is
  nearer than 200 tiles.
- SSR: 40 steps, High only, nearer than 200 tiles.
- Fog: exponential, density 0, used only as height fog: height 3.4 (apron level 5.0 minus 1.6),
  height density -0.14 times the fog share, fades in and out at 0.5 per second, sky affect 1.0, light
  colour 333d57 at night to ccd6e0 by day. Fog lies upstairs, the pit stays clear.
- Pit lamps (`lamp_view.gd`, `pit_light.gdshaderinc`, decision 10): not engine lights. A lamp every
  8 tiles at height 3.5 on wires to masts, a light cone 3.1 wide, pool and fill strengths per airport
  (night, noon), lamps over unbought land at 12%. Fittings hide when the camera is nearer than 40.
- Apron masts: real `SpotLight3D` per stand, ffedcc, range 17, angle 44, energy 9 at night, off by day.
- Emissive: lamp material colour x (1.6 + 7 x flash) with a flash that decays at 5 per second when a
  machine acts; windows ffd499-ish x 1.5 at night; screens with scan lines.

## Materials

All models share three materials: bags (`bag.gdshader`), machines (`machine.gdshader`), trays and
props; the material kind is a number in UV2 y (`MAT` in `art/blender/kit.py`, `surface_of` in
`surface.gdshaderinc`). Two-floor airports use `_two_floors` variants that veil the other floor.

| Kind | Roughness, metallic, specular | Detail |
| --- | --- | --- |
| paint | 0.42 to 0.62, 0, 0.5 | two-octave cloud noise in albedo |
| metal | 0.28 to 0.5, 0.92 | brushed streaks (6 x 90 noise) when near |
| rubber, strap | 0.82, spec 0.3 | |
| belt | 0.68 | ribs every 0.1 tile, pale chevron each tile, moves with `belt_travel` |
| cloth | 0.9, spec 0.2 | fine weave noise when near |
| shell (hard cases) | 0.26 to 0.44 | glossy |
| glass | 0.05 | |
| window | 0.08, metallic 0.4 | warm emission at night |
| brick | 0.88 | running bond with mortar when near |
| wood | 0.62 to 0.77 | grain along the long side, rings |
| hazard | default | 45-degree yellow-black stripes |
| lamp, screen, symbol, arm, car | | emissive, scan lines, atlas lookup, animated hinge, lift car |

"Near" means the screen-space grain is under 0.12 per pixel; farther away every surface becomes
flat colour on purpose. Floors (`floor_pattern.gdshaderinc`, pattern 0 to 3 per airport), apron
(`apron.gdshader`), pit floor (`pit_floor.gdshader`) and ground are separate shaders fed by the look.

## VFX

- Fog: `DayLight.show_fog` height fog plus `WeatherView` mist puffs (9 units, dbe3eb at 34%,
  16 s life) drifting over the apron only, on fog days.
- Weather (`weather_view.gd`): snow (0.14 flakes, 2.6 per field, 1.25 speed) at Alpine Halt, rain
  (0.018 x 0.62 streaks, bfd6e6 at 34%, speed 15) at Old Harbour City, only over the apron; speed
  follows the game pace up to 2x and stops when paused.
- Dust: up to 400 specks (0.035) in the pit air, 14 s life, visible in the lamp cones at night.
- Smoke: a failing motor emits 60 soft grey puffs (1.5 size, 3.6 s, rising and drifting) plus a
  billboard warning icon (1.1) that ignores depth (`trouble_view.gd`).
- Trouble of the day: gate change sign at the gate with "CODE > gate", pickets in front of the
  desks for a strike, football team in the crowd.
- Mishaps (`mishap_view.gd`): yellow 3D words with dark outline rise 0.9 and fade over 3 s where a
  bag was harmed or lost; at most 12 at once, one per cell.
- Jams: no dedicated effect. Bags stop and queue; the heat overlay (H) shows afterwards where they
  stood. Late flights pulse red.
- Machines: diverter arms swing, lamps flash on action, lift cars ride, belts scroll.
- Celebrations: none in the world. The night report counts the percentage up, stamps make a sound,
  a goal plays a six-note chime, medals become cups in the terminal (`cup_view.gd`).
- Build feedback: ghost model in cyan or red, drag path, price label, erase and copy rectangles.

## Airports and their visual identity

Every airport is data in `content/looks/<id>.json` plus its own GLB (`assets/models/<set>.glb`
built by `art/blender/<set>.py`); `AirportLook` hands the values to the shaders. Postcards for the
airport picker are `assets/textures/airports/*.png` (1120 x 400).

- Puddleton Regional: municipal and friendly. Grey terrazzo pit with a gloss of 0.7, cream hall,
  green tiled wainscot, orange-red kerb, cables, pipes and posters on the walls, plants and pallets,
  yellow desks and a yellow hangar, control tower and windsock on green grass. Clear sky.
- Alpine Halt: timber chalet. Brown timber front and braced walls with windows, ski racks, heaters,
  barrels, logs and sleds, snowy land and snow heaps, a cable car and mountains, red desks, cream
  letters on brown. Cooler sun (eaf3ff), more ambient (0.72), snow falling.
- Costa Mirage: whitewashed resort. Sand-coloured tiled floor, arches, shutters, sun emblems and surf
  boards on the walls, parasols, deckchairs, amphorae and oranges, palms, a villa and a blue
  lighthouse by turquoise water. Strongest sun (1.75), blue letters on cream.
- Old Harbour City: brick port warehouse. Glossy wet dark floor (0.95), brick arches, portholes,
  boilers and anchors, ropes, buoys, lobster pots and bollards, an iron front, warehouse, dock crane,
  ship and red lighthouse on dark water; checkered terminal floor, two floors with lift and spiral.
  Weakest sun (1.05), most ambient (0.78), rain.

Fogmoor International, Dune Gate Hub, Aurora North and Meridian Intercontinental have no look yet.

## The departures board

The board is a HUD panel, not a prop in the terminal (`src/ui/hud/departures_board.gd`).

- `BoardPanel`: 0b0c0f at 93%, 2 px 24272e border, radius 8, 16 margin, soft shadow; top left
  under the purse, folds to its head ("Departures" in ACCENT) with a fold button.
- Columns: Leaves (time, plain label), Flight (flight plate: colour, symbol, code; 40 px high),
  To (hidden by day, shown at night), Gate (a button at night that cycles to the next free stand),
  Status (10 split-flap cells) with a thin progress bar below and a lost count in `negative()`.
- Split-flap letters (`flap_label.gd`): Overpass Mono 600, cells 0.6 x height (28 px rows, letters at
  80% of the cell), cell SURFACE_RAISED with a 4.5% white upper half and a dark hinge line, letters
  run through the alphabet at 42 flaps a second with a click per flap; reduced motion shows the end
  text at once. The alphabet includes Slovak letters.
- Status colours: boarding `positive()`, under 15 s to close ACCENT, gone and expected TEXT_DIM;
  gone flights fade to 50% and drop off when more than 9 rows.
- A trouble line with the warning icon sits under the head the night before and during the day.
- In the world the terminal carries only a name board per airport (board and letters colours from
  the look, `terminal_view.gd`) and a gate sign when the gate changed.

## Typography

| File | Licence | Use |
| --- | --- | --- |
| `assets/fonts/Overpass-Variable.ttf` | SIL Open Font License 1.1, Copyright 2021 The Overpass Project Authors (`assets/fonts/OFL.txt`) | everything |
| `assets/fonts/OverpassMono-Variable.ttf` | same | clock, flap board, numbers in tables |

Overpass is a highway-signage typeface (after Highway Gothic), which fits wayfinding. Weights are
variable instances: regular 400, medium 550, bold 750, mono 600 (`theme_builder.gd`). The OFL text
is exported inside the pack (`export_presets.cfg` include filter) and credited in `README.md`.

Sizes at the 1920 x 1080 base (stretch mode canvas_items, aspect expand; at 1280 x 800 everything
is two thirds, before the UI scale setting):

| Style | Font | Size | Colour |
| --- | --- | --- | --- |
| TitleLabel | bold | 120 | TEXT |
| ScoreLabel | bold | 72 | TEXT |
| HeaderLabel | bold | 60 | TEXT |
| ClockLabel | mono | 52 | ACCENT |
| MoneyLabel | bold | 38 | TEXT |
| AccentLabel | medium | 34 | ACCENT |
| PanelTitle | bold | 34 | TEXT |
| Button | medium | 32 | TEXT |
| default, SignLabel | regular, medium | 30 | TEXT, ACCENT_TEXT |
| SectionLabel, DimLabel, BodyLabel, MonoLabel, SmallButton | | 26 | ACCENT, TEXT_DIM, TEXT |
| TinyLabel, PlateLabel, KeycapLabel, Tool and Chip buttons | | 24 | |
| Flap letters | mono | about 22 | status colour |

3D text (`Prop.text`, `Label3D`): mishap words 0.42 high with 36 px outline, gate sign 0.5, airport
name 1.5; all grow with camera distance so they stay readable.

## UI style

- Dark, flat, low-chroma panels so the only colours on screen are the flights and the yellow accent.
  Buttons SURFACE_RAISED with OUTLINE border; hover brightens; pressed fills ACCENT with dark text.
  Primary buttons are solid ACCENT. Disabled is SURFACE on SURFACE_RAISED.
- Focus: a 4 px ring outside the control (expand 7, radius 12) in ACCENT; white on primary buttons;
  switches get a pill ring. Every screen sets a first focus and modals open through `UiOverlay`.
- HUD (from the screenshots): purse with money, stamps and contract count top left, board below it,
  clock with day, time and speed buttons top centre, menu button top right, build bar bottom centre
  with part thumbnails (`assets/textures/parts/*.png`, 256 x 256 renders), price strips and key
  hints, then tools (erase, copy, blueprints, undo, redo, heat, late), floor switch at Old Harbour.
- Night pages and reports: large centred dialog (radius 12, 48 margin, 45% shadow), yellow section
  heads, a big number, yellow tip card ("One thing for tomorrow"), cards with a yellow focus ring
  for contracts.
- The picture stands still in ordinary play: no camera shake, sway or freeze for anything (rule and
  its one exception in gdd.md). Celebrations and warnings move things in the world, never the camera.
- Motion (`src/core/juice.gd`): pop 0.22 s with back ease from 0.8, punch 0.18 s, fades 0.2 s, slide
  in 0.28 s cubic out; main menu slides in 0.4 s from 60 px left over a slowly swaying camera;
  scene fades 0.22 s (half with reduced motion); report percentage counts up. Reduced motion makes
  pops and slides jump, keeps fades, stops the menu drift, the sign bounce and the flaps.
- Controller: radial build menu (`radial_menu.gd`) with ACCENT wedge for the selection and name and
  price in the hub; hint bar of keycaps (`KeycapPanel`: SURFACE_RAISED, 5 px bottom border) with
  text glyphs from `InputGlyphs` (Xbox names: A, B, X, Y, LB, RB, LT, RT, Back, Start). The hint bar
  switches with the last used device; pictures for pad buttons are open (`docs/plan.md`).
- Toasts: SURFACE_RAISED with a 2 px ACCENT border.

## Audio direction

All sounds are synthesised by `art/audio/effects.py` and `art/audio/music.py` (numpy, `synth.py`)
into `assets/audio/*.ogg`; 33 files. Buses: Master, Music, SFX, UI (`default_bus_layout.tres`).

- Flow (`src/game/view/flow_sound.gd`): loops of rollers (louder with bags on belts near the camera),
  a distant hall and a night room tone; machine motions are voiced (read beep, push servo, scan
  sweep, alarm, load thud, lift, mishap) with a budget of 11 a second, quieter with distance.
- Chimes: two- and three-note gongs for gate open and close, announcement, day start and end,
  last call, a six-note goal.
- UI: short clicks, a soft bell for confirm and back, low buzz for errors, a flap click per flap.
- Music: one track, `lounge.ogg`, a slow bossa at 84 bpm (electric piano, soft bass, brushes,
  vibraphone), 32 bars, about 91 s, looped from the main menu through the whole session.
- Mood words: an empty airport at night, warm, unhurried, never a siren.

## Quality levels

`Settings > Quality` (`SettingsData.Quality`, default High), applied in `DayLight`:

| | Low | Medium | High |
| --- | --- | --- | --- |
| MSAA 3D | off | 2x | 4x |
| Screen-space AA | FXAA | off | off |
| SSAO (near 200) | off | on | on |
| SSR (near 200) | off | off | on |
| Sun shadow reach cap | 80 | 120 | 160 |

Fixed at every level: shadow atlas 4096, soft shadow filter 3, glow, fog, dust, weather, bag LOD
reaches. There is no render scale. Other settings that change the picture: UI scale, reduced
motion, colour-safe palette, vsync.

## References and comparables for screenshot review

Compare, do not copy: no layouts, icons, palettes or UI frames taken from these games.

- Mini Motorways: how few hues are on screen and how instantly a colour means "destination".
  Compare our zoomed-out frame: can a viewer name which bags go to which gate without the HUD?
  Compare restraint: their ground and roads are almost colourless.
- shapez 2: the factory as a pattern from far away, belts that read at every zoom, a clean bevelled
  industrial look, LOD that keeps shapes legible. Compare our far LOD bags and machine outlines.
- Airport CEO: credibility of the airport itself (stands, vehicles, terminal life, signage).
  Compare whether our apron and terminal read as an airport in one second.
- Mini Metro: UI restraint and motion; compare our HUD density and the noise of key hints.
- Two Point Hospital and Two Point Campus: warm toy-like diorama, humour in props, not in the UI.
  Compare our props, people and the goose.

## Screenshot review checklist

Take every shot with `tools/autoplay.cmd` at 1920 x 1080 and again at 1280 x 800, plus
`--shot=` for chosen hours. Look at the full frame first, then crop. Every item is yes or no.

### Every milestone

- Does the camera stay where the player left it through jams, alarms, trouble and departures?
- One look at the frame says "airport, bags, machine underneath" without reading text.
- The flights are the brightest saturated things in the pit; machines, racks and coats are not.
- Two flights below at the same time can be told apart at the play distance, also through a
  deuteranopia and protanopia simulation, and with the colour-safe palette.
- A late or troubled bag is found in under two seconds.
- No text under 16 px at 1280 x 800; key hints do not overlap.
- Focus is visible on every screen, with mouse, keyboard and pad.
- Night shots: bags under lamps keep their flight colour and symbol (no white clipping).
- Nothing reads as a rendering error (stray lines, flicker, z-fighting, floating props).
- The HUD covers less than a fifth of the frame during the day.

### Milestone 1: the core (Puddleton)

- First night shot: the one wrong belt and the missing diverter are visible without a hint.
- Yellow PH bags on the yellow-accent UI: the flight plate is not mistaken for a button.
- The departures board is readable folded and unfolded; flap text is legible.
- Heat map: the hottest belt is obvious; the world is grey enough.
- Build shots: ghost green/red meaning is clear; price is readable over the floor.

### Milestone 2: the promised airports

- Each airport is recognisable from a 320 x 180 thumbnail of the pit alone (floor, walls, light).
- Weather (snow, rain, fog) never hides a bag; fog stays upstairs.
- Old Harbour City: the floor that is not shown is clearly secondary; lift and spiral read as links.
- Costa Mirage evening wave: 2,000 bags read as a pattern, not as noise; racks do not dominate.
- Trouble: smoke, gate sign and pickets are found in one look and their cause is on the board.
- Postcards in the airport picker match the real look of each airport.

### Milestone 3: a game that lasts, demo and store

- Capsule and the first screenshot sell the three-second clip: cutaway, planes above, a river of
  coloured bags, the goose.
- Endless and daily screens share the style of the night pages.
- Steam Deck: every screen at 1280 x 800 on the device, with pad glyph pictures.
- A celebration exists that is worth a GIF (perfect day, goal reached).
- Trailer frames hold at 1080p without HUD.

## Gaps found

1. **Machines wear the flight colours.** Belt speed stripes f2b705, 2f8fe0, e8502f
   (`art/blender/machines.py` SPEEDS) sit next to flights ffc72c, 2f7de1, e5484d and f97316; the
   splitter is 2fa36b against flight green 2fb36b; rack frames are 7b61c9 against flight violet
   8b5cf6; reader bodies and source rails are 2f8fe0; lost and found holds props painted in flight
   hues. The GDD says "bags are the colour". In `costa_mirage_day14_busy.png` and
   `old_harbour_day12_busy.png` the purple rack lattice is the dominant colour of the picture, not
   the bags.
2. **Coats are not "dull enough".** `bag.gdshaderinc` says the coats are dull so flights stay the
   brightest thing, but the coats include burgundy 7e353c, plum 613f65, navy 3c526f, brown 8b6f52,
   petrol 3f6f76, and the flight set contains navy 1f2a44, brown 7a4a2b, tan a0673a, and in the
   safe set navy 1c2038, grey 5a5a5a, brown 7a3b00. A navy-coated bag of a navy flight is one dark
   blob. `13_belt_dragged.png` shows red and purple coats as loud as the straps; the 1.16
   saturation boost in `day_light.gd` makes it worse.
3. **The far view carries the flight by colour alone.** Far models have a flight-coloured lid and
   no symbol (`far_models()` in `art/blender/bags.py`). The pairs listed under colour-blind safety
   (BB red with ST green, GG blue with RT violet, GG with EB, SC teal with ST green) are below at the
   same time in Puddleton. `content_test.gd` only checks that two colours below at once are not
   exactly equal; there is no perceptual distance or colour-vision check. Colour-safe mode is off by
   default.
4. **Alarm states share colours.** Late and suspicious are the same red pulse
   (`(flags & (LATE | SUSPICIOUS))` in `bag.gdshaderinc`); the priority rim f9bc27 is the same
   amber as the hurry overlay ffbc27 and the hazard stripes f9bf1d; trouble orange f36119 sits
   between them. None of these change in colour-safe mode.
5. **Yellow means everything.** ACCENT ffc72c is also the PH and CM flight colour, the focus ring, the
   pressed button, the clock, the closing status, "Late" and rule word signs, mishap words, the tip
   card and the active speed button; kit YELLOW ffc21f is on every machine, Puddleton desks, hangar
   and letters; belt stripe f2b705; hazard f9bf1d. The GDD wants yellow for signage, but a yellow
   In `18_contracts.png` the yellow PH plate on the board sits beside the yellow "Open the airport"
   button and the yellow focus ring; yellow bags ride on yellow-trimmed machines.
6. **Jams are not visible as jams.** Pillar 1 ("any problem is visible as a jam, a gap or a red
   tag") has no matching effect: stalled bags simply stand, nothing marks the head of a queue or a
   full belt. The heat map shows it only as a share of the day. The red tag is per flight
   (`world.flights.is_late` in `native/sim/src/snapshot.rs`), so every bag of that flight pulses alike,
   the one already at the chute as well as the one stuck at check-in.
7. **Reduced motion is partial.** It covers UI tweens, flaps, sign bounce and the menu drift
   (`juice.gd`, `flap_label.gd`, `sign_view.gd`, `main_menu.gd`), but not the pulsing late bags
   (7 rad/s), the shaking and blinking trouble bags (9 and 31 rad/s), lamp flashes, smoke, rain and
   snow, dust or belt scroll.
8. **Controller prompts are text and do not follow the device everywhere.** `InputGlyphs` gives
   Xbox letters only; Steam Deck and PlayStation names do not exist, pictures are open in
   `docs/plan.md`. The build bar takes its key text once at creation (`build_bar.gd`, no
   `input_device_changed` handler): `22_pad_ring.png` shows 1 to 6, X, C, Ctrl+Z while the pad
   drives the radial menu. In every in-game screenshot the narrow tool buttons print
   "Ctrl+Z Ctrl+Y H" as one run of text that collides across buttons.
9. **Steam Deck legibility is unchecked.** At 1280 x 800 the canvas scale is 0.667: TinyLabel 24
   becomes 16 px, the flap letters about 15 px, keycaps 16 px. `out/autoplay` currently holds only
   1920 x 1061 shots (window chrome cut the height), none at 1280 x 800, although `CLAUDE.md` asks for
   both. Deck performance is also unmeasured (`docs/plan.md`).
10. **The airport floats on a blue table.** Below the horizon the sky shader draws a flat table
    colour (Puddleton 415769). In `puddleton_day10_busy.png` a third of the frame is that empty
    blue-grey plane, and in the Old Harbour and Alpine shots a grey void surrounds the block. The
    GDD never describes a diorama; it is either a deliberate tabletop look that needs an edge, a
    base and a material, or it needs landscape to the frame edge.
11. **Lamp wires read as scratches.** Thin black lines from the pit lamps to the masts cross the
    whole machine at play distance (`lamp_view.gd` hides fittings only nearer than 40). Visible in
    `puddleton_day10_busy.png`, `05_alpine_halt_smoke.png` and `01_menu.png`.
12. **Night lamp pools clip.** In `old_harbour_day12_busy.png` bags under each lamp burn to white and
    peach; flight colour and symbol are lost exactly where the player looks. Pool strength 5.0 at
    night (`content/looks/old_harbour.json`), glow threshold 1.1 and the emissive pulse add up.
13. **No celebration in the world.** A plane that leaves with every bag, a perfect day, a goal or a
    medal changes nothing in the 3D picture; there are only a chime, a count-up and cups in the
    terminal. The decision document wants "a departures board with personality" and the store
    needs a GIF moment; neither has a visual payoff today.
14. **The departures board is a small HUD widget.** Only the status column flaps (10 cells, 28 px
    rows); times and destinations are plain labels; in most busy screenshots it is folded to the
    word "Departures". There is no board in the terminal. The thing the theme is named after is the
    least spectacular element on screen.
15. **One 91-second music loop for a 20-hour game.** `art/audio/music.py` writes 32 bars at 84 bpm;
    `main_menu.gd` starts it and nothing changes it for day, night, airport or goal. `docs/plan.md`
    says nobody has listened to a whole day.
16. **Scanner beeps do not rise with load.** The GDD wants beeps rising with load;
    `flow_sound.gd` caps voices at 11 a second and makes each one thinner the more there are, so
    a busy machine sounds the same as a medium one except for the rollers.
17. **Signage colours follow the airport, not the GDD.** The GDD asks for strong yellow, black and
    white; the terminal name boards are blue on cream (Costa), cream on brown (Alpine), gold on
    green (Harbour). The HUD board, in turn, takes nothing from the airport. Decide which of the two
    is the rule and write it into the GDD.
18. **Materials vanish at play distance.** Brushed metal, cloth weave, brick and wood grain appear
    only when the grain is finer than 0.12 per pixel (`surface.gdshaderinc` `is_near`); at the
    distances in the busy screenshots everything is flat painted plastic. The GDD promises "real
    bevels and materials: rubber, painted steel, brushed metal".
19. **Unread and white bags are close.** The blank tag bcbcb8 sits between the grey coat 9b9ba0 and
    the white flight f2f2ee (safe set f4f4f4); with no symbol at far distance, unread bags and white
    flights differ by lightness only.
20. **Quality levels change little.** Low still renders a 4096 shadow atlas with soft filter 3,
    glow, dust, weather and full bag LOD reach, and there is no render scale or upscaler. That is the
    lever a Steam Deck would need.
21. **The code of a flight never appears in the world.** The GDD lists "colour, symbol and two-letter
    code" for accessibility; the code is only on HUD plates. Rule signs and bags show colour and
    symbol.
22. **The font licence is not visible to players.** `OFL.txt` is inside the exported pack and in
    `README.md`, but there is no credits screen; consider shipping `OFL.txt` next to the executable
    and adding credits.
23. **Half of the airports have no look.** Four looks exist; `content/airports/fogmoor.json`
    appeared without a `content/looks/fogmoor.json` and is not in `GameConfig.AIRPORTS` while this
    was written. Fogmoor, Dune Gate, Aurora North and Meridian need palettes before their art, and
    each must be checked against the flight set and gaps 1 and 2.
